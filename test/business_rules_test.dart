import 'package:flutter_test/flutter_test.dart';
import 'package:finance_tracker/core/currency_registry.dart';
import 'package:finance_tracker/core/db/workspace_store.dart';
import 'package:finance_tracker/core/models.dart';
import 'package:finance_tracker/core/money/money.dart';
import 'package:finance_tracker/core/network/api_error.dart';
import 'package:finance_tracker/core/network/dio_client.dart';
import 'package:finance_tracker/core/storage/secure_store.dart';
import 'package:finance_tracker/features/entries/workspace.dart';
import 'package:finance_tracker/features/groups/group_currency.dart';
import 'package:finance_tracker/features/groups/group_repository.dart';
import 'package:finance_tracker/features/notifications/notification_service.dart';
import 'package:finance_tracker/features/recurring/recurring_expense.dart';
import 'package:finance_tracker/features/session/app_controller.dart';
import 'package:finance_tracker/features/sync/sync_engine.dart';

class StubApi implements Api {
  final dynamic Function(String, String, Json?) respond;
  StubApi(this.respond);
  @override
  Future<dynamic> call(
    String method,
    String path, {
    Json? data,
    Json? query,
    String? idempotencyKey,
  }) async => respond(method, path, data);
}

class AccountApi extends DioApi {
  final calls = <String>[];
  AccountApi() : super(SecureStore());
  @override
  Future<void> setCredentials(Json value) async {
    credentials = value;
  }

  @override
  Future<dynamic> call(
    String method,
    String path, {
    Json? data,
    Json? query,
    String? idempotencyKey,
  }) async {
    calls.add(path);
    if (path == '/sync/changes') {
      return {
        'upserts': {
          'categories': [
            {'id': 'system', 'name': 'Uncategorized', 'isSystem': true},
          ],
        },
        'nextCursor': '1',
        'hasMore': false,
      };
    }
    if (path == '/me') return {'id': 'new', 'displayName': 'New'};
    return {
      'accessToken': 'token',
      'user': {'id': 'new'},
    };
  }
}

Future<Workspace> fresh() async {
  final w = Workspace(MemoryWorkspaceStore());
  await w.initialize();
  return w;
}

Entry expense(
  Workspace w,
  String id, {
  String currency = 'VND',
  DateTime? date,
  String? bucket,
  String? category,
  bool shared = false,
}) => Entry(
  id: id,
  type: 'expense',
  name: 'Expense',
  amount: 5000000,
  currency: currency,
  occurredAt: date ?? DateTime.now(),
  categoryId: category ?? w.fallbackId,
  bucketId: bucket,
  isShared: shared,
  shared: shared ? {'groupId': 'g'} : {},
);

void main() {
  test(
    'zero-unit currencies accept grouping; every split must be positive',
    () {
      for (final code in ['VND', 'JPY', 'KRW']) {
        expect(Money.parse('50.000', currency: code), 5000000);
        expect(Money.parse('50,000', currency: code), 5000000);
        expect(
          () => Money.parse('50.25', currency: code),
          throwsFormatException,
        );
      }
      expect(Money.parse('50.25'), 5025);
      expect(
        () => validateExactSplit(100, {'a': 100, 'b': 0}),
        throwsFormatException,
      );
      expect(
        () => validateExactSplit(100, {'a': 101, 'b': -1}),
        throwsFormatException,
      );
    },
  );

  test(
    'group description marker survives edits and takes precedence over USD',
    () {
      final g = {
        'id': 'g',
        'currency': 'USD',
        'description': encodeDescription('Trip', 'VND'),
      };
      expect(groupCurrency(g), 'VND');
      expect(visibleDescription(g), 'Trip');
      final patch = {
        'description': encodeDescription(
          visibleDescription(g),
          groupCurrency(g),
        ),
      };
      expect(groupCurrency(patch), 'VND');
      expect(
        groupCurrency(
          {'id': 'g'},
          settings: {
            'groupCurrency': {'g': 'JPY'},
          },
        ),
        'JPY',
      );
      expect(groupCurrency({}), 'USD');
      expect(() => encodeDescription('a' * 481, 'VND'), throwsFormatException);
      expect(
        encodeDescription('a' * 480, 'VND').length,
        lessThanOrEqualTo(500),
      );
    },
  );

  for (final merge in [null, true, false]) {
    test(
      'sync ${merge == null ? 'pull' : 'reconcile merge=$merge'} preserves local currency',
      () async {
        final w = await fresh();
        final b = Bucket('b', 'Bills', 9000000, [
          w.fallbackId,
        ], currency: 'VND');
        await w.saveBucket(b);
        await w.saveEntry(expense(w, 'e', bucket: b.id));
        await w.transaction((d) {
          d.outbox.clear();
          d.settings['groupCurrency'] = {'g': 'JPY'};
          rememberCurrency(d, 'entry', 'gone', 'VND');
        });
        final page = {
          'upserts': {
            'categories': w.data.categories.values.toList(),
            'buckets': [
              {...b.toJson(), 'currency': 'USD'},
            ],
            'entries': [
              {...w.data.entries['e']!, 'currency': 'USD'},
              expense(w, 'shared', currency: 'USD', shared: true).toJson(),
            ],
          },
          'hasMore': false,
          'nextCursor': '1',
        };
        final api = StubApi(
          (method, path, data) =>
              path == '/sync/reconcile' ? {'categoryIdMap': {}} : page,
        );
        final engine = SyncEngine(w, api);
        if (merge == null) {
          await engine.pull();
        } else {
          await engine.reconcile(merge: merge);
        }
        expect(w.data.entries['e']!['currency'], 'VND');
        expect(w.buckets.single.currency, 'VND');
        expect(w.data.entries['shared']!['currency'], 'JPY');
        if (merge != null) {
          expect(localCurrency(w.data, 'entry', 'gone'), isNull);
        }
        await w.freshGuest();
        expect(w.data.settings['recordCurrency'], isNull);
      },
    );
  }

  test(
    'registry migration preserves existing currencies after reopening',
    () async {
      final store = MemoryWorkspaceStore();
      final legacy = WorkspaceData();
      legacy.entries['old'] = {'id': 'old', 'currency': 'VND'};
      legacy.buckets['b'] = {'id': 'b', 'currency': 'JPY'};
      await store.save(legacy);
      final w = Workspace(store);
      await w.initialize();
      expect(w.data.settings['currencyRegistryV1'], isTrue);
      expect(localCurrency(w.data, 'entry', 'old'), 'VND');
      expect(localCurrency(w.data, 'bucket', 'b'), 'JPY');
    },
  );

  test(
    'reading group metadata updates shared entries without queueing writes',
    () async {
      final w = await fresh();
      await w.saveEntry(expense(w, 'e', currency: 'USD', shared: true));
      await w.transaction((d) {
        d.outbox.clear();
      });
      final g = {
        'id': 'g',
        'currency': 'USD',
        'description': encodeDescription('Rent', 'VND'),
      };
      final repo = GroupRepository(
        StubApi(
          (m, p, d) => p == '/groups'
              ? {
                  'data': [g],
                }
              : g,
        ),
        w,
      );
      expect(groupCurrency((await repo.groups()).single), 'VND');
      expect(w.entries.single.currency, 'VND');
      expect(localCurrency(w.data, 'entry', 'e'), 'VND');
      expect(w.data.outbox, isEmpty);
      await repo.group('g');
      expect(w.data.settings['groupCurrency'], {'g': 'VND'});
    },
  );

  test(
    'editing historical bucket assignment preserves it unless references change',
    () async {
      final w = await fresh();
      final category = w.categories.firstWhere((c) => !c.isSystem);
      await w.saveBucket(
        Bucket('b', 'Bills', 9000000, [category.id], currency: 'VND'),
      );
      final e = expense(w, 'e', bucket: 'b', category: category.id);
      await w.saveEntry(e);
      await w.saveBucket(
        Bucket('b', 'Bills', 9000000, [w.fallbackId], currency: 'VND'),
      );
      await w.saveEntry(Entry.fromJson({...e.toJson(), 'name': 'Renamed'}));
      expect(w.entries.single.bucketId, 'b');
      await expectLater(
        w.saveEntry(Entry.fromJson({...e.toJson(), 'currency': 'USD'})),
        throwsFormatException,
      );
    },
  );

  test(
    'bucket creation and edits backfill only unique current-month expenses',
    () async {
      final w = await fresh();
      final now = DateTime.now();
      final other = w.categories.firstWhere((c) => !c.isSystem).id;
      for (final e in [
        expense(w, 'yes'),
        expense(w, 'shared', shared: true),
        expense(w, 'old', date: DateTime(now.year, now.month - 1)),
        expense(w, 'usd', currency: 'USD'),
        expense(w, 'other', category: other),
      ]) {
        await w.saveEntry(e);
      }
      final b = Bucket('b', 'Bills', 9000000, [w.fallbackId], currency: 'VND');
      expect(await w.saveBucket(b), 2);
      expect(w.data.entries['yes']!['bucketId'], 'b');
      expect(w.data.entries['shared']!['bucketId'], 'b');
      for (final id in ['old', 'usd', 'other']) {
        expect(w.data.entries[id]!['bucketId'], isNull);
      }
      expect(await w.saveBucket(b), 0);
      await w.saveBucket(
        Bucket('ambiguous', 'Other', 9000000, [other], currency: 'VND'),
      );
      await w.saveEntry(expense(w, 'unassigned', category: other));
      expect(
        await w.saveBucket(
          Bucket('b', 'Bills', 9000000, [w.fallbackId, other], currency: 'VND'),
        ),
        0,
      );
      expect(w.data.entries['unassigned']!['bucketId'], isNull);
    },
  );

  test(
    'category and bucket deletion repair recurring payloads; rename keeps links',
    () async {
      final w = await fresh();
      final c = w.categories.firstWhere((c) => !c.isSystem);
      await w.saveBucket(
        Bucket('b', 'Bills', 9000000, [c.id], currency: 'VND'),
      );
      await w.saveEntry(expense(w, 'e', category: c.id, bucket: 'b'));
      await w.saveRecurring(
        RecurringExpense(
          id: 'r',
          currency: 'VND',
          day: 1,
          next: DateTime(2030),
          payload: expense(w, 't', category: c.id, bucket: 'b').toJson(),
        ),
      );
      await w.renameCategory(c.id, 'Renamed', replacementId: w.fallbackId);
      expect(w.buckets.single.categoryIds, [c.id]);
      expect(w.entries.single.bucketId, isNull);
      expect(w.recurring.single.payload['categoryId'], w.fallbackId);
      await w.deleteCategory(c.id, w.fallbackId);
      expect(w.buckets.single.categoryIds, [w.fallbackId]);
      await w.deleteBucket('b');
      expect(w.recurring.single.payload['bucketId'], isNull);
      expect(localCurrency(w.data, 'bucket', 'b'), isNull);
    },
  );

  test('catch-up counts clipped months and can start after today', () {
    final schedule = RecurringExpense(
      id: 'r',
      currency: 'VND',
      day: 31,
      next: DateTime(2028, 1, 31),
      payload: {},
    );
    expect(schedule.occurrencesUntil(DateTime(2028, 3, 31)), 3);
    expect(
      schedule.startingAfter(DateTime(2028, 2, 29)).due,
      DateTime(2028, 3, 31),
    );
    expect(schedule.occurrencesUntil(DateTime(2027)), 0);
  });

  test(
    'read-only groups pause schedules and removing group clears them',
    () async {
      final w = await fresh();
      await w.saveRecurring(
        RecurringExpense(
          id: 'r',
          currency: 'VND',
          groupId: 'g',
          day: 1,
          next: DateTime(2026),
          payload: {'title': 'Rent', 'totalAmount': '100'},
        ),
      );
      var reads = 0;
      final repo = GroupRepository(
        StubApi((m, p, d) {
          reads++;
          return {'accessMode': 'read_only'};
        }),
        w,
      );
      await repo.generateRecurring();
      await repo.generateRecurring();
      expect(reads, 1);
      expect(w.recurring.single.enabled, isFalse);
      expect(w.recurring.single.error, isNotNull);
      await w.removeGroupSchedules('g');
      expect(w.recurring, isEmpty);
    },
  );

  test('over-target alerts suppress and mark the lower threshold', () async {
    final w = await fresh();
    final b = Bucket('b', 'Bills', 100, [w.fallbackId], currency: 'VND');
    await w.saveBucket(b);
    await w.saveEntry(expense(w, 'e', bucket: 'b'));
    final now = DateTime.now();
    expect(
      pendingBucketThresholds(BucketStats(b, w.entries, now), now, {}).values,
      [100],
    );
    final notifications = NotificationService(StubApi((m, p, d) => {}), w);
    await notifications.bucketAlerts();
    expect(w.data.notificationCache.length, 1);
    expect(w.data.alerts, contains('b:${monthKey(now)}:80'));
    expect(w.data.alerts, contains('b:${monthKey(now)}:100'));
    await notifications.bucketAlerts();
    expect(w.data.notificationCache.length, 1);
  });

  test('repayment errors include server maximum in either response shape', () {
    for (final fields in [
      {
        'details': [
          {'maxAmount': '12.50'},
        ],
      },
      {
        'details': {'maxAmount': '12.50'},
      },
      {
        'current': {'maxAmount': '12.50'},
      },
    ]) {
      expect(
        ApiError.fromJson({
          'error': {'code': 'REPAYMENT_EXCEEDS_DEBT', ...fields},
        }).friendly,
        contains('12.50'),
      );
    }
  });

  for (final register in [false, true]) {
    test(
      'switching account (register=$register) never imports old account data',
      () async {
        final w = await fresh();
        await w.transaction((d) {
          d.settings['accountOwned'] = true;
          d.settings['user'] = {'id': 'old'};
          d.settings['sessionExpired'] = true;
        });
        final api = AccountApi();
        final app = AppController(w, api);
        await app.authenticate(
          register: register,
          email: 'new@example.test',
          password: 'Demo12345!',
          name: 'New',
        );
        expect(app.pendingReconciliation, isTrue);
        expect(api.credentials['foreignWorkspace'], isTrue);
        expect(api.calls, isNot(contains('/sync/reconcile')));
        await expectLater(
          app.finishReconciliation(merge: true),
          throwsFormatException,
        );
        expect(w.data.settings['user'], {'id': 'old'});
        // Pending credentials must never be mistaken for workspace ownership.
        await app.authenticate(
          register: false,
          email: 'new@example.test',
          password: 'Demo12345!',
        );
        expect(api.credentials['foreignWorkspace'], isTrue);
        await w.transaction((d) {
          d.settings['pendingWrites'] = {
            '/groups/old/expenses': {'key': 'old'},
          };
        });
        await app.finishReconciliation(merge: false);
        expect(api.credentials['foreignWorkspace'], isNull);
        expect(app.signedIn, isTrue);
        expect(w.data.settings['pendingWrites'], isNull);
        expect(asMap(w.data.settings['user'])['id'], 'new');
        expect(api.calls, isNot(contains('/sync/reconcile')));
        app.dispose();
      },
    );
  }
}
