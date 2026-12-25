import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/settings/presentation/app_lock_gate.dart';
import 'providers.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class FlowlyApp extends ConsumerWidget {
  const FlowlyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'Flowly',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: appRouter,
      builder: (context, child) => AppLockGate(child: child ?? const SizedBox()),
    );
  }
}
