import 'dart:io';

import 'package:drift/drift.dart' hide Column;
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/database/app_database.dart';
import '../../../core/services/file_storage_service.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/icon_mapper.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/flowly_avatar.dart';
import '../../../core/widgets/flowly_button.dart';
import '../../../core/widgets/flowly_card.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_segmented_tabs.dart';
import '../../../core/widgets/flowly_sheet.dart';
import '../../../core/widgets/flowly_swipe_tile.dart';
import '../../../core/widgets/flowly_text_field.dart';
import 'attachment_preview.dart';

Future<void> showTransactionFormSheet(
  BuildContext context, {
  Transaction? existing,
  String initialType = 'expense',
  int? initialAmountPaise,
  String initialNote = '',
  String initialMode = 'upi',
  DateTime? initialOccurredAt,
}) {
  return showFlowlySheet(
    context: context,
    builder: (_) => TransactionFormSheet(
      existing: existing,
      initialType: initialType,
      initialAmountPaise: initialAmountPaise,
      initialNote: initialNote,
      initialMode: initialMode,
      initialOccurredAt: initialOccurredAt,
    ),
  );
}

class TransactionFormSheet extends ConsumerStatefulWidget {
  const TransactionFormSheet({
    super.key,
    this.existing,
    this.initialType = 'expense',
    this.initialAmountPaise,
    this.initialNote = '',
    this.initialMode = 'upi',
    this.initialOccurredAt,
  });

  final Transaction? existing;
  final String initialType;
  final int? initialAmountPaise;
  final String initialNote;
  final String initialMode;
  final DateTime? initialOccurredAt;

  @override
  ConsumerState<TransactionFormSheet> createState() =>
      _TransactionFormSheetState();
}

class _TransactionFormSheetState extends ConsumerState<TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;

  late String _type;
  late String _paymentMode;
  int? _categoryId;
  late DateTime _occurredAt;
  String? _billPhotoPath;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? widget.initialType;
    _paymentMode = e?.paymentMode ?? widget.initialMode;
    _categoryId = e?.categoryId;
    _occurredAt = e?.occurredAt ?? widget.initialOccurredAt ?? DateTime.now();
    _billPhotoPath = e?.billPhotoPath;
    _amountCtrl = TextEditingController(
      text: e != null
          ? CurrencyFormatter.formatRupeesPlain(e.amountPaise)
          : widget.initialAmountPaise != null
          ? CurrencyFormatter.formatRupeesPlain(widget.initialAmountPaise!)
          : '',
    );
    _noteCtrl = TextEditingController(text: e?.note ?? widget.initialNote);
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source, imageQuality: 78);
      if (picked == null) return;
      final saved = await ref
          .read(fileStorageProvider)
          .copyBillPhoto(picked.path);
      if (mounted) setState(() => _billPhotoPath = saved);
    } catch (_) {
      if (mounted) {
        showFlowlyMessage(context, 'Could not pick photo', isError: true);
      }
    }
  }

  Future<void> _pickFile() async {
    try {
      final files = await FilePicker.pickFiles(
        dialogTitle: 'Attach bill or file',
        type: FileType.any,
      );
      if (files.isEmpty) return;
      final picked = files.first;
      if (picked.path == null || picked.path!.isEmpty) {
        if (mounted) {
          showFlowlyMessage(
            context,
            'Selected file could not be read',
            isError: true,
          );
        }
        return;
      }
      final saved = await ref
          .read(fileStorageProvider)
          .copyAttachment(picked.path!, originalName: picked.name);
      if (mounted) setState(() => _billPhotoPath = saved);
    } catch (_) {
      if (mounted) {
        showFlowlyMessage(context, 'Could not pick file', isError: true);
      }
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 1),
    );
    if (date == null || !mounted) return;
    setState(() {
      _occurredAt = DateTime(
        date.year,
        date.month,
        date.day,
        _occurredAt.hour,
        _occurredAt.minute,
      );
    });
  }

  Future<void> _checkBudgetAlerts(DateTime dt) async {
    final db = ref.read(databaseProvider);
    final notifs = ref.read(notificationServiceProvider);
    final settings = await db.getSettingsMap();
    final budgetPaise =
        int.tryParse(settings['monthly_budget_paise'] ?? '') ?? 0;
    if (budgetPaise <= 0) return;

    final monthKey = FlowlyDateUtils.monthKey(dt);
    final start = FlowlyDateUtils.startOfMonth(dt);
    final end = FlowlyDateUtils.endOfMonth(dt);
    final txns = await db.select(db.transactions).get();
    final monthExpense = txns
        .where(
          (t) =>
              t.type == 'expense' &&
              !t.occurredAt.isBefore(start) &&
              !t.occurredAt.isAfter(end),
        )
        .fold<int>(0, (sum, t) => sum + t.amountPaise);
    final ratio = monthExpense / budgetPaise;
    if (ratio >= 1.0 && settings['budget_alert_100_month'] != monthKey) {
      await db.setSetting('budget_alert_100_month', monthKey);
      await notifs.showBudgetAlert(
        title: 'Monthly budget exceeded!',
        body:
            'Spent ${CurrencyFormatter.formatPaise(monthExpense)} of ${CurrencyFormatter.formatPaise(budgetPaise)}.',
      );
    } else if (ratio >= 0.8 && settings['budget_alert_80_month'] != monthKey) {
      await db.setSetting('budget_alert_80_month', monthKey);
      await notifs.showBudgetAlert(
        title: '80% of monthly budget used',
        body:
            'Spent ${CurrencyFormatter.formatPaise(monthExpense)} of ${CurrencyFormatter.formatPaise(budgetPaise)}.',
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final paise = CurrencyFormatter.parseToPaise(_amountCtrl.text);
    if (paise == null || paise <= 0) {
      showFlowlyMessage(context, 'Enter a valid amount', isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      if (widget.existing == null) {
        await db.addTransaction(
          TransactionsCompanion.insert(
            type: _type,
            amountPaise: paise,
            categoryId: Value(_categoryId),
            paymentMode: Value(_paymentMode),
            note: Value(_noteCtrl.text.trim()),
            billPhotoPath: Value(_billPhotoPath),
            occurredAt: _occurredAt,
          ),
        );
      } else {
        await db.updateTransactionById(
          widget.existing!.id,
          TransactionsCompanion(
            type: Value(_type),
            amountPaise: Value(paise),
            categoryId: Value(_categoryId),
            paymentMode: Value(_paymentMode),
            note: Value(_noteCtrl.text.trim()),
            billPhotoPath: Value(_billPhotoPath),
            occurredAt: Value(_occurredAt),
          ),
        );
      }
      if (_type == 'expense') {
        await _checkBudgetAlerts(_occurredAt);
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allCats = ref.watch(categoriesProvider).value ?? const <Category>[];
    final cats = allCats.where((c) => c.type == _type).toList();
    if (_categoryId == null && cats.isNotEmpty) {
      _categoryId = cats.first.id;
    } else if (_categoryId != null &&
        cats.isNotEmpty &&
        !cats.any((c) => c.id == _categoryId)) {
      _categoryId = cats.first.id;
    }

    return FlowlySheetContainer(
      title: widget.existing == null ? 'Add Entry' : 'Edit Entry',
      subtitle: 'Track expenses & income with bills & files',
      trailing: widget.existing != null
          ? IconButton(
              onPressed: () async {
                await ref
                    .read(databaseProvider)
                    .deleteTransactionById(widget.existing!.id);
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
            FlowlySegmentedTabs<String>(
              selected: _type,
              onChanged: (v) => setState(() => _type = v),
              items: const [
                FlowlySegmentItem(
                  value: 'expense',
                  label: 'Expense',
                  icon: Icons.south_west_rounded,
                ),
                FlowlySegmentItem(
                  value: 'income',
                  label: 'Income',
                  icon: Icons.north_east_rounded,
                ),
              ],
            ),
            const SizedBox(height: AppTokens.s16),
            FlowlyTextField(
              controller: _amountCtrl,
              label: 'Amount (₹)',
              hint: 'e.g. 250',
              prefixIcon: Icons.currency_rupee_rounded,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,kK]')),
              ],
              validator: Validators.positiveAmount,
              autofocus: widget.existing == null,
            ),
            const SizedBox(height: AppTokens.s16),
            Text('Payment mode', style: context.textStyles.labelMedium),
            const SizedBox(height: AppTokens.s8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in const [
                  ('upi', 'UPI', Icons.qr_code_2_rounded),
                  ('cash', 'Cash', Icons.payments_outlined),
                  ('card', 'Card', Icons.credit_card_rounded),
                  ('bank', 'Bank', Icons.account_balance_rounded),
                ])
                  FlowlyChip(
                    label: m.$2,
                    icon: m.$3,
                    selected: _paymentMode == m.$1,
                    onTap: () => setState(() => _paymentMode = m.$1),
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.s16),
            Text('Category', style: context.textStyles.labelMedium),
            const SizedBox(height: AppTokens.s8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: cats.map((c) {
                final color = AppColors.fromHex(c.colorHex);
                return FlowlyChip(
                  label: c.name,
                  icon: IconMapper.fromName(c.iconName),
                  color: color,
                  compact: true,
                  selected: _categoryId == c.id,
                  onTap: () => setState(() => _categoryId = c.id),
                );
              }).toList(),
            ),
            const SizedBox(height: AppTokens.s16),
            FlowlyTextField(
              controller: _noteCtrl,
              label: 'Note',
              hint: _type == 'expense'
                  ? 'e.g. Chai with Rahul'
                  : 'e.g. Website advance',
              maxLines: 2,
            ),
            const SizedBox(height: AppTokens.s16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FlowlyChip(
                  icon: Icons.calendar_today_rounded,
                  label: FlowlyDateUtils.friendlyDate(_occurredAt),
                  selected: true,
                  onTap: _pickDate,
                ),
                FlowlyChip(
                  icon: Icons.camera_alt_rounded,
                  label: 'Camera',
                  onTap: () => _pickPhoto(ImageSource.camera),
                ),
                FlowlyChip(
                  icon: Icons.photo_library_rounded,
                  label: 'Bill Photo',
                  onTap: () => _pickPhoto(ImageSource.gallery),
                ),
                FlowlyChip(
                  icon: Icons.attach_file_rounded,
                  label: 'File',
                  color: AppColors.accent,
                  onTap: _pickFile,
                ),
              ],
            ),
            if (_billPhotoPath != null) ...[
              const SizedBox(height: AppTokens.s12),
              if (FileStorageService.isImagePath(_billPhotoPath!))
                Stack(
                  children: [
                    GestureDetector(
                      onTap: () =>
                          showAttachmentPreviewDialog(context, _billPhotoPath!),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(
                          File(_billPhotoPath!),
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            height: 80,
                            color: context.cardElevatedColor,
                            alignment: Alignment.center,
                            child: const Text('Bill image missing'),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: IconButton.filled(
                        onPressed: () => setState(() => _billPhotoPath = null),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ),
                  ],
                )
              else
                FlowlyCard(
                  elevated: true,
                  padding: const EdgeInsets.all(12),
                  onTap: () =>
                      showAttachmentPreviewDialog(context, _billPhotoPath!),
                  child: Row(
                    children: [
                      FlowlyIconBox(
                        icon: attachmentIconForPath(_billPhotoPath!),
                        color: attachmentColorForPath(_billPhotoPath!),
                      ),
                      const SizedBox(width: AppTokens.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              FileStorageService.displayName(_billPhotoPath!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textStyles.titleSmall,
                            ),
                            Text(
                              attachmentSizeLabel(_billPhotoPath!),
                              style: context.textStyles.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => shareAttachment(_billPhotoPath!),
                        icon: const Icon(
                          Icons.open_in_new_rounded,
                          size: 18,
                          color: AppColors.accent,
                        ),
                        tooltip: 'Open / Share',
                      ),
                      IconButton(
                        onPressed: () => setState(() => _billPhotoPath = null),
                        icon: const Icon(Icons.close_rounded, size: 18),
                        tooltip: 'Remove attachment',
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: AppTokens.s24),
            FlowlyButton(
              label: _type == 'expense' ? 'Save Expense' : 'Save Income',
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
