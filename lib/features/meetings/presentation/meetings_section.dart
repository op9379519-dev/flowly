import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/database/app_database.dart';
import '../../../core/notifications/notification_ids.dart';
import '../../../core/services/whatsapp_launcher.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/flowly_avatar.dart';
import '../../../core/widgets/flowly_button.dart';
import '../../../core/widgets/flowly_card.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_empty_state.dart';
import '../../../core/widgets/flowly_section_header.dart';
import '../../../core/widgets/flowly_sheet.dart';
import '../../../core/widgets/flowly_swipe_tile.dart';
import '../../../core/widgets/flowly_text_field.dart';

Future<void> showMeetingFormSheet(
  BuildContext context, {
  Meeting? existing,
  String initialTitle = '',
  DateTime? initialStartsAt,
}) {
  return showFlowlySheet(
    context: context,
    builder: (_) => _MeetingFormSheet(
      existing: existing,
      initialTitle: initialTitle,
      initialStartsAt: initialStartsAt,
    ),
  );
}

class MeetingsSection extends ConsumerStatefulWidget {
  const MeetingsSection({super.key});

  @override
  ConsumerState<MeetingsSection> createState() => _MeetingsSectionState();
}

class _MeetingsSectionState extends ConsumerState<MeetingsSection> {
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDay = FlowlyDateUtils.startOfDay(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final meetings = ref.watch(meetingsProvider).value ?? const <Meeting>[];
    final eventDays = meetings
        .map((m) => FlowlyDateUtils.dateKey(m.startsAt))
        .toSet();
    final dayMeetings = meetings
        .where((m) => FlowlyDateUtils.isSameDay(m.startsAt, _selectedDay))
        .toList();

    final firstOfMonth = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = FlowlyDateUtils.daysInMonth(
      _visibleMonth.year,
      _visibleMonth.month,
    );
    final leadingBlanks = (firstOfMonth.weekday - 1) % 7;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FlowlyCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => setState(() {
                      _visibleMonth = DateTime(
                        _visibleMonth.year,
                        _visibleMonth.month - 1,
                      );
                    }),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Text(
                    FlowlyDateUtils.formatMonthLabel(_visibleMonth),
                    style: context.textStyles.titleMedium,
                  ),
                  IconButton(
                    onPressed: () => setState(() {
                      _visibleMonth = DateTime(
                        _visibleMonth.year,
                        _visibleMonth.month + 1,
                      );
                    }),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              Row(
                children: const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                    .map(
                      (d) => Expanded(
                        child: Center(
                          child: Text(
                            d,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.darkTextMuted,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 6),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemCount: leadingBlanks + daysInMonth,
                itemBuilder: (_, idx) {
                  if (idx < leadingBlanks) return const SizedBox.shrink();
                  final day = idx - leadingBlanks + 1;
                  final date = DateTime(
                    _visibleMonth.year,
                    _visibleMonth.month,
                    day,
                  );
                  final isSelected = FlowlyDateUtils.isSameDay(
                    date,
                    _selectedDay,
                  );
                  final isToday = FlowlyDateUtils.isSameDay(
                    date,
                    DateTime.now(),
                  );
                  final hasMeeting = eventDays.contains(
                    FlowlyDateUtils.dateKey(date),
                  );

                  return GestureDetector(
                    onTap: () => setState(() => _selectedDay = date),
                    child: AnimatedContainer(
                      duration: AppTokens.animFast,
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? AppColors.primaryButtonGradient
                            : null,
                        borderRadius: BorderRadius.circular(10),
                        border: isToday && !isSelected
                            ? Border.all(color: AppColors.accent, width: 1.5)
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$day',
                            style: context.textStyles.labelMedium?.copyWith(
                              color: isSelected
                                  ? Colors.white
                                  : context.textPrimary,
                            ),
                          ),
                          if (hasMeeting)
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.only(top: 2),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.accentSoft
                                    : AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.s16),
        FlowlySectionHeader(
          title: DateFormat('EEE, d MMM').format(_selectedDay),
          subtitle: '${dayMeetings.length} meeting${dayMeetings.length == 1 ? '' : 's'}',
          actionLabel: '+ Meeting',
          onAction: () => showMeetingFormSheet(
            context,
            initialStartsAt: DateTime(
              _selectedDay.year,
              _selectedDay.month,
              _selectedDay.day,
              11,
              0,
            ),
          ),
        ),
        const SizedBox(height: AppTokens.s12),
        if (dayMeetings.isEmpty)
          FlowlyEmptyState(
            icon: Icons.videocam_outlined,
            title: 'No meetings on this day',
            message: 'Schedule a call with links, early alerts & action items.',
            actionLabel: 'Schedule Meeting',
            onAction: () => showMeetingFormSheet(
              context,
              initialStartsAt: DateTime(
                _selectedDay.year,
                _selectedDay.month,
                _selectedDay.day,
                11,
                0,
              ),
            ),
            compact: true,
          )
        else
          ...dayMeetings.map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FlowlySwipeTile(
                tileKey: ValueKey('mtg_${m.id}'),
                onDelete: () async {
                  await ref
                      .read(notificationServiceProvider)
                      .cancel(NotificationIds.meeting(m.id));
                  await ref.read(databaseProvider).deleteMeetingById(m.id);
                },
                child: FlowlyCard(
                  onTap: () => showFlowlySheet(
                    context: context,
                    builder: (_) => _MeetingDetailSheet(meeting: m),
                  ),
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
                              '${FlowlyDateUtils.formatTime(m.startsAt)} – ${FlowlyDateUtils.formatTime(m.endsAt)}'
                              ' • Alert ${m.earlyAlertMinutes}m before',
                              style: context.textStyles.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (m.meetingLink?.isNotEmpty == true)
                        FlowlyChip(
                          label: 'Join',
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
          ),
      ],
    );
  }
}

class _MeetingFormSheet extends ConsumerStatefulWidget {
  const _MeetingFormSheet({
    this.existing,
    this.initialTitle = '',
    this.initialStartsAt,
  });

  final Meeting? existing;
  final String initialTitle;
  final DateTime? initialStartsAt;

  @override
  ConsumerState<_MeetingFormSheet> createState() => _MeetingFormSheetState();
}

class _MeetingFormSheetState extends ConsumerState<_MeetingFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _linkCtrl;
  late final TextEditingController _notesCtrl;
  late DateTime _startsAt;
  late int _durationMin;
  late int _earlyAlertMin;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? widget.initialTitle);
    _linkCtrl = TextEditingController(text: e?.meetingLink ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _startsAt =
        e?.startsAt ??
        widget.initialStartsAt ??
        DateTime.now().add(const Duration(hours: 2));
    _durationMin = e != null
        ? e.endsAt.difference(e.startsAt).inMinutes.clamp(15, 240)
        : 30;
    _earlyAlertMin = e?.earlyAlertMinutes ?? 15;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _linkCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startsAt,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startsAt),
    );
    if (time == null) return;
    setState(() {
      _startsAt = DateTime(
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
      final endsAt = _startsAt.add(Duration(minutes: _durationMin));
      int id;
      if (widget.existing == null) {
        id = await db.addMeeting(
          MeetingsCompanion.insert(
            title: _titleCtrl.text.trim(),
            meetingLink: Value(
              _linkCtrl.text.trim().isNotEmpty ? _linkCtrl.text.trim() : null,
            ),
            startsAt: _startsAt,
            endsAt: endsAt,
            earlyAlertMinutes: Value(_earlyAlertMin),
            notes: Value(_notesCtrl.text.trim()),
          ),
        );
      } else {
        id = widget.existing!.id;
        await db.updateMeetingById(
          id,
          MeetingsCompanion(
            title: Value(_titleCtrl.text.trim()),
            meetingLink: Value(
              _linkCtrl.text.trim().isNotEmpty ? _linkCtrl.text.trim() : null,
            ),
            startsAt: Value(_startsAt),
            endsAt: Value(endsAt),
            earlyAlertMinutes: Value(_earlyAlertMin),
            notes: Value(_notesCtrl.text.trim()),
          ),
        );
      }
      final saved = await (db.select(
        db.meetings,
      )..where((t) => t.id.equals(id))).getSingle();
      await notifs.scheduleMeeting(saved);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FlowlySheetContainer(
      title: widget.existing == null ? 'New Meeting' : 'Edit Meeting',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FlowlyTextField(
              controller: _titleCtrl,
              label: 'Meeting title',
              hint: 'e.g. Client Website Review',
              validator: (v) => Validators.requiredText(v, label: 'Title'),
              autofocus: widget.existing == null,
            ),
            const SizedBox(height: AppTokens.s12),
            FlowlyTextField(
              controller: _linkCtrl,
              label: 'Meeting link (Meet / Zoom)',
              hint: 'https://meet.google.com/...',
              prefixIcon: Icons.link_rounded,
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: AppTokens.s16),
            FlowlyChip(
              icon: Icons.event_rounded,
              label: FlowlyDateUtils.friendlyDateTime(_startsAt),
              selected: true,
              onTap: _pickDateTime,
            ),
            const SizedBox(height: AppTokens.s12),
            Text('Duration', style: context.textStyles.labelMedium),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final d in const [15, 30, 45, 60, 90])
                  FlowlyChip(
                    label: '${d}m',
                    compact: true,
                    selected: _durationMin == d,
                    onTap: () => setState(() => _durationMin = d),
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.s12),
            Text('Early alert', style: context.textStyles.labelMedium),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final a in const [5, 10, 15, 30, 60])
                  FlowlyChip(
                    label: '${a}m before',
                    compact: true,
                    selected: _earlyAlertMin == a,
                    onTap: () => setState(() => _earlyAlertMin = a),
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.s12),
            FlowlyTextField(
              controller: _notesCtrl,
              label: 'Agenda / Notes',
              maxLines: 3,
              minLines: 2,
            ),
            const SizedBox(height: AppTokens.s24),
            FlowlyButton(
              label: widget.existing == null ? 'Schedule' : 'Save Meeting',
              onPressed: _save,
              isLoading: _saving,
            ),
          ],
        ),
      ),
    );
  }
}

class _MeetingDetailSheet extends ConsumerStatefulWidget {
  const _MeetingDetailSheet({required this.meeting});

  final Meeting meeting;

  @override
  ConsumerState<_MeetingDetailSheet> createState() =>
      _MeetingDetailSheetState();
}

class _MeetingDetailSheetState extends ConsumerState<_MeetingDetailSheet> {
  final _actionCtrl = TextEditingController();
  late final TextEditingController _notesCtrl;

  @override
  void initState() {
    super.initState();
    _notesCtrl = TextEditingController(text: widget.meeting.notes);
  }

  @override
  void dispose() {
    _actionCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.read(databaseProvider);
    final m = widget.meeting;

    return FlowlySheetContainer(
      title: m.title,
      subtitle:
          '${FlowlyDateUtils.friendlyDate(m.startsAt)} • ${FlowlyDateUtils.formatTime(m.startsAt)}–${FlowlyDateUtils.formatTime(m.endsAt)}',
      trailing: IconButton(
        onPressed: () {
          Navigator.of(context).pop();
          showMeetingFormSheet(context, existing: m);
        },
        icon: const Icon(Icons.edit_outlined),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (m.meetingLink?.isNotEmpty == true) ...[
            FlowlyButton(
              label: 'Open Meeting Link',
              icon: Icons.videocam_rounded,
              height: 46,
              onPressed: () => UrlService.openUrl(m.meetingLink!),
            ),
            const SizedBox(height: AppTokens.s16),
          ],
          FlowlyTextField(
            controller: _notesCtrl,
            label: 'Meeting notes',
            maxLines: 4,
            minLines: 2,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () async {
                await db.updateMeetingById(
                  m.id,
                  MeetingsCompanion(notes: Value(_notesCtrl.text.trim())),
                );
                if (context.mounted) {
                  showFlowlyMessage(context, 'Notes saved');
                }
              },
              child: const Text('Save Notes'),
            ),
          ),
          const Divider(height: 16),
          Text('Action Items → Tasks', style: context.textStyles.titleSmall),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FlowlyTextField(
                  controller: _actionCtrl,
                  hint: 'e.g. Send revised quotation',
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: () async {
                  final t = _actionCtrl.text.trim();
                  if (t.isEmpty) return;
                  _actionCtrl.clear();
                  await db.addActionItem(m.id, t);
                },
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<MeetingActionItem>>(
            stream: db.watchActionItems(m.id),
            builder: (context, snap) {
              final items = snap.data ?? const [];
              if (items.isEmpty) {
                return Text(
                  'No action items yet.',
                  style: context.textStyles.bodySmall,
                );
              }
              return Column(
                children: items.map((item) {
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      item.isConverted
                          ? Icons.task_alt_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: item.isConverted
                          ? AppColors.success
                          : AppColors.primary,
                    ),
                    title: Text(item.title),
                    trailing: item.isConverted
                        ? const FlowlyBadge(
                            label: 'Task created',
                            color: AppColors.success,
                          )
                        : TextButton(
                            onPressed: () async {
                              await db.convertActionItemToTask(item.id);
                              if (context.mounted) {
                                showFlowlyMessage(
                                  context,
                                  'Converted to Task!',
                                );
                              }
                            },
                            child: const Text('To Task'),
                          ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
