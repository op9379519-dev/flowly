import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/widgets/flowly_button.dart';
import '../../../core/widgets/flowly_logo_mark.dart';

class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  bool _unlocked = false;
  bool _checking = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      // Relock notes immediately when backgrounded.
      ref.read(unlockedNotesProvider.notifier).lockAll();
      final lockOn =
          ref.read(settingsMapProvider).value?['app_lock_enabled'] == 'true';
      if (lockOn && state == AppLifecycleState.paused) {
        setState(() => _unlocked = false);
      }
    } else if (state == AppLifecycleState.resumed && !_unlocked) {
      final lockOn =
          ref.read(settingsMapProvider).value?['app_lock_enabled'] == 'true';
      if (lockOn) _promptAuth();
    }
  }

  Future<void> _promptAuth() async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      final ok = await ref
          .read(authServiceProvider)
          .authenticate(reason: 'Unlock Flowly');
      if (mounted && ok) {
        setState(() => _unlocked = true);
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsMapProvider);
    if (settingsAsync.hasError) {
      return widget.child;
    }
    if (!settingsAsync.hasValue) {
      return const Scaffold(
        body: Center(child: FlowlyLogoMark(size: 72)),
      );
    }
    final lockEnabled = settingsAsync.value?['app_lock_enabled'] == 'true';
    if (!lockEnabled) return widget.child;

    if (!_initialized) {
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _promptAuth());
    }

    if (_unlocked) return widget.child;

    return Scaffold(
      backgroundColor: context.bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.s32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const FlowlyLogoMark(size: 84),
              const SizedBox(height: AppTokens.s24),
              Text('Flowly is Locked', style: context.textStyles.headlineLarge),
              const SizedBox(height: AppTokens.s8),
              Text(
                'Sab kuch ek flow mein — verify with biometrics or device PIN to continue.',
                textAlign: TextAlign.center,
                style: context.textStyles.bodyMedium,
              ),
              const SizedBox(height: AppTokens.s32),
              FlowlyButton(
                label: 'Unlock Flowly',
                icon: Icons.fingerprint_rounded,
                isLoading: _checking,
                onPressed: _promptAuth,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
