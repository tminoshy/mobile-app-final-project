import 'dart:convert';

import '../../core/currency_registry.dart';
import '../../core/db/workspace_store.dart';
import '../../core/models.dart';
import '../../core/money/money.dart';
import '../recurring/recurring_expense.dart';

class Workspace {
  final WorkspaceStore store;
  WorkspaceData data = WorkspaceData();
  void Function()? onChange;
  Future<void> _tail = Future.value();
  Workspace(this.store);
  List<Category> get categories =>
      data.categories.values.map(Category.fromJson).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
  List<Bucket> get buckets =>
      data.buckets.values.map(Bucket.fromJson).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
  List<Entry> get entries =>
      data.entries.values.map(Entry.fromJson).toList()
        ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
  List<RecurringExpense> get recurring =>
      asMap(
          data.settings['recurringExpenses'],
        ).values.map((j) => RecurringExpense.fromJson(asMap(j))).toList()
        ..sort((a, b) => a.due.compareTo(b.due));

  Future<void> saveRecurring(RecurringExpense schedule) => transaction((d) {
    Currency.of(schedule.currency);
    Money.parse(Money.input(schedule.amount), currency: schedule.currency);
    if (schedule.amount <= 0 ||
        schedule.name.trim().isEmpty ||
        schedule.day < 1 ||
        schedule.day > 31) {
      throw const FormatException(
        'Add a title, positive amount, and valid monthly day.',
      );
    }
    if (schedule.groupId == null &&
        (!d.categories.containsKey(schedule.payload['categoryId']) ||
            schedule.payload['type'] != 'expense')) {
      throw const FormatException('Choose a valid expense category.');
    }
    final schedules = asMap(d.settings['recurringExpenses']);
    schedules[schedule.id] = schedule.toJson();
    d.settings['recurringExpenses'] = schedules;
  });

  Future<void> updateRecurring(
    String id, {
    bool? enabled,
    bool delete = false,
    DateTime? now,
  }) => transaction((d) {
    final schedules = asMap(d.settings['recurringExpenses']);
    final raw = asMap(schedules[id]);
    if (raw.isEmpty) return;
    if (asMap(raw['pending']).isNotEmpty) {
      throw const FormatException(
        'Retry the pending group expense before changing this schedule.',
      );
    }
    if (delete) {
      schedules.remove(id);
    } else {
      raw['enabled'] = enabled;
      // Resuming skips paused months instead of charging them retroactively.
      if (enabled == true) {
        final today = now ?? DateTime.now();
        final schedule = RecurringExpense.fromJson(raw);
        var candidate = RecurringExpense.fromJson({
          ...raw,
          'next': DateTime(
            today.year,
            today.month,
            1,
            schedule.next.hour,
            schedule.next.minute,
          ).toIso8601String(),
        });
        if (candidate.due.isBefore(today)) {
          candidate = RecurringExpense.fromJson(candidate.advanced());
        }
        if (candidate.due.isAfter(schedule.due)) {
          raw['next'] = candidate.next.toIso8601String();
        }
      }
      schedules[id] = raw;
    }
    d.settings['recurringExpenses'] = schedules;
  });

  Future<void> generateRecurring({DateTime? now}) async {
    final today = now ?? DateTime.now();
    if (!recurring.any(
      (r) => r.groupId == null && r.enabled && !r.due.isAfter(today),
    )) {
      return;
    }
    await transaction((d) {
      final schedules = asMap(d.settings['recurringExpenses']);
      for (final id in schedules.keys.toList()) {
        var schedule = RecurringExpense.fromJson(asMap(schedules[id]));
        if (schedule.groupId != null || !schedule.enabled) continue;
        while (!schedule.due.isAfter(today)) {
          final payload = {
            ...schedule.payload,
            'id': newId(),
            'occurredAt': schedule.due.toUtc().toIso8601String(),
            'recurringId': schedule.id,
            'currency': schedule.currency,
          };
          // Deleted categories/buckets fall back without losing a scheduled bill.
          if (!d.categories.containsKey(payload['categoryId'])) {
            payload['categoryId'] = d.categories.values.firstWhere(
              (c) => c['isSystem'] == true,
            )['id'];
          }
          final bucket = d.buckets[payload['bucketId']];
          if (bucket == null ||
              (bucket['currency'] ?? 'USD') != schedule.currency ||
              !(bucket['categoryIds'] as List).contains(
                payload['categoryId'],
              )) {
            payload['bucketId'] = null;
          }
          final entryId = payload['id'] as String;
          enqueue(d, 'entry', entryId, 'upsert', payload);
          d.entries[entryId] = {...payload, 'dirty': true};
          rememberCurrency(d, 'entry', entryId, schedule.currency);
          schedules[id] = schedule.advanced();
          schedule = RecurringExpense.fromJson(asMap(schedules[id]));
        }
      }
      d.settings['recurringExpenses'] = schedules;
    });
  }

  String get defaultCurrency =>
      data.settings['defaultCurrency'] as String? ?? 'VND';
  String get viewCurrency =>
      data.settings['viewCurrency'] as String? ?? defaultCurrency;
  Future<void> removeGroupSchedules(String groupId) => transaction((d) {
    final schedules = asMap(d.settings['recurringExpenses']);
    schedules.removeWhere((_, raw) => asMap(raw)['groupId'] == groupId);
    d.settings['recurringExpenses'] = schedules;
  });

  String get fallbackId => categories.firstWhere((c) => c.isSystem).id;
  String categoryName(String id) =>
      data.categories[id]?['name']?.toString() ?? 'Uncategorized';
  Future<void> initialize() async {
    data = await store.load();
    if (data.categories.isEmpty) await seed();
    if (data.settings['currencyRegistryV1'] != true) {
      await transaction((d) {
        rememberRecordCurrencies(d);
        d.settings['currencyRegistryV1'] = true;
      });
    }
  }

  /// Persist a staged transaction before exposing any changes to readers.
  Future<T> transaction<T>(T Function(WorkspaceData) action) {
    final next = _tail.then((_) async {
      final staged = data.copy();
      final result = action(staged);
      await store.save(staged);
      data = staged;
      onChange?.call();
      return result;
    });
    _tail = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<void> seed() => transaction((d) {
    for (final name in [
      'Uncategorized',
      'Food',
      'Transport',
      'Shopping',
      'Bills',
      'Salary',
    ]) {
      final c = Category(newId(), name, isSystem: name == 'Uncategorized');
      d.categories[c.id] = c.toJson();
    }
  });
  void enqueue(
    WorkspaceData d,
    String type,
    String id,
    String operation,
    Json payload,
  ) {
    // A sent batch is immutable: retries must reuse both key and body.
    final edits = d.outbox
        .where(
          (o) =>
              o['recordType'] == type &&
              o['recordId'] == id &&
              o['batchKey'] == null,
        )
        .toList();
    final base = edits.isNotEmpty
        ? edits.first['baseVersion']
        : d.records(type)[id]?['version'];
    d.outbox.removeWhere(edits.contains);
    d.outbox.add({
      'seq': ++d.sequence,
      'recordType': type,
      'recordId': id,
      'operation': operation,
      'baseVersion': base,
      'data': payload,
      'status': 'pending',
    });
    d.settings['syncStatus'] = 'Saved on this phone';
  }

  Future<void> saveCategory(String name, {String? id}) => transaction((d) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 80) {
      throw const FormatException('Use a category name of 1–80 characters.');
    }
    if (d.categories.values.any(
      (c) =>
          c['id'] != id &&
          (c['name'] as String).toLowerCase() == trimmed.toLowerCase(),
    )) {
      throw const FormatException('A category with this name already exists.');
    }
    if (id != null && d.categories[id]?['isSystem'] == true) {
      throw const FormatException('The fallback category cannot be renamed.');
    }
    if (id == null && d.categories.length >= 500) {
      throw const FormatException('You can create up to 500 categories.');
    }
    final key = id ?? newId();
    final payload = Category(key, trimmed).toJson();
    enqueue(d, 'category', key, 'upsert', payload);
    d.categories[key] = {...?d.categories[key], ...payload, 'dirty': true};
  });
  Future<void> deleteCategory(String id, String replacementId) => transaction((
    d,
  ) {
    if (d.categories[id]?['isSystem'] == true) {
      throw const FormatException('The fallback category cannot be deleted.');
    }
    _reassign(d, id, replacementId);
    enqueue(d, 'category', id, 'delete', {});
    d.categories.remove(id);
    _marker(d, 'category', id);
  });
  Future<void> renameCategory(
    String id,
    String name, {
    String? replacementId,
  }) => transaction((d) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 80) {
      throw const FormatException('Use a category name of 1–80 characters.');
    }
    if (d.categories[id]?['isSystem'] == true) {
      throw const FormatException('The fallback category cannot be renamed.');
    }
    if (d.categories.values.any(
      (c) =>
          c['id'] != id &&
          (c['name'] as String).toLowerCase() == trimmed.toLowerCase(),
    )) {
      throw const FormatException('A category with this name already exists.');
    }
    if (replacementId != null) {
      _reassign(d, id, replacementId, moveBucketLinks: false);
    }
    final payload = Category(id, trimmed).toJson();
    enqueue(d, 'category', id, 'upsert', payload);
    d.categories[id] = {...?d.categories[id], ...payload, 'dirty': true};
  });
  Future<void> moveCategoryEntries(String id, String replacementId) =>
      transaction((d) {
        _reassign(d, id, replacementId, moveBucketLinks: false);
      });
  void _reassign(
    WorkspaceData d,
    String id,
    String replacementId, {
    bool moveBucketLinks = true,
  }) {
    if (!d.categories.containsKey(replacementId) || id == replacementId) {
      throw const FormatException('Choose a different replacement category.');
    }
    if (moveBucketLinks) {
      for (final b in d.buckets.values.toList()) {
        final ids = List<String>.from(b['categoryIds'] ?? []);
        if (!ids.remove(id)) continue;
        ids.add(replacementId);
        final payload = {...b, 'categoryIds': ids.toSet().toList()};
        enqueue(d, 'bucket', b['id'] as String, 'upsert', payload);
        d.buckets[b['id']] = {...payload, 'dirty': true};
        rememberCurrency(
          d,
          'bucket',
          b['id'] as String,
          (b['currency'] ?? 'USD') as String,
        );
      }
    }
    for (final e
        in d.entries.values.where((e) => e['categoryId'] == id).toList()) {
      final code = (e['currency'] ?? 'USD') as String;
      final matches = matchingBuckets(
        d.buckets.values.map(Bucket.fromJson),
        replacementId,
        currency: code,
      );
      final oldBucket = d.buckets[e['bucketId']];
      final keep =
          oldBucket != null &&
          (oldBucket['currency'] ?? 'USD') == code &&
          List<String>.from(
            oldBucket['categoryIds'] ?? [],
          ).contains(replacementId);
      final payload = {
        ...e,
        'categoryId': replacementId,
        'bucketId': keep
            ? e['bucketId']
            : matches.length == 1
            ? matches.single.id
            : null,
      };
      enqueue(d, 'entry', e['id'] as String, 'upsert', payload);
      d.entries[e['id']] = {...payload, 'dirty': true};
      rememberCurrency(d, 'entry', e['id'] as String, code);
    }
    final schedules = asMap(d.settings['recurringExpenses']);
    for (final raw in schedules.values.toList()) {
      final schedule = asMap(raw);
      final payload = asMap(schedule['payload']);
      if (schedule['groupId'] == null && payload['categoryId'] == id) {
        payload['categoryId'] = replacementId;
        schedule['payload'] = payload;
        schedules[schedule['id'] as String] = schedule;
      }
    }
    d.settings['recurringExpenses'] = schedules;
  }

  Future<int> saveBucket(Bucket bucket) => transaction((d) {
    if (bucket.name.trim().isEmpty ||
        bucket.name.length > 80 ||
        bucket.target <= 0 ||
        bucket.categoryIds.isEmpty) {
      throw const FormatException(
        'Add a name, positive target, and at least one category.',
      );
    }
    if (bucket.categoryIds.any((id) => !d.categories.containsKey(id))) {
      throw const FormatException(
        'A selected category is no longer available.',
      );
    }
    if (!d.buckets.containsKey(bucket.id) && d.buckets.length >= 100) {
      throw const FormatException('You can create up to 100 buckets.');
    }
    Currency.of(bucket.currency);
    Money.parse(Money.input(bucket.target), currency: bucket.currency);
    if (d.entries.values.any(
      (e) =>
          e['bucketId'] == bucket.id &&
          (e['currency'] ?? 'USD') != bucket.currency,
    )) {
      throw const FormatException(
        'A bucket with entries must keep its currency.',
      );
    }
    final payload = bucket.toJson();
    enqueue(d, 'bucket', bucket.id, 'upsert', payload);
    d.buckets[bucket.id] = {
      ...?d.buckets[bucket.id],
      ...payload,
      'dirty': true,
    };
    rememberCurrency(d, 'bucket', bucket.id, bucket.currency);
    var added = 0;
    final now = DateTime.now();
    final buckets = d.buckets.values.map(Bucket.fromJson).toList();
    for (final e in d.entries.values.toList()) {
      if (e['type'] != 'expense' ||
          e['bucketId'] != null ||
          (e['currency'] ?? 'USD') != bucket.currency ||
          !sameMonth(parseUtc(e['occurredAt'] as String), now)) {
        continue;
      }
      final matches = matchingBuckets(
        buckets,
        e['categoryId'] as String,
        currency: bucket.currency,
      );
      if (matches.length != 1 || matches.single.id != bucket.id) continue;
      final payload = {...e, 'bucketId': bucket.id};
      enqueue(d, 'entry', e['id'] as String, 'upsert', payload);
      d.entries[e['id']] = {...payload, 'dirty': true};
      rememberCurrency(d, 'entry', e['id'] as String, bucket.currency);
      added++;
    }
    return added;
  });
  Future<void> deleteBucket(String id) => transaction((d) {
    for (final e
        in d.entries.values.where((e) => e['bucketId'] == id).toList()) {
      final payload = {...e, 'bucketId': null};
      enqueue(d, 'entry', e['id'] as String, 'upsert', payload);
      d.entries[e['id']] = {...payload, 'dirty': true};
    }
    final schedules = asMap(d.settings['recurringExpenses']);
    for (final pair in schedules.entries.toList()) {
      final schedule = asMap(pair.value),
          payload = asMap(asMap(pair.value)['payload']);
      if (schedule['groupId'] == null && payload['bucketId'] == id) {
        payload['bucketId'] = null;
        schedules[pair.key] = {...schedule, 'payload': payload};
      }
    }
    d.settings['recurringExpenses'] = schedules;
    forgetCurrency(d, 'bucket', id);
    enqueue(d, 'bucket', id, 'delete', {});
    d.buckets.remove(id);
    _marker(d, 'bucket', id);
  });
  Future<void> saveEntry(Entry entry) => transaction((d) {
    if (entry.amount <= 0 ||
        entry.name.trim().isEmpty ||
        entry.name.length > 150 ||
        !d.categories.containsKey(entry.categoryId)) {
      throw const FormatException(
        'Add a title, positive amount, and valid category.',
      );
    }
    Currency.of(entry.currency);
    Money.parse(Money.input(entry.amount), currency: entry.currency);
    final old = d.entries[entry.id];
    if (old?['isShared'] == true &&
        (!entry.isShared ||
            jsonEncode(entry.shared) != jsonEncode(asMap(old?['shared'])) ||
            entry.name != old?['name'] ||
            entry.currency !=
                (old?['currency'] ??
                    asMap(old?['shared'])['currency'] ??
                    'USD') ||
            entry.amount != Money.fromJson(old?['amount']) ||
            entry.type != old?['type'] ||
            entry.occurredAt != parseUtc(old?['occurredAt'] as String) ||
            entry.note != old?['note'])) {
      throw const FormatException(
        'Shared expenses can only be changed from their group.',
      );
    }
    final assignmentChanged =
        old == null ||
        old['bucketId'] != entry.bucketId ||
        old['categoryId'] != entry.categoryId ||
        (old['currency'] ?? 'USD') != entry.currency;
    if (assignmentChanged &&
        entry.type == 'expense' &&
        entry.bucketId != null &&
        !(d.buckets[entry.bucketId]?['categoryIds'] as List? ?? []).contains(
          entry.categoryId,
        )) {
      throw const FormatException(
        'Choose a bucket that includes this category.',
      );
    }
    if (assignmentChanged &&
        entry.bucketId != null &&
        entry.type == 'expense' &&
        (d.buckets[entry.bucketId]?['currency'] ?? 'USD') != entry.currency) {
      throw const FormatException(
        'The bucket and expense must use the same currency.',
      );
    }
    final payload = entry.toJson();
    enqueue(d, 'entry', entry.id, 'upsert', payload);
    d.entries[entry.id] = {...?old, ...payload, 'dirty': true};
    rememberCurrency(d, 'entry', entry.id, entry.currency);
  });
  Future<void> deleteEntry(String id) => transaction((d) {
    final e = d.entries[id];
    if (e?['isShared'] == true && asMap(e?['shared'])['canDelete'] != true) {
      throw const FormatException(
        'Remove this group from your groups before deleting its personal record.',
      );
    }
    enqueue(d, 'entry', id, 'delete', {});
    d.entries.remove(id);
    forgetCurrency(d, 'entry', id);
    _marker(d, 'entry', id);
  });
  void _marker(WorkspaceData d, String type, String id) =>
      d.deletionMarkers.add({
        'recordType': type,
        'recordId': id,
        'deletedAt': DateTime.now().toUtc().toIso8601String(),
      });
  Future<void> freshGuest() => transaction((d) {
    final next = WorkspaceData();
    next.settings['welcomeSeen'] = true;
    for (final name in [
      'Uncategorized',
      'Food',
      'Transport',
      'Shopping',
      'Bills',
      'Salary',
    ]) {
      final c = Category(newId(), name, isSystem: name == 'Uncategorized');
      next.categories[c.id] = c.toJson();
    }
    d.categories = next.categories;
    d.buckets = {};
    d.entries = {};
    d.outbox = [];
    d.deletionMarkers = [];
    d.groupCache = {};
    d.notificationCache = {};
    d.alerts = {};
    d.settings = next.settings;
    d.sequence = 0;
  });
}
