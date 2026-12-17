import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:finance_tracker/core/db/workspace_store.dart';
import 'package:finance_tracker/core/models.dart';
import 'package:finance_tracker/core/money/money.dart';
import 'package:finance_tracker/core/network/api_error.dart';
import 'package:finance_tracker/features/entries/workspace.dart';
import 'package:finance_tracker/features/groups/group_repository.dart';
import 'package:finance_tracker/features/recurring/recurring_expense.dart';

class ScheduleApi implements Api {
  bool offline = false;
  final requests = <Json>[];
  final keys = <String?>[];
  @override
  Future<dynamic> call(
    String method,
    String path, {
    Json? data,
    Json? query,
    String? idempotencyKey,
  }) async {
    if (method == 'GET') {
      return {
        'accessMode': 'full',
        'currency': 'VND',
        'members': [
          {'userId': 'a'},
          {'userId': 'b'},
        ],
      };
    }
    requests.add(cloneJson(data!));
    keys.add(idempotencyKey);
    if (offline) throw const ApiError('NETWORK_ERROR', 'Offline');
    return {'id': 'saved'};
  }
}

Future<Workspace> fresh() async {
  final w = Workspace(MemoryWorkspaceStore());
  await w.initialize();
  return w;
}

RecurringExpense personal(Workspace w, {DateTime? start}) => RecurringExpense(
  id: 'rent',
  currency: 'VND',
  day: 31,
  next: start ?? DateTime(2026, 1, 31, 8),
  payload: Entry(
    id: 'template',
    type: 'expense',
    name: 'Rent',
    amount: 350000000,
    currency: 'VND',
    categoryId: w.fallbackId,
    occurredAt: DateTime.utc(2026),
  ).toJson(),
);

void main() {
  test('currency precision, legacy defaults, and indivisible unit splits', () {
    expect(Money.parse('3,500,000', currency: 'VND'), 350000000);
    expect(Money.format(350000000, currency: 'VND'), '3,500,000 VND');
    expect(Money.input(350000000, currency: 'VND'), '3500000');
    expect(Money.parse('10.25', currency: 'USD'), 1025);
    expect(() => Money.parse('10.25', currency: 'VND'), throwsFormatException);
    expect(equalSplit(10000, ['a', 'b', 'c'], currency: 'VND'), {
      'a': 3400,
      'b': 3300,
      'c': 3300,
    });
    expect(
      Entry.fromJson({
        'id': 'legacy',
        'type': 'expense',
        'name': 'Old',
        'amount': '12.30',
        'categoryId': 'c',
        'occurredAt': '2026-01-01T00:00:00Z',
      }).currency,
      'USD',
    );
  });

  test(
    'monthly catch-up clips February, restores day 31, and is idempotent',
    () async {
      final w = await fresh();
      await w.saveRecurring(personal(w));
      await Future.wait([
        w.generateRecurring(now: DateTime(2026, 3, 31, 9)),
        w.generateRecurring(now: DateTime(2026, 3, 31, 9)),
      ]);
      expect(w.entries.length, 3);
      expect(w.entries.map((e) => e.occurredAt.toLocal().day).toList(), [
        31,
        28,
        31,
      ]);
      expect(w.entries.every((e) => e.currency == 'VND'), isTrue);
      expect(w.data.outbox.length, 3);
      expect(w.recurring.single.due, DateTime(2026, 4, 30, 8));
      final reopened = Workspace(w.store);
      await reopened.initialize();
      await reopened.generateRecurring(now: DateTime(2026, 3, 31, 9));
      expect(reopened.entries.length, 3);
    },
  );

  test(
    'future dates, leap years, pause/resume skip months without duplicates',
    () async {
      final w = await fresh();
      await w.saveRecurring(personal(w, start: DateTime(2028, 1, 31, 8)));
      await w.generateRecurring(now: DateTime(2028, 1, 30));
      expect(w.entries, isEmpty);
      await w.generateRecurring(now: DateTime(2028, 2, 29, 9));
      expect(w.entries.first.occurredAt.toLocal().day, 29);
      await w.updateRecurring('rent', enabled: false);
      await w.generateRecurring(now: DateTime(2028, 5, 1));
      expect(w.entries.length, 2);
      await w.updateRecurring('rent', enabled: true, now: DateTime(2028, 5, 1));
      await w.generateRecurring(now: DateTime(2028, 5, 31, 9));
      expect(w.entries.length, 3);
      await w.updateRecurring('rent', enabled: false);
      await w.updateRecurring(
        'rent',
        enabled: true,
        now: DateTime(2028, 5, 31, 10),
      );
      await w.generateRecurring(now: DateTime(2028, 5, 31, 11));
      expect(w.entries.length, 3);
      await w.updateRecurring('rent', delete: true);
      await w.generateRecurring(now: DateTime(2029));
      expect(w.entries.length, 3);
      expect(w.recurring, isEmpty);
    },
  );

  test(
    'budget totals never mix currencies and incompatible assignment fails',
    () async {
      final w = await fresh();
      final b = Bucket('vnd', 'Bills', 10000000, [
        w.fallbackId,
      ], currency: 'VND');
      await w.saveBucket(b);
      final vnd = Entry(
        id: 'v',
        type: 'expense',
        name: 'Bill',
        amount: 100000,
        categoryId: w.fallbackId,
        bucketId: b.id,
        currency: 'VND',
        occurredAt: DateTime(2026, 1),
      );
      await w.saveEntry(vnd);
      final usd = Entry(
        id: 'u',
        type: 'expense',
        name: 'USD bill',
        amount: 10000,
        categoryId: w.fallbackId,
        currency: 'USD',
        occurredAt: DateTime(2026, 1),
      );
      await w.saveEntry(usd);
      final stats = BucketStats(b, w.entries, DateTime(2026, 1));
      expect(stats.spent, 100000);
      expect(stats.totalSpending, 100000);
      expect(
        matchingBuckets(w.buckets, w.fallbackId, currency: 'USD'),
        isEmpty,
      );
      await expectLater(
        w.saveEntry(
          Entry(
            id: 'bad',
            type: 'expense',
            name: 'Wrong',
            amount: 100,
            categoryId: w.fallbackId,
            bucketId: b.id,
            occurredAt: DateTime(2026, 1),
          ),
        ),
        throwsFormatException,
      );
    },
  );

  test(
    'ambiguous group writes retain exact key/body across restart and retries',
    () async {
      final w = await fresh();
      await w.saveRecurring(
        RecurringExpense(
          id: 'group-rent',
          currency: 'VND',
          day: 15,
          next: DateTime(2026, 1, 15),
          groupId: 'g',
          payload: {
            'title': 'Shared rent',
            'totalAmount': '1000000.00',
            'currency': 'VND',
            'payerUserId': 'a',
            'splitMethod': 'exact',
            'participants': [
              {'userId': 'a', 'amount': '500000.00'},
              {'userId': 'b', 'amount': '500000.00'},
            ],
          },
        ),
      );
      final api = ScheduleApi()..offline = true;
      await GroupRepository(
        api,
        w,
      ).generateRecurring(now: DateTime(2026, 1, 16));
      expect(w.recurring.single.error, isNotNull);
      await expectLater(
        w.updateRecurring('group-rent', delete: true),
        throwsFormatException,
      );
      final reopened = Workspace(w.store);
      await reopened.initialize();
      api.offline = false;
      await GroupRepository(
        api,
        reopened,
      ).generateRecurring(now: DateTime(2026, 1, 16));
      expect(api.keys[0], api.keys[1]);
      expect(jsonEncode(api.requests[0]), jsonEncode(api.requests[1]));
      expect(reopened.recurring.single.due, DateTime(2026, 2, 15));
      expect(reopened.recurring.single.error, isNull);
      expect(reopened.entries, isEmpty); // personal share comes from API sync
      await GroupRepository(
        api,
        reopened,
      ).generateRecurring(now: DateTime(2026, 1, 16));
      expect(api.requests.length, 2);
    },
  );
}
