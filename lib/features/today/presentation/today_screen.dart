import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/database/app_database.dart';
import '../../../core/services/whatsapp_launcher.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/icon_mapper.dart';
import '../../../core/widgets/active_timer_banner.dart';
import '../../../core/widgets/flowly_avatar.dart';
import '../../../core/widgets/flowly_card.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_logo_mark.dart';
import '../../../core/widgets/flowly_section_header.dart';
import '../../tasks/presentation/task_form_sheet.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final todayStart = FlowlyDateUtils.startOfDay(now);
    final todayEnd = FlowlyDateUtils.endOfDay(now);
    final todayKey = FlowlyDateUtils.dateKey(now);

    final settings = ref.watch(settingsMapProvider).value ?? const {};
    final userName = settings['user_name']?.trim().isNotEmpty == true
        ? settings['user_name']!.trim()
        : 'Friend';
    final tasks = ref.watch(tasksProvider).value ?? const <Task>[];
    final meetings = ref.watch(meetingsProvider).value ?? const <Meeting>[];
    final reminders = ref.watch(remindersProvider).value ?? const <Reminder>[];
    final txns = ref.watch(transactionsProvider).value ?? const <Transaction>[];
    final payments =
        ref.watch(paymentsProvider).value ?? const <ProjectPayment>[];
    final habits = ref.watch(habitsProvider).value ?? const <Habit>[];
    final habitLogs = ref.watch(habitLogsProvider).value ?? const <HabitLog>[];

    final todaySpend = txns
        .where(
          (t) =>
              t.type == 'expense' &&
              !t.occurredAt.isBefore(todayStart) &&
              !t.occurredAt.isAfter(todayEnd),
        )
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final pendingPayments = payments
        .where((p) => p.status == 'pending')
        .fold<int>(0, (s, p) => s + p.amountPaise);

    final todayTasks = tasks
        .where(
          (t) =>
              t.status != 'done' &&
              (t.dueAt == null || !t.dueAt!.isAfter(todayEnd)),
        )
        .take(5)
        .toList();
    final todayMeetings = meetings
        .where(
          (m) => !m.startsAt.isBefore(todayStart) && !m.startsAt.isAfter(todayEnd),
        )
        .toList();
    final dueReminders = reminders
        .where((r) {
          if (r.isCompleted || !r.isEnabled) return false;
          final eff = r.snoozedUntil ?? r.remindAt;
          return !eff.isAfter(todayEnd);
        })
        .take(4)
        .toList();
    final doneHabitIds = habitLogs
        .where((l) => l.dateKey == todayKey)
        .map((l) => l.habitId)
        .toSet();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.s16,
            AppTokens.s12,
            AppTokens.s16,
            AppTokens.listBottomClearance,
          ),
          children: [
            // Header
            Row(
              children: [
                const FlowlyLogoMark(size: 42),
                const SizedBox(width: AppTokens.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${FlowlyDateUtils.greetingForHour(now.hour)}, $userName',
                        style: context.textStyles.titleLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${DateFormat('EEEE, d MMMM').format(now)} • Sab kuch ek flow mein',
                        style: context.textStyles.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: () => context.push('/more/settings'),
                  icon: const Icon(Icons.settings_outlined, size: 20),
                  tooltip: 'Settings',
                ),
              ],
            ),
            const SizedBox(height: AppTokens.s16),

            // Live timer banner (if active)
            ActiveTimerBanner(
              onTap: () {
                ref.read(workTabProvider.notifier).select(3);
                context.go('/work');
              },
            ),

            // Summary Row: Today's spend + Pending client payments
            Row(
              children: [
                Expanded(
                  child: FlowlyCard(
                    gradient: AppColors.primaryGradient,
                    onTap: () => context.go('/money'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.account_balance_wallet_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "Today's spend",
                              style: context.textStyles.labelSmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTokens.s8),
                        Text(
                          CurrencyFormatter.formatPaise(todaySpend),
                          style: context.textStyles.headlineLarge?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.s12),
                Expanded(
                  child: FlowlyCard(
                    onTap: () {
                      ref.read(workTabProvider.notifier).select(0);
                      context.go('/work');
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.hourglass_top_rounded,
                              color: AppColors.accent,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Pending pay',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textStyles.labelSmall,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTokens.s8),
                        Text(
                          CurrencyFormatter.formatPaise(pendingPayments),
                          style: context.textStyles.headlineLarge?.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.s20),

            // Habits quick strip
            if (habits.isNotEmpty) ...[
              FlowlySectionHeader(
                title: 'Daily Habits',
                subtitle: '${doneHabitIds.length}/${habits.length} done today',
                actionLabel: 'All',
                onAction: () => context.push('/more/habits'),
              ),
              const SizedBox(height: AppTokens.s8),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: habits.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final h = habits[i];
                    final done = doneHabitIds.contains(h.id);
                    return FlowlyChip(
                      label: h.name,
                      icon: done
                          ? Icons.check_circle_rounded
                          : IconMapper.fromName(h.iconName),
                      color: AppColors.fromHex(h.colorHex),
                      selected: done,
                      onTap: () => ref
                          .read(databaseProvider)
                          .toggleHabitCompletion(h.id, todayKey),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppTokens.s20),
            ],

            // Today's Tasks
            FlowlySectionHeader(
              title: "Today's Tasks",
              subtitle: todayTasks.isEmpty
                  ? 'All clear for now'
                  : '${todayTasks.length} pending',
              actionLabel: 'Board',
              onAction: () => context.go('/tasks'),
            ),
            const SizedBox(height: AppTokens.s8),
            if (todayTasks.isEmpty)
              FlowlyCard(
                onTap: () => showTaskFormSheet(context, initialDueAt: now),
                child: Row(
                  children: [
                    const FlowlyIconBox(
                      icon: Icons.check_circle_outline_rounded,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: AppTokens.s12),
                    Expanded(
                      child: Text(
                        'No pending tasks for today. Tap to add one!',
                        style: context.textStyles.bodyMedium,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...todayTasks.map(
                (t) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FlowlyCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    onTap: () => showTaskFormSheet(context, existing: t),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            ref
                                .read(databaseProvider)
                                .setTaskStatus(t.id, 'done');
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: t.priority == 'urgent'
                                    ? AppColors.danger
                                    : t.priority == 'high'
                                    ? AppColors.warning
                                    : AppColors.primary,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppTokens.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.title,
                                style: context.textStyles.titleSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (t.dueAt != null)
                                Text(
                                  FlowlyDateUtils.friendlyDateTime(t.dueAt!),
                                  style: context.textStyles.bodySmall?.copyWith(
                                    color: t.dueAt!.isBefore(now)
                                        ? AppColors.danger
                                        : null,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        FlowlyBadge(
                          label: t.priority,
                          color: t.priority == 'urgent'
                              ? AppColors.danger
                              : t.priority == 'high'
                              ? AppColors.warning
                              : AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppTokens.s20),

            // Today's Meetings
            FlowlySectionHeader(
              title: "Today's Meetings",
              subtitle: '${todayMeetings.length} scheduled',
              actionLabel: 'Calendar',
              onAction: () {
                ref.read(workTabProvider.notifier).select(2);
                context.go('/work');
              },
            ),
            const SizedBox(height: AppTokens.s8),
            if (todayMeetings.isEmpty)
              FlowlyCard(
                onTap: () {
                  ref.read(workTabProvider.notifier).select(2);
                  context.go('/work');
                },
                child: Row(
                  children: [
                    const FlowlyIconBox(
                      icon: Icons.event_available_rounded,
                      color: AppColors.info,
                    ),
                    const SizedBox(width: AppTokens.s12),
                    Expanded(
                      child: Text(
                        'No meetings today. Enjoy deep focus time!',
                        style: context.textStyles.bodyMedium,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...todayMeetings.map(
                (m) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FlowlyCard(
                    padding: const EdgeInsets.all(14),
                    onTap: () {
                      ref.read(workTabProvider.notifier).select(2);
                      context.go('/work');
                    },
                    child: Row(
                      children: [
                        const FlowlyIconBox(
                          icon: Icons.videocam_rounded,
                          color: AppColors.info,
                        ),
                        const SizedBox(width: AppTokens.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.title, style: context.textStyles.titleSmall),
                              Text(
                                '${FlowlyDateUtils.formatTime(m.startsAt)} – ${FlowlyDateUtils.formatTime(m.endsAt)}',
                                style: context.textStyles.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (m.meetingLink?.isNotEmpty == true)
                          FlowlyChip(
                            label: 'Join',
                            icon: Icons.open_in_new_rounded,
                            color: AppColors.accent,
                            compact: true,
                            selected: true,
                            onTap: () => UrlService.openUrl(m.meetingLink!),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppTokens.s20),

            // Due Reminders
            FlowlySectionHeader(
              title: 'Reminders',
              subtitle: dueReminders.isEmpty
                  ? 'Nothing due today'
                  : '${dueReminders.length} coming up',
              actionLabel: 'View all',
              onAction: () => context.push('/more/reminders'),
            ),
            const SizedBox(height: AppTokens.s8),
            if (dueReminders.isEmpty)
              FlowlyCard(
                onTap: () => context.push('/more/reminders'),
                child: Row(
                  children: [
                    const FlowlyIconBox(
                      icon: Icons.alarm_on_rounded,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppTokens.s12),
                    Expanded(
                      child: Text(
                        'No reminders due today. Tap to manage alarms.',
                        style: context.textStyles.bodyMedium,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...dueReminders.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FlowlyCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        FlowlyIconBox(
                          icon: r.repeatRule != 'none'
                              ? Icons.repeat_rounded
                              : Icons.alarm_rounded,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: AppTokens.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.title, style: context.textStyles.titleSmall),
                              Text(
                                FlowlyDateUtils.friendlyDateTime(
                                  r.snoozedUntil ?? r.remindAt,
                                ),
                                style: context.textStyles.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          onPressed: () => ref
                              .read(notificationServiceProvider)
                              .completeOrAdvanceReminder(r),
                          icon: const Icon(Icons.check_rounded, size: 18),
                          tooltip: 'Mark done',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
