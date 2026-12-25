class ReleaseApkAsset {
  const ReleaseApkAsset({
    required this.name,
    required this.downloadUrl,
    required this.sizeBytes,
  });

  final String name;
  final String downloadUrl;
  final int sizeBytes;
}

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.tagName,
    required this.title,
    required this.releaseNotes,
    required this.releasePageUrl,
    required this.apkAsset,
  });

  final String currentVersion;
  final String latestVersion;
  final String tagName;
  final String title;
  final String releaseNotes;
  final String releasePageUrl;
  final ReleaseApkAsset? apkAsset;
}

class UpdateVersionComparator {
  UpdateVersionComparator._();

  /// Normalizes strings like "v1.2.3", "1.2.3+4", or "v1.2" into numeric parts.
  static List<int> parseParts(String version) {
    final cleaned = version
        .trim()
        .replaceFirst(RegExp(r'^[vV]'), '')
        .split('+')
        .first
        .split('-')
        .first;
    if (cleaned.isEmpty) return const [0];
    return cleaned
        .split('.')
        .map((segment) => int.tryParse(segment.trim()) ?? 0)
        .toList();
  }

  /// Returns true strictly when [candidate] is newer than [current].
  static bool isNewer({required String current, required String candidate}) {
    final a = parseParts(current);
    final b = parseParts(candidate);
    final maxLen = a.length > b.length ? a.length : b.length;
    for (var i = 0; i < maxLen; i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (bv > av) return true;
      if (bv < av) return false;
    }
    return false;
  }

  /// Picks the best APK asset for the device's primary ABI.
  static ReleaseApkAsset? pickBestApkAsset(
    List<ReleaseApkAsset> assets, {
    required String primaryAbi,
  }) {
    final apks = assets
        .where((a) => a.name.toLowerCase().endsWith('.apk'))
        .toList();
    if (apks.isEmpty) return null;

    final abi = primaryAbi.toLowerCase();
    for (final candidate in apks) {
      if (candidate.name.toLowerCase().contains(abi)) return candidate;
    }
    for (final fallback in const ['arm64-v8a', 'armeabi-v7a', 'universal']) {
      for (final candidate in apks) {
        if (candidate.name.toLowerCase().contains(fallback)) return candidate;
      }
    }
    return apks.first;
  }
}
