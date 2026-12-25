import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'seed_data.dart';
import 'tables/meetings_tables.dart';
import 'tables/money_tables.dart';
import 'tables/notes_tables.dart';
import 'tables/reminders_tables.dart';
import 'tables/settings_tables.dart';
import 'tables/tasks_tables.dart';
import 'tables/tracking_tables.dart';
import 'tables/work_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    AppSettings,
    Tasks,
    Subtasks,
    Reminders,
    Categories,
    Transactions,
    CategoryBudgets,
    NoteFolders,
    Notes,
    Meetings,
    MeetingActionItems,
    Clients,
    Projects,
    ProjectPayments,
    Invoices,
    Leads,
    TimeEntries,
    Subscriptions,
    Habits,
    HabitLogs,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await SeedData.seed(this);
    },
  );

  static QueryExecutor _openConnection() {
    return LazyDatabase(() async {
      final dbFolder = await getApplicationDocumentsDirectory();
      final file = File(p.join(dbFolder.path, 'flowly.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
  }

  // ---------------- SETTINGS ----------------
  Stream<Map<String, String>> watchSettingsMap() {
    return select(appSettings).watch().map((rows) {
      return {
        ...SeedData.defaultSettings,
        for (final row in rows) row.key: row.value,
      };
    });
  }

  Future<Map<String, String>> getSettingsMap() async {
    final rows = await select(appSettings).get();
    return {
      ...SeedData.defaultSettings,
      for (final row in rows) row.key: row.value,
    };
  }

  Future<String> getSetting(String key, {String fallback = ''}) async {
    final row = await (select(
      appSettings,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value ?? SeedData.defaultSettings[key] ?? fallback;
  }

  Future<void> setSetting(String key, String value) async {
    await into(appSettings).insertOnConflictUpdate(
      AppSettingsCompanion.insert(
        key: key,
        value: value,
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  // ---------------- TASKS & SUBTASKS ----------------
  Stream<List<Task>> watchAllTasks() {
    return (select(tasks)..orderBy([
          (t) => OrderingTerm.asc(t.sortOrder),
          (t) => OrderingTerm.asc(t.dueAt, nulls: NullsOrder.last),
          (t) => OrderingTerm.desc(t.createdAt),
        ]))
        .watch();
  }

  Stream<List<Subtask>> watchAllSubtasks() {
    return (select(subtasks)..orderBy([
          (t) => OrderingTerm.asc(t.sortOrder),
          (t) => OrderingTerm.asc(t.id),
        ]))
        .watch();
  }

  Stream<List<Subtask>> watchSubtasksForTask(int taskId) {
    return (select(subtasks)
          ..where((t) => t.taskId.equals(taskId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  Future<int> addTask(TasksCompanion companion) => into(tasks).insert(companion);

  Future<void> updateTaskById(int id, TasksCompanion companion) async {
    await (update(tasks)..where((t) => t.id.equals(id))).write(
      companion.copyWith(updatedAt: Value(DateTime.now())),
    );
  }

  Future<void> setTaskStatus(int id, String status) async {
    await (update(tasks)..where((t) => t.id.equals(id))).write(
      TasksCompanion(
        status: Value(status),
        completedAt: Value(status == 'done' ? DateTime.now() : null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteTaskById(int id) async {
    await (delete(tasks)..where((t) => t.id.equals(id))).go();
  }

  Future<int> addSubtask(int taskId, String title) {
    return into(subtasks).insert(
      SubtasksCompanion.insert(taskId: taskId, title: title.trim()),
    );
  }

  Future<void> toggleSubtask(int id, bool isDone) async {
    await (update(subtasks)..where((t) => t.id.equals(id))).write(
      SubtasksCompanion(isDone: Value(isDone)),
    );
  }

  Future<void> deleteSubtask(int id) async {
    await (delete(subtasks)..where((t) => t.id.equals(id))).go();
  }

  // ---------------- REMINDERS ----------------
  Stream<List<Reminder>> watchAllReminders() {
    return (select(reminders)..orderBy([
          (t) => OrderingTerm.asc(t.isCompleted),
          (t) => OrderingTerm.asc(t.remindAt),
        ]))
        .watch();
  }

  Future<List<Reminder>> getActiveReminders() {
    return (select(reminders)
          ..where((t) => t.isEnabled.equals(true) & t.isCompleted.equals(false)))
        .get();
  }

  Future<int> addReminder(RemindersCompanion companion) =>
      into(reminders).insert(companion);

  Future<void> updateReminderById(int id, RemindersCompanion companion) async {
    await (update(reminders)..where((t) => t.id.equals(id))).write(
      companion.copyWith(updatedAt: Value(DateTime.now())),
    );
  }

  Future<void> deleteReminderById(int id) async {
    await (delete(reminders)..where((t) => t.id.equals(id))).go();
  }

  // ---------------- CATEGORIES & MONEY ----------------
  Stream<List<Category>> watchCategories({String? type}) {
    final query = select(categories)
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.name),
      ]);
    if (type != null) {
      query.where((t) => t.type.equals(type));
    }
    return query.watch();
  }

  Future<List<Category>> getCategories({String? type}) {
    final query = select(categories)
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.name),
      ]);
    if (type != null) query.where((t) => t.type.equals(type));
    return query.get();
  }

  Future<int> addCategory(CategoriesCompanion companion) =>
      into(categories).insert(companion);

  Stream<List<Transaction>> watchAllTransactions() {
    return (select(transactions)
          ..orderBy([
            (t) => OrderingTerm.desc(t.occurredAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .watch();
  }

  Future<int> addTransaction(TransactionsCompanion companion) =>
      into(transactions).insert(companion);

  Future<void> updateTransactionById(
    int id,
    TransactionsCompanion companion,
  ) async {
    await (update(transactions)..where((t) => t.id.equals(id))).write(
      companion.copyWith(updatedAt: Value(DateTime.now())),
    );
  }

  Future<void> deleteTransactionById(int id) async {
    await (delete(transactions)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<CategoryBudget>> watchBudgetsForMonth(String monthKey) {
    return (select(categoryBudgets)..where((t) => t.monthKey.equals(monthKey)))
        .watch();
  }

  Future<void> upsertCategoryBudget({
    required int categoryId,
    required String monthKey,
    required int limitPaise,
  }) async {
    final existing =
        await (select(categoryBudgets)..where(
              (t) =>
                  t.categoryId.equals(categoryId) &
                  t.monthKey.equals(monthKey),
            ))
            .getSingleOrNull();
    if (existing == null) {
      await into(categoryBudgets).insert(
        CategoryBudgetsCompanion.insert(
          categoryId: categoryId,
          monthKey: monthKey,
          limitPaise: limitPaise,
        ),
      );
    } else {
      await (update(categoryBudgets)..where((t) => t.id.equals(existing.id)))
          .write(CategoryBudgetsCompanion(limitPaise: Value(limitPaise)));
    }
  }

  // ---------------- NOTES & FOLDERS ----------------
  Stream<List<NoteFolder>> watchNoteFolders() {
    return (select(noteFolders)..orderBy([
          (t) => OrderingTerm.asc(t.sortOrder),
          (t) => OrderingTerm.asc(t.name),
        ]))
        .watch();
  }

  Future<int> addNoteFolder(String name, {String colorHex = '#6C5CE7'}) =>
      into(noteFolders).insert(
        NoteFoldersCompanion.insert(name: name.trim(), colorHex: Value(colorHex)),
      );

  Future<void> deleteNoteFolder(int id) async {
    await (delete(noteFolders)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<Note>> watchAllNotes() {
    return (select(notes)..orderBy([
          (t) => OrderingTerm.desc(t.isPinned),
          (t) => OrderingTerm.desc(t.updatedAt),
        ]))
        .watch();
  }

  Future<List<Note>> searchNotes(String query, {int? folderId}) async {
    final q = query.trim().toLowerCase();
    final rows = await (select(notes)
          ..orderBy([
            (t) => OrderingTerm.desc(t.isPinned),
            (t) => OrderingTerm.desc(t.updatedAt),
          ]))
        .get();
    return rows.where((n) {
      if (folderId != null && n.folderId != folderId) return false;
      if (q.isEmpty) return true;
      final inTitle = n.title.toLowerCase().contains(q);
      final inTags = n.tagsCsv.toLowerCase().contains(q);
      // Privacy rule: search never leaks locked note body/checklist content.
      if (n.isLocked) return inTitle || inTags;
      return inTitle ||
          inTags ||
          n.body.toLowerCase().contains(q) ||
          n.checklistJson.toLowerCase().contains(q);
    }).toList();
  }

  Future<int> addNote(NotesCompanion companion) => into(notes).insert(companion);

  Future<void> updateNoteById(int id, NotesCompanion companion) async {
    await (update(notes)..where((t) => t.id.equals(id))).write(
      companion.copyWith(updatedAt: Value(DateTime.now())),
    );
  }

  Future<void> deleteNoteById(int id) async {
    await (delete(notes)..where((t) => t.id.equals(id))).go();
  }

  // ---------------- MEETINGS & ACTION ITEMS ----------------
  Stream<List<Meeting>> watchAllMeetings() {
    return (select(meetings)..orderBy([(t) => OrderingTerm.asc(t.startsAt)]))
        .watch();
  }

  Stream<List<MeetingActionItem>> watchActionItems(int meetingId) {
    return (select(meetingActionItems)
          ..where((t) => t.meetingId.equals(meetingId))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .watch();
  }

  Future<int> addMeeting(MeetingsCompanion companion) =>
      into(meetings).insert(companion);

  Future<void> updateMeetingById(int id, MeetingsCompanion companion) async {
    await (update(meetings)..where((t) => t.id.equals(id))).write(
      companion.copyWith(updatedAt: Value(DateTime.now())),
    );
  }

  Future<void> deleteMeetingById(int id) async {
    await (delete(meetings)..where((t) => t.id.equals(id))).go();
  }

  Future<int> addActionItem(int meetingId, String title) =>
      into(meetingActionItems).insert(
        MeetingActionItemsCompanion.insert(
          meetingId: meetingId,
          title: title.trim(),
        ),
      );

  Future<void> deleteActionItem(int id) async {
    await (delete(meetingActionItems)..where((t) => t.id.equals(id))).go();
  }

  /// Atomically creates a Task linked to the meeting and marks the action item converted.
  Future<int> convertActionItemToTask(int actionItemId) async {
    return transaction(() async {
      final item = await (select(
        meetingActionItems,
      )..where((t) => t.id.equals(actionItemId))).getSingle();
      if (item.isConverted && item.linkedTaskId != null) {
        return item.linkedTaskId!;
      }
      final meeting = await (select(
        meetings,
      )..where((t) => t.id.equals(item.meetingId))).getSingle();
      final taskId = await into(tasks).insert(
        TasksCompanion.insert(
          title: item.title,
          description: Value('Action item from meeting: ${meeting.title}'),
          priority: const Value('medium'),
          projectId: Value(meeting.projectId),
          meetingId: Value(meeting.id),
          dueAt: Value(meeting.startsAt),
        ),
      );
      await (update(
        meetingActionItems,
      )..where((t) => t.id.equals(actionItemId))).write(
        MeetingActionItemsCompanion(
          isConverted: const Value(true),
          linkedTaskId: Value(taskId),
        ),
      );
      return taskId;
    });
  }

  // ---------------- CLIENTS, PROJECTS, PAYMENTS, INVOICES ----------------
  Stream<List<Client>> watchAllClients() {
    return (select(clients)..orderBy([(t) => OrderingTerm.asc(t.name)])).watch();
  }

  Future<int> addClient(ClientsCompanion companion) =>
      into(clients).insert(companion);

  Future<void> updateClientById(int id, ClientsCompanion companion) async {
    await (update(clients)..where((t) => t.id.equals(id))).write(
      companion.copyWith(updatedAt: Value(DateTime.now())),
    );
  }

  Future<void> deleteClientById(int id) async {
    await (delete(clients)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<Project>> watchAllProjects() {
    return (select(projects)..orderBy([
          (t) => OrderingTerm.asc(t.deadlineAt, nulls: NullsOrder.last),
          (t) => OrderingTerm.desc(t.createdAt),
        ]))
        .watch();
  }

  Future<int> addProject(ProjectsCompanion companion) =>
      into(projects).insert(companion);

  Future<void> updateProjectById(int id, ProjectsCompanion companion) async {
    await (update(projects)..where((t) => t.id.equals(id))).write(
      companion.copyWith(updatedAt: Value(DateTime.now())),
    );
  }

  Future<void> deleteProjectById(int id) async {
    await (delete(projects)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<ProjectPayment>> watchAllPayments() {
    return (select(projectPayments)..orderBy([
          (t) => OrderingTerm.asc(t.status),
          (t) => OrderingTerm.desc(t.createdAt),
        ]))
        .watch();
  }

  Future<int> addPayment(
    ProjectPaymentsCompanion companion, {
    bool syncToTransactions = true,
  }) async {
    return transaction(() async {
      final paymentId = await into(projectPayments).insert(companion);
      final row = await (select(
        projectPayments,
      )..where((t) => t.id.equals(paymentId))).getSingle();
      if (syncToTransactions && row.status == 'received') {
        await _syncPaymentTransaction(row);
      }
      return paymentId;
    });
  }

  Future<void> markPaymentReceived(
    int paymentId, {
    String paymentMode = 'upi',
    bool syncToTransactions = true,
  }) async {
    await transaction(() async {
      await (update(
        projectPayments,
      )..where((t) => t.id.equals(paymentId))).write(
        ProjectPaymentsCompanion(
          status: const Value('received'),
          paymentMode: Value(paymentMode),
          paidAt: Value(DateTime.now()),
          updatedAt: Value(DateTime.now()),
        ),
      );
      if (syncToTransactions) {
        final row = await (select(
          projectPayments,
        )..where((t) => t.id.equals(paymentId))).getSingle();
        await _syncPaymentTransaction(row);
      }
    });
  }

  Future<void> _syncPaymentTransaction(ProjectPayment payment) async {
    final existing = await (select(
      transactions,
    )..where((t) => t.paymentId.equals(payment.id))).getSingleOrNull();
    if (existing != null) return;
    final clientCat = await (select(categories)
          ..where((t) => t.type.equals('income') & t.name.equals('Client Payment')))
        .getSingleOrNull();
    final project = await (select(
      projects,
    )..where((t) => t.id.equals(payment.projectId))).getSingleOrNull();
    await into(transactions).insert(
      TransactionsCompanion.insert(
        type: 'income',
        amountPaise: payment.amountPaise,
        categoryId: Value(clientCat?.id),
        paymentMode: Value(payment.paymentMode),
        note: Value(
          payment.notes.isNotEmpty
              ? payment.notes
              : 'Payment: ${project?.name ?? 'Project'}',
        ),
        clientId: Value(payment.clientId),
        projectId: Value(payment.projectId),
        paymentId: Value(payment.id),
        occurredAt: payment.paidAt ?? DateTime.now(),
      ),
    );
  }

  Future<void> deletePaymentById(int id) async {
    await transaction(() async {
      await (delete(transactions)..where((t) => t.paymentId.equals(id))).go();
      await (delete(projectPayments)..where((t) => t.id.equals(id))).go();
    });
  }

  Stream<List<Invoice>> watchAllInvoices() {
    return (select(invoices)..orderBy([(t) => OrderingTerm.desc(t.issuedAt)]))
        .watch();
  }

  Future<int> addInvoice(InvoicesCompanion companion) =>
      into(invoices).insert(companion);

  Future<String> generateNextInvoiceNumber() async {
    return transaction(() async {
      final prefix = await getSetting('invoice_prefix', fallback: 'FLW');
      final seqStr = await getSetting('next_invoice_seq', fallback: '1');
      final seq = int.tryParse(seqStr) ?? 1;
      await setSetting('next_invoice_seq', (seq + 1).toString());
      final year = DateTime.now().year;
      return '$prefix-$year-${seq.toString().padLeft(4, '0')}';
    });
  }

  // ---------------- LEADS ----------------
  static bool leadStatusDisallowsFollowUp(String status) =>
      status == 'not_interested' || status == 'won' || status == 'lost';

  Stream<List<Lead>> watchAllLeads() {
    return (select(leads)..orderBy([
          (t) => OrderingTerm.asc(t.followUpAt, nulls: NullsOrder.last),
          (t) => OrderingTerm.desc(t.updatedAt),
        ]))
        .watch();
  }

  Future<int> addLead(LeadsCompanion companion) {
    final status = companion.status.present ? companion.status.value : 'new_lead';
    final sanitized = leadStatusDisallowsFollowUp(status)
        ? companion.copyWith(followUpAt: const Value(null))
        : companion;
    return into(leads).insert(sanitized);
  }

  Future<void> updateLeadById(int id, LeadsCompanion companion) async {
    final existing = await (select(leads)..where((t) => t.id.equals(id)))
        .getSingle();
    final effectiveStatus = companion.status.present
        ? companion.status.value
        : existing.status;
    // Domain invariant: no follow-up date for Not interested / Won / Lost.
    final sanitized = leadStatusDisallowsFollowUp(effectiveStatus)
        ? companion.copyWith(followUpAt: const Value(null))
        : companion;
    await (update(leads)..where((t) => t.id.equals(id))).write(
      sanitized.copyWith(updatedAt: Value(DateTime.now())),
    );
  }

  Future<void> deleteLeadById(int id) async {
    await (delete(leads)..where((t) => t.id.equals(id))).go();
  }

  // ---------------- TIME TRACKER ----------------
  Stream<List<TimeEntry>> watchAllTimeEntries() {
    return (select(timeEntries)
          ..orderBy([(t) => OrderingTerm.desc(t.startedAt)]))
        .watch();
  }

  Stream<TimeEntry?> watchRunningTimer() {
    return (select(timeEntries)
          ..where((t) => t.endedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
          ..limit(1))
        .watchSingleOrNull();
  }

  Future<int> startTimer({
    required int projectId,
    int? taskId,
    String description = '',
    bool isBillable = true,
  }) async {
    return transaction(() async {
      await stopActiveTimers();
      return into(timeEntries).insert(
        TimeEntriesCompanion.insert(
          projectId: projectId,
          taskId: Value(taskId),
          description: Value(description.trim()),
          startedAt: DateTime.now(),
          isBillable: Value(isBillable),
        ),
      );
    });
  }

  Future<void> stopActiveTimers({DateTime? stoppedAt}) async {
    final now = stoppedAt ?? DateTime.now();
    final active = await (select(
      timeEntries,
    )..where((t) => t.endedAt.isNull())).get();
    for (final entry in active) {
      final secs = now.difference(entry.startedAt).inSeconds;
      await (update(timeEntries)..where((t) => t.id.equals(entry.id))).write(
        TimeEntriesCompanion(
          endedAt: Value(now),
          durationSeconds: Value(secs < 0 ? 0 : secs),
        ),
      );
    }
  }

  Future<int> addManualTimeEntry({
    required int projectId,
    int? taskId,
    required String description,
    required DateTime startedAt,
    required int durationSeconds,
    bool isBillable = true,
  }) {
    return into(timeEntries).insert(
      TimeEntriesCompanion.insert(
        projectId: projectId,
        taskId: Value(taskId),
        description: Value(description.trim()),
        startedAt: startedAt,
        endedAt: Value(startedAt.add(Duration(seconds: durationSeconds))),
        durationSeconds: Value(durationSeconds),
        isBillable: Value(isBillable),
      ),
    );
  }

  Future<void> deleteTimeEntry(int id) async {
    await (delete(timeEntries)..where((t) => t.id.equals(id))).go();
  }

  // ---------------- SUBSCRIPTIONS ----------------
  Stream<List<Subscription>> watchAllSubscriptions() {
    return (select(subscriptions)..orderBy([
          (t) => OrderingTerm.desc(t.isActive),
          (t) => OrderingTerm.asc(t.renewalDate),
        ]))
        .watch();
  }

  Future<int> addSubscription(SubscriptionsCompanion companion) =>
      into(subscriptions).insert(companion);

  Future<void> updateSubscriptionById(
    int id,
    SubscriptionsCompanion companion,
  ) async {
    await (update(subscriptions)..where((t) => t.id.equals(id))).write(
      companion.copyWith(updatedAt: Value(DateTime.now())),
    );
  }

  Future<void> markSubscriptionRenewed(int id) async {
    final sub = await (select(
      subscriptions,
    )..where((t) => t.id.equals(id))).getSingle();
    final current = sub.renewalDate;
    final next = switch (sub.billingCycle) {
      'monthly' => DateTime(current.year, current.month + 1, current.day),
      'quarterly' => DateTime(current.year, current.month + 3, current.day),
      _ => DateTime(current.year + 1, current.month, current.day),
    };
    await updateSubscriptionById(
      id,
      SubscriptionsCompanion(renewalDate: Value(next)),
    );
  }

  Future<void> deleteSubscriptionById(int id) async {
    await (delete(subscriptions)..where((t) => t.id.equals(id))).go();
  }

  // ---------------- HABITS & LOGS ----------------
  Stream<List<Habit>> watchAllHabits() {
    return (select(habits)
          ..where((t) => t.isArchived.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .watch();
  }

  Stream<List<HabitLog>> watchAllHabitLogs() {
    return select(habitLogs).watch();
  }

  Future<int> addHabit(HabitsCompanion companion) =>
      into(habits).insert(companion);

  Future<void> deleteHabitById(int id) async {
    await (delete(habits)..where((t) => t.id.equals(id))).go();
  }

  Future<void> toggleHabitCompletion(int habitId, String dateKey) async {
    final existing =
        await (select(habitLogs)..where(
              (t) => t.habitId.equals(habitId) & t.dateKey.equals(dateKey),
            ))
            .getSingleOrNull();
    if (existing != null) {
      await (delete(habitLogs)..where((t) => t.id.equals(existing.id))).go();
    } else {
      await into(habitLogs).insert(
        HabitLogsCompanion.insert(habitId: habitId, dateKey: dateKey),
      );
    }
  }

  // ---------------- CLEAR / BACKUP HELPERS ----------------
  Future<void> clearAllUserData() async {
    await transaction(() async {
      await customStatement('PRAGMA foreign_keys = OFF');
      await delete(habitLogs).go();
      await delete(habits).go();
      await delete(subscriptions).go();
      await delete(timeEntries).go();
      await delete(leads).go();
      await delete(invoices).go();
      await delete(projectPayments).go();
      await delete(projects).go();
      await delete(clients).go();
      await delete(meetingActionItems).go();
      await delete(meetings).go();
      await delete(notes).go();
      await delete(noteFolders).go();
      await delete(categoryBudgets).go();
      await delete(transactions).go();
      await delete(categories).go();
      await delete(reminders).go();
      await delete(subtasks).go();
      await delete(tasks).go();
      await delete(appSettings).go();
      await customStatement('PRAGMA foreign_keys = ON');
    });
    await SeedData.seed(this);
  }
}
