import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/widgets/common.dart';
import '../session/app_controller.dart';

class RecurringScreen extends ConsumerWidget {
  final String? groupId;
  const RecurringScreen({super.key, this.groupId});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider), w = app.workspace;
    final schedules = w.recurring.where((r) => r.groupId == groupId).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          groupId == null
              ? 'Monthly personal expenses'
              : 'Monthly group expenses',
        ),
      ),
      body: PageBody(
        onRefresh: () => app.refresh(propagate: true),
        children: [
          StatePanel(
            'Fixed monthly expenses',
            detail: groupId == null
                ? 'Schedules are saved on this device. Due and missed months are added when you open the app. Pausing skips future charges until resumed.'
                : 'Schedules are saved on this device. Due bills use the original payer and split when you open the app online. Create each schedule on one device only.',
          ),
          ActionButton(
            'Add monthly expense',
            onPressed: () async {
              await context.push(
                groupId == null
                    ? '/entries/new?monthly=true'
                    : '/groups/$groupId/expenses/new?monthly=true',
              );
            },
          ),
          if (schedules.isEmpty)
            const EmptyState(
              'No monthly expenses',
              'Add a fixed expense and turn on Repeat every month.',
            ),
          for (final schedule in schedules)
            FTCard(
              children: [
                Text(
                  schedule.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                AmountText(schedule.amount, currency: schedule.currency),
                Caption(
                  'Day ${schedule.day} · ${schedule.enabled ? 'Next: ${DateFormat.yMMMd().format(schedule.due)}' : 'Paused'}',
                ),
                if (schedule.error != null)
                  StatePanel(
                    'Expense needs attention',
                    detail: schedule.error,
                    tone: 'warning',
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  value: schedule.enabled,
                  onChanged: (v) => perform(
                    context,
                    () => w.updateRecurring(schedule.id, enabled: v),
                  ),
                ),
                if (schedule.error != null)
                  ActionButton(
                    'Retry now',
                    secondary: true,
                    onPressed: () => app.refresh(propagate: true),
                  ),
                ActionButton(
                  'Delete schedule',
                  destructive: true,
                  onPressed: () async {
                    if (!await confirm(
                      context,
                      title: 'Delete monthly schedule?',
                      message:
                          'Future charges will stop. Existing expenses remain in history.',
                      action: 'Delete',
                      destructive: true,
                    )) {
                      return;
                    }
                    await w.updateRecurring(schedule.id, delete: true);
                  },
                ),
              ],
            ),
        ],
      ),
    );
  }
}
