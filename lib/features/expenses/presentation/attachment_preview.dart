import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/services/file_storage_service.dart';
import '../../../core/widgets/flowly_avatar.dart';
import '../../../core/widgets/flowly_button.dart';
import '../../../core/widgets/flowly_card.dart';

IconData attachmentIconForPath(String path) {
  if (FileStorageService.isImagePath(path)) return Icons.receipt_rounded;
  final ext = p.extension(path).toLowerCase();
  return switch (ext) {
    '.pdf' => Icons.picture_as_pdf_rounded,
    '.xls' || '.xlsx' || '.csv' => Icons.table_chart_rounded,
    '.doc' || '.docx' || '.txt' || '.rtf' => Icons.description_rounded,
    '.zip' || '.rar' || '.7z' => Icons.folder_zip_rounded,
    _ => Icons.attach_file_rounded,
  };
}

Color attachmentColorForPath(String path) {
  if (FileStorageService.isImagePath(path)) return AppColors.primary;
  final ext = p.extension(path).toLowerCase();
  return switch (ext) {
    '.pdf' => AppColors.danger,
    '.xls' || '.xlsx' || '.csv' => AppColors.success,
    '.doc' || '.docx' || '.txt' || '.rtf' => AppColors.info,
    '.zip' || '.rar' || '.7z' => AppColors.warning,
    _ => AppColors.accent,
  };
}

String attachmentSizeLabel(String path) {
  final file = File(path);
  if (!file.existsSync()) return 'File missing';
  return FileStorageService.formatFileSize(file.lengthSync());
}

Future<void> shareAttachment(String path) {
  return SharePlus.instance.share(
    ShareParams(
      files: [XFile(path)],
      subject: FileStorageService.displayName(path),
    ),
  );
}

void showAttachmentPreviewDialog(BuildContext context, String path) {
  final isImage = FileStorageService.isImagePath(path);
  final exists = File(path).existsSync();
  final name = FileStorageService.displayName(path);

  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.all(AppTokens.s20),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.s16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                FlowlyIconBox(
                  icon: attachmentIconForPath(path),
                  color: attachmentColorForPath(path),
                  size: 36,
                ),
                const SizedBox(width: AppTokens.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ctx.textStyles.titleSmall,
                      ),
                      Text(
                        attachmentSizeLabel(path),
                        style: ctx.textStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.s12),
            if (!exists)
              Container(
                padding: const EdgeInsets.all(AppTokens.s24),
                decoration: BoxDecoration(
                  color: ctx.cardElevatedColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: const Text('Attached file is missing on device.'),
              )
            else if (isImage)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.55,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.file(File(path), fit: BoxFit.contain),
                ),
              )
            else
              FlowlyCard(
                elevated: true,
                child: Row(
                  children: [
                    FlowlyIconBox(
                      icon: attachmentIconForPath(path),
                      color: attachmentColorForPath(path),
                    ),
                    const SizedBox(width: AppTokens.s12),
                    Expanded(
                      child: Text(
                        'Tap "Open / Share" below to view this file in another app.',
                        style: ctx.textStyles.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppTokens.s16),
            if (exists)
              FlowlyButton(
                label: 'Open / Share',
                icon: Icons.open_in_new_rounded,
                height: 46,
                onPressed: () => shareAttachment(path),
              ),
          ],
        ),
      ),
    ),
  );
}
