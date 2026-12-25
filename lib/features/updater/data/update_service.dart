import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;

import '../domain/app_update_info.dart';

enum ApkInstallResult { launched, needsPermission, failed }

class UpdateService {
  UpdateService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _channel = MethodChannel('com.flowly.app/updater');
  static const latestReleaseApi =
      'https://api.github.com/repos/op9379519-dev/flowly/releases/latest';
  static const releasesPageFallback =
      'https://github.com/op9379519-dev/flowly/releases/latest';

  Future<String> getInstalledVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version;
    } catch (_) {
      return '0.0.0';
    }
  }

  Future<String> _getPrimaryAbi() async {
    if (kIsWeb || !Platform.isAndroid) return 'arm64-v8a';
    try {
      final abi = await _channel.invokeMethod<String>('getPrimaryAbi');
      return (abi != null && abi.isNotEmpty) ? abi : 'arm64-v8a';
    } catch (_) {
      return 'arm64-v8a';
    }
  }

  Future<Directory?> _getUpdatesDir() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      final path = await _channel.invokeMethod<String>('getUpdatesDir');
      if (path == null || path.isEmpty) return null;
      final dir = Directory(path);
      if (!await dir.exists()) await dir.create(recursive: true);
      return dir;
    } catch (_) {
      return null;
    }
  }

  /// Checks GitHub Releases API for a newer version.
  /// Returns `null` when up to date, offline, or on any transient error.
  Future<AppUpdateInfo?> checkForUpdate({
    String? skippedVersion,
    bool ignoreSkipped = false,
  }) async {
    try {
      final current = await getInstalledVersion();
      final response = await _client
          .get(
            Uri.parse(latestReleaseApi),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'X-GitHub-Api-Version': '2022-11-28',
              'User-Agent': 'Flowly-Android-Updater',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['draft'] == true || data['prerelease'] == true) return null;

      final tagName = (data['tag_name'] as String? ?? '').trim();
      final latestVersion = tagName.replaceFirst(RegExp(r'^[vV]'), '');
      if (latestVersion.isEmpty) return null;

      if (!UpdateVersionComparator.isNewer(
        current: current,
        candidate: latestVersion,
      )) {
        return null;
      }

      if (!ignoreSkipped &&
          skippedVersion != null &&
          skippedVersion == latestVersion) {
        return null;
      }

      final rawAssets = data['assets'] as List<dynamic>? ?? const [];
      final assets = rawAssets
          .whereType<Map<String, dynamic>>()
          .map(
            (a) => ReleaseApkAsset(
              name: a['name'] as String? ?? '',
              downloadUrl: a['browser_download_url'] as String? ?? '',
              sizeBytes: (a['size'] as num?)?.toInt() ?? 0,
            ),
          )
          .where((a) => a.downloadUrl.isNotEmpty)
          .toList();

      final abi = await _getPrimaryAbi();
      final bestAsset = UpdateVersionComparator.pickBestApkAsset(
        assets,
        primaryAbi: abi,
      );

      return AppUpdateInfo(
        currentVersion: current,
        latestVersion: latestVersion,
        tagName: tagName,
        title: (data['name'] as String?)?.trim().isNotEmpty == true
            ? (data['name'] as String).trim()
            : 'Flowly $tagName',
        releaseNotes: (data['body'] as String? ?? '').trim(),
        releasePageUrl:
            (data['html_url'] as String?) ?? releasesPageFallback,
        apkAsset: bestAsset,
      );
    } catch (e) {
      debugPrint('Update check skipped: $e');
      return null;
    }
  }

  /// Streams the APK into Android's private updates cache directory.
  Future<File> downloadApk(
    ReleaseApkAsset asset, {
    required void Function(int receivedBytes, int totalBytes) onProgress,
  }) async {
    final dir = await _getUpdatesDir();
    if (dir == null) {
      throw UnsupportedError('In-app download is supported on Android only');
    }
    // Remove previous cached update APKs to keep storage clean.
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.apk')) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }

    final safeName = asset.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final file = File(p.join(dir.path, safeName));
    final request = http.Request('GET', Uri.parse(asset.downloadUrl));
    final streamed = await _client.send(request);
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw HttpException(
        'Download failed (HTTP ${streamed.statusCode})',
        uri: Uri.parse(asset.downloadUrl),
      );
    }

    final total = streamed.contentLength ?? asset.sizeBytes;
    var received = 0;
    final sink = file.openWrite();
    try {
      await for (final chunk in streamed.stream) {
        sink.add(chunk);
        received += chunk.length;
        onProgress(received, total);
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
    return file;
  }

  /// Hands the downloaded APK to Android's native installer (updates in-place).
  Future<ApkInstallResult> installApk(String filePath) async {
    if (kIsWeb || !Platform.isAndroid) return ApkInstallResult.failed;
    try {
      final res = await _channel.invokeMethod<String>('installApk', {
        'path': filePath,
      });
      return switch (res) {
        'launched' => ApkInstallResult.launched,
        'needs_permission' => ApkInstallResult.needsPermission,
        _ => ApkInstallResult.failed,
      };
    } catch (e) {
      debugPrint('installApk failed: $e');
      return ApkInstallResult.failed;
    }
  }
}
