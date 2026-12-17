import '../../core/models.dart';
import '../../core/money/money.dart';

/// A device-local schedule. The original day survives short months.
class RecurringExpense {
  final String id, currency;
  final int day;
  final DateTime next;
  final bool enabled;
  final String? groupId, error;
  final Json payload;
  RecurringExpense({
    required this.id,
    required this.currency,
    required this.day,
    required this.next,
    required this.payload,
    this.enabled = true,
    this.groupId,
    this.error,
  });
  String get name => (payload['name'] ?? payload['title'] ?? '').toString();
  int get amount => Money.fromJson(payload['amount'] ?? payload['totalAmount']);
  DateTime get due => DateTime(
    next.year,
    next.month,
    day.clamp(1, DateTime(next.year, next.month + 1, 0).day),
    next.hour,
    next.minute,
  );
  factory RecurringExpense.fromJson(Json j) => RecurringExpense(
    id: j['id'] as String,
    currency: j['currency'] as String,
    day: j['day'] as int,
    next: DateTime.parse(j['next'] as String),
    payload: asMap(j['payload']),
    enabled: j['enabled'] != false,
    groupId: j['groupId'] as String?,
    error: j['error'] as String?,
  );
  Json toJson() => {
    'id': id,
    'currency': currency,
    'day': day,
    'next': next.toIso8601String(),
    'payload': payload,
    'enabled': enabled,
    'groupId': groupId,
    'error': error,
  };
  int occurrencesUntil(DateTime now) {
    var candidate = this;
    var count = 0;
    while (!candidate.due.isAfter(now)) {
      count++;
      candidate = RecurringExpense.fromJson(candidate.advanced());
    }
    return count;
  }

  RecurringExpense startingAfter(DateTime now) {
    var candidate = this;
    while (!candidate.due.isAfter(now)) {
      candidate = RecurringExpense.fromJson(candidate.advanced());
    }
    return candidate;
  }

  Json advanced() => {
    ...toJson(),
    'next': DateTime(
      next.year,
      next.month + 1,
      1,
      next.hour,
      next.minute,
    ).toIso8601String(),
    'error': null,
  };
}
