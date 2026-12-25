import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/notifications/notification_service.dart';
import '../core/services/auth_service.dart';
import '../core/services/file_storage_service.dart';
import '../features/updater/data/update_service.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(ref.watch(databaseProvider));
});

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final fileStorageProvider = Provider<FileStorageService>(
  (ref) => FileStorageService(),
);

final updateServiceProvider = Provider<UpdateService>(
  (ref) => UpdateService(),
);

final installedVersionProvider = FutureProvider<String>((ref) {
  return ref.watch(updateServiceProvider).getInstalledVersion();
});

// Settings stream & theme mode
final settingsMapProvider = StreamProvider<Map<String, String>>((ref) {
  return ref.watch(databaseProvider).watchSettingsMap();
});

final themeModeProvider = Provider<ThemeMode>((ref) {
  final settings = ref.watch(settingsMapProvider).value;
  final mode = settings?['theme_mode'] ?? 'dark';
  return switch (mode) {
    'light' => ThemeMode.light,
    'system' => ThemeMode.system,
    _ => ThemeMode.dark,
  };
});

// Core reactive entity streams
final tasksProvider = StreamProvider<List<Task>>((ref) {
  return ref.watch(databaseProvider).watchAllTasks();
});

final subtasksProvider = StreamProvider<List<Subtask>>((ref) {
  return ref.watch(databaseProvider).watchAllSubtasks();
});

final remindersProvider = StreamProvider<List<Reminder>>((ref) {
  return ref.watch(databaseProvider).watchAllReminders();
});

final categoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(databaseProvider).watchCategories();
});

final transactionsProvider = StreamProvider<List<Transaction>>((ref) {
  return ref.watch(databaseProvider).watchAllTransactions();
});

final noteFoldersProvider = StreamProvider<List<NoteFolder>>((ref) {
  return ref.watch(databaseProvider).watchNoteFolders();
});

final notesProvider = StreamProvider<List<Note>>((ref) {
  return ref.watch(databaseProvider).watchAllNotes();
});

final meetingsProvider = StreamProvider<List<Meeting>>((ref) {
  return ref.watch(databaseProvider).watchAllMeetings();
});

final clientsProvider = StreamProvider<List<Client>>((ref) {
  return ref.watch(databaseProvider).watchAllClients();
});

final projectsProvider = StreamProvider<List<Project>>((ref) {
  return ref.watch(databaseProvider).watchAllProjects();
});

final paymentsProvider = StreamProvider<List<ProjectPayment>>((ref) {
  return ref.watch(databaseProvider).watchAllPayments();
});

final invoicesProvider = StreamProvider<List<Invoice>>((ref) {
  return ref.watch(databaseProvider).watchAllInvoices();
});

final leadsProvider = StreamProvider<List<Lead>>((ref) {
  return ref.watch(databaseProvider).watchAllLeads();
});

final timeEntriesProvider = StreamProvider<List<TimeEntry>>((ref) {
  return ref.watch(databaseProvider).watchAllTimeEntries();
});

final runningTimerProvider = StreamProvider<TimeEntry?>((ref) {
  return ref.watch(databaseProvider).watchRunningTimer();
});

final subscriptionsProvider = StreamProvider<List<Subscription>>((ref) {
  return ref.watch(databaseProvider).watchAllSubscriptions();
});

final habitsProvider = StreamProvider<List<Habit>>((ref) {
  return ref.watch(databaseProvider).watchAllHabits();
});

final habitLogsProvider = StreamProvider<List<HabitLog>>((ref) {
  return ref.watch(databaseProvider).watchAllHabitLogs();
});

/// Session state: unlocked note IDs (cleared when app goes background / locked).
class UnlockedNotesNotifier extends Notifier<Set<int>> {
  @override
  Set<int> build() => <int>{};

  void unlock(int id) => state = {...state, id};
  void lock(int id) => state = state.where((e) => e != id).toSet();
  void lockAll() => state = <int>{};
}

final unlockedNotesProvider = NotifierProvider<UnlockedNotesNotifier, Set<int>>(
  UnlockedNotesNotifier.new,
);

/// Active Work hub sub-tab index (0 Clients, 1 Leads, 2 Meetings, 3 Time).
class WorkTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

final workTabProvider = NotifierProvider<WorkTabNotifier, int>(
  WorkTabNotifier.new,
);
