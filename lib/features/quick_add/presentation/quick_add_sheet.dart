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
import '../../../core/widgets/flowly_button.dart';
import '../../../core/widgets/flowly_card.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_sheet.dart';
import '../../../core/widgets/flowly_swipe_tile.dart';
import '../../../core/widgets/flowly_text_field.dart';
import '../../expenses/presentation/transaction_form_sheet.dart';
import '../../leads/presentation/leads_section.dart';
import '../../meetings/presentation/meetings_section.dart';
import '../../notes/presentation/note_editor_sheet.dart';
import '../../reminders/presentation/reminder_form_sheet.dart';
import '../../tasks/presentation/task_form_sheet.dart';
import '../domain/quick_add_models.dart';
import '../domain/quick_add_parser.dart';

Future<void> showQuickAddSheet(BuildContext context) {
  return showFlowlySheet(
    context: context,
    builder: (_) => const QuickAddSheet(),
  );
}

class QuickAddSheet extends ConsumerStatefulWidget {
  const QuickAddSheet({super.key});

  @override
  ConsumerState<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends ConsumerState<QuickAddSheet> {
  final _ctrl = TextEditingController();
  ParsedQuickAdd? _parsed;
  bool _saving = false;

  static const _samples = [
    'kal 5 baje client call',
    '200 chai',
    '500 cash petrol',
    '15000 mila acme logo upi',
    'roz subah 8 baje paani',
    'lead Sharma Bakery 9876543210 no website',
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    if (value.trim().isEmpty) {
      setState(() => _parsed = null);
      return;
    }
    setState(() => _parsed = QuickAddParser.parse(value));
  }

  Future<void> _saveParsed(ParsedQuickAdd p) async {
    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      final notifs = ref.read(notificationServiceProvider);
      final cats = await db.getCategories();

      switch (p.type) {
        case QuickAddType.task:
          await db.addTask(
            TasksCompanion.insert(
              title: p.title,
              priority: Value(p.priority),
              dueAt: Value(p.dateTime),
            ),
          );
        case QuickAddType.expense:
        case QuickAddType.income:
          final type = p.type == QuickAddType.income ? 'income' : 'expense';
          final matchedCat = cats
              .where(
                (c) =>
                    c.type == type &&
                    c.name.toLowerCase() ==
                        (p.suggestedCategory ?? '').toLowerCase(),
              )
              .firstOrNull;
          final fallbackCat = cats.where((c) => c.type == type).firstOrNull;
          await db.addTransaction(
            TransactionsCompanion.insert(
              type: type,
              amountPaise: p.amountPaise ?? 0,
              categoryId: Value((matchedCat ?? fallbackCat)?.id),
              paymentMode: Value(p.paymentMode),
              note: Value(p.title),
              occurredAt: p.dateTime ?? DateTime.now(),
            ),
          );
        case QuickAddType.reminder:
          await notifs.requestPermissions();
          final id = await db.addReminder(
            RemindersCompanion.insert(
              title: p.title,
              remindAt:
                  p.dateTime ?? DateTime.now().add(const Duration(hours: 1)),
              repeatRule: Value(p.repeatRule),
            ),
          );
          final r = await (db.select(
            db.reminders,
          )..where((t) => t.id.equals(id))).getSingle();
          await notifs.scheduleReminder(r);
        case QuickAddType.meeting:
          final start =
              p.dateTime ?? DateTime.now().add(const Duration(hours: 2));
          final id = await db.addMeeting(
            MeetingsCompanion.insert(
              title: p.title,
              startsAt: start,
              endsAt: start.add(const Duration(minutes: 30)),
            ),
          );
          final m = await (db.select(
            db.meetings,
          )..where((t) => t.id.equals(id))).getSingle();
          await notifs.scheduleMeeting(m);
        case QuickAddType.lead:
          await db.addLead(
            LeadsCompanion.insert(
              businessName: p.title,
              phone: Value(p.phone ?? ''),
              hasWebsite: Value(p.hasWebsite ?? false),
            ),
          );
        case QuickAddType.note:
          await db.addNote(
            NotesCompanion.insert(title: Value(p.title)),
          );
      }

      HapticFeedback.mediumImpact();
      if (mounted) {
        Navigator.of(context).pop();
        showFlowlyMessage(context, 'Saved ${p.type.label}: ${p.title}');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _openManual(QuickAddType type) {
    Navigator.of(context).pop();
    switch (type) {
      case QuickAddType.task:
        showTaskFormSheet(context);
      case QuickAddType.expense:
        showTransactionFormSheet(context, initialType: 'expense');
      case QuickAddType.income:
        showTransactionFormSheet(context, initialType: 'income');
      case QuickAddType.reminder:
        showReminderFormSheet(context);
      case QuickAddType.meeting:
        showMeetingFormSheet(context);
      case QuickAddType.lead:
        showLeadFormSheet(context);
      case QuickAddType.note:
        showNoteEditorSheet(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final parsed = _parsed;

    return FlowlySheetContainer(
      title: 'Quick Add',
      subtitle: 'Type naturally in Hinglish or English — preview before saving',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FlowlyTextField(
            controller: _ctrl,
            hint: 'Try "kal 5 baje client call" or "200 chai"',
            prefixIcon: Icons.auto_awesome_rounded,
            autofocus: true,
            onChanged: _onChanged,
            suffixIcon: _ctrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      _ctrl.clear();
                      _onChanged('');
                    },
                  )
                : null,
          ),
          const SizedBox(height: AppTokens.s12),
          if (parsed == null) ...[
            Text('Examples', style: context.textStyles.labelMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _samples
                  .map(
                    (s) => FlowlyChip(
                      label: s,
                      compact: true,
                      onTap: () {
                        _ctrl.text = s;
                        _ctrl.selection = TextSelection.collapsed(
                          offset: s.length,
                        );
                        _onChanged(s);
                      },
                    ),
                  )
                  .toList(),
            ),
          ] else ...[
            // Live editable parsed preview card
            FlowlyCard(
              elevated: true,
              borderColor: AppColors.primary.withValues(alpha: 0.45),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.preview_rounded,
                        size: 16,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Preview before saving',
                        style: context.textStyles.labelMedium?.copyWith(
                          color: AppColors.accent,
                        ),
                      ),
                      const Spacer(),
                      FlowlyBadge(
                        label: parsed.type.label,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(parsed.title, style: context.textStyles.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (parsed.amountPaise != null)
                        FlowlyBadge(
                          label: CurrencyFormatter.formatPaise(
                            parsed.amountPaise!,
                          ),
                          color: parsed.type == QuickAddType.income
                              ? AppColors.success
                              : AppColors.danger,
                          icon: Icons.currency_rupee_rounded,
                        ),
                      if (parsed.type == QuickAddType.expense ||
                          parsed.type == QuickAddType.income)
                        FlowlyBadge(
                          label: parsed.paymentMode.toUpperCase(),
                          color: AppColors.info,
                        ),
                      if (parsed.suggestedCategory != null)
                        FlowlyBadge(
                          label: parsed.suggestedCategory!,
                          color: AppColors.accent,
                        ),
                      if (parsed.dateTime != null)
                        FlowlyBadge(
                          label: FlowlyDateUtils.friendlyDateTime(
                            parsed.dateTime!,
                          ),
                          color: AppColors.warning,
                          icon: Icons.schedule_rounded,
                        ),
                      if (parsed.repeatRule != 'none')
                        FlowlyBadge(
                          label: 'Repeat: ${parsed.repeatRule}',
                          color: AppColors.primary,
                          icon: Icons.repeat_rounded,
                        ),
                      if (parsed.priority != 'medium' &&
                          parsed.type == QuickAddType.task)
                        FlowlyBadge(
                          label: 'Priority: ${parsed.priority}',
                          color: AppColors.danger,
                        ),
                      if (parsed.phone != null)
                        FlowlyBadge(
                          label: parsed.phone!,
                          color: AppColors.success,
                          icon: Icons.phone_rounded,
                        ),
                      if (parsed.type == QuickAddType.lead)
                        FlowlyBadge(
                          label: parsed.hasWebsite == true
                              ? 'Has website'
                              : 'No website',
                          color: AppColors.info,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // One-tap switch type
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: QuickAddType.values.map((t) {
                      return FlowlyChip(
                        label: t.label,
                        compact: true,
                        selected: parsed.type == t,
                        onTap: () =>
                            setState(() => _parsed = parsed.copyWith(type: t)),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.s16),
            FlowlyButton(
              label: 'Save as ${parsed.type.label}',
              icon: Icons.check_rounded,
              isLoading: _saving,
              onPressed: () => _saveParsed(parsed),
            ),
          ],
          const SizedBox(height: AppTokens.s20),
          Text('Or open full form', style: context.textStyles.labelMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FlowlyChip(
                icon: Icons.check_circle_outline_rounded,
                label: 'Task',
                onTap: () => _openManual(QuickAddType.task),
              ),
              FlowlyChip(
                icon: Icons.south_west_rounded,
                label: 'Expense',
                color: AppColors.danger,
                onTap: () => _openManual(QuickAddType.expense),
              ),
              FlowlyChip(
                icon: Icons.north_east_rounded,
                label: 'Income',
                color: AppColors.success,
                onTap: () => _openManual(QuickAddType.income),
              ),
              FlowlyChip(
                icon: Icons.alarm_rounded,
                label: 'Reminder',
                onTap: () => _openManual(QuickAddType.reminder),
              ),
              FlowlyChip(
                icon: Icons.videocam_outlined,
                label: 'Meeting',
                onTap: () => _openManual(QuickAddType.meeting),
              ),
              FlowlyChip(
                icon: Icons.storefront_outlined,
                label: 'Lead',
                onTap: () => _openManual(QuickAddType.lead),
              ),
              FlowlyChip(
                icon: Icons.note_add_outlined,
                label: 'Note',
                onTap: () => _openManual(QuickAddType.note),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
