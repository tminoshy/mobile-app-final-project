import 'dart:convert';

import '../../core/currency_registry.dart';
import 'group_currency.dart';

import '../../core/models.dart';
import '../recurring/recurring_expense.dart';
import '../../core/network/api_error.dart';
import '../entries/workspace.dart';

class GroupRepository {
  final Api api;
  final Workspace workspace;
  bool lastReadWasCached = false;
  GroupRepository(this.api, this.workspace);
  Future<dynamic> read(String path, {Json? query}) async {
    final epoch = workspace.data.settings['epoch'];
    final cacheKey = '$path?${query ?? {}}';
    try {
      dynamic result = await api.call('GET', path, query: query);
      if (asMap(result)['hasMore'] == true) {
        final collected = items(result);
        final seen = <String>{};
        var page = asMap(result);
        while (page['hasMore'] == true) {
          final cursor = page['nextCursor']?.toString();
          if (cursor == null || !seen.add(cursor)) {
            throw const ApiError(
              'INVALID_RESPONSE',
              'The list cursor did not advance. Please refresh.',
            );
          }
          page = asMap(
            await api.call('GET', path, query: {...?query, 'cursor': cursor}),
          );
          collected.addAll(items(page));
        }
        result = {
          ...asMap(result),
          'items': collected,
          'hasMore': false,
          'nextCursor': page['nextCursor'],
        };
      } else {
        // Groups/expenses/repayments/invitations/corrections/notifications
        // are paginated by page number ({data, pagination:{page,totalPages}})
        // rather than a cursor. Fetch every page so lists are not silently
        // truncated at the default page size.
        final pagination = asMap(asMap(result)['pagination']);
        final totalPages = pagination['totalPages'] as int?;
        var pageNumber = pagination['page'] as int? ?? 1;
        if (totalPages != null && totalPages > pageNumber) {
          final collected = items(result);
          while (pageNumber < totalPages) {
            pageNumber++;
            final next = asMap(
              await api.call(
                'GET',
                path,
                query: {...?query, 'page': pageNumber},
              ),
            );
            collected.addAll(items(next));
          }
          result = {...asMap(result), 'data': collected};
        }
      }
      await workspace.transaction((d) {
        if (d.settings['epoch'] != epoch) {
          throw const ApiError(
            'SESSION_CHANGED',
            'This account session has ended.',
          );
        }
        final groupRecords = path == '/groups'
            ? items(result)
            : RegExp(r'^/groups/[^/]+$').hasMatch(path)
            ? [asMap(result)]
            : <Json>[];
        final currencies = asMap(d.settings['groupCurrency']);
        for (final group in groupRecords) {
          final id = group['id']?.toString();
          if (id == null) continue;
          final code = groupCurrency(group, settings: d.settings);
          currencies[id] = code;
          group['currency'] = code;
          for (final entry in d.entries.values) {
            if (asMap(entry['shared'])['groupId'] == id) {
              entry['currency'] = code;
              rememberCurrency(d, 'entry', entry['id'] as String, code);
            }
          }
        }
        d.settings['groupCurrency'] = currencies;
        if (path == '/groups') {
          result = result is List
              ? groupRecords
              : {...asMap(result), 'data': groupRecords};
        } else if (RegExp(r'^/groups/[^/]+$').hasMatch(path) &&
            groupRecords.isNotEmpty) {
          result = groupRecords.single;
        }
        d.groupCache[cacheKey] = {
          'value': result,
          'cachedAt': DateTime.now().toUtc().toIso8601String(),
        };
      });
      lastReadWasCached = false;
      return result;
    } on ApiError catch (e) {
      if (workspace.data.settings['epoch'] != epoch) rethrow;
      if (!e.offline || !workspace.data.groupCache.containsKey(cacheKey)) {
        rethrow;
      }
      lastReadWasCached = true;
      return workspace.data.groupCache[cacheKey]!['value'];
    }
  }

  Future<dynamic> write(
    String method,
    String path, {
    Json? data,
    String? key,
  }) => api.call(method, path, data: data, idempotencyKey: key);

  /// Persist the exact request before sending. An ambiguous timeout can only
  /// retry that request, so changing a form cannot accidentally double-charge.
  Future<dynamic> submit(String path, Json data) async {
    final pending = asMap(workspace.data.settings['pendingWrites']);
    final existing = asMap(pending[path]);
    if (existing.isNotEmpty &&
        jsonEncode(existing['data']) != jsonEncode(data)) {
      throw const ApiError(
        'PENDING_WRITE',
        'A previous save is awaiting confirmation. Retry it from Account before submitting another change.',
      );
    }
    final request = existing.isNotEmpty
        ? existing
        : {'key': newId(), 'path': path, 'data': data};
    await workspace.transaction((d) {
      final writes = asMap(d.settings['pendingWrites']);
      writes[path] = request;
      d.settings['pendingWrites'] = writes;
    });
    return retrySubmission(path);
  }

  Future<dynamic> retrySubmission(String path) async {
    final request = asMap(
      asMap(workspace.data.settings['pendingWrites'])[path],
    );
    if (request.isEmpty) {
      throw const ApiError(
        'NOT_FOUND',
        'This pending save has already been resolved.',
      );
    }
    dynamic result;
    try {
      result = await api.call(
        'POST',
        path,
        data: asMap(request['data']),
        idempotencyKey: request['key'] as String,
      );
    } on ApiError catch (e) {
      if (e.httpStatus != null && e.httpStatus! >= 400 && e.httpStatus! < 500) {
        await workspace.transaction((d) {
          final writes = asMap(d.settings['pendingWrites']);
          writes.remove(path);
          d.settings['pendingWrites'] = writes;
        });
      }
      rethrow;
    }
    await workspace.transaction((d) {
      final writes = asMap(d.settings['pendingWrites']);
      writes.remove(path);
      d.settings['pendingWrites'] = writes;
    });
    return result;
  }

  Future<void>? _recurringRun;
  Future<void> generateRecurring({DateTime? now}) =>
      _recurringRun ??= _generateRecurring(
        now ?? DateTime.now(),
      ).whenComplete(() => _recurringRun = null);

  Future<void> _generateRecurring(DateTime now) async {
    final epoch = workspace.data.settings['epoch'];
    for (final initial in workspace.recurring.where(
      (r) => r.groupId != null && r.enabled,
    )) {
      while (true) {
        if (workspace.data.settings['epoch'] != epoch) return;
        final raw = asMap(
          asMap(workspace.data.settings['recurringExpenses'])[initial.id],
        );
        if (raw.isEmpty || raw['enabled'] == false) break;
        final schedule = RecurringExpense.fromJson(raw);
        if (schedule.due.isAfter(now)) break;
        try {
          var request = asMap(raw['pending']);
          if (request.isEmpty) {
            // Use a live read to avoid creating bills for a closed group or
            // for participants who have since left it.
            final current = asMap(
              await api.call('GET', '/groups/${schedule.groupId}'),
            );
            if (workspace.data.settings['epoch'] != epoch) return;
            final active = asList(current['members'])
                .where(
                  (m) =>
                      (m['status'] ?? 'active').toString().toLowerCase() ==
                      'active',
                )
                .map(memberId)
                .toSet();
            if (current['accessMode'] != 'full') {
              await workspace.transaction((d) {
                if (d.settings['epoch'] != epoch) return;
                final schedules = asMap(d.settings['recurringExpenses']);
                if (schedules.containsKey(schedule.id)) {
                  schedules[schedule.id] = {
                    ...asMap(schedules[schedule.id]),
                    'enabled': false,
                    'error':
                        'This group is read-only. The schedule has been paused.',
                  };
                  d.settings['recurringExpenses'] = schedules;
                }
              });
              break;
            }
            if (groupCurrency(current, settings: workspace.data.settings) !=
                    schedule.currency ||
                !active.contains(schedule.payload['payerUserId']) ||
                asList(
                  schedule.payload['participants'],
                ).any((p) => !active.contains(p['userId']))) {
              throw const FormatException(
                'Review this schedule: group access, currency, or members changed.',
              );
            }
            request = {
              'key': newId(),
              'data': {
                ...schedule.payload,
                'occurredAt': schedule.due.toUtc().toIso8601String(),
              },
            };
            await workspace.transaction((d) {
              if (d.settings['epoch'] != epoch) {
                throw StateError('Session changed.');
              }
              final schedules = asMap(d.settings['recurringExpenses']);
              final latest = asMap(schedules[schedule.id]);
              if (latest.isEmpty || latest['enabled'] == false) {
                throw StateError('Schedule changed.');
              }
              schedules[schedule.id] = {...latest, 'pending': request};
              d.settings['recurringExpenses'] = schedules;
            });
          }
          await api.call(
            'POST',
            '/groups/${schedule.groupId}/expenses',
            data: asMap(request['data']),
            idempotencyKey: request['key'] as String,
          );
          await workspace.transaction((d) {
            if (d.settings['epoch'] != epoch) {
              throw StateError('Session changed.');
            }
            final schedules = asMap(d.settings['recurringExpenses']);
            schedules[schedule.id] = schedule.advanced();
            d.settings['recurringExpenses'] = schedules;
          });
        } catch (e) {
          if (workspace.data.settings['epoch'] != epoch) return;
          await workspace.transaction((d) {
            final schedules = asMap(d.settings['recurringExpenses']);
            if (schedules.containsKey(schedule.id)) {
              final failed = {
                ...asMap(schedules[schedule.id]),
                'error': e.toString(),
              };
              // A definitive rejection cannot have created a bill. It is safe
              // to let the user pause/delete the invalid schedule.
              if (e is ApiError &&
                  e.httpStatus != null &&
                  e.httpStatus! >= 400 &&
                  e.httpStatus! < 500 &&
                  e.httpStatus != 408 &&
                  e.httpStatus != 429) {
                failed.remove('pending');
              }
              schedules[schedule.id] = failed;
              d.settings['recurringExpenses'] = schedules;
            }
          });
          break;
        }
      }
    }
  }

  Future<List<Json>> groups() async => items(await read('/groups'));
  Future<Json> group(String id) async => asMap(await read('/groups/$id'));
  Future<Json> balances(String id) async =>
      asMap(await read('/groups/$id/balances'));
  Future<Json> expense(String gid, String eid) async =>
      asMap(await read('/groups/$gid/expenses/$eid'));
  Future<Json> repayment(String gid, String rid) async =>
      asMap(await read('/groups/$gid/repayments/$rid'));
  Future<Json> correction(String gid, String cid) async =>
      asMap(await read('/groups/$gid/corrections/$cid'));
  String memberId(Json m) => (m['userId'] ?? m['id']).toString();
  String memberName(Json m) =>
      (m['displayName'] ??
              m['name'] ??
              asMap(m['user'])['displayName'] ??
              'Member')
          .toString();
}
