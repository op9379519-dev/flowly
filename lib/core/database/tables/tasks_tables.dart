import 'package:drift/drift.dart';

import 'meetings_tables.dart';
import 'work_tables.dart';

@TableIndex(name: 'idx_tasks_status_order', columns: {#status, #sortOrder})
@TableIndex(name: 'idx_tasks_due_at', columns: {#dueAt})
class Tasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 300)();
  TextColumn get description => text().withDefault(const Constant(''))();
  // todo | doing | done
  TextColumn get status => text().withDefault(const Constant('todo'))();
  // low | medium | high | urgent
  TextColumn get priority => text().withDefault(const Constant('medium'))();
  DateTimeColumn get dueAt => dateTime().nullable()();
  DateTimeColumn get reminderAt => dateTime().nullable()();
  IntColumn get projectId =>
      integer().nullable().references(Projects, #id, onDelete: KeyAction.setNull)();
  IntColumn get meetingId =>
      integer().nullable().references(Meetings, #id, onDelete: KeyAction.setNull)();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class Subtasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get taskId =>
      integer().references(Tasks, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text().withLength(min: 1, max: 250)();
  BoolColumn get isDone => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
