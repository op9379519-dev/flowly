import 'package:flowly/core/services/file_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FileStorageService helpers', () {
    test('isImagePath detects common image formats case-insensitively', () {
      expect(FileStorageService.isImagePath('/tmp/receipt.jpg'), isTrue);
      expect(FileStorageService.isImagePath('/tmp/photo.PNG'), isTrue);
      expect(FileStorageService.isImagePath('/tmp/scan.webp'), isTrue);
      expect(FileStorageService.isImagePath('/tmp/bill.pdf'), isFalse);
      expect(FileStorageService.isImagePath('/tmp/report.xlsx'), isFalse);
    });

    test('isPdfPath detects PDF files', () {
      expect(FileStorageService.isPdfPath('/tmp/invoice.pdf'), isTrue);
      expect(FileStorageService.isPdfPath('/tmp/invoice.PDF'), isTrue);
      expect(FileStorageService.isPdfPath('/tmp/invoice.jpg'), isFalse);
    });

    test('displayName strips internal storage prefixes cleanly', () {
      expect(
        FileStorageService.displayName('/docs/att_a1b2c3d4_electricity_bill.pdf'),
        'electricity_bill.pdf',
      );
      expect(
        FileStorageService.displayName(
          '/docs/bill_12345678-1234-1234-1234-1234567890ab.jpg',
        ),
        'Bill photo.jpg',
      );
      expect(
        FileStorageService.displayName('/docs/custom_doc.docx'),
        'custom_doc.docx',
      );
    });

    test('formatFileSize formats bytes, KB, and MB', () {
      expect(FileStorageService.formatFileSize(512), '512 B');
      expect(FileStorageService.formatFileSize(2048), '2.0 KB');
      expect(FileStorageService.formatFileSize(5 * 1024 * 1024), '5.0 MB');
    });
  });
}
