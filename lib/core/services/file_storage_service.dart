import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class FileStorageService {
  static const _uuid = Uuid();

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
