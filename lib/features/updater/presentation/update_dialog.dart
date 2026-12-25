import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/services/file_storage_service.dart';
import '../../../core/services/whatsapp_launcher.dart';
import '../../../core/widgets/flowly_button.dart';
import '../../../core/widgets/flowly_card.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_logo_mark.dart';
import '../../../core/widgets/flowly_sheet.dart';
import '../../../core/widgets/flowly_swipe_tile.dart';
import '../data/update_service.dart';
import '../domain/app_update_info.dart';

Future<void> showUpdateAvailableSheet(
  BuildContext context,
  AppUpdateInfo info,
) {
  return showFlowlySheet(
    context: context,
    builder: (_) => _UpdateAvailableSheet(info: info),
  );
}

class _UpdateAvailableSheet extends ConsumerStatefulWidget {
  const _UpdateAvailableSheet({required this.info});

  final AppUpdateInfo info;

  @override
  ConsumerState<_UpdateAvailableSheet> createState() =>
      _UpdateAvailableSheetState();
}

class _UpdateAvailableSheetState extends ConsumerState<_UpdateAvailableSheet> {
  bool _downloading = false;
  int _received = 0;
  int _total = 0;
  File? _downloadedApk;
  String? _statusNote;

  Future<void> _downloadAndInstall() async {
    final asset = widget.info.apkAsset;
    if (asset == null) {
      await UrlService.openUrl(widget.info.releasePageUrl);
      return;
    }

    if (_downloadedApk != null && await _downloadedApk!.exists()) {
      await _triggerInstall(_downloadedApk!);
      return;
    }

    setState(() {
      _downloading = true;
      _received = 0;
      _total = asset.sizeBytes;
      _statusNote = 'Downloading update...';
    });

    try {
      final file = await ref
          .read(updateServiceProvider)
          .downloadApk(
            asset,
            onProgress: (received, total) {
              if (!mounted) return;
              setState(() {
                _received = received;
                _total = total > 0 ? total : asset.sizeBytes;
              });
            },
          );
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _downloadedApk = file;
        _statusNote = 'Download complete — opening installer...';
      });
      await _triggerInstall(file);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _statusNote = 'Download failed. You can also download in browser.';
      });
      showFlowlyMessage(context, 'Update download failed: $e', isError: true);
    }
  }

  Future<void> _triggerInstall(File file) async {
    final res = await ref.read(updateServiceProvider).installApk(file.path);
    if (!mounted) return;
    switch (res) {
      case ApkInstallResult.launched:
        setState(() {
          _statusNote = 'Tap "Update" in the Android installer — your data stays safe!';
        });
      case ApkInstallResult.needsPermission:
        setState(() {
          _statusNote =
              'Allow "Install unknown apps" for Flowly, then tap Install Update again.';
        });
      case ApkInstallResult.failed:
        setState(() {
          _statusNote =
              'Could not open installer automatically. Try "Download in Browser".';
        });
    }
  }

  String _cleanNotes(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Bug fixes, performance improvements, and latest features.';
    }
    return trimmed
        .replaceAll('**', '')
        .replaceAll('`', '')
        .replaceAll(RegExp(r'^#+\s*', multiLine: true), '')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final asset = info.apkAsset;
    final progress = (_total > 0) ? (_received / _total).clamp(0.0, 1.0) : 0.0;

    return FlowlySheetContainer(
      title: 'Update Available!',
      subtitle: 'v${info.currentVersion}  →  v${info.latestVersion}',
      trailing: const FlowlyLogoMark(size: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              FlowlyBadge(
                label: 'New: ${info.tagName}',
                color: AppColors.primary,
                icon: Icons.new_releases_rounded,
              ),
              const FlowlyBadge(
                label: 'No uninstall needed • Data stays safe',
                color: AppColors.success,
                icon: Icons.shield_outlined,
              ),
              if (asset != null && asset.sizeBytes > 0)
                FlowlyBadge(
                  label: FileStorageService.formatFileSize(asset.sizeBytes),
                  color: AppColors.info,
                  icon: Icons.android_rounded,
                ),
            ],
          ),
          const SizedBox(height: AppTokens.s16),
          FlowlyCard(
            elevated: true,
            padding: const EdgeInsets.all(14),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 160),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("What's new", style: context.textStyles.titleSmall),
                    const SizedBox(height: 6),
                    Text(
                      _cleanNotes(info.releaseNotes),
                      style: context.textStyles.bodySmall?.copyWith(
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_downloading || _downloadedApk != null) ...[
            const SizedBox(height: AppTokens.s16),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: _downloading
                    ? (progress > 0 ? progress : null)
                    : 1.0,
                minHeight: 8,
                backgroundColor: context.borderColor,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.accent,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _downloading
                      ? '${FileStorageService.formatFileSize(_received)} / ${FileStorageService.formatFileSize(_total)}'
                      : 'Ready to install',
                  style: context.textStyles.labelSmall,
                ),
                Text(
                  _downloading ? '${(progress * 100).round()}%' : '100%',
                  style: context.textStyles.labelSmall?.copyWith(
                    color: AppColors.accent,
                  ),
                ),
              ],
            ),
          ],
          if (_statusNote != null) ...[
            const SizedBox(height: 8),
            Text(
              _statusNote!,
              style: context.textStyles.bodySmall?.copyWith(
                color: context.textPrimary,
              ),
            ),
          ],
          const SizedBox(height: AppTokens.s20),
          FlowlyButton(
            label: _downloading
                ? 'Downloading...'
                : _downloadedApk != null
                ? 'Install Update'
                : 'Download & Install',
            icon: _downloadedApk != null
                ? Icons.system_update_rounded
                : Icons.download_rounded,
            isLoading: _downloading,
            onPressed: _downloading ? null : _downloadAndInstall,
          ),
          const SizedBox(height: AppTokens.s12),
          Row(
            children: [
              Expanded(
                child: FlowlyButton(
                  label: 'Later',
                  variant: FlowlyButtonVariant.secondary,
                  height: 46,
                  onPressed: _downloading
                      ? null
                      : () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: AppTokens.s12),
              Expanded(
                child: FlowlyButton(
                  label: 'Browser',
                  icon: Icons.open_in_new_rounded,
                  variant: FlowlyButtonVariant.ghost,
                  height: 46,
                  onPressed: () => UrlService.openUrl(
                    asset?.downloadUrl ?? info.releasePageUrl,
                  ),
                ),
              ),
            ],
          ),
          Center(
            child: TextButton(
              onPressed: _downloading
                  ? null
                  : () async {
                      await ref
                          .read(databaseProvider)
                          .setSetting(
                            'skipped_update_version',
                            info.latestVersion,
                          );
                      if (context.mounted) Navigator.of(context).pop();
                    },
              child: Text(
                'Skip v${info.latestVersion}',
                style: context.textStyles.labelSmall?.copyWith(
                  color: context.textMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
