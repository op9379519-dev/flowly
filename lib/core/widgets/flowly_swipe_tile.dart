import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';

/// Swipe right to complete/toggle, swipe left to delete, with snackbar Undo helper.
class FlowlySwipeTile extends StatelessWidget {
  const FlowlySwipeTile({
    super.key,
    required this.tileKey,
    required this.child,
    this.onComplete,
    this.onDelete,
    this.completeLabel = 'Done',
    this.completeIcon = Icons.check_rounded,
    this.deleteLabel = 'Delete',
  });

  final Key tileKey;
  final Widget child;
  final VoidCallback? onComplete;
  final VoidCallback? onDelete;
  final String completeLabel;
  final IconData completeIcon;
  final String deleteLabel;

  @override
  Widget build(BuildContext context) {
    final direction = onComplete != null && onDelete != null
        ? DismissDirection.horizontal
        : onComplete != null
        ? DismissDirection.startToEnd
        : DismissDirection.endToStart;

    return Dismissible(
      key: tileKey,
      direction: direction,
      confirmDismiss: (dir) async {
        HapticFeedback.mediumImpact();
        if (dir == DismissDirection.startToEnd && onComplete != null) {
          onComplete!();
          return false;
        }
        return onDelete != null;
      },
      onDismissed: (dir) {
        if (dir == DismissDirection.endToStart) {
          onDelete?.call();
        }
      },
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.s20),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        ),
        child: Row(
          children: [
            Icon(completeIcon, color: AppColors.success),
            const SizedBox(width: AppTokens.s8),
            Text(
              completeLabel,
              style: context.textStyles.labelLarge?.copyWith(
                color: AppColors.success,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppTokens.s20),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              deleteLabel,
              style: context.textStyles.labelLarge?.copyWith(
                color: AppColors.danger,
              ),
            ),
            const SizedBox(width: AppTokens.s8),
            const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
          ],
        ),
      ),
      child: child,
    );
  }
}

void showUndoSnackBar(
  BuildContext context, {
  required String message,
  required VoidCallback onUndo,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      duration: const Duration(seconds: 4),
      action: SnackBarAction(
        label: 'UNDO',
        onPressed: () {
          HapticFeedback.selectionClick();
          onUndo();
        },
      ),
    ),
  );
}

void showFlowlyMessage(BuildContext context, String message, {bool isError = false}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? AppColors.danger : null,
      duration: const Duration(seconds: 3),
    ),
  );
}
