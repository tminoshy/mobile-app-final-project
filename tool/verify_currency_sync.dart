// Opt-in live smoke check. Creates two isolated QA accounts on the local API.
// ignore_for_file: avoid_relative_lib_imports, avoid_print
import 'dart:convert';
import 'dart:io';

import '../lib/core/db/workspace_store.dart';
import '../lib/core/models.dart';
import '../lib/core/network/api_error.dart';
import '../lib/features/entries/workspace.dart';
import '../lib/features/groups/group_currency.dart';
import '../lib/features/groups/group_repository.dart';
import '../lib/features/sync/sync_engine.dart';

class LiveApi implements Api {
  final String base;
  final client = HttpClient();
  final device = newId();
  String? token;
  LiveApi(this.base);
  @override
  Future<dynamic> call(
    String method,
    String path, {
    Json? data,
    Json? query,
    String? idempotencyKey,
  }) async {
    final uri = Uri.parse(
      '$base$path',
    ).replace(queryParameters: query?.map((k, v) => MapEntry(k, v.toString())));
    final request = await client.openUrl(method, uri);
    request.headers.contentType = ContentType.json;
    request.headers.set('X-Device-Id', device);
    if (token != null) request.headers.set('Authorization', 'Bearer $token');
    if (idempotencyKey != null) {
      request.headers.set('Idempotency-Key', idempotencyKey);
    }
    if (data != null) request.write(jsonEncode(data));
    final response = await request.close();
    final text = await utf8.decoder.bind(response).join();
    final result = text.isEmpty ? <String, dynamic>{} : jsonDecode(text);
    if (response.statusCode >= 400) {
      throw ApiError.fromJson(asMap(result), httpStatus: response.statusCode);
    }
    return result;
  }
}

void require(bool condition, String message) {
  if (!condition) throw StateError(message);
  print('PASS: $message');
}

Future<void> main(List<String> args) async {
  final base = args.firstOrNull ?? 'http://127.0.0.1:8081';
  final apis = [LiveApi(base), LiveApi(base)];
  final users = <Json>[];
  final stamp = DateTime.now().microsecondsSinceEpoch;
  try {
    for (var i = 0; i < apis.length; i++) {
      final response = asMap(
        await apis[i].call(
          'POST',
          '/auth/register',
          data: {
            'email': 'currency-qa-$stamp-$i@example.test',
            'password': 'CurrencyQA123!',
            'displayName': 'Currency QA $i',
            'timezone': 'Asia/Ho_Chi_Minh',
            'platform': 'android',
          },
        ),
      );
      apis[i].token = response['accessToken'] as String;
      users.add(asMap(response['user']));
    }
    final w = Workspace(MemoryWorkspaceStore());
    await w.initialize();
    final sync = SyncEngine(w, apis[0])..enabled = true;
    await sync.reconcile(merge: false);
    final eid = newId(), bid = newId();
    await w.saveEntry(
      Entry(
        id: eid,
        type: 'expense',
        name: 'Currency QA expense',
        amount: 5000000,
        currency: 'VND',
        occurredAt: DateTime.now(),
        categoryId: w.fallbackId,
      ),
    );
    final count = await w.saveBucket(
      Bucket(bid, 'Currency QA bucket', 10000000, [
        w.fallbackId,
      ], currency: 'VND'),
    );
    require(count == 1, 'current-month bucket backfill');
    await sync.run();
    require(w.data.outbox.isEmpty, 'server accepted personal entry and bucket');
    require(
      w.entries.single.currency == 'VND' && w.buckets.single.currency == 'VND',
      'VND survives real sync push and pull',
    );
    for (final merge in [true, false]) {
      await sync.reconcile(merge: merge);
      require(
        w.entries.single.currency == 'VND' &&
            w.buckets.single.currency == 'VND',
        'VND survives real reconcile merge=$merge',
      );
    }
    final repo = GroupRepository(apis[0], w);
    var group = asMap(
      await repo.write(
        'POST',
        '/groups',
        data: {
          'name': 'Currency QA $stamp',
          'description': encodeDescription('Shared QA', 'VND'),
        },
      ),
    );
    final gid = group['id'] as String;
    group = asMap(
      await repo.write(
        'PATCH',
        '/groups/$gid',
        data: {
          'name': group['name'],
          'description': encodeDescription('Edited QA', groupCurrency(group)),
          'version': group['version'],
        },
      ),
    );
    require(
      groupCurrency(group) == 'VND' && visibleDescription(group) == 'Edited QA',
      'group PATCH retains its shared currency marker',
    );
    final invitation = asMap(
      await repo.write(
        'POST',
        '/groups/$gid/invitations',
        data: {'expiresInHours': 1, 'maxUses': 1},
      ),
    );
    await apis[1].call('POST', '/invitations/${invitation['code']}/accept');
    final second = Workspace(MemoryWorkspaceStore());
    await second.initialize();
    final secondRepo = GroupRepository(apis[1], second);
    require(
      groupCurrency(await secondRepo.group(gid)) == 'VND',
      'second member reads VND from server metadata',
    );
    await repo.submit('/groups/$gid/expenses', {
      'title': 'Currency QA shared bill',
      'category': 'Bills',
      'totalAmount': '100000.00',
      'payerUserId': users[0]['id'],
      'splitMethod': 'exact',
      'participants': [
        for (final user in users) {'userId': user['id'], 'amount': '50000.00'},
      ],
      'occurredAt': DateTime.now().toUtc().toIso8601String(),
      'currency': 'VND',
    });
    final secondSync = SyncEngine(second, apis[1]);
    await secondSync.pull();
    require(
      second.entries.single.currency == 'VND' &&
          second.entries.single.amount == 5000000,
      'second member syncs a VND personal share',
    );
    try {
      await secondRepo.submit('/groups/$gid/repayments', {
        'toUserId': users[0]['id'],
        'amount': '50001.00',
      });
      throw StateError('Server accepted excess repayment');
    } on ApiError catch (e) {
      require(
        e.code == 'REPAYMENT_EXCEEDS_DEBT' && e.friendly.contains('50000'),
        'repayment rejection includes the real server maximum',
      );
    }
    final repayment = asMap(
      await secondRepo.submit('/groups/$gid/repayments', {
        'toUserId': users[0]['id'],
        'amount': '50000.00',
      }),
    );
    await repo.write(
      'POST',
      '/groups/$gid/repayments/${repayment['id']}/confirm',
    );
    await repo.write('POST', '/groups/$gid/close');
    await w.deleteEntry(eid);
    await w.deleteBucket(bid);
    await sync.run();
    require(w.data.outbox.isEmpty, 'QA personal entry and bucket cleaned up');
    print(
      'Live currency checks passed. Isolated QA accounts retain their closed group history.',
    );
  } finally {
    for (final api in apis) {
      api.client.close(force: true);
    }
  }
}
