import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/icon_mapper.dart';
import '../../../core/widgets/flowly_avatar.dart';
import '../../../core/widgets/flowly_button.dart';
import '../../../core/widgets/flowly_card.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_empty_state.dart';
import '../../../core/widgets/flowly_sheet.dart';
import '../../../core/widgets/flowly_swipe_tile.dart';
import '../../../core/widgets/flowly_text_field.dart';
import '../domain/streak_calculator.dart';

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  Future<void> _addHabit(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    var icon = 'bolt';
    var colorHex = '#00D1B2';

    await showFlowlySheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => FlowlySheetContainer(
          title: 'New Habit',
          subtitle: 'Build consistency with daily streaks',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FlowlyTextField(
                controller: nameCtrl,
                label: 'Habit name',
                hint: 'e.g. Read 20 mins, Cold outreach 5 leads',
                autofocus: true,
              ),
              const SizedBox(height: AppTokens.s16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final ic in const [
                    ('bolt', 'Focus'),
                    ('fitness', 'Workout'),
                    ('water', 'Water'),
                    ('book', 'Read'),
                    ('code', 'Code'),
                    ('meditation', 'Calm'),
                    ('walk', 'Walk'),
                  ])
                    FlowlyChip(
                      label: ic.$2,
                      icon: IconMapper.fromName(ic.$1),
                      compact: true,
                      selected: icon == ic.$1,
                      onTap: () => setModalState(() => icon = ic.$1),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.s12),
              Wrap(
                spacing: 10,
                children: [
                  for (final hex in const [
                    '#00D1B2',
                    '#6C5CE7',
                    '#FF7A59',
                    '#4DA6FF',
                    '#00C48C',
                    '#FFB020',
                  ])
                    GestureDetector(
                      onTap: () => setModalState(() => colorHex = hex),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: AppColors.fromHex(hex),
                          shape: BoxShape.circle,
                          border: colorHex == hex
                              ? Border.all(color: Colors.white, width: 3)
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.s24),
              FlowlyButton(
                label: 'Create Habit',
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  await ref.read(databaseProvider).addHabit(
                    HabitsCompanion.insert(
                      name: nameCtrl.text.trim(),
                      iconName: Value(icon),
                      colorHex: Value(colorHex),
                    ),
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
    nameCtrl.dispose();
  }

  Future<void> _editIncomeTarget(
    BuildContext context,
    WidgetRef ref,
    int currentPaise,
  ) async {
    final ctrl = TextEditingController(
      text: CurrencyFormatter.formatRupeesPlain(currentPaise),
    );
    await showFlowlySheet(
      context: context,
      builder: (ctx) => FlowlySheetContainer(
        title: 'Monthly Income Target',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FlowlyTextField(
              controller: ctrl,
              label: 'Target (₹)',
              keyboardType: TextInputType.number,
              autofocus: true,
            ),
            const SizedBox(height: AppTokens.s20),
            FlowlyButton(
              label: 'Save Target',
              onPressed: () async {
                final p = CurrencyFormatter.parseToPaise(ctrl.text);
                if (p != null && p >= 0) {
                  await ref
                      .read(databaseProvider)
                      .setSetting('monthly_income_target_paise', p.toString());
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final todayKey = FlowlyDateUtils.dateKey(now);
    final habits = ref.watch(habitsProvider).value ?? const <Habit>[];
    final logs = ref.watch(habitLogsProvider).value ?? const <HabitLog>[];
    final txns = ref.watch(transactionsProvider).value ?? const <Transaction>[];
    final settings = ref.watch(settingsMapProvider).value ?? const {};
    final targetPaise =
        int.tryParse(settings['monthly_income_target_paise'] ?? '') ?? 10000000;

    final mStart = FlowlyDateUtils.startOfMonth(now);
    final mEnd = FlowlyDateUtils.endOfMonth(now);
    final monthIncome = txns
        .where(
          (t) =>
              t.type == 'income' &&
              !t.occurredAt.isBefore(mStart) &&
              !t.occurredAt.isAfter(mEnd),
        )
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final ratio = targetPaise > 0
        ? (monthIncome / targetPaise).clamp(0.0, 1.0)
        : 0.0;

    final last7Days = List.generate(
      7,
      (i) => FlowlyDateUtils.startOfDay(now).subtract(Duration(days: 6 - i)),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Habits & Goals'),
        actions: [
          IconButton(
            onPressed: () => _addHabit(context, ref),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.s16),
        children: [
          // Monthly income target card
          FlowlyCard(
            gradient: AppColors.primaryGradient,
            onTap: () => _editIncomeTarget(context, ref, targetPaise),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.flag_rounded, color: AppColors.accentSoft),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Monthly Income Target',
                        style: context.textStyles.titleSmall?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Text(
                      '${(ratio * 100).round()}%',
                      style: context.textStyles.titleMedium?.copyWith(
                        color: AppColors.accentSoft,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${CurrencyFormatter.formatPaise(monthIncome)} / ${CurrencyFormatter.formatPaise(targetPaise)}',
                  style: context.textStyles.headlineMedium?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.accentSoft,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tap to update target • Syncs live with Money income',
                  style: context.textStyles.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.s20),
          if (habits.isEmpty)
            FlowlyEmptyState(
              icon: Icons.local_fire_department_rounded,
              title: 'Start your first streak',
              message: 'Track daily routines and see your 7-day consistency.',
              actionLabel: 'Add Habit',
              onAction: () => _addHabit(context, ref),
            )
          else
            ...habits.map((h) {
              final hKeys = logs
                  .where((l) => l.habitId == h.id)
                  .map((l) => l.dateKey)
                  .toSet();
              final streak = StreakCalculator.compute(hKeys, now: now);
              final doneToday = hKeys.contains(todayKey);
              final color = AppColors.fromHex(h.colorHex);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FlowlySwipeTile(
                  tileKey: ValueKey('habit_${h.id}'),
                  completeLabel: doneToday ? 'Undo' : 'Done',
                  onComplete: () => ref
                      .read(databaseProvider)
                      .toggleHabitCompletion(h.id, todayKey),
                  onDelete: () =>
                      ref.read(databaseProvider).deleteHabitById(h.id),
                  child: FlowlyCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            FlowlyIconBox(
                              icon: IconMapper.fromName(h.iconName),
                              color: color,
                            ),
                            const SizedBox(width: AppTokens.s12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    h.name,
                                    style: context.textStyles.titleSmall,
                                  ),
                                  Text(
                                    'Streak: ${streak.current}d • Best: ${streak.best}d',
                                    style: context.textStyles.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            IconButton.filled(
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                ref
                                    .read(databaseProvider)
                                    .toggleHabitCompletion(h.id, todayKey);
                              },
                              style: IconButton.styleFrom(
                                backgroundColor: doneToday
                                    ? color
                                    : context.cardElevatedColor,
                                foregroundColor: doneToday
                                    ? Colors.white
                                    : context.textSecondary,
                              ),
                              icon: Icon(
                                doneToday
                                    ? Icons.check_rounded
                                    : Icons.add_rounded,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: last7Days.map((d) {
                            final key = FlowlyDateUtils.dateKey(d);
                            final hit = hKeys.contains(key);
                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                ref
                                    .read(databaseProvider)
                                    .toggleHabitCompletion(h.id, key);
                              },
                              child: Container(
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: hit
                                      ? color.withValues(alpha: 0.9)
                                      : context.cardElevatedColor,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: hit ? color : context.borderColor,
                                  ),
                                ),
                                child: Text(
                                  '${d.day}',
                                  style: context.textStyles.labelSmall?.copyWith(
                                    color: hit
                                        ? Colors.white
                                        : context.textSecondary,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
