import 'package:drift/drift.dart';

import 'tasks_tables.dart';
import 'work_tables.dart';

@TableIndex(name: 'idx_meetings_starts_at', columns: {#startsAt})
class Meetings extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 250)();
  TextColumn get agenda => text().withDefault(const Constant(''))();
  TextColumn get meetingLink => text().nullable()();
  TextColumn get location => text().nullable()();
  DateTimeColumn get startsAt => dateTime()();
  DateTimeColumn get endsAt => dateTime()();
  IntColumn get earlyAlertMinutes => integer().withDefault(const Constant(15))();
  IntColumn get clientId =>
      integer().nullable().references(Clients, #id, onDelete: KeyAction.setNull)();
  IntColumn get projectId => integer()
      .nullable()
      .references(Projects, #id, onDelete: KeyAction.setNull)();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class MeetingActionItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get meetingId =>
      integer().references(Meetings, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text().withLength(min: 1, max: 250)();
  BoolColumn get isConverted => boolean().withDefault(const Constant(false))();
  IntColumn get linkedTaskId =>
      integer().nullable().references(Tasks, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
