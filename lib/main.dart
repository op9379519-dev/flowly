import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'core/database/app_database.dart';
import 'core/notifications/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = AppDatabase();
  final notifications = NotificationService(db);
  try {
    await notifications.init();
    // Reconcile active exact alarms on startup (complements Android boot receiver).
    notifications.reconcileAll().catchError((Object e) {
      debugPrint('Alarm reconciliation error: $e');
    });
  } catch (e) {
    debugPrint('Startup notification init error: $e');
  }

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
      child: const FlowlyApp(),
    ),
  );
}
