import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;

import '../../../core/database/app_database.dart';
import '../../../core/services/file_storage_service.dart';

/// Full offline `.flowly` ZIP backup/restore bundling every table as JSON
/// plus local media files (bill photos & voice notes).
class BackupService {
  BackupService(this._db, this._storage);

  final AppDatabase _db;
  final FileStorageService _storage;

  static const int backupFormatVersion = 1;

  Future<Map<String, dynamic>> exportToMap() async {
    return {
      'app': 'Flowly',
      'version': backupFormatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'tables': {
        'app_settings': (await _db.select(_db.appSettings).get())
            .map((r) => {'key': r.key, 'value': r.value})
            .toList(),
        'categories': (await _db.select(_db.categories).get())
            .map(
              (r) => {
                'id': r.id,
                'name': r.name,
                'type': r.type,
                'iconName': r.iconName,
                'colorHex': r.colorHex,
                'isDefault': r.isDefault,
                'sortOrder': r.sortOrder,
              },
            )
            .toList(),
        'note_folders': (await _db.select(_db.noteFolders).get())
            .map(
              (r) => {
                'id': r.id,
                'name': r.name,
                'colorHex': r.colorHex,
                'sortOrder': r.sortOrder,
              },
            )
            .toList(),
        'clients': (await _db.select(_db.clients).get())
            .map(
              (r) => {
                'id': r.id,
                'name': r.name,
                'company': r.company,
                'phone': r.phone,
                'email': r.email,
                'address': r.address,
                'gstNumber': r.gstNumber,
                'notes': r.notes,
              },
            )
            .toList(),
        'projects': (await _db.select(_db.projects).get())
            .map(
              (r) => {
                'id': r.id,
                'clientId': r.clientId,
                'name': r.name,
                'description': r.description,
                'status': r.status,
                'budgetPaise': r.budgetPaise,
                'deadlineAt': r.deadlineAt?.toIso8601String(),
              },
            )
            .toList(),
        'project_payments': (await _db.select(_db.projectPayments).get())
            .map(
              (r) => {
                'id': r.id,
                'clientId': r.clientId,
                'projectId': r.projectId,
                'amountPaise': r.amountPaise,
                'status': r.status,
                'paymentMode': r.paymentMode,
                'invoiceNumber': r.invoiceNumber,
                'dueAt': r.dueAt?.toIso8601String(),
                'paidAt': r.paidAt?.toIso8601String(),
                'notes': r.notes,
              },
            )
            .toList(),
        'invoices': (await _db.select(_db.invoices).get())
            .map(
              (r) => {
                'id': r.id,
                'invoiceNumber': r.invoiceNumber,
                'clientId': r.clientId,
                'projectId': r.projectId,
                'subtotalPaise': r.subtotalPaise,
                'taxPercent': r.taxPercent,
                'taxPaise': r.taxPaise,
                'totalPaise': r.totalPaise,
                'status': r.status,
                'issuedAt': r.issuedAt.toIso8601String(),
                'dueAt': r.dueAt?.toIso8601String(),
                'lineItemsJson': r.lineItemsJson,
                'notes': r.notes,
              },
            )
            .toList(),
        'meetings': (await _db.select(_db.meetings).get())
            .map(
              (r) => {
                'id': r.id,
                'title': r.title,
                'agenda': r.agenda,
                'meetingLink': r.meetingLink,
                'location': r.location,
                'startsAt': r.startsAt.toIso8601String(),
                'endsAt': r.endsAt.toIso8601String(),
                'earlyAlertMinutes': r.earlyAlertMinutes,
                'clientId': r.clientId,
                'projectId': r.projectId,
                'notes': r.notes,
              },
            )
            .toList(),
        'tasks': (await _db.select(_db.tasks).get())
            .map(
              (r) => {
                'id': r.id,
                'title': r.title,
                'description': r.description,
                'status': r.status,
                'priority': r.priority,
                'dueAt': r.dueAt?.toIso8601String(),
                'reminderAt': r.reminderAt?.toIso8601String(),
                'projectId': r.projectId,
                'meetingId': r.meetingId,
                'sortOrder': r.sortOrder,
                'completedAt': r.completedAt?.toIso8601String(),
              },
            )
            .toList(),
        'subtasks': (await _db.select(_db.subtasks).get())
            .map(
              (r) => {
                'id': r.id,
                'taskId': r.taskId,
                'title': r.title,
                'isDone': r.isDone,
                'sortOrder': r.sortOrder,
              },
            )
            .toList(),
        'meeting_action_items': (await _db.select(_db.meetingActionItems).get())
            .map(
              (r) => {
                'id': r.id,
                'meetingId': r.meetingId,
                'title': r.title,
                'isConverted': r.isConverted,
                'linkedTaskId': r.linkedTaskId,
              },
            )
            .toList(),
        'reminders': (await _db.select(_db.reminders).get())
            .map(
              (r) => {
                'id': r.id,
                'title': r.title,
                'notes': r.notes,
                'remindAt': r.remindAt.toIso8601String(),
                'repeatRule': r.repeatRule,
                'repeatInterval': r.repeatInterval,
                'snoozedUntil': r.snoozedUntil?.toIso8601String(),
                'isCompleted': r.isCompleted,
                'isEnabled': r.isEnabled,
              },
            )
            .toList(),
        'transactions': (await _db.select(_db.transactions).get())
            .map(
              (r) => {
                'id': r.id,
                'type': r.type,
                'amountPaise': r.amountPaise,
                'categoryId': r.categoryId,
                'paymentMode': r.paymentMode,
                'note': r.note,
                'billPhotoName': r.billPhotoPath != null
                    ? p.basename(r.billPhotoPath!)
                    : null,
                'clientId': r.clientId,
                'projectId': r.projectId,
                'paymentId': r.paymentId,
                'occurredAt': r.occurredAt.toIso8601String(),
              },
            )
            .toList(),
        'category_budgets': (await _db.select(_db.categoryBudgets).get())
            .map(
              (r) => {
                'id': r.id,
                'categoryId': r.categoryId,
                'monthKey': r.monthKey,
                'limitPaise': r.limitPaise,
              },
            )
            .toList(),
        'notes': (await _db.select(_db.notes).get())
            .map(
              (r) => {
                'id': r.id,
                'folderId': r.folderId,
                'title': r.title,
                'body': r.body,
                'checklistJson': r.checklistJson,
                'tagsCsv': r.tagsCsv,
                'voiceNoteName': r.voiceNotePath != null
                    ? p.basename(r.voiceNotePath!)
                    : null,
                'voiceDurationSec': r.voiceDurationSec,
                'isPinned': r.isPinned,
                'isLocked': r.isLocked,
                'colorHex': r.colorHex,
              },
            )
            .toList(),
        'leads': (await _db.select(_db.leads).get())
            .map(
              (r) => {
                'id': r.id,
                'businessName': r.businessName,
                'contactName': r.contactName,
                'phone': r.phone,
                'email': r.email,
                'hasWebsite': r.hasWebsite,
                'websiteUrl': r.websiteUrl,
                'status': r.status,
                'followUpAt': r.followUpAt?.toIso8601String(),
                'notes': r.notes,
                'lastContactedAt': r.lastContactedAt?.toIso8601String(),
              },
            )
            .toList(),
        'time_entries': (await _db.select(_db.timeEntries).get())
            .map(
              (r) => {
                'id': r.id,
                'projectId': r.projectId,
                'taskId': r.taskId,
                'description': r.description,
                'startedAt': r.startedAt.toIso8601String(),
                'endedAt': r.endedAt?.toIso8601String(),
                'durationSeconds': r.durationSeconds,
                'isBillable': r.isBillable,
              },
            )
            .toList(),
        'subscriptions': (await _db.select(_db.subscriptions).get())
            .map(
              (r) => {
                'id': r.id,
                'name': r.name,
                'category': r.category,
                'provider': r.provider,
                'clientId': r.clientId,
                'projectId': r.projectId,
                'amountPaise': r.amountPaise,
                'billingCycle': r.billingCycle,
                'renewalDate': r.renewalDate.toIso8601String(),
                'alertDaysBefore': r.alertDaysBefore,
                'autoRenew': r.autoRenew,
                'notes': r.notes,
                'isActive': r.isActive,
              },
            )
            .toList(),
        'habits': (await _db.select(_db.habits).get())
            .map(
              (r) => {
                'id': r.id,
                'name': r.name,
                'iconName': r.iconName,
                'colorHex': r.colorHex,
                'targetPerDay': r.targetPerDay,
                'reminderTime': r.reminderTime,
                'isArchived': r.isArchived,
              },
            )
            .toList(),
        'habit_logs': (await _db.select(_db.habitLogs).get())
            .map(
              (r) => {
                'id': r.id,
                'habitId': r.habitId,
                'dateKey': r.dateKey,
                'count': r.count,
              },
            )
            .toList(),
      },
    };
  }

  Future<File> exportFullBackupZip() async {
    final map = await exportToMap();
    final jsonBytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(map));
    final archive = Archive();
    archive.addFile(ArchiveFile('backup.json', jsonBytes.length, jsonBytes));

    // Attach bill photos and voice notes if they exist on disk.
    for (final folderName in ['bills', 'voice_notes']) {
      final dir = await _storage.subdir(folderName);
      if (await dir.exists()) {
        await for (final entity in dir.list()) {
          if (entity is File) {
            final bytes = await entity.readAsBytes();
            final name = p.basename(entity.path);
            archive.addFile(
              ArchiveFile('media/$folderName/$name', bytes.length, bytes),
            );
          }
        }
      }
    }

    final encoded = ZipEncoder().encode(archive);
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final outPath = await _storage.exportFilePath('flowly_backup_$stamp.flowly');
    final file = File(outPath);
    await file.writeAsBytes(encoded);
    return file;
  }

  Future<void> importBackupFile(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    Map<String, dynamic> decoded;
    String? billsDirPath;
    String? voiceDirPath;

    if (filePath.toLowerCase().endsWith('.json')) {
      decoded = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } else {
      final archive = ZipDecoder().decodeBytes(bytes);
      final jsonFile = archive.files.firstWhere(
        (f) => f.name == 'backup.json',
        orElse: () => throw const FormatException('Missing backup.json inside archive'),
      );
      decoded =
          jsonDecode(utf8.decode(jsonFile.content as List<int>))
              as Map<String, dynamic>;

      final billsDir = await _storage.subdir('bills');
      final voiceDir = await _storage.subdir('voice_notes');
      billsDirPath = billsDir.path;
      voiceDirPath = voiceDir.path;

      for (final f in archive.files) {
        if (!f.isFile) continue;
        if (f.name.startsWith('media/bills/')) {
          final target = File(p.join(billsDir.path, p.basename(f.name)));
          await target.writeAsBytes(f.content as List<int>);
        } else if (f.name.startsWith('media/voice_notes/')) {
          final target = File(p.join(voiceDir.path, p.basename(f.name)));
          await target.writeAsBytes(f.content as List<int>);
        }
      }
    }

    await restoreFromMap(
      decoded,
      billsDirPath: billsDirPath,
      voiceDirPath: voiceDirPath,
    );
  }

  Future<void> restoreFromMap(
    Map<String, dynamic> data, {
    String? billsDirPath,
    String? voiceDirPath,
  }) async {
    if (data['app'] != 'Flowly' || data['tables'] is! Map) {
      throw const FormatException('Invalid Flowly backup file.');
    }
    final tables = data['tables'] as Map<String, dynamic>;
    List<Map<String, dynamic>> listOf(String key) {
      final raw = tables[key];
      if (raw is! List) return const [];
      return raw.cast<Map<String, dynamic>>();
    }

    DateTime? parseDt(dynamic v) =>
        v is String && v.isNotEmpty ? DateTime.tryParse(v) : null;

    await _db.transaction(() async {
      await _db.customStatement('PRAGMA foreign_keys = OFF');
      await _db.delete(_db.habitLogs).go();
      await _db.delete(_db.habits).go();
      await _db.delete(_db.subscriptions).go();
      await _db.delete(_db.timeEntries).go();
      await _db.delete(_db.leads).go();
      await _db.delete(_db.invoices).go();
      await _db.delete(_db.projectPayments).go();
      await _db.delete(_db.projects).go();
      await _db.delete(_db.clients).go();
      await _db.delete(_db.meetingActionItems).go();
      await _db.delete(_db.meetings).go();
      await _db.delete(_db.notes).go();
      await _db.delete(_db.noteFolders).go();
      await _db.delete(_db.categoryBudgets).go();
      await _db.delete(_db.transactions).go();
      await _db.delete(_db.categories).go();
      await _db.delete(_db.reminders).go();
      await _db.delete(_db.subtasks).go();
      await _db.delete(_db.tasks).go();
      await _db.delete(_db.appSettings).go();

      for (final r in listOf('app_settings')) {
        await _db.into(_db.appSettings).insert(
          AppSettingsCompanion.insert(
            key: r['key'] as String,
            value: r['value'] as String,
          ),
        );
      }
      for (final r in listOf('categories')) {
        await _db.into(_db.categories).insert(
          CategoriesCompanion.insert(
            id: Value(r['id'] as int),
            name: r['name'] as String,
            type: r['type'] as String,
            iconName: Value(r['iconName'] as String? ?? 'category'),
            colorHex: Value(r['colorHex'] as String? ?? '#6C5CE7'),
            isDefault: Value(r['isDefault'] as bool? ?? false),
            sortOrder: Value(r['sortOrder'] as int? ?? 0),
          ),
        );
      }
      for (final r in listOf('note_folders')) {
        await _db.into(_db.noteFolders).insert(
          NoteFoldersCompanion.insert(
            id: Value(r['id'] as int),
            name: r['name'] as String,
            colorHex: Value(r['colorHex'] as String? ?? '#6C5CE7'),
            sortOrder: Value(r['sortOrder'] as int? ?? 0),
          ),
        );
      }
      for (final r in listOf('clients')) {
        await _db.into(_db.clients).insert(
          ClientsCompanion.insert(
            id: Value(r['id'] as int),
            name: r['name'] as String,
            company: Value(r['company'] as String? ?? ''),
            phone: Value(r['phone'] as String? ?? ''),
            email: Value(r['email'] as String? ?? ''),
            address: Value(r['address'] as String? ?? ''),
            gstNumber: Value(r['gstNumber'] as String? ?? ''),
            notes: Value(r['notes'] as String? ?? ''),
          ),
        );
      }
      for (final r in listOf('projects')) {
        await _db.into(_db.projects).insert(
          ProjectsCompanion.insert(
            id: Value(r['id'] as int),
            clientId: r['clientId'] as int,
            name: r['name'] as String,
            description: Value(r['description'] as String? ?? ''),
            status: Value(r['status'] as String? ?? 'active'),
            budgetPaise: Value(r['budgetPaise'] as int? ?? 0),
            deadlineAt: Value(parseDt(r['deadlineAt'])),
          ),
        );
      }
      for (final r in listOf('project_payments')) {
        await _db.into(_db.projectPayments).insert(
          ProjectPaymentsCompanion.insert(
            id: Value(r['id'] as int),
            clientId: r['clientId'] as int,
            projectId: r['projectId'] as int,
            amountPaise: r['amountPaise'] as int,
            status: Value(r['status'] as String? ?? 'pending'),
            paymentMode: Value(r['paymentMode'] as String? ?? 'upi'),
            invoiceNumber: Value(r['invoiceNumber'] as String?),
            dueAt: Value(parseDt(r['dueAt'])),
            paidAt: Value(parseDt(r['paidAt'])),
            notes: Value(r['notes'] as String? ?? ''),
          ),
        );
      }
      for (final r in listOf('invoices')) {
        await _db.into(_db.invoices).insert(
          InvoicesCompanion.insert(
            id: Value(r['id'] as int),
            invoiceNumber: r['invoiceNumber'] as String,
            clientId: Value(r['clientId'] as int?),
            projectId: Value(r['projectId'] as int?),
            subtotalPaise: r['subtotalPaise'] as int,
            taxPercent: Value((r['taxPercent'] as num?)?.toDouble() ?? 0),
            taxPaise: Value(r['taxPaise'] as int? ?? 0),
            totalPaise: r['totalPaise'] as int,
            status: Value(r['status'] as String? ?? 'draft'),
            issuedAt: parseDt(r['issuedAt']) ?? DateTime.now(),
            dueAt: Value(parseDt(r['dueAt'])),
            lineItemsJson: Value(r['lineItemsJson'] as String? ?? '[]'),
            notes: Value(r['notes'] as String? ?? ''),
          ),
        );
      }
      for (final r in listOf('meetings')) {
        await _db.into(_db.meetings).insert(
          MeetingsCompanion.insert(
            id: Value(r['id'] as int),
            title: r['title'] as String,
            agenda: Value(r['agenda'] as String? ?? ''),
            meetingLink: Value(r['meetingLink'] as String?),
            location: Value(r['location'] as String?),
            startsAt: parseDt(r['startsAt']) ?? DateTime.now(),
            endsAt: parseDt(r['endsAt']) ?? DateTime.now(),
            earlyAlertMinutes: Value(r['earlyAlertMinutes'] as int? ?? 15),
            clientId: Value(r['clientId'] as int?),
            projectId: Value(r['projectId'] as int?),
            notes: Value(r['notes'] as String? ?? ''),
          ),
        );
      }
      for (final r in listOf('tasks')) {
        await _db.into(_db.tasks).insert(
          TasksCompanion.insert(
            id: Value(r['id'] as int),
            title: r['title'] as String,
            description: Value(r['description'] as String? ?? ''),
            status: Value(r['status'] as String? ?? 'todo'),
            priority: Value(r['priority'] as String? ?? 'medium'),
            dueAt: Value(parseDt(r['dueAt'])),
            reminderAt: Value(parseDt(r['reminderAt'])),
            projectId: Value(r['projectId'] as int?),
            meetingId: Value(r['meetingId'] as int?),
            sortOrder: Value(r['sortOrder'] as int? ?? 0),
            completedAt: Value(parseDt(r['completedAt'])),
          ),
        );
      }
      for (final r in listOf('subtasks')) {
        await _db.into(_db.subtasks).insert(
          SubtasksCompanion.insert(
            id: Value(r['id'] as int),
            taskId: r['taskId'] as int,
            title: r['title'] as String,
            isDone: Value(r['isDone'] as bool? ?? false),
            sortOrder: Value(r['sortOrder'] as int? ?? 0),
          ),
        );
      }
      for (final r in listOf('meeting_action_items')) {
        await _db.into(_db.meetingActionItems).insert(
          MeetingActionItemsCompanion.insert(
            id: Value(r['id'] as int),
            meetingId: r['meetingId'] as int,
            title: r['title'] as String,
            isConverted: Value(r['isConverted'] as bool? ?? false),
            linkedTaskId: Value(r['linkedTaskId'] as int?),
          ),
        );
      }
      for (final r in listOf('reminders')) {
        await _db.into(_db.reminders).insert(
          RemindersCompanion.insert(
            id: Value(r['id'] as int),
            title: r['title'] as String,
            notes: Value(r['notes'] as String? ?? ''),
            remindAt: parseDt(r['remindAt']) ?? DateTime.now(),
            repeatRule: Value(r['repeatRule'] as String? ?? 'none'),
            repeatInterval: Value(r['repeatInterval'] as int? ?? 1),
            snoozedUntil: Value(parseDt(r['snoozedUntil'])),
            isCompleted: Value(r['isCompleted'] as bool? ?? false),
            isEnabled: Value(r['isEnabled'] as bool? ?? true),
          ),
        );
      }
      for (final r in listOf('transactions')) {
        final photoName = r['billPhotoName'] as String?;
        final resolvedPhoto = (photoName != null && billsDirPath != null)
            ? p.join(billsDirPath, photoName)
            : null;
        await _db.into(_db.transactions).insert(
          TransactionsCompanion.insert(
            id: Value(r['id'] as int),
            type: r['type'] as String,
            amountPaise: r['amountPaise'] as int,
            categoryId: Value(r['categoryId'] as int?),
            paymentMode: Value(r['paymentMode'] as String? ?? 'upi'),
            note: Value(r['note'] as String? ?? ''),
            billPhotoPath: Value(resolvedPhoto),
            clientId: Value(r['clientId'] as int?),
            projectId: Value(r['projectId'] as int?),
            paymentId: Value(r['paymentId'] as int?),
            occurredAt: parseDt(r['occurredAt']) ?? DateTime.now(),
          ),
        );
      }
      for (final r in listOf('category_budgets')) {
        await _db.into(_db.categoryBudgets).insert(
          CategoryBudgetsCompanion.insert(
            id: Value(r['id'] as int),
            categoryId: r['categoryId'] as int,
            monthKey: r['monthKey'] as String,
            limitPaise: r['limitPaise'] as int,
          ),
        );
      }
      for (final r in listOf('notes')) {
        final voiceName = r['voiceNoteName'] as String?;
        final resolvedVoice = (voiceName != null && voiceDirPath != null)
            ? p.join(voiceDirPath, voiceName)
            : null;
        await _db.into(_db.notes).insert(
          NotesCompanion.insert(
            id: Value(r['id'] as int),
            folderId: Value(r['folderId'] as int?),
            title: Value(r['title'] as String? ?? ''),
            body: Value(r['body'] as String? ?? ''),
            checklistJson: Value(r['checklistJson'] as String? ?? '[]'),
            tagsCsv: Value(r['tagsCsv'] as String? ?? ''),
            voiceNotePath: Value(resolvedVoice),
            voiceDurationSec: Value(r['voiceDurationSec'] as int?),
            isPinned: Value(r['isPinned'] as bool? ?? false),
            isLocked: Value(r['isLocked'] as bool? ?? false),
            colorHex: Value(r['colorHex'] as String?),
          ),
        );
      }
      for (final r in listOf('leads')) {
        await _db.into(_db.leads).insert(
          LeadsCompanion.insert(
            id: Value(r['id'] as int),
            businessName: r['businessName'] as String,
            contactName: Value(r['contactName'] as String? ?? ''),
            phone: Value(r['phone'] as String? ?? ''),
            email: Value(r['email'] as String? ?? ''),
            hasWebsite: Value(r['hasWebsite'] as bool? ?? false),
            websiteUrl: Value(r['websiteUrl'] as String? ?? ''),
            status: Value(r['status'] as String? ?? 'new_lead'),
            followUpAt: Value(parseDt(r['followUpAt'])),
            notes: Value(r['notes'] as String? ?? ''),
            lastContactedAt: Value(parseDt(r['lastContactedAt'])),
          ),
        );
      }
      for (final r in listOf('time_entries')) {
        await _db.into(_db.timeEntries).insert(
          TimeEntriesCompanion.insert(
            id: Value(r['id'] as int),
            projectId: r['projectId'] as int,
            taskId: Value(r['taskId'] as int?),
            description: Value(r['description'] as String? ?? ''),
            startedAt: parseDt(r['startedAt']) ?? DateTime.now(),
            endedAt: Value(parseDt(r['endedAt'])),
            durationSeconds: Value(r['durationSeconds'] as int? ?? 0),
            isBillable: Value(r['isBillable'] as bool? ?? true),
          ),
        );
      }
      for (final r in listOf('subscriptions')) {
        await _db.into(_db.subscriptions).insert(
          SubscriptionsCompanion.insert(
            id: Value(r['id'] as int),
            name: r['name'] as String,
            category: Value(r['category'] as String? ?? 'domain'),
            provider: Value(r['provider'] as String? ?? ''),
            clientId: Value(r['clientId'] as int?),
            projectId: Value(r['projectId'] as int?),
            amountPaise: Value(r['amountPaise'] as int? ?? 0),
            billingCycle: Value(r['billingCycle'] as String? ?? 'yearly'),
            renewalDate: parseDt(r['renewalDate']) ?? DateTime.now(),
            alertDaysBefore: Value(r['alertDaysBefore'] as int? ?? 7),
            autoRenew: Value(r['autoRenew'] as bool? ?? false),
            notes: Value(r['notes'] as String? ?? ''),
            isActive: Value(r['isActive'] as bool? ?? true),
          ),
        );
      }
      for (final r in listOf('habits')) {
        await _db.into(_db.habits).insert(
          HabitsCompanion.insert(
            id: Value(r['id'] as int),
            name: r['name'] as String,
            iconName: Value(r['iconName'] as String? ?? 'bolt'),
            colorHex: Value(r['colorHex'] as String? ?? '#00D1B2'),
            targetPerDay: Value(r['targetPerDay'] as int? ?? 1),
            reminderTime: Value(r['reminderTime'] as String?),
            isArchived: Value(r['isArchived'] as bool? ?? false),
          ),
        );
      }
      for (final r in listOf('habit_logs')) {
        await _db.into(_db.habitLogs).insert(
          HabitLogsCompanion.insert(
            id: Value(r['id'] as int),
            habitId: r['habitId'] as int,
            dateKey: r['dateKey'] as String,
            count: Value(r['count'] as int? ?? 1),
          ),
        );
      }

      await _db.customStatement('PRAGMA foreign_keys = ON');
    });
  }
}
