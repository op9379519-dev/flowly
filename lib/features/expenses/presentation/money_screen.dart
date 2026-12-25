import 'dart:io';

import 'package:drift/drift.dart' hide Column;
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/icon_mapper.dart';
import '../../../core/widgets/flowly_avatar.dart';
import '../../../core/widgets/flowly_button.dart';
import '../../../core/widgets/flowly_card.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_empty_state.dart';
import '../../../core/widgets/flowly_section_header.dart';
import '../../../core/widgets/flowly_segmented_tabs.dart';
import '../../../core/widgets/flowly_sheet.dart';
import '../../../core/widgets/flowly_swipe_tile.dart';
import '../../../core/widgets/flowly_text_field.dart';
import '../../clients/data/invoice_pdf_service.dart';
import '../../settings/data/csv_export_service.dart';
import 'transaction_form_sheet.dart';

class MoneyScreen extends ConsumerStatefulWidget {
  const MoneyScreen({super.key});

  @override
  ConsumerState<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends ConsumerState<MoneyScreen> {
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  int _tab = 0; // 0 Entries, 1 Charts, 2 Budgets
  String _typeFilter = 'all';
  bool _exporting = false;

  void _shiftMonth(int delta) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + delta,
      );
    });
  }

  Future<void> _exportMonthlyPdf(
    List<Transaction> monthTxns,
    Map<int, Category> catMap,
    int budgetPaise,
    int incomeTargetPaise,
  ) async {
    setState(() => _exporting = true);
    try {
      final storage = ref.read(fileStorageProvider);
      final file = await InvoicePdfService(storage).generateMonthlyMoneyReport(
        month: _selectedMonth,
        transactions: monthTxns,
        categoryById: catMap,
        budgetPaise: budgetPaise,
        incomeTargetPaise: incomeTargetPaise,
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject:
              'Flowly Report - ${FlowlyDateUtils.formatMonthLabel(_selectedMonth)}',
        ),
      );
    } catch (e) {
      if (mounted) {
        showFlowlyMessage(context, 'Report export failed: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _exportCsv() async {
    setState(() => _exporting = true);
    try {
      final service = CsvExportService(
        ref.read(databaseProvider),
        ref.read(fileStorageProvider),
      );
      final file = await service.exportTransactionsCsv();
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], subject: 'Flowly Money CSV'),
      );
    } catch (e) {
      if (mounted) {
        showFlowlyMessage(context, 'CSV export failed: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _editMonthlyTargets(int budgetPaise, int incomeTargetPaise) async {
    final budgetCtrl = TextEditingController(
      text: CurrencyFormatter.formatRupeesPlain(budgetPaise),
    );
    final goalCtrl = TextEditingController(
      text: CurrencyFormatter.formatRupeesPlain(incomeTargetPaise),
    );
    await showFlowlySheet(
      context: context,
      builder: (ctx) => FlowlySheetContainer(
        title: 'Monthly Budget & Goal',
        subtitle: 'Alerts trigger automatically at 80% & 100%',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FlowlyTextField(
              controller: budgetCtrl,
              label: 'Monthly expense budget (₹)',
              prefixIcon: Icons.currency_rupee_rounded,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppTokens.s16),
            FlowlyTextField(
              controller: goalCtrl,
              label: 'Monthly income target (₹)',
              prefixIcon: Icons.flag_rounded,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppTokens.s24),
            FlowlyButton(
              label: 'Save Targets',
              onPressed: () async {
                final db = ref.read(databaseProvider);
                final b = CurrencyFormatter.parseToPaise(budgetCtrl.text);
                final g = CurrencyFormatter.parseToPaise(goalCtrl.text);
                if (b != null && b >= 0) {
                  await db.setSetting('monthly_budget_paise', b.toString());
                }
                if (g != null && g >= 0) {
                  await db.setSetting(
                    'monthly_income_target_paise',
                    g.toString(),
                  );
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );
    budgetCtrl.dispose();
    goalCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final txns = ref.watch(transactionsProvider).value ?? const <Transaction>[];
    final cats = ref.watch(categoriesProvider).value ?? const <Category>[];
    final catMap = {for (final c in cats) c.id: c};
    final settings = ref.watch(settingsMapProvider).value ?? const {};
    final budgetPaise =
        int.tryParse(settings['monthly_budget_paise'] ?? '') ?? 2500000;
    final incomeTargetPaise =
        int.tryParse(settings['monthly_income_target_paise'] ?? '') ?? 10000000;

    final start = FlowlyDateUtils.startOfMonth(_selectedMonth);
    final end = FlowlyDateUtils.endOfMonth(_selectedMonth);
    final monthTxns = txns
        .where(
          (t) => !t.occurredAt.isBefore(start) && !t.occurredAt.isAfter(end),
        )
        .toList();
    final filtered = _typeFilter == 'all'
        ? monthTxns
        : monthTxns.where((t) => t.type == _typeFilter).toList();

    final monthIncome = monthTxns
        .where((t) => t.type == 'income')
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final monthExpense = monthTxns
        .where((t) => t.type == 'expense')
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final net = monthIncome - monthExpense;
    final budgetRatio = budgetPaise > 0
        ? (monthExpense / budgetPaise).clamp(0.0, 1.5)
        : 0.0;
    final incomeRatio = incomeTargetPaise > 0
        ? (monthIncome / incomeTargetPaise).clamp(0.0, 1.5)
        : 0.0;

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
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Money', style: context.textStyles.displayMedium),
                      Text(
                        'Budgets, bills, charts & reports',
                        style: context.textStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: _exporting
                      ? null
                      : () => _exportMonthlyPdf(
                          monthTxns,
                          catMap,
                          budgetPaise,
                          incomeTargetPaise,
                        ),
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 20),
                  tooltip: 'Export Monthly PDF',
                ),
                const SizedBox(width: 6),
                IconButton.filledTonal(
                  onPressed: _exporting ? null : _exportCsv,
                  icon: const Icon(Icons.table_view_rounded, size: 20),
                  tooltip: 'Export CSV',
                ),
              ],
            ),
            const SizedBox(height: AppTokens.s12),
            // Month switcher
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: () => _shiftMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  FlowlyDateUtils.formatMonthLabel(_selectedMonth),
                  style: context.textStyles.titleMedium,
                ),
                IconButton(
                  onPressed: () => _shiftMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.s8),
            // Summary Hero Card
            FlowlyCard(
              gradient: AppColors.primaryGradient,
              padding: const EdgeInsets.all(AppTokens.s20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Net Cashflow',
                        style: context.textStyles.labelMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: () => _editMonthlyTargets(
                          budgetPaise,
                          incomeTargetPaise,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.tune_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Budget',
                                style: context.textStyles.labelSmall?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    CurrencyFormatter.formatPaise(net),
                    style: context.textStyles.displayLarge?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: AppTokens.s16),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroMetric(
                          label: 'Income',
                          value: CurrencyFormatter.formatPaise(monthIncome),
                          color: AppColors.accentSoft,
                          icon: Icons.north_east_rounded,
                        ),
                      ),
                      const SizedBox(width: AppTokens.s12),
                      Expanded(
                        child: _HeroMetric(
                          label: 'Expense',
                          value: CurrencyFormatter.formatPaise(monthExpense),
                          color: const Color(0xFFFFB2BE),
                          icon: Icons.south_west_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.s16),
                  _ProgressBarLabel(
                    label: 'Expense budget',
                    right:
                        '${(budgetRatio * 100).round()}% of ${CurrencyFormatter.formatPaise(budgetPaise)}',
                    progress: budgetRatio.clamp(0.0, 1.0),
                    barColor: budgetRatio >= 1.0
                        ? AppColors.danger
                        : budgetRatio >= 0.8
                        ? AppColors.warning
                        : AppColors.accentSoft,
                  ),
                  const SizedBox(height: 10),
                  _ProgressBarLabel(
                    label: 'Income goal',
                    right:
                        '${(incomeRatio * 100).round()}% of ${CurrencyFormatter.formatPaise(incomeTargetPaise)}',
                    progress: incomeRatio.clamp(0.0, 1.0),
                    barColor: Colors.white,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.s16),
            Row(
              children: [
                Expanded(
                  child: FlowlyButton(
                    label: 'Expense',
                    icon: Icons.remove_rounded,
                    variant: FlowlyButtonVariant.secondary,
                    height: 46,
                    onPressed: () =>
                        showTransactionFormSheet(context, initialType: 'expense'),
                  ),
                ),
                const SizedBox(width: AppTokens.s12),
                Expanded(
                  child: FlowlyButton(
                    label: 'Income',
                    icon: Icons.add_rounded,
                    height: 46,
                    onPressed: () =>
                        showTransactionFormSheet(context, initialType: 'income'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.s16),
            FlowlySegmentedTabs<int>(
              selected: _tab,
              onChanged: (v) => setState(() => _tab = v),
              items: const [
                FlowlySegmentItem(value: 0, label: 'Entries'),
                FlowlySegmentItem(value: 1, label: 'Charts'),
                FlowlySegmentItem(value: 2, label: 'Budgets'),
              ],
            ),
            const SizedBox(height: AppTokens.s16),
            if (_tab == 0) ...[
              Row(
                children: [
                  for (final f in const [
                    ('all', 'All'),
                    ('expense', 'Expenses'),
                    ('income', 'Income'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FlowlyChip(
                        label: f.$2,
                        compact: true,
                        selected: _typeFilter == f.$1,
                        onTap: () => setState(() => _typeFilter = f.$1),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.s12),
              if (filtered.isEmpty)
                FlowlyEmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'No entries this month',
                  message: 'Log an expense like "200 chai" or add client income.',
                  actionLabel: 'Add Entry',
                  onAction: () => showTransactionFormSheet(context),
                  compact: true,
                )
              else
                ...filtered.map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _TransactionTile(
                      txn: t,
                      category: catMap[t.categoryId],
                    ),
                  ),
                ),
            ] else if (_tab == 1) ...[
              _ChartsSection(
                selectedMonth: _selectedMonth,
                allTransactions: txns,
                monthTransactions: monthTxns,
                catMap: catMap,
              ),
            ] else ...[
              _BudgetsSection(
                monthKey: FlowlyDateUtils.monthKey(_selectedMonth),
                expenseCats: cats.where((c) => c.type == 'expense').toList(),
                monthTxns: monthTxns,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: context.textStyles.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.titleSmall?.copyWith(
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBarLabel extends StatelessWidget {
  const _ProgressBarLabel({
    required this.label,
    required this.right,
    required this.progress,
    required this.barColor,
  });

  final String label;
  final String right;
  final double progress;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: context.textStyles.labelSmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
            Text(
              right,
              style: context.textStyles.labelSmall?.copyWith(color: Colors.white),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }
}

class _TransactionTile extends ConsumerWidget {
  const _TransactionTile({required this.txn, this.category});

  final Transaction txn;
  final Category? category;

  void _previewBill(BuildContext context, String path) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.file(File(path), fit: BoxFit.contain),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isExpense = txn.type == 'expense';
    final catColor = category != null
        ? AppColors.fromHex(category!.colorHex)
        : (isExpense ? AppColors.danger : AppColors.success);

    return FlowlySwipeTile(
      tileKey: ValueKey('txn_${txn.id}'),
      onDelete: () async {
        final db = ref.read(databaseProvider);
        await db.deleteTransactionById(txn.id);
        if (context.mounted) {
          showUndoSnackBar(
            context,
            message: 'Deleted entry',
            onUndo: () {
              db.addTransaction(
                TransactionsCompanion.insert(
                  type: txn.type,
                  amountPaise: txn.amountPaise,
                  categoryId: Value(txn.categoryId),
                  paymentMode: Value(txn.paymentMode),
                  note: Value(txn.note),
                  billPhotoPath: Value(txn.billPhotoPath),
                  occurredAt: txn.occurredAt,
                ),
              );
            },
          );
        }
      },
      child: FlowlyCard(
        padding: const EdgeInsets.all(14),
        onTap: () => showTransactionFormSheet(context, existing: txn),
        child: Row(
          children: [
            FlowlyIconBox(
              icon: category != null
                  ? IconMapper.fromName(category!.iconName)
                  : (isExpense
                        ? Icons.south_west_rounded
                        : Icons.north_east_rounded),
              color: catColor,
            ),
            const SizedBox(width: AppTokens.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    txn.note.isNotEmpty
                        ? txn.note
                        : (category?.name ?? txn.type),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        '${category?.name ?? "Other"} • ${txn.paymentMode.toUpperCase()} • ${FlowlyDateUtils.friendlyDate(txn.occurredAt)}',
                        style: context.textStyles.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (txn.billPhotoPath != null)
              IconButton(
                onPressed: () => _previewBill(context, txn.billPhotoPath!),
                icon: const Icon(
                  Icons.receipt_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                tooltip: 'View bill photo',
              ),
            Text(
              '${isExpense ? "-" : "+"}${CurrencyFormatter.formatPaise(txn.amountPaise)}',
              style: context.textStyles.titleSmall?.copyWith(
                color: isExpense ? AppColors.danger : AppColors.success,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartsSection extends StatelessWidget {
  const _ChartsSection({
    required this.selectedMonth,
    required this.allTransactions,
    required this.monthTransactions,
    required this.catMap,
  });

  final DateTime selectedMonth;
  final List<Transaction> allTransactions;
  final List<Transaction> monthTransactions;
  final Map<int, Category> catMap;

  @override
  Widget build(BuildContext context) {
    final byCat = <int, int>{};
    for (final t in monthTransactions.where((t) => t.type == 'expense')) {
      final key = t.categoryId ?? -1;
      byCat[key] = (byCat[key] ?? 0) + t.amountPaise;
    }
    final totalExp = byCat.values.fold<int>(0, (s, v) => s + v);
    final catEntries = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Last 6 months bar chart data
    final months = List.generate(
      6,
      (i) => DateTime(selectedMonth.year, selectedMonth.month - (5 - i)),
    );
    double maxVal = 1000;
    final barGroups = <BarChartGroupData>[];
    for (var i = 0; i < months.length; i++) {
      final m = months[i];
      final s = FlowlyDateUtils.startOfMonth(m);
      final e = FlowlyDateUtils.endOfMonth(m);
      final mTx = allTransactions.where(
        (t) => !t.occurredAt.isBefore(s) && !t.occurredAt.isAfter(e),
      );
      final inc = mTx
          .where((t) => t.type == 'income')
          .fold<int>(0, (a, b) => a + b.amountPaise) / 100.0;
      final exp = mTx
          .where((t) => t.type == 'expense')
          .fold<int>(0, (a, b) => a + b.amountPaise) / 100.0;
      if (inc > maxVal) maxVal = inc;
      if (exp > maxVal) maxVal = exp;
      barGroups.add(
        BarChartGroupData(
          x: i,
          barsSpace: 4,
          barRods: [
            BarChartRodData(
              toY: inc,
              color: AppColors.accent,
              width: 10,
              borderRadius: BorderRadius.circular(4),
            ),
            BarChartRodData(
              toY: exp,
              color: AppColors.primary,
              width: 10,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FlowlyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FlowlySectionHeader(
                title: 'Expenses by Category',
                subtitle: 'Selected month breakdown',
              ),
              const SizedBox(height: AppTokens.s16),
              if (catEntries.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: Text('No expense data yet')),
                )
              else ...[
                SizedBox(
                  height: 200,
                  child: PieChart(
                    PieChartData(
                      centerSpaceRadius: 52,
                      sectionsSpace: 3,
                      sections: catEntries.map((e) {
                        final cat = catMap[e.key];
                        final pct = totalExp > 0 ? e.value * 100 / totalExp : 0;
                        return PieChartSectionData(
                          value: e.value.toDouble(),
                          color: cat != null
                              ? AppColors.fromHex(cat.colorHex)
                              : AppColors.primary,
                          radius: 36,
                          title: pct >= 8 ? '${pct.round()}%' : '',
                          titleStyle: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.s12),
                ...catEntries.map((e) {
                  final cat = catMap[e.key];
                  final col = cat != null
                      ? AppColors.fromHex(cat.colorHex)
                      : AppColors.primary;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: col,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(cat?.name ?? 'Other')),
                        Text(
                          CurrencyFormatter.formatPaise(e.value),
                          style: context.textStyles.titleSmall,
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppTokens.s16),
        FlowlyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FlowlySectionHeader(
                title: '6-Month Trend',
                subtitle: 'Income (teal) vs Expense (purple)',
              ),
              const SizedBox(height: AppTokens.s16),
              SizedBox(
                height: 210,
                child: BarChart(
                  BarChartData(
                    maxY: maxVal * 1.2,
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: context.borderColor,
                        strokeWidth: 0.7,
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      leftTitles: const AxisTitles(),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (v, _) {
                            final idx = v.toInt();
                            if (idx < 0 || idx >= months.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                FlowlyDateUtils.formatShortMonth(months[idx]),
                                style: context.textStyles.labelSmall,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: barGroups,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BudgetsSection extends ConsumerWidget {
  const _BudgetsSection({
    required this.monthKey,
    required this.expenseCats,
    required this.monthTxns,
  });

  final String monthKey;
  final List<Category> expenseCats;
  final List<Transaction> monthTxns;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.read(databaseProvider);
    return StreamBuilder<List<CategoryBudget>>(
      stream: db.watchBudgetsForMonth(monthKey),
      builder: (context, snap) {
        final limits = {
          for (final b in snap.data ?? const <CategoryBudget>[])
            b.categoryId: b.limitPaise,
        };
        return Column(
          children: expenseCats.map((cat) {
            final spent = monthTxns
                .where((t) => t.type == 'expense' && t.categoryId == cat.id)
                .fold<int>(0, (s, t) => s + t.amountPaise);
            final limit = limits[cat.id] ?? 0;
            final ratio = limit > 0 ? (spent / limit).clamp(0.0, 1.0) : 0.0;
            final color = AppColors.fromHex(cat.colorHex);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FlowlyCard(
                onTap: () async {
                  final ctrl = TextEditingController(
                    text: limit > 0
                        ? CurrencyFormatter.formatRupeesPlain(limit)
                        : '',
                  );
                  await showFlowlySheet(
                    context: context,
                    builder: (ctx) => FlowlySheetContainer(
                      title: '${cat.name} Budget',
                      subtitle: 'Set monthly limit for $monthKey',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FlowlyTextField(
                            controller: ctrl,
                            label: 'Monthly limit (₹)',
                            keyboardType: TextInputType.number,
                            autofocus: true,
                          ),
                          const SizedBox(height: AppTokens.s20),
                          FlowlyButton(
                            label: 'Save Limit',
                            onPressed: () async {
                              final p = CurrencyFormatter.parseToPaise(
                                ctrl.text,
                              );
                              if (p != null && p >= 0) {
                                await db.upsertCategoryBudget(
                                  categoryId: cat.id,
                                  monthKey: monthKey,
                                  limitPaise: p,
                                );
                              }
                              if (ctx.mounted) Navigator.of(ctx).pop();
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                  ctrl.dispose();
                },
                child: Column(
                  children: [
                    Row(
                      children: [
                        FlowlyIconBox(
                          icon: IconMapper.fromName(cat.iconName),
                          color: color,
                          size: 36,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(cat.name, style: context.textStyles.titleSmall),
                              Text(
                                limit > 0
                                    ? '${CurrencyFormatter.formatPaise(spent)} / ${CurrencyFormatter.formatPaise(limit)}'
                                    : '${CurrencyFormatter.formatPaise(spent)} spent • Tap to set cap',
                                style: context.textStyles.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (limit > 0 && spent > limit)
                          const FlowlyBadge(
                            label: 'Over',
                            color: AppColors.danger,
                          ),
                      ],
                    ),
                    if (limit > 0) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 6,
                          backgroundColor: context.borderColor,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            spent >= limit
                                ? AppColors.danger
                                : ratio >= 0.8
                                ? AppColors.warning
                                : color,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
