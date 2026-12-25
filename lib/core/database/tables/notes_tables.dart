import 'package:drift/drift.dart';

class NoteFolders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get colorHex => text().withDefault(const Constant('#6C5CE7'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@TableIndex(name: 'idx_notes_folder', columns: {#folderId})
@TableIndex(name: 'idx_notes_pin_updated', columns: {#isPinned, #updatedAt})
class Notes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get folderId => integer()
      .nullable()
      .references(NoteFolders, #id, onDelete: KeyAction.setNull)();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get body => text().withDefault(const Constant(''))();
  // JSON list: [{"id":"...","text":"...","done":false}]
  TextColumn get checklistJson => text().withDefault(const Constant('[]'))();
  TextColumn get tagsCsv => text().withDefault(const Constant(''))();
  TextColumn get voiceNotePath => text().nullable()();
  IntColumn get voiceDurationSec => integer().nullable()();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  BoolColumn get isLocked => boolean().withDefault(const Constant(false))();
  TextColumn get colorHex => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
