import 'package:flowly/features/updater/domain/app_update_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UpdateVersionComparator', () {
    test('detects newer patch, minor, and major versions', () {
      expect(
        UpdateVersionComparator.isNewer(current: '1.0.2', candidate: '1.0.3'),
        isTrue,
      );
      expect(
        UpdateVersionComparator.isNewer(current: '1.0.9', candidate: '1.1.0'),
        isTrue,
      );
      expect(
        UpdateVersionComparator.isNewer(current: '1.9.9', candidate: 'v2.0.0'),
        isTrue,
      );
    });

    test('returns false for same or older versions', () {
      expect(
        UpdateVersionComparator.isNewer(current: '1.0.3', candidate: 'v1.0.3'),
        isFalse,
      );
      expect(
        UpdateVersionComparator.isNewer(current: '1.2.0', candidate: '1.1.9'),
        isFalse,
      );
      expect(
        UpdateVersionComparator.isNewer(current: '1.0.3+4', candidate: '1.0.3'),
        isFalse,
      );
    });

    test('picks exact matching ABI APK asset with safe fallback', () {
      const assets = [
        ReleaseApkAsset(
          name: 'app-armeabi-v7a-release.apk',
          downloadUrl: 'https://example.com/v7.apk',
          sizeBytes: 100,
        ),
        ReleaseApkAsset(
          name: 'app-arm64-v8a-release.apk',
          downloadUrl: 'https://example.com/arm64.apk',
          sizeBytes: 200,
        ),
        ReleaseApkAsset(
          name: 'app-x86_64-release.apk',
          downloadUrl: 'https://example.com/x64.apk',
          sizeBytes: 300,
        ),
      ];

      expect(
        UpdateVersionComparator.pickBestApkAsset(
          assets,
          primaryAbi: 'arm64-v8a',
        )?.name,
        'app-arm64-v8a-release.apk',
      );
      expect(
        UpdateVersionComparator.pickBestApkAsset(
          assets,
          primaryAbi: 'armeabi-v7a',
        )?.name,
        'app-armeabi-v7a-release.apk',
      );
      expect(
        UpdateVersionComparator.pickBestApkAsset(
          assets,
          primaryAbi: 'unknown-abi',
        )?.name,
        'app-arm64-v8a-release.apk',
      );
    });
  });
}
