import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/flowly_button.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_sheet.dart';
import '../../../core/widgets/flowly_text_field.dart';

Future<void> showTaskFormSheet(
  BuildContext context, {
  Task? existing,
  String initialStatus = 'todo',
  DateTime? initialDueAt,
  String initialTitle = '',
}) {
  return showFlowlySheet(
    context: context,
    builder: (_) => TaskFormSheet(
      existing: existing,
      initialStatus: initialStatus,
      initialDueAt: initialDueAt,
      initialTitle: initialTitle,
    ),
  );
}

class TaskFormSheet extends ConsumerStatefulWidget {
  const TaskFormSheet({
    super.key,
    this.existing,
    this.initialStatus = 'todo',
    this.initialDueAt,
    this.initialTitle = '',
  });

  final Task? existing;
  final String initialStatus;
  final DateTime? initialDueAt;
  final String initialTitle;

  @override
  ConsumerState<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends ConsumerState<TaskFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  final _subtaskCtrl = TextEditingController();

  late String _status;
  late String _priority;
  DateTime? _dueAt;
  int? _projectId;
  bool _saving = false;
  final List<String> _draftSubtasks = [];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? widget.initialTitle);
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _status = e?.status ?? widget.initialStatus;
    _priority = e?.priority ?? 'medium';
    _dueAt = e?.dueAt ?? widget.initialDueAt;
    _projectId = e?.projectId;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _subtaskCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _dueAt ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _dueAt ?? DateTime(now.year, now.month, now.day, 18, 0),
      ),
    );
    setState(() {
      _dueAt = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? 18,
        time?.minute ?? 0,
      );
    });
  }

  Future<void> _addSubtaskDraftOrDb() async {
    final text = _subtaskCtrl.text.trim();
    if (text.isEmpty) return;
    _subtaskCtrl.clear();
    if (widget.existing != null) {
      await ref.read(databaseProvider).addSubtask(widget.existing!.id, text);
    } else {
      setState(() => _draftSubtasks.add(text));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      if (widget.existing == null) {
        final id = await db.addTask(
          TasksCompanion.insert(
            title: _titleCtrl.text.trim(),
            description: Value(_descCtrl.text.trim()),
            status: Value(_status),
            priority: Value(_priority),
            dueAt: Value(_dueAt),
            projectId: Value(_projectId),
            completedAt: Value(_status == 'done' ? DateTime.now() : null),
          ),
        );
        for (final sub in _draftSubtasks) {
          await db.addSubtask(id, sub);
        }
      } else {
        await db.updateTaskById(
          widget.existing!.id,
          TasksCompanion(
            title: Value(_titleCtrl.text.trim()),
            description: Value(_descCtrl.text.trim()),
            status: Value(_status),
            priority: Value(_priority),
            dueAt: Value(_dueAt),
            projectId: Value(_projectId),
            completedAt: Value(
              _status == 'done'
                  ? (widget.existing!.completedAt ?? DateTime.now())
                  : null,
            ),
          ),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final projects = ref.watch(projectsProvider).value ?? const [];
    final existingSubs = widget.existing != null
        ? (ref.watch(subtasksProvider).value ?? const [])
              .where((s) => s.taskId == widget.existing!.id)
              .toList()
        : const <Subtask>[];

    return FlowlySheetContainer(
      title: widget.existing == null ? 'New Task' : 'Edit Task',
      subtitle: 'Organize priorities, deadlines, and subtasks',
      trailing: widget.existing != null
          ? IconButton(
              onPressed: () async {
                final id = widget.existing!.id;
                await ref.read(databaseProvider).deleteTaskById(id);
                if (context.mounted) Navigator.of(context).pop();
              },
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.danger,
              ),
            )
          : null,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FlowlyTextField(
              controller: _titleCtrl,
              label: 'Task title',
              hint: 'e.g. Send updated homepage mockup',
              validator: (v) => Validators.requiredText(v, label: 'Title'),
              autofocus: widget.existing == null,
            ),
            const SizedBox(height: AppTokens.s16),
            FlowlyTextField(
              controller: _descCtrl,
              label: 'Notes (optional)',
              hint: 'Add context or links...',
              maxLines: 3,
              minLines: 2,
            ),
            const SizedBox(height: AppTokens.s16),
            Text('Status', style: context.textStyles.labelMedium),
            const SizedBox(height: AppTokens.s8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in const [
                  ('todo', 'To do'),
                  ('doing', 'Doing'),
                  ('done', 'Done'),
                ])
                  FlowlyChip(
                    label: s.$2,
                    selected: _status == s.$1,
                    onTap: () => setState(() => _status = s.$1),
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.s16),
            Text('Priority', style: context.textStyles.labelMedium),
            const SizedBox(height: AppTokens.s8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in const [
                  ('low', 'Low', AppColors.info),
                  ('medium', 'Medium', AppColors.primary),
                  ('high', 'High', AppColors.warning),
                  ('urgent', 'Urgent', AppColors.danger),
                ])
                  FlowlyChip(
                    label: p.$2,
                    color: p.$3,
                    selected: _priority == p.$1,
                    onTap: () => setState(() => _priority = p.$1),
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.s16),
            Row(
              children: [
                Expanded(
                  child: FlowlyChip(
                    icon: Icons.event_rounded,
                    label: _dueAt != null
                        ? FlowlyDateUtils.friendlyDateTime(_dueAt!)
                        : 'Set due date',
                    selected: _dueAt != null,
                    onTap: _pickDueDate,
                  ),
                ),
                if (_dueAt != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () => setState(() => _dueAt = null),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                ],
              ],
            ),
            if (projects.isNotEmpty) ...[
              const SizedBox(height: AppTokens.s16),
              Text('Link project', style: context.textStyles.labelMedium),
              const SizedBox(height: AppTokens.s8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FlowlyChip(
                    label: 'None',
                    compact: true,
                    selected: _projectId == null,
                    onTap: () => setState(() => _projectId = null),
                  ),
                  for (final proj in projects)
                    FlowlyChip(
                      label: proj.name,
                      compact: true,
                      selected: _projectId == proj.id,
                      onTap: () => setState(() => _projectId = proj.id),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppTokens.s20),
            Text('Subtasks', style: context.textStyles.labelMedium),
            const SizedBox(height: AppTokens.s8),
            Row(
              children: [
                Expanded(
                  child: FlowlyTextField(
                    controller: _subtaskCtrl,
                    hint: 'Add a subtask step...',
                    onSubmitted: (_) => _addSubtaskDraftOrDb(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _addSubtaskDraftOrDb,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(50, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (widget.existing != null)
              ...existingSubs.map(
                (s) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Checkbox(
                    value: s.isDone,
                    activeColor: AppColors.accent,
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      ref
                          .read(databaseProvider)
                          .toggleSubtask(s.id, v ?? false);
                    },
                  ),
                  title: Text(
                    s.title,
                    style: context.textStyles.bodyMedium?.copyWith(
                      color: context.textPrimary,
                      decoration: s.isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () =>
                        ref.read(databaseProvider).deleteSubtask(s.id),
                  ),
                ),
              )
            else
              ..._draftSubtasks.asMap().entries.map(
                (entry) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.subdirectory_arrow_right_rounded,
                    size: 18,
                  ),
                  title: Text(entry.value),
                  trailing: IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () =>
                        setState(() => _draftSubtasks.removeAt(entry.key)),
                  ),
                ),
              ),
            const SizedBox(height: AppTokens.s24),
            FlowlyButton(
              label: widget.existing == null ? 'Create Task' : 'Save Changes',
              onPressed: _save,
              isLoading: _saving,
              icon: Icons.check_rounded,
            ),
          ],
        ),
      ),
    );
  }
}
