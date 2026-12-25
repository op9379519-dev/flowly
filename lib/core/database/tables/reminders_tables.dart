import 'package:drift/drift.dart';

@TableIndex(
  name: 'idx_reminders_schedule',
  columns: {#isEnabled, #isCompleted, #remindAt},
)
class Reminders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 250)();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get remindAt => dateTime()();
  // none | daily | weekly | monthly | yearly
  TextColumn get repeatRule => text().withDefault(const Constant('none'))();
  IntColumn get repeatInterval => integer().withDefault(const Constant(1))();
  DateTimeColumn get snoozedUntil => dateTime().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
  DateTimeColumn get lastTriggeredAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
