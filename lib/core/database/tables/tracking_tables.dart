import 'package:drift/drift.dart';

import 'tasks_tables.dart';
import 'work_tables.dart';

@TableIndex(name: 'idx_time_entries_project', columns: {#projectId, #startedAt})
class TimeEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get projectId =>
      integer().references(Projects, #id, onDelete: KeyAction.cascade)();
  IntColumn get taskId =>
      integer().nullable().references(Tasks, #id, onDelete: KeyAction.setNull)();
  TextColumn get description => text().withDefault(const Constant(''))();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  IntColumn get durationSeconds => integer().withDefault(const Constant(0))();
  BoolColumn get isBillable => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@TableIndex(name: 'idx_subs_active_renewal', columns: {#isActive, #renewalDate})
class Subscriptions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 160)();
  // domain | hosting | ssl | software | other
  TextColumn get category => text().withDefault(const Constant('domain'))();
  TextColumn get provider => text().withDefault(const Constant(''))();
  IntColumn get clientId =>
      integer().nullable().references(Clients, #id, onDelete: KeyAction.setNull)();
  IntColumn get projectId => integer()
      .nullable()
      .references(Projects, #id, onDelete: KeyAction.setNull)();
  IntColumn get amountPaise => integer().withDefault(const Constant(0))();
  // monthly | quarterly | yearly | custom
  TextColumn get billingCycle => text().withDefault(const Constant('yearly'))();
  DateTimeColumn get renewalDate => dateTime()();
  IntColumn get alertDaysBefore => integer().withDefault(const Constant(7))();
  BoolColumn get autoRenew => boolean().withDefault(const Constant(false))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class Habits extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get iconName => text().withDefault(const Constant('bolt'))();
  TextColumn get colorHex => text().withDefault(const Constant('#00D1B2'))();
  IntColumn get targetPerDay => integer().withDefault(const Constant(1))();
  TextColumn get reminderTime => text().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@TableIndex(name: 'idx_habit_logs_date', columns: {#dateKey})
class HabitLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get habitId =>
      integer().references(Habits, #id, onDelete: KeyAction.cascade)();
  // YYYY-MM-DD
  TextColumn get dateKey => text()();
  IntColumn get count => integer().withDefault(const Constant(1))();
  DateTimeColumn get completedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
    {habitId, dateKey},
  ];
}
