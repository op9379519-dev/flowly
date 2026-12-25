import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/widgets/flowly_avatar.dart';
import '../../../core/widgets/flowly_card.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_logo_mark.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notesCount = (ref.watch(notesProvider).value ?? const []).length;
    final remCount = (ref.watch(remindersProvider).value ?? const [])
        .where((r) => !r.isCompleted)
        .length;
    final subCount = (ref.watch(subscriptionsProvider).value ?? const [])
        .where((s) => s.isActive)
        .length;
    final habitCount = (ref.watch(habitsProvider).value ?? const []).length;
    final settings = ref.watch(settingsMapProvider).value ?? const {};
    final lockOn = settings['app_lock_enabled'] == 'true';

    final items = [
      (
        'Notes',
        'Folders, tags, checklists, voice & locked',
        Icons.sticky_note_2_rounded,
        AppColors.primary,
        '$notesCount notes',
        '/more/notes',
      ),
      (
        'Reminders',
        'One-time & repeating exact alarms',
        Icons.alarm_rounded,
        AppColors.warning,
        '$remCount active',
        '/more/reminders',
      ),
      (
        'Subscriptions',
        'Domains, hosting, SSL & renewals',
        Icons.dns_rounded,
        AppColors.info,
        '$subCount tracked',
        '/more/subscriptions',
      ),
      (
        'Habits & Goals',
        'Daily streaks & monthly income target',
        Icons.local_fire_department_rounded,
        AppColors.accent,
        '$habitCount habits',
        '/more/habits',
      ),
      (
        'Settings & Backup',
        'Theme, App Lock, .flowly backup & CSV',
        Icons.settings_rounded,
        const Color(0xFF8B7CFF),
        lockOn ? 'Lock ON' : 'Offline',
        '/more/settings',
      ),
    ];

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
            Text('More', style: context.textStyles.displayMedium),
            Text(
              'Tools, routines & preferences',
              style: context.textStyles.bodySmall,
            ),
            const SizedBox(height: AppTokens.s16),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FlowlyCard(
                  onTap: () => context.push(item.$6),
                  child: Row(
                    children: [
                      FlowlyIconBox(
                        icon: item.$3,
                        color: item.$4,
                        size: 46,
                      ),
                      const SizedBox(width: AppTokens.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.$1, style: context.textStyles.titleMedium),
                            const SizedBox(height: 2),
                            Text(item.$2, style: context.textStyles.bodySmall),
                          ],
                        ),
                      ),
                      FlowlyBadge(label: item.$5, color: item.$4),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: context.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.s16),
            FlowlyCard(
              elevated: true,
              child: Row(
                children: [
                  const FlowlyLogoMark(size: 44),
                  const SizedBox(width: AppTokens.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Flowly', style: context.textStyles.titleMedium),
                        Text(
                          'Sab kuch ek flow mein • 100% Offline',
                          style: context.textStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const FlowlyBadge(label: 'v1.0', color: AppColors.accent),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
