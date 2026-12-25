import 'dart:convert';

import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/database/app_database.dart';
import '../../../core/services/whatsapp_launcher.dart';
import '../../../core/utils/currency_formatter.dart';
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
import '../data/invoice_pdf_service.dart';

Future<void> showClientFormSheet(BuildContext context, {Client? existing}) {
  return showFlowlySheet(
    context: context,
    builder: (_) => _ClientFormSheet(existing: existing),
  );
}

class ClientsSection extends ConsumerWidget {
  const ClientsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clients = ref.watch(clientsProvider).value ?? const <Client>[];
    final projects = ref.watch(projectsProvider).value ?? const <Project>[];
    final payments =
        ref.watch(paymentsProvider).value ?? const <ProjectPayment>[];

    final totalReceived = payments
        .where((p) => p.status == 'received')
        .fold<int>(0, (s, p) => s + p.amountPaise);
    final totalPending = payments
        .where((p) => p.status == 'pending')
        .fold<int>(0, (s, p) => s + p.amountPaise);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FlowlyCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Received', style: context.textStyles.bodySmall),
                    const SizedBox(height: 4),
                    Text(
                      CurrencyFormatter.formatPaise(totalReceived),
                      style: context.textStyles.titleLarge?.copyWith(
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppTokens.s12),
            Expanded(
              child: FlowlyCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pending', style: context.textStyles.bodySmall),
                    const SizedBox(height: 4),
                    Text(
                      CurrencyFormatter.formatPaise(totalPending),
                      style: context.textStyles.titleLarge?.copyWith(
                        color: AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.s16),
        FlowlySectionHeader(
          title: 'Clients & Projects',
          subtitle: '${clients.length} clients • ${projects.length} projects',
          actionLabel: '+ Client',
          onAction: () => showClientFormSheet(context),
        ),
        const SizedBox(height: AppTokens.s12),
        if (clients.isEmpty)
          FlowlyEmptyState(
            icon: Icons.groups_rounded,
            title: 'No clients yet',
            message:
                'Track clients, project deadlines, payments & share PDF invoices.',
            actionLabel: 'Add Client',
            onAction: () => showClientFormSheet(context),
            compact: true,
          )
        else
          ...clients.map((c) {
            final cProjects = projects.where((p) => p.clientId == c.id).toList();
            final cPayments = payments.where((p) => p.clientId == c.id).toList();
            final received = cPayments
                .where((p) => p.status == 'received')
                .fold<int>(0, (s, p) => s + p.amountPaise);
            final pending = cPayments
                .where((p) => p.status == 'pending')
                .fold<int>(0, (s, p) => s + p.amountPaise);

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FlowlyCard(
                onTap: () => showFlowlySheet(
                  context: context,
                  builder: (_) => _ClientDetailSheet(client: c),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        FlowlyAvatar(label: c.name, color: AppColors.primary),
                        const SizedBox(width: AppTokens.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.name, style: context.textStyles.titleSmall),
                              Text(
                                [
                                  if (c.company.isNotEmpty) c.company,
                                  '${cProjects.length} project${cProjects.length == 1 ? '' : 's'}',
                                ].join(' • '),
                                style: context.textStyles.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (c.phone.isNotEmpty)
                          IconButton(
                            onPressed: () => UrlService.dialPhone(c.phone),
                            icon: const Icon(Icons.call_outlined, size: 19),
                            tooltip: 'Call client',
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        FlowlyBadge(
                          label:
                              'Got ${CurrencyFormatter.formatPaise(received)}',
                          color: AppColors.success,
                        ),
                        if (pending > 0)
                          FlowlyBadge(
                            label:
                                'Due ${CurrencyFormatter.formatPaise(pending)}',
                            color: AppColors.warning,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _ClientFormSheet extends ConsumerStatefulWidget {
  const _ClientFormSheet({this.existing});

  final Client? existing;

  @override
  ConsumerState<_ClientFormSheet> createState() => _ClientFormSheetState();
}

class _ClientFormSheetState extends ConsumerState<_ClientFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _companyCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _gstCtrl;
  late final TextEditingController _addressCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _companyCtrl = TextEditingController(text: e?.company ?? '');
    _phoneCtrl = TextEditingController(text: e?.phone ?? '');
    _emailCtrl = TextEditingController(text: e?.email ?? '');
    _gstCtrl = TextEditingController(text: e?.gstNumber ?? '');
    _addressCtrl = TextEditingController(text: e?.address ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _companyCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _gstCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      if (widget.existing == null) {
        await db.addClient(
          ClientsCompanion.insert(
            name: _nameCtrl.text.trim(),
            company: Value(_companyCtrl.text.trim()),
            phone: Value(_phoneCtrl.text.trim()),
            email: Value(_emailCtrl.text.trim()),
            gstNumber: Value(_gstCtrl.text.trim()),
            address: Value(_addressCtrl.text.trim()),
          ),
        );
      } else {
        await db.updateClientById(
          widget.existing!.id,
          ClientsCompanion(
            name: Value(_nameCtrl.text.trim()),
            company: Value(_companyCtrl.text.trim()),
            phone: Value(_phoneCtrl.text.trim()),
            email: Value(_emailCtrl.text.trim()),
            gstNumber: Value(_gstCtrl.text.trim()),
            address: Value(_addressCtrl.text.trim()),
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
    return FlowlySheetContainer(
      title: widget.existing == null ? 'New Client' : 'Edit Client',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FlowlyTextField(
              controller: _nameCtrl,
              label: 'Contact name',
              validator: (v) => Validators.requiredText(v, label: 'Name'),
              autofocus: widget.existing == null,
            ),
            const SizedBox(height: AppTokens.s12),
            FlowlyTextField(controller: _companyCtrl, label: 'Company'),
            const SizedBox(height: AppTokens.s12),
            FlowlyTextField(
              controller: _phoneCtrl,
              label: 'Phone',
              keyboardType: TextInputType.phone,
              validator: Validators.phoneOptional,
            ),
            const SizedBox(height: AppTokens.s12),
            FlowlyTextField(
              controller: _emailCtrl,
              label: 'Email',
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: AppTokens.s12),
            FlowlyTextField(controller: _gstCtrl, label: 'GSTIN (optional)'),
            const SizedBox(height: AppTokens.s12),
            FlowlyTextField(
              controller: _addressCtrl,
              label: 'Billing address',
              maxLines: 2,
            ),
            const SizedBox(height: AppTokens.s24),
            FlowlyButton(
              label: widget.existing == null ? 'Add Client' : 'Save Client',
              onPressed: _save,
              isLoading: _saving,
            ),
          ],
        ),
      ),
    );
  }
}

class _ClientDetailSheet extends ConsumerWidget {
  const _ClientDetailSheet({required this.client});

  final Client client;

  Future<void> _addProject(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    final budgetCtrl = TextEditingController();
    var status = 'active';
    DateTime? deadline;

    await showFlowlySheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => FlowlySheetContainer(
          title: 'New Project',
          subtitle: 'For ${client.name}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FlowlyTextField(
                controller: nameCtrl,
                label: 'Project name',
                hint: 'e.g. Shopify Store Setup',
                autofocus: true,
              ),
              const SizedBox(height: AppTokens.s12),
              FlowlyTextField(
                controller: budgetCtrl,
                label: 'Budget (₹)',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppTokens.s12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in const [
                    ('planned', 'Planned'),
                    ('active', 'Active'),
                    ('on_hold', 'On Hold'),
                    ('completed', 'Completed'),
                  ])
                    FlowlyChip(
                      label: s.$2,
                      compact: true,
                      selected: status == s.$1,
                      onTap: () => setModalState(() => status = s.$1),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.s12),
              FlowlyChip(
                icon: Icons.event_rounded,
                label: deadline != null
                    ? 'Deadline: ${FlowlyDateUtils.friendlyDate(deadline!)}'
                    : 'Set deadline',
                selected: deadline != null,
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: DateTime.now().add(const Duration(days: 14)),
                    firstDate: DateTime.now().subtract(const Duration(days: 30)),
                    lastDate: DateTime.now().add(const Duration(days: 730)),
                  );
                  if (picked != null) {
                    setModalState(() => deadline = picked);
                  }
                },
              ),
              const SizedBox(height: AppTokens.s20),
              FlowlyButton(
                label: 'Create Project',
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  final budget =
                      CurrencyFormatter.parseToPaise(budgetCtrl.text) ?? 0;
                  await ref.read(databaseProvider).addProject(
                    ProjectsCompanion.insert(
                      clientId: client.id,
                      name: nameCtrl.text.trim(),
                      status: Value(status),
                      budgetPaise: Value(budget),
                      deadlineAt: Value(deadline),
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
    budgetCtrl.dispose();
  }

  Future<void> _addPayment(
    BuildContext context,
    WidgetRef ref,
    Project project,
  ) async {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    var status = 'pending';
    var mode = 'upi';

    await showFlowlySheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => FlowlySheetContainer(
          title: 'Log Payment',
          subtitle: project.name,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FlowlyTextField(
                controller: amountCtrl,
                label: 'Amount (₹)',
                keyboardType: TextInputType.number,
                autofocus: true,
              ),
              const SizedBox(height: AppTokens.s12),
              Wrap(
                spacing: 8,
                children: [
                  FlowlyChip(
                    label: 'Pending',
                    color: AppColors.warning,
                    selected: status == 'pending',
                    onTap: () => setModalState(() => status = 'pending'),
                  ),
                  FlowlyChip(
                    label: 'Received (syncs to Money)',
                    color: AppColors.success,
                    selected: status == 'received',
                    onTap: () => setModalState(() => status = 'received'),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.s12),
              Wrap(
                spacing: 8,
                children: [
                  for (final m in const ['upi', 'cash', 'card', 'bank'])
                    FlowlyChip(
                      label: m.toUpperCase(),
                      compact: true,
                      selected: mode == m,
                      onTap: () => setModalState(() => mode = m),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.s12),
              FlowlyTextField(controller: noteCtrl, label: 'Note (e.g. Advance)'),
              const SizedBox(height: AppTokens.s20),
              FlowlyButton(
                label: 'Save Payment',
                onPressed: () async {
                  final paise = CurrencyFormatter.parseToPaise(amountCtrl.text);
                  if (paise == null || paise <= 0) return;
                  await ref.read(databaseProvider).addPayment(
                    ProjectPaymentsCompanion.insert(
                      clientId: client.id,
                      projectId: project.id,
                      amountPaise: paise,
                      status: Value(status),
                      paymentMode: Value(mode),
                      paidAt: Value(status == 'received' ? DateTime.now() : null),
                      notes: Value(noteCtrl.text.trim()),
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
    amountCtrl.dispose();
    noteCtrl.dispose();
  }

  Future<void> _createAndShareInvoice(
    BuildContext context,
    WidgetRef ref,
    Project? project,
  ) async {
    final descCtrl = TextEditingController(
      text: project?.name ?? 'Design & Development Services',
    );
    final rateCtrl = TextEditingController(
      text: project != null && project.budgetPaise > 0
          ? CurrencyFormatter.formatRupeesPlain(project.budgetPaise)
          : '',
    );
    final qtyCtrl = TextEditingController(text: '1');
    final notesCtrl = TextEditingController(
      text: 'Thank you for your business!',
    );
    var includeGst = false;
    var gstPct = 18.0;
    var generating = false;

    await showFlowlySheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => FlowlySheetContainer(
          title: 'Generate PDF Invoice',
          subtitle: 'Bill to ${client.name}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FlowlyTextField(controller: descCtrl, label: 'Item description'),
              const SizedBox(height: AppTokens.s12),
              Row(
                children: [
                  Expanded(
                    child: FlowlyTextField(
                      controller: qtyCtrl,
                      label: 'Qty',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FlowlyTextField(
                      controller: rateCtrl,
                      label: 'Rate (₹)',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.s12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Include GST (18%)'),
                value: includeGst,
                onChanged: (v) => setModalState(() => includeGst = v),
              ),
              if (includeGst)
                Wrap(
                  spacing: 8,
                  children: [
                    for (final g in const [5.0, 12.0, 18.0, 28.0])
                      FlowlyChip(
                        label: '${g.round()}%',
                        compact: true,
                        selected: gstPct == g,
                        onTap: () => setModalState(() => gstPct = g),
                      ),
                  ],
                ),
              const SizedBox(height: AppTokens.s12),
              FlowlyTextField(controller: notesCtrl, label: 'Invoice notes'),
              const SizedBox(height: AppTokens.s20),
              FlowlyButton(
                label: 'Generate & Share PDF',
                icon: Icons.picture_as_pdf_rounded,
                isLoading: generating,
                onPressed: () async {
                  final ratePaise = CurrencyFormatter.parseToPaise(
                    rateCtrl.text,
                  );
                  final qty = int.tryParse(qtyCtrl.text.trim()) ?? 1;
                  if (ratePaise == null || ratePaise <= 0 || qty <= 0) {
                    showFlowlyMessage(
                      ctx,
                      'Enter valid quantity and rate',
                      isError: true,
                    );
                    return;
                  }
                  setModalState(() => generating = true);
                  try {
                    final db = ref.read(databaseProvider);
                    final settings = await db.getSettingsMap();
                    final invNum = await db.generateNextInvoiceNumber();
                    final effectiveTax = includeGst ? gstPct : 0.0;
                    final item = InvoiceLineItem(
                      description: descCtrl.text.trim().isNotEmpty
                          ? descCtrl.text.trim()
                          : 'Services',
                      qty: qty,
                      ratePaise: ratePaise,
                    );
                    final file = await InvoicePdfService(
                      ref.read(fileStorageProvider),
                    ).generateInvoicePdf(
                      invoiceNumber: invNum,
                      issuedAt: DateTime.now(),
                      dueAt: DateTime.now().add(const Duration(days: 7)),
                      businessSettings: settings,
                      client: client,
                      project: project,
                      items: [item],
                      taxPercent: effectiveTax,
                      notes: notesCtrl.text.trim(),
                    );
                    final subtotal = item.totalPaise;
                    final taxPaise = (subtotal * effectiveTax / 100).round();
                    await db.addInvoice(
                      InvoicesCompanion.insert(
                        invoiceNumber: invNum,
                        clientId: Value(client.id),
                        projectId: Value(project?.id),
                        subtotalPaise: subtotal,
                        taxPercent: Value(effectiveTax),
                        taxPaise: Value(taxPaise),
                        totalPaise: subtotal + taxPaise,
                        issuedAt: DateTime.now(),
                        dueAt: Value(DateTime.now().add(const Duration(days: 7))),
                        lineItemsJson: Value(
                          jsonEncode([
                            {
                              'description': item.description,
                              'qty': item.qty,
                              'ratePaise': item.ratePaise,
                            },
                          ]),
                        ),
                        notes: Value(notesCtrl.text.trim()),
                        pdfPath: Value(file.path),
                      ),
                    );
                    await SharePlus.instance.share(
                      ShareParams(
                        files: [XFile(file.path)],
                        subject: 'Invoice $invNum',
                        text: 'Hi ${client.name}, please find invoice $invNum attached.',
                      ),
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  } finally {
                    if (ctx.mounted) setModalState(() => generating = false);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
    descCtrl.dispose();
    rateCtrl.dispose();
    qtyCtrl.dispose();
    notesCtrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = (ref.watch(projectsProvider).value ?? const <Project>[])
        .where((p) => p.clientId == client.id)
        .toList();
    final payments =
        (ref.watch(paymentsProvider).value ?? const <ProjectPayment>[])
            .where((p) => p.clientId == client.id)
            .toList();

    return FlowlySheetContainer(
      title: client.name,
      subtitle: client.company.isNotEmpty ? client.company : client.phone,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: () {
              Navigator.of(context).pop();
              showClientFormSheet(context, existing: client);
            },
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            onPressed: () async {
              await ref.read(databaseProvider).deleteClientById(client.id);
              if (context.mounted) Navigator.of(context).pop();
            },
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.danger,
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FlowlyChip(
                icon: Icons.add_rounded,
                label: 'New Project',
                selected: true,
                onTap: () => _addProject(context, ref),
              ),
              FlowlyChip(
                icon: Icons.picture_as_pdf_rounded,
                label: 'PDF Invoice',
                color: AppColors.accent,
                selected: true,
                onTap: () => _createAndShareInvoice(
                  context,
                  ref,
                  projects.isNotEmpty ? projects.first : null,
                ),
              ),
              if (client.phone.isNotEmpty)
                FlowlyChip(
                  icon: Icons.call_rounded,
                  label: 'Call',
                  onTap: () => UrlService.dialPhone(client.phone),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.s20),
          Text('Projects', style: context.textStyles.titleSmall),
          const SizedBox(height: AppTokens.s8),
          if (projects.isEmpty)
            Text(
              'No projects yet. Tap "New Project" above.',
              style: context.textStyles.bodySmall,
            )
          else
            ...projects.map((proj) {
              final pPays = payments
                  .where((p) => p.projectId == proj.id)
                  .toList();
              final got = pPays
                  .where((p) => p.status == 'received')
                  .fold<int>(0, (s, p) => s + p.amountPaise);
              final due = pPays
                  .where((p) => p.status == 'pending')
                  .fold<int>(0, (s, p) => s + p.amountPaise);

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: FlowlyCard(
                  elevated: true,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              proj.name,
                              style: context.textStyles.titleSmall,
                            ),
                          ),
                          FlowlyBadge(
                            label: proj.status.replaceAll('_', ' '),
                            color: proj.status == 'completed'
                                ? AppColors.success
                                : AppColors.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Budget: ${CurrencyFormatter.formatPaise(proj.budgetPaise)}'
                        '${proj.deadlineAt != null ? ' • Due ${FlowlyDateUtils.friendlyDate(proj.deadlineAt!)}' : ''}',
                        style: context.textStyles.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          FlowlyBadge(
                            label: 'Got ${CurrencyFormatter.formatPaise(got)}',
                            color: AppColors.success,
                          ),
                          if (due > 0)
                            FlowlyBadge(
                              label: 'Pending ${CurrencyFormatter.formatPaise(due)}',
                              color: AppColors.warning,
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          FlowlyChip(
                            label: '+ Payment',
                            compact: true,
                            onTap: () => _addPayment(context, ref, proj),
                          ),
                          FlowlyChip(
                            label: 'Invoice',
                            icon: Icons.picture_as_pdf_rounded,
                            compact: true,
                            onTap: () =>
                                _createAndShareInvoice(context, ref, proj),
                          ),
                        ],
                      ),
                      if (pPays.isNotEmpty) ...[
                        const Divider(height: 18),
                        ...pPays.map(
                          (pay) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                Icon(
                                  pay.status == 'received'
                                      ? Icons.check_circle_rounded
                                      : Icons.schedule_rounded,
                                  size: 16,
                                  color: pay.status == 'received'
                                      ? AppColors.success
                                      : AppColors.warning,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${CurrencyFormatter.formatPaise(pay.amountPaise)} • ${pay.notes.isNotEmpty ? pay.notes : pay.status}',
                                    style: context.textStyles.bodySmall,
                                  ),
                                ),
                                if (pay.status == 'pending')
                                  TextButton(
                                    onPressed: () => ref
                                        .read(databaseProvider)
                                        .markPaymentReceived(
                                          pay.id,
                                          paymentMode: pay.paymentMode,
                                        ),
                                    child: const Text('Mark Paid'),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
