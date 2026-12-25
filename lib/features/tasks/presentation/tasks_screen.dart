import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/flowly_button.dart';
import '../../../core/widgets/flowly_card.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_empty_state.dart';
import '../../../core/widgets/flowly_segmented_tabs.dart';
import '../../../core/widgets/flowly_swipe_tile.dart';
import 'task_form_sheet.dart';

enum _TaskViewMode { board, list }

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  _TaskViewMode _mode = _TaskViewMode.board;
  String _priorityFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(tasksProvider);
    final allSubtasks = ref.watch(subtasksProvider).value ?? const <Subtask>[];
    final projects = {
      for (final p in ref.watch(projectsProvider).value ?? const <Project>[])
        p.id: p.name,
    };

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: AppTokens.s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: AppTokens.screenPadding,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Tasks', style: context.textStyles.displayMedium),
                          Text(
                            'Stay on top of To do, Doing & Done',
                            style: context.textStyles.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    FlowlyChip(
                      icon: Icons.alarm_rounded,
                      label: 'Reminders',
                      color: AppColors.accent,
                      selected: true,
                      onTap: () => context.push('/more/reminders'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.s16),
              Padding(
                padding: AppTokens.screenPadding,
                child: FlowlySegmentedTabs<_TaskViewMode>(
                  selected: _mode,
                  onChanged: (m) => setState(() => _mode = m),
                  items: const [
                    FlowlySegmentItem(
                      value: _TaskViewMode.board,
                      label: 'Board',
                      icon: Icons.view_kanban_rounded,
                    ),
                    FlowlySegmentItem(
                      value: _TaskViewMode.list,
                      label: 'List',
                      icon: Icons.format_list_bulleted_rounded,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.s12),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: AppTokens.screenPadding,
                  children: [
                    for (final f in const [
                      ('all', 'All', AppColors.primary),
                      ('urgent', 'Urgent', AppColors.danger),
                      ('high', 'High', AppColors.warning),
                      ('medium', 'Medium', AppColors.primary),
                      ('low', 'Low', AppColors.info),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FlowlyChip(
                          label: f.$2,
                          color: f.$3,
                          compact: true,
                          selected: _priorityFilter == f.$1,
                          onTap: () => setState(() => _priorityFilter = f.$1),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.s12),
              Expanded(
                child: tasksAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (rawTasks) {
                    final tasks = _priorityFilter == 'all'
                        ? rawTasks
                        : rawTasks
                              .where((t) => t.priority == _priorityFilter)
                              .toList();
                    if (tasks.isEmpty) {
                      return FlowlyEmptyState(
                        icon: Icons.task_alt_rounded,
                        title: 'Clear runway',
                        message:
                            'No tasks here yet. Tap + below or add your first task.',
                        actionLabel: 'Add Task',
                        onAction: () => showTaskFormSheet(context),
                      );
                    }
                    return _mode == _TaskViewMode.board
                        ? _KanbanBoard(
                            tasks: tasks,
                            subtasks: allSubtasks,
                            projects: projects,
                          )
                        : _TaskListView(
                            tasks: tasks,
                            subtasks: allSubtasks,
                            projects: projects,
                          );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KanbanBoard extends ConsumerWidget {
  const _KanbanBoard({
    required this.tasks,
    required this.subtasks,
    required this.projects,
  });

  final List<Task> tasks;
  final List<Subtask> subtasks;
  final Map<int, String> projects;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cols = [
      ('todo', 'To do', AppColors.info),
      ('doing', 'Doing', AppColors.warning),
      ('done', 'Done', AppColors.success),
    ];

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
        AppTokens.s16,
        0,
        AppTokens.s16,
        AppTokens.listBottomClearance,
      ),
      itemCount: cols.length,
      separatorBuilder: (_, _) => const SizedBox(width: AppTokens.s12),
      itemBuilder: (context, idx) {
        final col = cols[idx];
        final items = tasks.where((t) => t.status == col.$1).toList();
        return SizedBox(
          width: MediaQuery.of(context).size.width * 0.78,
          child: Container(
            padding: const EdgeInsets.all(AppTokens.s12),
            decoration: BoxDecoration(
              color: context.isDark
                  ? AppColors.darkSurface.withValues(alpha: 0.75)
                  : const Color(0xFFECEFF7).withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(AppTokens.radiusCard),
              border: Border.all(color: context.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: col.$3,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(col.$2, style: context.textStyles.titleSmall),
                    const SizedBox(width: 8),
                    FlowlyBadge(label: '${items.length}', color: col.$3),
                    const Spacer(),
                    IconButton(
                      onPressed: () =>
                          showTaskFormSheet(context, initialStatus: col.$1),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.s8),
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Text(
                            'Nothing in ${col.$2}',
                            style: context.textStyles.bodySmall,
                          ),
                        )
                      : ListView.separated(
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, i) => _TaskCard(
                            task: items[i],
                            subtasks: subtasks
                                .where((s) => s.taskId == items[i].id)
                                .toList(),
                            projectName: projects[items[i].projectId],
                            showMoveControls: true,
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TaskListView extends ConsumerWidget {
  const _TaskListView({
    required this.tasks,
    required this.subtasks,
    required this.projects,
  });

  final List<Task> tasks;
  final List<Subtask> subtasks;
  final Map<int, String> projects;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordered = [...tasks]
      ..sort((a, b) {
        if (a.status == 'done' && b.status != 'done') return 1;
        if (a.status != 'done' && b.status == 'done') return -1;
        return 0;
      });

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.s16,
        0,
        AppTokens.s16,
        AppTokens.listBottomClearance,
      ),
      itemCount: ordered.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        if (i == ordered.length) {
          return Padding(
            padding: const EdgeInsets.only(top: AppTokens.s8),
            child: FlowlyButton(
              label: 'New Task',
              variant: FlowlyButtonVariant.secondary,
              icon: Icons.add_rounded,
              onPressed: () => showTaskFormSheet(context),
            ),
          );
        }
        final task = ordered[i];
        return _TaskCard(
          task: task,
          subtasks: subtasks.where((s) => s.taskId == task.id).toList(),
          projectName: projects[task.projectId],
          showMoveControls: false,
        );
      },
    );
  }
}

class _TaskCard extends ConsumerWidget {
  const _TaskCard({
    required this.task,
    required this.subtasks,
    this.projectName,
    required this.showMoveControls,
  });

  final Task task;
  final List<Subtask> subtasks;
  final String? projectName;
  final bool showMoveControls;

  Color _priorityColor(String p) => switch (p) {
    'urgent' => AppColors.danger,
    'high' => AppColors.warning,
    'low' => AppColors.info,
    _ => AppColors.primary,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDone = task.status == 'done';
    final pColor = _priorityColor(task.priority);
    final doneSubs = subtasks.where((s) => s.isDone).length;
    final overdue =
        !isDone &&
        task.dueAt != null &&
        task.dueAt!.isBefore(DateTime.now());

    return FlowlySwipeTile(
      tileKey: ValueKey('task_${task.id}_${showMoveControls ? "b" : "l"}'),
      completeLabel: isDone ? 'Reopen' : 'Done',
      completeIcon: isDone ? Icons.replay_rounded : Icons.check_rounded,
      onComplete: () {
        ref
            .read(databaseProvider)
            .setTaskStatus(task.id, isDone ? 'todo' : 'done');
      },
      onDelete: () async {
        final db = ref.read(databaseProvider);
        final backup = task;
        await db.deleteTaskById(task.id);
        if (context.mounted) {
          showUndoSnackBar(
            context,
            message: 'Deleted "${backup.title}"',
            onUndo: () {
              db.addTask(
                TasksCompanion.insert(
                  title: backup.title,
                  description: Value(backup.description),
                  status: Value(backup.status),
                  priority: Value(backup.priority),
                  dueAt: Value(backup.dueAt),
                  projectId: Value(backup.projectId),
                ),
              );
            },
          );
        }
      },
      child: FlowlyCard(
        padding: const EdgeInsets.all(14),
        onTap: () => showTaskFormSheet(context, existing: task),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    ref
                        .read(databaseProvider)
                        .setTaskStatus(task.id, isDone ? 'todo' : 'done');
                  },
                  child: AnimatedContainer(
                    duration: AppTokens.animFast,
                    width: 24,
                    height: 24,
                    margin: const EdgeInsets.only(top: 1, right: 10),
                    decoration: BoxDecoration(
                      color: isDone ? AppColors.success : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isDone ? AppColors.success : pColor,
                        width: 2,
                      ),
                    ),
                    child: isDone
                        ? const Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: context.textStyles.titleSmall?.copyWith(
                          decoration: isDone
                              ? TextDecoration.lineThrough
                              : null,
                          color: isDone
                              ? context.textMuted
                              : context.textPrimary,
                        ),
                      ),
                      if (task.description.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          task.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                FlowlyBadge(
                  label: task.priority[0].toUpperCase() + task.priority.substring(1),
                  color: pColor,
                ),
                if (task.dueAt != null)
                  FlowlyBadge(
                    label: FlowlyDateUtils.friendlyDate(task.dueAt!),
                    color: overdue ? AppColors.danger : AppColors.info,
                    icon: Icons.schedule_rounded,
                  ),
                if (subtasks.isNotEmpty)
                  FlowlyBadge(
                    label: '$doneSubs/${subtasks.length}',
                    color: AppColors.accent,
                    icon: Icons.checklist_rounded,
                  ),
                if (projectName != null)
                  FlowlyBadge(
                    label: projectName!,
                    color: AppColors.primary,
                    icon: Icons.folder_outlined,
                  ),
              ],
            ),
            if (showMoveControls) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (task.status != 'todo')
                    _MovePill(
                      icon: Icons.arrow_back_rounded,
                      label: task.status == 'done' ? 'Doing' : 'To do',
                      onTap: () => ref
                          .read(databaseProvider)
                          .setTaskStatus(
                            task.id,
                            task.status == 'done' ? 'doing' : 'todo',
                          ),
                    ),
                  if (task.status != 'done') ...[
                    const SizedBox(width: 6),
                    _MovePill(
                      icon: Icons.arrow_forward_rounded,
                      label: task.status == 'todo' ? 'Doing' : 'Done',
                      accent: true,
                      onTap: () => ref
                          .read(databaseProvider)
                          .setTaskStatus(
                            task.id,
                            task.status == 'todo' ? 'doing' : 'done',
                          ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MovePill extends StatelessWidget {
  const _MovePill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final color = accent ? AppColors.primary : context.textSecondary;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: accent
              ? AppColors.primary.withValues(alpha: 0.14)
              : context.cardElevatedColor,
          borderRadius: BorderRadius.circular(AppTokens.radiusPill),
          border: Border.all(
            color: accent
                ? AppColors.primary.withValues(alpha: 0.3)
                : context.borderColor,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: context.textStyles.labelSmall?.copyWith(color: color),
            ),
            const SizedBox(width: 3),
            Icon(icon, size: 13, color: color),
          ],
        ),
      ),
    );
  }
}
