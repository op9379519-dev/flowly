import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/database/app_database.dart';
import '../../../core/notifications/alarm_scheduler.dart';
import '../../../core/notifications/notification_ids.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/flowly_avatar.dart';
import '../../../core/widgets/flowly_card.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_empty_state.dart';
import '../../../core/widgets/flowly_segmented_tabs.dart';
import '../../../core/widgets/flowly_swipe_tile.dart';
import 'reminder_form_sheet.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  int _tab = 0; // 0 Upcoming, 1 Repeating, 2 Completed

  Future<void> _snooze(Reminder r, DateTime until) async {
    final db = ref.read(databaseProvider);
    final notifs = ref.read(notificationServiceProvider);
    await db.updateReminderById(
      r.id,
      RemindersCompanion(snoozedUntil: Value(until)),
    );
    final updated = await (db.select(
      db.reminders,
    )..where((t) => t.id.equals(r.id))).getSingle();
    await notifs.scheduleReminder(updated);
    if (mounted) {
      showFlowlyMessage(
        context,
        'Snoozed to ${FlowlyDateUtils.friendlyDateTime(until)}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final remindersAsync = ref.watch(remindersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
        actions: [
          IconButton(
            onPressed: () => showReminderFormSheet(context),
            icon: const Icon(Icons.add_alarm_rounded),
            tooltip: 'New Reminder',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: AppTokens.screenPadding,
            child: FlowlySegmentedTabs<int>(
              selected: _tab,
              onChanged: (v) => setState(() => _tab = v),
              items: const [
                FlowlySegmentItem(value: 0, label: 'Upcoming'),
                FlowlySegmentItem(value: 1, label: 'Repeating'),
                FlowlySegmentItem(value: 2, label: 'Done'),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.s16),
          Expanded(
            child: remindersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (all) {
                final filtered = switch (_tab) {
                  0 => all.where((r) => !r.isCompleted).toList(),
                  1 => all
                      .where((r) => !r.isCompleted && r.repeatRule != 'none')
                      .toList(),
                  _ => all.where((r) => r.isCompleted).toList(),
                };
                if (filtered.isEmpty) {
                  return FlowlyEmptyState(
                    icon: Icons.notifications_none_rounded,
                    title: _tab == 2 ? 'No completed reminders' : 'All quiet here',
                    message:
                        'Schedule one-time or repeating alarms with exact timing.',
                    actionLabel: 'Add Reminder',
                    onAction: () => showReminderFormSheet(context),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.s16,
                    0,
                    AppTokens.s16,
                    AppTokens.s32,
                  ),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final r = filtered[i];
                    final effectiveTime = r.snoozedUntil ?? r.remindAt;
                    final missed =
                        !r.isCompleted && effectiveTime.isBefore(DateTime.now());

                    return FlowlySwipeTile(
                      tileKey: ValueKey('rem_${r.id}_$_tab'),
                      completeLabel: r.repeatRule == 'none' ? 'Done' : 'Next',
                      onComplete: () => ref
                          .read(notificationServiceProvider)
                          .completeOrAdvanceReminder(r),
                      onDelete: () async {
                        final db = ref.read(databaseProvider);
                        final notifs = ref.read(notificationServiceProvider);
                        await notifs.cancel(NotificationIds.reminder(r.id));
                        await db.deleteReminderById(r.id);
                        if (context.mounted) {
                          showUndoSnackBar(
                            context,
                            message: 'Removed "${r.title}"',
                            onUndo: () async {
                              final newId = await db.addReminder(
                                RemindersCompanion.insert(
                                  title: r.title,
                                  notes: Value(r.notes),
                                  remindAt: r.remindAt,
                                  repeatRule: Value(r.repeatRule),
                                  repeatInterval: Value(r.repeatInterval),
                                  isCompleted: Value(r.isCompleted),
                                ),
                              );
                              final recreated = await (db.select(
                                db.reminders,
                              )..where((t) => t.id.equals(newId))).getSingle();
                              await notifs.scheduleReminder(recreated);
                            },
                          );
                        }
                      },
                      child: FlowlyCard(
                        onTap: () => showReminderFormSheet(context, existing: r),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                FlowlyIconBox(
                                  icon: r.repeatRule != 'none'
                                      ? Icons.repeat_rounded
                                      : Icons.alarm_rounded,
                                  color: missed
                                      ? AppColors.danger
                                      : r.isCompleted
                                      ? AppColors.success
                                      : AppColors.primary,
                                ),
                                const SizedBox(width: AppTokens.s12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        r.title,
                                        style: context.textStyles.titleSmall
                                            ?.copyWith(
                                              decoration: r.isCompleted
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        FlowlyDateUtils.friendlyDateTime(
                                          effectiveTime,
                                        ),
                                        style: context.textStyles.bodySmall
                                            ?.copyWith(
                                              color: missed
                                                  ? AppColors.danger
                                                  : null,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: r.isEnabled && !r.isCompleted,
                                  onChanged: (v) async {
                                    final db = ref.read(databaseProvider);
                                    final notifs = ref.read(
                                      notificationServiceProvider,
                                    );
                                    await db.updateReminderById(
                                      r.id,
                                      RemindersCompanion(
                                        isEnabled: Value(v),
                                        isCompleted: Value(!v && r.isCompleted),
                                      ),
                                    );
                                    final updated = await (db.select(
                                      db.reminders,
                                    )..where((t) => t.id.equals(r.id)))
                                        .getSingle();
                                    await notifs.scheduleReminder(updated);
                                  },
                                ),
                              ],
                            ),
                            if (r.notes.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(r.notes, style: context.textStyles.bodySmall),
                            ],
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                if (r.repeatRule != 'none')
                                  FlowlyBadge(
                                    label: r.repeatInterval == 1
                                        ? r.repeatRule
                                        : 'Every ${r.repeatInterval} ${r.repeatRule}',
                                    color: AppColors.accent,
                                    icon: Icons.repeat_rounded,
                                  ),
                                if (r.snoozedUntil != null && !r.isCompleted)
                                  const FlowlyBadge(
                                    label: 'Snoozed',
                                    color: AppColors.warning,
                                    icon: Icons.snooze_rounded,
                                  ),
                                if (!r.isCompleted) ...[
                                  FlowlyChip(
                                    label: '10m',
                                    compact: true,
                                    icon: Icons.snooze_rounded,
                                    onTap: () => _snooze(
                                      r,
                                      AlarmScheduler.snoozeTarget(
                                        delay: const Duration(minutes: 10),
                                        now: DateTime.now(),
                                      ),
                                    ),
                                  ),
                                  FlowlyChip(
                                    label: '1h',
                                    compact: true,
                                    onTap: () => _snooze(
                                      r,
                                      AlarmScheduler.snoozeTarget(
                                        delay: const Duration(hours: 1),
                                        now: DateTime.now(),
                                      ),
                                    ),
                                  ),
                                  FlowlyChip(
                                    label: 'Tmrw 9am',
                                    compact: true,
                                    onTap: () => _snooze(
                                      r,
                                      AlarmScheduler.tomorrowMorning(
                                        DateTime.now(),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
