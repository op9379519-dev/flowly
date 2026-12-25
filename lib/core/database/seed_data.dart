import 'package:drift/drift.dart';

import 'app_database.dart';

class SeedData {
  SeedData._();

  static const defaultSettings = <String, String>{
    'user_name': 'Friend',
    'theme_mode': 'dark',
    'monthly_budget_paise': '2500000', // ₹25,000
    'monthly_income_target_paise': '10000000', // ₹1,00,000
    'app_lock_enabled': 'false',
    'app_lock_timeout_sec': '0',
    'wa_template':
        'Hi {contact}, I came across {business}. We help businesses grow with fast modern websites and digital setups. Would you be open to a quick 10-min chat?',
    'business_name': 'Flowly Studio',
    'business_phone': '',
    'business_email': '',
    'business_address': '',
    'business_gst': '',
    'invoice_prefix': 'FLW',
    'next_invoice_seq': '1',
    'budget_alert_80_month': '',
    'budget_alert_100_month': '',
    'default_meeting_alert_min': '15',
    'default_sub_alert_days': '7',
    'daily_habit_reminder_time': '',
    'onboarding_done': 'true',
    'skipped_update_version': '',
  };

  static Future<void> seed(AppDatabase db) async {
    final existingSettings = await db.select(db.appSettings).get();
    if (existingSettings.isEmpty) {
      await db.batch((batch) {
        batch.insertAll(
          db.appSettings,
          defaultSettings.entries
              .map((e) => AppSettingsCompanion.insert(key: e.key, value: e.value))
              .toList(),
          mode: InsertMode.insertOrIgnore,
        );
      });
    }

    final existingCats = await db.select(db.categories).get();
    if (existingCats.isEmpty) {
      final cats = [
        // Expense categories
        ('Food & Chai', 'expense', 'coffee', '#FF7A59', 0),
        ('Transport', 'expense', 'directions_car', '#4DA6FF', 1),
        ('Bills & Recharge', 'expense', 'receipt_long', '#FFB020', 2),
        ('Shopping', 'expense', 'shopping_bag', '#E85D9A', 3),
        ('Software & Tools', 'expense', 'dns', '#6C5CE7', 4),
        ('Health', 'expense', 'favorite', '#00C48C', 5),
        ('Rent & Utilities', 'expense', 'home', '#9B5DE5', 6),
        ('Entertainment', 'expense', 'movie', '#00D1B2', 7),
        ('Other Expense', 'expense', 'category', '#7D8597', 8),
        // Income categories
        ('Client Payment', 'income', 'work', '#00C48C', 0),
        ('Freelance', 'income', 'laptop', '#6C5CE7', 1),
        ('Salary', 'income', 'payments', '#00D1B2', 2),
        ('Refund / Cashback', 'income', 'savings', '#4DA6FF', 3),
        ('Other Income', 'income', 'trending_up', '#FFB020', 4),
      ];
      await db.batch((batch) {
        batch.insertAll(
          db.categories,
          cats
              .map(
                (c) => CategoriesCompanion.insert(
                  name: c.$1,
                  type: c.$2,
                  iconName: Value(c.$3),
                  colorHex: Value(c.$4),
                  isDefault: const Value(true),
                  sortOrder: Value(c.$5),
                ),
              )
              .toList(),
        );
      });
    }

    final existingFolders = await db.select(db.noteFolders).get();
    if (existingFolders.isEmpty) {
      await db.batch((batch) {
        batch.insertAll(db.noteFolders, [
          NoteFoldersCompanion.insert(
            name: 'Personal',
            colorHex: const Value('#6C5CE7'),
            sortOrder: const Value(0),
          ),
          NoteFoldersCompanion.insert(
            name: 'Work & Ideas',
            colorHex: const Value('#00D1B2'),
            sortOrder: const Value(1),
          ),
          NoteFoldersCompanion.insert(
            name: 'Meetings',
            colorHex: const Value('#FFB020'),
            sortOrder: const Value(2),
          ),
        ]);
      });
    }
  }
}
