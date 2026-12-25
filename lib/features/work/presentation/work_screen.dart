import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/widgets/active_timer_banner.dart';
import '../../../core/widgets/flowly_segmented_tabs.dart';
import '../../clients/presentation/clients_section.dart';
import '../../leads/presentation/leads_section.dart';
import '../../meetings/presentation/meetings_section.dart';
import '../../time_tracker/presentation/time_section.dart';

class WorkScreen extends ConsumerWidget {
  const WorkScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(workTabProvider);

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
            Text('Work', style: context.textStyles.displayMedium),
            Text(
              'Clients, leads, meetings & time tracking',
              style: context.textStyles.bodySmall,
            ),
            const SizedBox(height: AppTokens.s12),
            const ActiveTimerBanner(),
            FlowlySegmentedTabs<int>(
              selected: tab,
              onChanged: (v) => ref.read(workTabProvider.notifier).select(v),
              items: const [
                FlowlySegmentItem(value: 0, label: 'Clients'),
                FlowlySegmentItem(value: 1, label: 'Leads'),
                FlowlySegmentItem(value: 2, label: 'Meetings'),
                FlowlySegmentItem(value: 3, label: 'Time'),
              ],
            ),
            const SizedBox(height: AppTokens.s16),
            AnimatedSwitcher(
              duration: AppTokens.animFast,
              child: switch (tab) {
                0 => const ClientsSection(key: ValueKey('clients')),
                1 => const LeadsSection(key: ValueKey('leads')),
                2 => const MeetingsSection(key: ValueKey('meetings')),
                _ => const TimeSection(key: ValueKey('time')),
              },
            ),
          ],
        ),
      ),
    );
  }
}
