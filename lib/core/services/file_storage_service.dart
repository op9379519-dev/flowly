import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class FileStorageService {
  static const _uuid = Uuid();

  static const _imageExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.gif',
    '.bmp',
    '.heic',
    '.heif',
  };

  static bool isImagePath(String path) =>
      _imageExtensions.contains(p.extension(path).toLowerCase());

  static bool isPdfPath(String path) =>
      p.extension(path).toLowerCase() == '.pdf';

  static String displayName(String path) {
    final base = p.basename(path);
    final attMatch = RegExp(r'^att_[0-9a-fA-F]{8}_(.+)$').firstMatch(base);
    if (attMatch != null) return attMatch.group(1)!;
    final billMatch = RegExp(
      r'^bill_[0-9a-fA-F-]{36}(\.[a-zA-Z0-9]+)$',
    ).firstMatch(base);
    if (billMatch != null) return 'Bill photo${billMatch.group(1)}';
    return base;
  }

  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<Directory> get _baseDir async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'flowly_media'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<Directory> subdir(String name) async {
    final base = await _baseDir;
    final dir = Directory(p.join(base.path, name));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<String> copyBillPhoto(String sourcePath) async {
    final dir = await subdir('bills');
    final ext = p.extension(sourcePath).isNotEmpty
        ? p.extension(sourcePath)
        : '.jpg';
    final dest = p.join(dir.path, 'bill_${_uuid.v4()}$ext');
    await File(sourcePath).copy(dest);
    return dest;
  }

  /// Copies any user-selected attachment (image, PDF, doc, spreadsheet, etc.)
  /// into `flowly_media/bills/` so full `.flowly` ZIP backups include it automatically.
  Future<String> copyAttachment(
    String sourcePath, {
    String? originalName,
  }) async {
    final dir = await subdir('bills');
    final rawName = (originalName != null && originalName.trim().isNotEmpty)
        ? originalName.trim()
        : p.basename(sourcePath);
    final sanitized = rawName
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final shortId = _uuid.v4().substring(0, 8);
    final dest = p.join(
      dir.path,
      'att_${shortId}_${sanitized.isEmpty ? 'file' : sanitized}',
    );
    await File(sourcePath).copy(dest);
    return dest;
  }

  Future<String> newVoiceNotePath() async {
    final dir = await subdir('voice_notes');
    return p.join(dir.path, 'voice_${_uuid.v4()}.m4a');
  }

  Future<String> invoicePdfPath(String invoiceNumber) async {
    final dir = await subdir('invoices');
    final safe = invoiceNumber.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return p.join(dir.path, 'invoice_$safe.pdf');
  }

  Future<String> exportFilePath(String filename) async {
    final dir = await subdir('exports');
    return p.join(dir.path, filename);
  }

  Future<void> deleteIfExists(String? path) async {
    if (path == null || path.isEmpty) return;
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }
}
