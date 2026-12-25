import 'package:drift/drift.dart';

import 'work_tables.dart';

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  // expense | income
  TextColumn get type => text()();
  TextColumn get iconName => text().withDefault(const Constant('category'))();
  TextColumn get colorHex => text().withDefault(const Constant('#6C5CE7'))();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

@TableIndex(name: 'idx_transactions_occurred', columns: {#occurredAt})
@TableIndex(
  name: 'idx_transactions_type_date',
  columns: {#type, #occurredAt},
)
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  // expense | income
  TextColumn get type => text()();
  IntColumn get amountPaise => integer()();
  IntColumn get categoryId => integer()
      .nullable()
      .references(Categories, #id, onDelete: KeyAction.setNull)();
  // upi | cash | card | bank
  TextColumn get paymentMode => text().withDefault(const Constant('upi'))();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get billPhotoPath => text().nullable()();
  IntColumn get clientId =>
      integer().nullable().references(Clients, #id, onDelete: KeyAction.setNull)();
  IntColumn get projectId => integer()
      .nullable()
      .references(Projects, #id, onDelete: KeyAction.setNull)();
  IntColumn get paymentId => integer()
      .nullable()
      .references(ProjectPayments, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class CategoryBudgets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId =>
      integer().references(Categories, #id, onDelete: KeyAction.cascade)();
  // YYYY-MM
  TextColumn get monthKey => text()();
  IntColumn get limitPaise => integer()();
  BoolColumn get alert80Sent => boolean().withDefault(const Constant(false))();
  BoolColumn get alert100Sent => boolean().withDefault(const Constant(false))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {categoryId, monthKey},
  ];
}
