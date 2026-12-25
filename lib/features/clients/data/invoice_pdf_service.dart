import 'dart:io';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/database/app_database.dart';
import '../../../core/services/file_storage_service.dart';
import '../../../core/utils/currency_formatter.dart';

class InvoiceLineItem {
  const InvoiceLineItem({
    required this.description,
    required this.qty,
    required this.ratePaise,
  });

  final String description;
  final int qty;
  final int ratePaise;

  int get totalPaise => qty * ratePaise;
}

class InvoicePdfService {
  InvoicePdfService(this._storage);

  final FileStorageService _storage;

  static final _purple = PdfColor.fromInt(0xFF6C5CE7);
  static final _teal = PdfColor.fromInt(0xFF00D1B2);
  static final _dark = PdfColor.fromInt(0xFF15182E);
  static final _muted = PdfColor.fromInt(0xFF5D6380);
  static final _border = PdfColor.fromInt(0xFFE7EAF4);
  static final _lightBg = PdfColor.fromInt(0xFFF6F7FB);

  /// Generates a clean GST-ready PDF invoice (uses "INR" prefix for full PDF base-font reliability).
  Future<File> generateInvoicePdf({
    required String invoiceNumber,
    required DateTime issuedAt,
    DateTime? dueAt,
    required Map<String, String> businessSettings,
    required Client client,
    Project? project,
    required List<InvoiceLineItem> items,
    required double taxPercent,
    required String notes,
  }) async {
    final doc = pw.Document();
    final subtotal = items.fold<int>(0, (sum, i) => sum + i.totalPaise);
    final taxPaise = (subtotal * taxPercent / 100).round();
    final total = subtotal + taxPaise;

    String money(int paise) {
      final rupees = paise / 100.0;
      return 'INR ${NumberFormat('#,##,##0.00', 'en_IN').format(rupees)}';
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          // Header banner
          pw.Container(
            padding: const pw.EdgeInsets.all(20),
            decoration: pw.BoxDecoration(
              color: _purple,
              borderRadius: pw.BorderRadius.circular(14),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      businessSettings['business_name']?.isNotEmpty == true
                          ? businessSettings['business_name']!
                          : 'Flowly Studio',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if ((businessSettings['business_address'] ?? '').isNotEmpty)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(top: 4),
                        child: pw.Text(
                          businessSettings['business_address']!,
                          style: const pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    if ((businessSettings['business_phone'] ?? '').isNotEmpty ||
                        (businessSettings['business_email'] ?? '').isNotEmpty)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(top: 4),
                        child: pw.Text(
                          [
                            if ((businessSettings['business_phone'] ?? '')
                                .isNotEmpty)
                              businessSettings['business_phone']!,
                            if ((businessSettings['business_email'] ?? '')
                                .isNotEmpty)
                              businessSettings['business_email']!,
                          ].join('  |  '),
                          style: const pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    if ((businessSettings['business_gst'] ?? '').isNotEmpty)
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(top: 4),
                        child: pw.Text(
                          'GSTIN: ${businessSettings['business_gst']}',
                          style: pw.TextStyle(
                            color: _teal,
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'INVOICE',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      invoiceNumber,
                      style: pw.TextStyle(
                        color: _teal,
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      'Date: ${DateFormat('d MMM yyyy').format(issuedAt)}',
                      style: const pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 10,
                      ),
                    ),
                    if (dueAt != null)
                      pw.Text(
                        'Due: ${DateFormat('d MMM yyyy').format(dueAt)}',
                        style: const pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 10,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 24),

          // Bill to
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: _lightBg,
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: _border),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'BILL TO',
                      style: pw.TextStyle(
                        color: _muted,
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      client.name,
                      style: pw.TextStyle(
                        color: _dark,
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if (client.company.isNotEmpty)
                      pw.Text(
                        client.company,
                        style: pw.TextStyle(color: _muted, fontSize: 10),
                      ),
                    if (client.address.isNotEmpty)
                      pw.Text(
                        client.address,
                        style: pw.TextStyle(color: _muted, fontSize: 10),
                      ),
                    if (client.phone.isNotEmpty)
                      pw.Text(
                        client.phone,
                        style: pw.TextStyle(color: _muted, fontSize: 10),
                      ),
                    if (client.gstNumber.isNotEmpty)
                      pw.Text(
                        'GSTIN: ${client.gstNumber}',
                        style: pw.TextStyle(color: _dark, fontSize: 10),
                      ),
                  ],
                ),
                if (project != null)
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'PROJECT',
                        style: pw.TextStyle(
                          color: _muted,
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        project.name,
                        style: pw.TextStyle(
                          color: _dark,
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          pw.SizedBox(height: 22),

          // Items table
          pw.TableHelper.fromTextArray(
            headers: ['Description', 'Qty', 'Rate', 'Amount'],
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            headerDecoration: pw.BoxDecoration(color: _dark),
            cellStyle: pw.TextStyle(color: _dark, fontSize: 10),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 8,
            ),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.center,
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
            },
            data: items
                .map(
                  (item) => [
                    item.description,
                    item.qty.toString(),
                    money(item.ratePaise),
                    money(item.totalPaise),
                  ],
                )
                .toList(),
            border: pw.TableBorder.all(color: _border, width: 0.7),
          ),
          pw.SizedBox(height: 18),

          // Totals
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Container(
              width: 240,
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: _lightBg,
                borderRadius: pw.BorderRadius.circular(10),
                border: pw.Border.all(color: _border),
              ),
              child: pw.Column(
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Subtotal', style: pw.TextStyle(color: _muted)),
                      pw.Text(money(subtotal)),
                    ],
                  ),
                  if (taxPercent > 0) ...[
                    pw.SizedBox(height: 6),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'GST (${taxPercent.toStringAsFixed(taxPercent % 1 == 0 ? 0 : 1)}%)',
                          style: pw.TextStyle(color: _muted),
                        ),
                        pw.Text(money(taxPaise)),
                      ],
                    ),
                  ],
                  pw.Divider(color: _border),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'TOTAL',
                        style: pw.TextStyle(
                          color: _dark,
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      pw.Text(
                        money(total),
                        style: pw.TextStyle(
                          color: _purple,
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (notes.trim().isNotEmpty) ...[
            pw.SizedBox(height: 24),
            pw.Text(
              'Notes',
              style: pw.TextStyle(
                color: _dark,
                fontWeight: pw.FontWeight.bold,
                fontSize: 11,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(notes, style: pw.TextStyle(color: _muted, fontSize: 10)),
          ],
          pw.SizedBox(height: 36),
          pw.Center(
            child: pw.Text(
              'Generated with Flowly • Sab kuch ek flow mein',
              style: pw.TextStyle(color: _muted, fontSize: 9),
            ),
          ),
        ],
      ),
    );

    final path = await _storage.invoicePdfPath(invoiceNumber);
    final file = File(path);
    await file.writeAsBytes(await doc.save());
    return file;
  }

  /// Generates a monthly money summary PDF report.
  Future<File> generateMonthlyMoneyReport({
    required DateTime month,
    required List<Transaction> transactions,
    required Map<int, Category> categoryById,
    required int budgetPaise,
    required int incomeTargetPaise,
  }) async {
    final doc = pw.Document();
    final monthLabel = DateFormat('MMMM yyyy').format(month);
    final income = transactions
        .where((t) => t.type == 'income')
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final expense = transactions
        .where((t) => t.type == 'expense')
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final net = income - expense;

    String money(int paise) =>
        'INR ${CurrencyFormatter.formatRupeesPlain(paise)}';

    final byCat = <String, int>{};
    for (final t in transactions.where((t) => t.type == 'expense')) {
      final name = categoryById[t.categoryId]?.name ?? 'Other';
      byCat[name] = (byCat[name] ?? 0) + t.amountPaise;
    }
    final sortedCats = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (_) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(20),
            decoration: pw.BoxDecoration(
              color: _purple,
              borderRadius: pw.BorderRadius.circular(14),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Flowly Monthly Report',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      monthLabel,
                      style: pw.TextStyle(color: _teal, fontSize: 13),
                    ),
                  ],
                ),
                pw.Text(
                  '${transactions.length} entries',
                  style: const pw.TextStyle(color: PdfColors.white, fontSize: 11),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Row(
            children: [
              pw.Expanded(
                child: _statBox('Income', money(income), PdfColor.fromInt(0xFF00C48C)),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: _statBox('Expense', money(expense), PdfColor.fromInt(0xFFFF5C77)),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(child: _statBox('Net', money(net), _purple)),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Monthly Budget: ${money(budgetPaise)}  •  Income Target: ${money(incomeTargetPaise)}',
            style: pw.TextStyle(color: _muted, fontSize: 10),
          ),
          if (sortedCats.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text(
              'Expense Breakdown by Category',
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 13,
                color: _dark,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: ['Category', 'Amount', 'Share'],
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
              ),
              headerDecoration: pw.BoxDecoration(color: _dark),
              data: sortedCats
                  .map(
                    (e) => [
                      e.key,
                      money(e.value),
                      expense > 0
                          ? '${(e.value * 100 / expense).toStringAsFixed(1)}%'
                          : '0%',
                    ],
                  )
                  .toList(),
              border: pw.TableBorder.all(color: _border, width: 0.6),
            ),
          ],
          pw.SizedBox(height: 20),
          pw.Text(
            'Transactions',
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 13,
              color: _dark,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Type', 'Category', 'Mode', 'Note', 'Amount'],
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerDecoration: pw.BoxDecoration(color: _dark),
            data: transactions
                .map(
                  (t) => [
                    DateFormat('d MMM').format(t.occurredAt),
                    t.type.toUpperCase(),
                    categoryById[t.categoryId]?.name ?? 'Other',
                    t.paymentMode.toUpperCase(),
                    t.note,
                    money(t.amountPaise),
                  ],
                )
                .toList(),
            border: pw.TableBorder.all(color: _border, width: 0.5),
          ),
        ],
      ),
    );

    final path = await _storage.exportFilePath(
      'flowly_report_${DateFormat('yyyy_MM').format(month)}.pdf',
    );
    final file = File(path);
    await file.writeAsBytes(await doc.save());
    return file;
  }

  pw.Widget _statBox(String label, String value, PdfColor accent) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: _lightBg,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: _border),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: pw.TextStyle(color: _muted, fontSize: 10)),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            style: pw.TextStyle(
              color: accent,
              fontWeight: pw.FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
