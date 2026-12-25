import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../utils/date_utils.dart';

class ActiveTimerBanner extends ConsumerStatefulWidget {
  const ActiveTimerBanner({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  ConsumerState<ActiveTimerBanner> createState() => _ActiveTimerBannerState();
}

class _ActiveTimerBannerState extends ConsumerState<ActiveTimerBanner> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && ref.read(runningTimerProvider).value != null) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final running = ref.watch(runningTimerProvider).value;
    if (running == null) return const SizedBox.shrink();

    final projects = ref.watch(projectsProvider).value ?? const [];
    final projectName = projects
        .where((p) => p.id == running.projectId)
        .map((p) => p.name)
        .firstOrNull;
    final elapsed = DateTime.now()
        .difference(running.startedAt)
        .inSeconds
        .clamp(0, 864000);

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppTokens.s12),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.s16,
          vertical: AppTokens.s12,
        ),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(AppTokens.radiusCard),
          boxShadow: AppTokens.primaryGlow(context.isDark),
        ),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: AppColors.accentSoft,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppTokens.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    projectName ?? 'Active Timer',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.titleSmall?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    running.description.isNotEmpty
                        ? running.description
                        : 'Tracking time...',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              FlowlyDateUtils.formatTimerClock(elapsed),
              style: context.textStyles.titleSmall?.copyWith(
                color: Colors.white,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: AppTokens.s8),
            IconButton.filled(
              onPressed: () {
                HapticFeedback.mediumImpact();
                ref.read(databaseProvider).stopActiveTimers();
              },
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.stop_rounded, size: 20),
              tooltip: 'Stop timer',
            ),
          ],
        ),
      ),
    );
  }
}
