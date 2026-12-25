import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/flowly_avatar.dart';
import '../../../core/widgets/flowly_button.dart';
import '../../../core/widgets/flowly_card.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_empty_state.dart';
import '../../../core/widgets/flowly_section_header.dart';
import '../../../core/widgets/flowly_sheet.dart';
import '../../../core/widgets/flowly_swipe_tile.dart';
import '../../../core/widgets/flowly_text_field.dart';
import '../../clients/presentation/clients_section.dart';

class TimeSection extends ConsumerStatefulWidget {
  const TimeSection({super.key});

  @override
  ConsumerState<TimeSection> createState() => _TimeSectionState();
}

class _TimeSectionState extends ConsumerState<TimeSection> {
  final _descCtrl = TextEditingController();
  int? _selectedProjectId;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && ref.read(runningTimerProvider).value != null) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _addManualEntry(List<Project> projects) async {
    if (projects.isEmpty) {
      showFlowlyMessage(context, 'Create a client & project first');
      return;
    }
    var projectId = _selectedProjectId ?? projects.first.id;
    final minsCtrl = TextEditingController(text: '60');
    final descCtrl = TextEditingController();

    await showFlowlySheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => FlowlySheetContainer(
          title: 'Log Manual Time',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: projects
                    .map(
                      (p) => FlowlyChip(
                        label: p.name,
                        compact: true,
                        selected: projectId == p.id,
                        onTap: () => setModalState(() => projectId = p.id),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: AppTokens.s12),
              FlowlyTextField(
                controller: minsCtrl,
                label: 'Duration (minutes)',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppTokens.s12),
              FlowlyTextField(
                controller: descCtrl,
                label: 'What did you work on?',
              ),
              const SizedBox(height: AppTokens.s20),
              FlowlyButton(
                label: 'Save Entry',
                onPressed: () async {
                  final mins = int.tryParse(minsCtrl.text.trim()) ?? 0;
                  if (mins <= 0) return;
                  await ref.read(databaseProvider).addManualTimeEntry(
                    projectId: projectId,
                    description: descCtrl.text.trim(),
                    startedAt: DateTime.now().subtract(Duration(minutes: mins)),
                    durationSeconds: mins * 60,
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
    minsCtrl.dispose();
    descCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projects = ref.watch(projectsProvider).value ?? const <Project>[];
    final projectMap = {for (final p in projects) p.id: p.name};
    final running = ref.watch(runningTimerProvider).value;
    final entries = ref.watch(timeEntriesProvider).value ?? const <TimeEntry>[];

    if (_selectedProjectId == null && projects.isNotEmpty) {
      _selectedProjectId = projects.first.id;
    }

    final todayStart = FlowlyDateUtils.startOfDay(DateTime.now());
    final todaySeconds = entries
        .where((e) => !e.startedAt.isBefore(todayStart))
        .fold<int>(
          0,
          (sum, e) =>
              sum +
              (e.endedAt == null
                  ? DateTime.now().difference(e.startedAt).inSeconds.clamp(0, 864000)
                  : e.durationSeconds),
        );

    final elapsed = running != null
        ? DateTime.now().difference(running.startedAt).inSeconds.clamp(0, 864000)
        : 0;

    // Totals per project
    final totalsByProject = <int, int>{};
    for (final e in entries) {
      final secs = e.endedAt == null
          ? DateTime.now().difference(e.startedAt).inSeconds.clamp(0, 864000)
          : e.durationSeconds;
      totalsByProject[e.projectId] = (totalsByProject[e.projectId] ?? 0) + secs;
    }

    if (projects.isEmpty) {
      return FlowlyEmptyState(
        icon: Icons.timer_outlined,
        title: 'Add a project to start tracking',
        message: 'Create a client & project first to log start/stop timers.',
        actionLabel: 'Add Client',
        onAction: () => showClientFormSheet(context),
        compact: true,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FlowlyCard(
          gradient: running != null ? AppColors.primaryGradient : null,
          padding: const EdgeInsets.all(AppTokens.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    running != null ? 'Timer Running' : 'Project Timer',
                    style: context.textStyles.titleSmall?.copyWith(
                      color: running != null
                          ? Colors.white
                          : context.textPrimary,
                    ),
                  ),
                  FlowlyBadge(
                    label:
                        'Today: ${FlowlyDateUtils.formatDuration(todaySeconds)}',
                    color: running != null
                        ? AppColors.accentSoft
                        : AppColors.primary,
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.s12),
              Center(
                child: Text(
                  FlowlyDateUtils.formatTimerClock(elapsed),
                  style: context.textStyles.displayLarge?.copyWith(
                    color: running != null ? Colors.white : context.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.s16),
              if (running == null) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: projects
                      .map(
                        (p) => FlowlyChip(
                          label: p.name,
                          compact: true,
                          selected: _selectedProjectId == p.id,
                          onTap: () => setState(() => _selectedProjectId = p.id),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: AppTokens.s12),
                FlowlyTextField(
                  controller: _descCtrl,
                  hint: 'What are you working on?',
                ),
                const SizedBox(height: AppTokens.s16),
                FlowlyButton(
                  label: 'Start Timer',
                  icon: Icons.play_arrow_rounded,
                  onPressed: () {
                    final pid = _selectedProjectId;
                    if (pid == null) return;
                    HapticFeedback.mediumImpact();
                    ref.read(databaseProvider).startTimer(
                      projectId: pid,
                      description: _descCtrl.text.trim(),
                    );
                    _descCtrl.clear();
                  },
                ),
              ] else ...[
                Center(
                  child: Text(
                    '${projectMap[running.projectId] ?? 'Project'}'
                    '${running.description.isNotEmpty ? ' • ${running.description}' : ''}',
                    style: context.textStyles.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.s16),
                FlowlyButton(
                  label: 'Stop Timer',
                  icon: Icons.stop_rounded,
                  variant: FlowlyButtonVariant.danger,
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    ref.read(databaseProvider).stopActiveTimers();
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppTokens.s16),
        FlowlySectionHeader(
          title: 'Project Totals',
          actionLabel: '+ Manual',
          onAction: () => _addManualEntry(projects),
        ),
        const SizedBox(height: AppTokens.s8),
        ...totalsByProject.entries.map((e) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FlowlyCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const FlowlyIconBox(
                    icon: Icons.folder_outlined,
                    color: AppColors.primary,
                    size: 36,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      projectMap[e.key] ?? 'Project',
                      style: context.textStyles.titleSmall,
                    ),
                  ),
                  Text(
                    FlowlyDateUtils.formatDuration(e.value),
                    style: context.textStyles.titleSmall?.copyWith(
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: AppTokens.s16),
        const FlowlySectionHeader(title: 'Recent Sessions'),
        const SizedBox(height: AppTokens.s8),
        ...entries.where((e) => e.endedAt != null).take(15).map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FlowlySwipeTile(
              tileKey: ValueKey('time_${e.id}'),
              onDelete: () =>
                  ref.read(databaseProvider).deleteTimeEntry(e.id),
              child: FlowlyCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const FlowlyIconBox(
                      icon: Icons.timer_rounded,
                      color: AppColors.info,
                      size: 36,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.description.isNotEmpty
                                ? e.description
                                : (projectMap[e.projectId] ?? 'Session'),
                            style: context.textStyles.titleSmall,
                          ),
                          Text(
                            '${projectMap[e.projectId] ?? 'Project'} • ${FlowlyDateUtils.friendlyDateTime(e.startedAt)}',
                            style: context.textStyles.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      FlowlyDateUtils.formatDuration(e.durationSeconds),
                      style: context.textStyles.labelLarge,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
