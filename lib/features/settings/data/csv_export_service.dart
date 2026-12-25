import 'dart:io';

import 'package:csv/csv.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/file_storage_service.dart';
import '../../../core/utils/currency_formatter.dart';

class CsvExportService {
  CsvExportService(this._db, this._storage);

  final AppDatabase _db;
  final FileStorageService _storage;

  Future<File> exportTransactionsCsv() async {
    final txns = await _db.select(_db.transactions).get();
    final cats = {
      for (final c in await _db.select(_db.categories).get()) c.id: c.name,
    };
    final rows = <List<dynamic>>[
      ['ID', 'Date', 'Type', 'Amount (INR)', 'Category', 'Mode', 'Note'],
      for (final t in txns)
        [
          t.id,
          DateFormat('yyyy-MM-dd HH:mm').format(t.occurredAt),
          t.type,
          CurrencyFormatter.formatRupeesPlain(t.amountPaise),
          cats[t.categoryId] ?? 'Uncategorized',
          t.paymentMode.toUpperCase(),
          t.note,
        ],
    ];
    final path = await _storage.exportFilePath(
      'flowly_money_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.csv',
    );
    final file = File(path);
    await file.writeAsString(csv.encode(rows));
    return file;
  }

  Future<File> exportTasksCsv() async {
    final tasks = await _db.select(_db.tasks).get();
    final rows = <List<dynamic>>[
      ['ID', 'Title', 'Status', 'Priority', 'Due Date', 'Description'],
      for (final t in tasks)
        [
          t.id,
          t.title,
          t.status,
          t.priority,
          t.dueAt != null ? DateFormat('yyyy-MM-dd HH:mm').format(t.dueAt!) : '',
          t.description,
        ],
    ];
    final path = await _storage.exportFilePath(
      'flowly_tasks_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.csv',
    );
    final file = File(path);
    await file.writeAsString(csv.encode(rows));
    return file;
  }

  Future<File> exportLeadsCsv() async {
    final leads = await _db.select(_db.leads).get();
    final rows = <List<dynamic>>[
      [
        'ID',
        'Business',
        'Contact',
        'Phone',
        'Website',
        'Status',
        'Follow-up',
        'Notes',
      ],
      for (final l in leads)
        [
          l.id,
          l.businessName,
          l.contactName,
          l.phone,
          l.hasWebsite ? 'Yes' : 'No',
          l.status,
          l.followUpAt != null
              ? DateFormat('yyyy-MM-dd HH:mm').format(l.followUpAt!)
              : '',
          l.notes,
        ],
    ];
    final path = await _storage.exportFilePath(
      'flowly_leads_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.csv',
    );
    final file = File(path);
    await file.writeAsString(csv.encode(rows));
    return file;
  }
}
