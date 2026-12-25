import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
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

Future<void> showReminderFormSheet(
  BuildContext context, {
  Reminder? existing,
  String initialTitle = '',
  DateTime? initialRemindAt,
  String initialRepeat = 'none',
}) {
  return showFlowlySheet(
    context: context,
    builder: (_) => ReminderFormSheet(
      existing: existing,
      initialTitle: initialTitle,
      initialRemindAt: initialRemindAt,
      initialRepeat: initialRepeat,
    ),
  );
}

class ReminderFormSheet extends ConsumerStatefulWidget {
  const ReminderFormSheet({
    super.key,
    this.existing,
    this.initialTitle = '',
    this.initialRemindAt,
    this.initialRepeat = 'none',
  });

  final Reminder? existing;
  final String initialTitle;
  final DateTime? initialRemindAt;
  final String initialRepeat;

  @override
  ConsumerState<ReminderFormSheet> createState() => _ReminderFormSheetState();
}

class _ReminderFormSheetState extends ConsumerState<ReminderFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _notesCtrl;
  late DateTime _remindAt;
  late String _repeatRule;
  late int _repeatInterval;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? widget.initialTitle);
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _remindAt =
        e?.remindAt ??
        widget.initialRemindAt ??
        DateTime.now().add(const Duration(hours: 1));
    _repeatRule = e?.repeatRule ?? widget.initialRepeat;
    _repeatInterval = e?.repeatInterval ?? 1;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _remindAt.isBefore(now) ? now : _remindAt,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_remindAt),
    );
    if (time == null) return;
    setState(() {
      _remindAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      final notifs = ref.read(notificationServiceProvider);
      await notifs.requestPermissions();

      int id;
      if (widget.existing == null) {
        id = await db.addReminder(
          RemindersCompanion.insert(
            title: _titleCtrl.text.trim(),
            notes: Value(_notesCtrl.text.trim()),
            remindAt: _remindAt,
            repeatRule: Value(_repeatRule),
            repeatInterval: Value(_repeatInterval),
          ),
        );
      } else {
        id = widget.existing!.id;
        await db.updateReminderById(
          id,
          RemindersCompanion(
            title: Value(_titleCtrl.text.trim()),
            notes: Value(_notesCtrl.text.trim()),
            remindAt: Value(_remindAt),
            repeatRule: Value(_repeatRule),
            repeatInterval: Value(_repeatInterval),
            snoozedUntil: const Value(null),
            isCompleted: const Value(false),
            isEnabled: const Value(true),
          ),
        );
      }
      final saved = await (db.select(
        db.reminders,
      )..where((t) => t.id.equals(id))).getSingle();
      await notifs.scheduleReminder(saved);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FlowlySheetContainer(
      title: widget.existing == null ? 'New Reminder' : 'Edit Reminder',
      subtitle: 'Exact alarm notification with snooze & reboot recovery',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FlowlyTextField(
              controller: _titleCtrl,
              label: 'Remind me to',
              hint: 'e.g. Call CA for GST filing',
              validator: (v) => Validators.requiredText(v, label: 'Title'),
              autofocus: widget.existing == null,
            ),
            const SizedBox(height: AppTokens.s16),
            FlowlyTextField(
              controller: _notesCtrl,
              label: 'Notes (optional)',
              hint: 'Extra details shown in notification',
              maxLines: 2,
            ),
            const SizedBox(height: AppTokens.s16),
            Text('Date & time', style: context.textStyles.labelMedium),
            const SizedBox(height: AppTokens.s8),
            FlowlyChip(
              icon: Icons.alarm_rounded,
              label: FlowlyDateUtils.friendlyDateTime(_remindAt),
              selected: true,
              onTap: _pickDateTime,
            ),
            const SizedBox(height: AppTokens.s16),
            Text('Repeat', style: context.textStyles.labelMedium),
            const SizedBox(height: AppTokens.s8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in const [
                  ('none', 'One-time'),
                  ('daily', 'Daily'),
                  ('weekly', 'Weekly'),
                  ('monthly', 'Monthly'),
                  ('yearly', 'Yearly'),
                ])
                  FlowlyChip(
                    label: r.$2,
                    selected: _repeatRule == r.$1,
                    onTap: () => setState(() => _repeatRule = r.$1),
                  ),
              ],
            ),
            if (_repeatRule != 'none') ...[
              const SizedBox(height: AppTokens.s12),
              Row(
                children: [
                  Text('Every', style: context.textStyles.bodyMedium),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: _repeatInterval > 1
                        ? () => setState(() => _repeatInterval--)
                        : null,
                    icon: const Icon(Icons.remove_rounded, size: 18),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '$_repeatInterval',
                      style: context.textStyles.titleMedium,
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => setState(() => _repeatInterval++),
                    icon: const Icon(Icons.add_rounded, size: 18),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    switch (_repeatRule) {
                      'daily' => _repeatInterval == 1 ? 'day' : 'days',
                      'weekly' => _repeatInterval == 1 ? 'week' : 'weeks',
                      'monthly' => _repeatInterval == 1 ? 'month' : 'months',
                      _ => _repeatInterval == 1 ? 'year' : 'years',
                    },
                    style: context.textStyles.bodyMedium,
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppTokens.s24),
            FlowlyButton(
              label: widget.existing == null ? 'Set Reminder' : 'Save Reminder',
              onPressed: _save,
              isLoading: _saving,
              icon: Icons.notifications_active_rounded,
            ),
          ],
        ),
      ),
    );
  }
}
