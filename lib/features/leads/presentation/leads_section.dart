import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

const leadStatuses = <(String key, String label, Color color)>[
  ('new_lead', 'New', AppColors.info),
  ('messaged', 'Messaged', AppColors.primary),
  ('replied', 'Replied', AppColors.accent),
  ('meeting', 'Meeting', AppColors.warning),
  ('won', 'Won', AppColors.success),
  ('lost', 'Lost', AppColors.danger),
  ('not_interested', 'Not interested', Color(0xFF7D8597)),
];

Future<void> showLeadFormSheet(
  BuildContext context, {
  Lead? existing,
  String initialBusiness = '',
  String initialPhone = '',
  bool initialHasWebsite = false,
}) {
  return showFlowlySheet(
    context: context,
    builder: (_) => _LeadFormSheet(
      existing: existing,
      initialBusiness: initialBusiness,
      initialPhone: initialPhone,
      initialHasWebsite: initialHasWebsite,
    ),
  );
}

class LeadsSection extends ConsumerStatefulWidget {
  const LeadsSection({super.key});

  @override
  ConsumerState<LeadsSection> createState() => _LeadsSectionState();
}

class _LeadsSectionState extends ConsumerState<LeadsSection> {
  String _statusFilter = 'all';

  (String, Color) _metaFor(String key) {
    final m = leadStatuses.firstWhere(
      (s) => s.$1 == key,
      orElse: () => leadStatuses.first,
    );
    return (m.$2, m.$3);
  }

  Future<void> _openWhatsApp(Lead lead, String template) async {
    if (lead.phone.trim().isEmpty) {
      showFlowlyMessage(context, 'Add a phone number first', isError: true);
      return;
    }
    final message = WhatsAppLauncher.renderTemplate(
      template: template,
      businessName: lead.businessName,
      contactName: lead.contactName,
    );
    final opened = await WhatsAppLauncher.open(
      phone: lead.phone,
      message: message,
    );
    if (!mounted) return;
    if (!opened) {
      showFlowlyMessage(
        context,
        'Could not launch WhatsApp for ${lead.phone}',
        isError: true,
      );
      return;
    }
    // Track lastContactedAt and gently suggest "Messaged" status if still New.
    await ref.read(databaseProvider).updateLeadById(
      lead.id,
      LeadsCompanion(
        lastContactedAt: Value(DateTime.now()),
        status: lead.status == 'new_lead'
            ? const Value('messaged')
            : const Value.absent(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allLeads = ref.watch(leadsProvider).value ?? const <Lead>[];
    final settings = ref.watch(settingsMapProvider).value ?? const {};
    final waTemplate = settings['wa_template'] ??
        'Hi {contact}, I came across {business}. Would you be open to a quick chat?';

    final leads = _statusFilter == 'all'
        ? allLeads
        : allLeads.where((l) => l.status == _statusFilter).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FlowlySectionHeader(
          title: 'Lead Tracker',
          subtitle: '${allLeads.length} total leads',
          actionLabel: '+ Lead',
          onAction: () => showLeadFormSheet(context),
        ),
        const SizedBox(height: AppTokens.s8),
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: FlowlyChip(
                  label: 'All (${allLeads.length})',
                  compact: true,
                  selected: _statusFilter == 'all',
                  onTap: () => setState(() => _statusFilter = 'all'),
                ),
              ),
              ...leadStatuses.map((s) {
                final count = allLeads.where((l) => l.status == s.$1).length;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FlowlyChip(
                    label: '${s.$2} ($count)',
                    color: s.$3,
                    compact: true,
                    selected: _statusFilter == s.$1,
                    onTap: () => setState(() => _statusFilter = s.$1),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.s12),
        if (leads.isEmpty)
          FlowlyEmptyState(
            icon: Icons.storefront_rounded,
            title: 'No leads in this view',
            message:
                'Track prospects, website status & follow up via WhatsApp.',
            actionLabel: 'Add Lead',
            onAction: () => showLeadFormSheet(context),
            compact: true,
          )
        else
          ...leads.map((lead) {
            final (statusLabel, statusColor) = _metaFor(lead.status);
            final disallowFollowUp = AppDatabase.leadStatusDisallowsFollowUp(
              lead.status,
            );

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FlowlySwipeTile(
                tileKey: ValueKey('lead_${lead.id}'),
                onDelete: () async {
                  await ref
                      .read(notificationServiceProvider)
                      .cancel(NotificationIds.leadFollowUp(lead.id));
                  await ref.read(databaseProvider).deleteLeadById(lead.id);
                  if (context.mounted) {
                    showFlowlyMessage(context, 'Deleted ${lead.businessName}');
                  }
                },
                child: FlowlyCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () => showLeadFormSheet(context, existing: lead),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          FlowlyAvatar(
                            label: lead.businessName,
                            color: statusColor,
                          ),
                          const SizedBox(width: AppTokens.s12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lead.businessName,
                                  style: context.textStyles.titleSmall,
                                ),
                                Text(
                                  lead.phone.isNotEmpty
                                      ? lead.phone
                                      : 'No phone number',
                                  style: context.textStyles.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          if (lead.phone.isNotEmpty)
                            FilledButton.tonalIcon(
                              onPressed: () => _openWhatsApp(lead, waTemplate),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF25D366)
                                    .withValues(alpha: 0.16),
                                foregroundColor: const Color(0xFF1EBE5D),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                minimumSize: Size.zero,
                              ),
                              icon: const Icon(Icons.chat_rounded, size: 16),
                              label: const Text('WA'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          FlowlyBadge(label: statusLabel, color: statusColor),
                          FlowlyBadge(
                            label: lead.hasWebsite ? 'Website: Yes' : 'No Website',
                            color: lead.hasWebsite
                                ? AppColors.info
                                : AppColors.accent,
                            icon: Icons.language_rounded,
                          ),
                          if (!disallowFollowUp && lead.followUpAt != null)
                            FlowlyBadge(
                              label:
                                  'Follow-up ${FlowlyDateUtils.friendlyDate(lead.followUpAt!)}',
                              color: lead.followUpAt!.isBefore(DateTime.now())
                                  ? AppColors.danger
                                  : AppColors.warning,
                              icon: Icons.event_repeat_rounded,
                            ),
                          if (lead.status == 'not_interested')
                            const FlowlyBadge(
                              label: 'No follow-ups',
                              color: Color(0xFF7D8597),
                              icon: Icons.notifications_off_outlined,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _LeadFormSheet extends ConsumerStatefulWidget {
  const _LeadFormSheet({
    this.existing,
    this.initialBusiness = '',
    this.initialPhone = '',
    this.initialHasWebsite = false,
  });

  final Lead? existing;
  final String initialBusiness;
  final String initialPhone;
  final bool initialHasWebsite;

  @override
  ConsumerState<_LeadFormSheet> createState() => _LeadFormSheetState();
}

class _LeadFormSheetState extends ConsumerState<_LeadFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _bizCtrl;
  late final TextEditingController _contactCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _notesCtrl;

  late bool _hasWebsite;
  late String _status;
  DateTime? _followUpAt;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _bizCtrl = TextEditingController(
      text: e?.businessName ?? widget.initialBusiness,
    );
    _contactCtrl = TextEditingController(text: e?.contactName ?? '');
    _phoneCtrl = TextEditingController(text: e?.phone ?? widget.initialPhone);
    _urlCtrl = TextEditingController(text: e?.websiteUrl ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _hasWebsite = e?.hasWebsite ?? widget.initialHasWebsite;
    _status = e?.status ?? 'new_lead';
    _followUpAt = AppDatabase.leadStatusDisallowsFollowUp(_status)
        ? null
        : e?.followUpAt;
  }

  @override
  void dispose() {
    _bizCtrl.dispose();
    _contactCtrl.dispose();
    _phoneCtrl.dispose();
    _urlCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFollowUp() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _followUpAt ?? now.add(const Duration(days: 2)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 11, minute: 0),
    );
    setState(() {
      _followUpAt = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? 11,
        time?.minute ?? 0,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      final notifs = ref.read(notificationServiceProvider);
      final effectiveFollowUp = AppDatabase.leadStatusDisallowsFollowUp(_status)
          ? null
          : _followUpAt;
      int id;
      if (widget.existing == null) {
        id = await db.addLead(
          LeadsCompanion.insert(
            businessName: _bizCtrl.text.trim(),
            contactName: Value(_contactCtrl.text.trim()),
            phone: Value(_phoneCtrl.text.trim()),
            hasWebsite: Value(_hasWebsite),
            websiteUrl: Value(_urlCtrl.text.trim()),
            status: Value(_status),
            followUpAt: Value(effectiveFollowUp),
            notes: Value(_notesCtrl.text.trim()),
          ),
        );
      } else {
        id = widget.existing!.id;
        await db.updateLeadById(
          id,
          LeadsCompanion(
            businessName: Value(_bizCtrl.text.trim()),
            contactName: Value(_contactCtrl.text.trim()),
            phone: Value(_phoneCtrl.text.trim()),
            hasWebsite: Value(_hasWebsite),
            websiteUrl: Value(_urlCtrl.text.trim()),
            status: Value(_status),
            followUpAt: Value(effectiveFollowUp),
            notes: Value(_notesCtrl.text.trim()),
          ),
        );
      }
      final saved = await (db.select(db.leads)..where((t) => t.id.equals(id)))
          .getSingle();
      await notifs.scheduleLeadFollowUp(saved);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final disallowFollowUp = AppDatabase.leadStatusDisallowsFollowUp(_status);
    return FlowlySheetContainer(
      title: widget.existing == null ? 'New Lead' : 'Edit Lead',
      subtitle: 'Tap WA button on card to open prefilled WhatsApp message',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FlowlyTextField(
              controller: _bizCtrl,
              label: 'Business name',
              validator: (v) =>
                  Validators.requiredText(v, label: 'Business name'),
              autofocus: widget.existing == null,
            ),
            const SizedBox(height: AppTokens.s12),
            FlowlyTextField(controller: _contactCtrl, label: 'Contact person'),
            const SizedBox(height: AppTokens.s12),
            FlowlyTextField(
              controller: _phoneCtrl,
              label: 'Phone / WhatsApp',
              keyboardType: TextInputType.phone,
              validator: Validators.phoneOptional,
            ),
            const SizedBox(height: AppTokens.s12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Has existing website?'),
              value: _hasWebsite,
              onChanged: (v) => setState(() => _hasWebsite = v),
            ),
            if (_hasWebsite) ...[
              FlowlyTextField(
                controller: _urlCtrl,
                label: 'Website URL',
                hint: 'https://...',
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: AppTokens.s12),
            ],
            Text('Status', style: context.textStyles.labelMedium),
            const SizedBox(height: AppTokens.s8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: leadStatuses.map((s) {
                return FlowlyChip(
                  label: s.$2,
                  color: s.$3,
                  compact: true,
                  selected: _status == s.$1,
                  onTap: () => setState(() {
                    _status = s.$1;
                    if (AppDatabase.leadStatusDisallowsFollowUp(_status)) {
                      _followUpAt = null;
                    }
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: AppTokens.s16),
            if (disallowFollowUp)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.cardElevatedColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.borderColor),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.notifications_off_outlined, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _status == 'not_interested'
                            ? 'Follow-ups are disabled for Not interested leads.'
                            : 'Follow-ups are automatically cleared for closed leads.',
                        style: context.textStyles.bodySmall,
                      ),
                    ),
                  ],
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: FlowlyChip(
                      icon: Icons.event_repeat_rounded,
                      label: _followUpAt != null
                          ? 'Follow-up: ${FlowlyDateUtils.friendlyDateTime(_followUpAt!)}'
                          : 'Set follow-up date',
                      selected: _followUpAt != null,
                      onTap: _pickFollowUp,
                    ),
                  ),
                  if (_followUpAt != null)
                    IconButton(
                      onPressed: () => setState(() => _followUpAt = null),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                ],
              ),
            const SizedBox(height: AppTokens.s12),
            FlowlyTextField(
              controller: _notesCtrl,
              label: 'Notes',
              maxLines: 3,
              minLines: 2,
            ),
            const SizedBox(height: AppTokens.s24),
            FlowlyButton(
              label: widget.existing == null ? 'Save Lead' : 'Update Lead',
              onPressed: _save,
              isLoading: _saving,
            ),
          ],
        ),
      ),
    );
  }
}
