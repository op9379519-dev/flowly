import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flowly/core/database/app_database.dart';
import 'package:flowly/core/services/file_storage_service.dart';
import 'package:flowly/features/settings/data/backup_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('BackupService exports and restores all core entities accurately', () async {
    final db1 = AppDatabase(NativeDatabase.memory());
    final backup1 = BackupService(db1, FileStorageService());

    await db1.setSetting('user_name', 'Ashish');
    final clientId = await db1.addClient(ClientsCompanion.insert(name: 'Test Client'));
    final projectId = await db1.addProject(
      ProjectsCompanion.insert(clientId: clientId, name: 'Flowly Web'),
    );
    await db1.addTask(
      TasksCompanion.insert(
        title: 'Build hero',
        projectId: Value(projectId),
      ),
    );
    await db1.addReminder(
      RemindersCompanion.insert(
        title: 'Pay hosting',
        remindAt: DateTime(2027, 1, 5, 9, 0),
        repeatRule: const Value('monthly'),
      ),
    );
    await db1.addLead(
      LeadsCompanion.insert(
        businessName: 'Cafe Aroma',
        phone: const Value('9876543210'),
      ),
    );
    await db1.addHabit(HabitsCompanion.insert(name: 'Cold outreach'));
    final snapshot = await backup1.exportToMap();
    await db1.close();

    final db2 = AppDatabase(NativeDatabase.memory());
    final backup2 = BackupService(db2, FileStorageService());
    await backup2.restoreFromMap(snapshot);

    expect(await db2.getSetting('user_name'), 'Ashish');
    expect((await db2.select(db2.clients).get()).single.name, 'Test Client');
    expect((await db2.select(db2.projects).get()).single.name, 'Flowly Web');
    expect((await db2.select(db2.tasks).get()).single.title, 'Build hero');
    expect((await db2.select(db2.reminders).get()).single.repeatRule, 'monthly');
    expect((await db2.select(db2.leads).get()).single.businessName, 'Cafe Aroma');
    expect((await db2.select(db2.habits).get()).single.name, 'Cold outreach');

    await db2.close();
  });
}
