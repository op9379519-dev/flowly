import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';

Future<T?> showFlowlySheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool useRootNavigator = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: useRootNavigator,
    isScrollControlled: isScrollControlled,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: context.isDark ? 0.62 : 0.40),
    builder: builder,
  );
}

class FlowlySheetContainer extends StatelessWidget {
  const FlowlySheetContainer({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.trailing,
    this.scrollable = true,
    this.padding = const EdgeInsets.fromLTRB(
      AppTokens.s20,
      AppTokens.s12,
      AppTokens.s20,
      AppTokens.s24,
    ),
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? trailing;
  final bool scrollable;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.90;
    final isDark = context.isDark;

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: AppTokens.s16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkBorder : const Color(0xFFD5DAE8),
              borderRadius: BorderRadius.circular(AppTokens.radiusPill),
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.textStyles.headlineMedium),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: context.textStyles.bodySmall),
                  ],
                ],
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: AppTokens.s20),
        if (scrollable)
          Flexible(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: child,
            ),
          )
        else
          child,
      ],
    );

    return AnimatedPadding(
      duration: AppTokens.animFast,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppTokens.radiusSheet),
            ),
            border: Border(
              top: BorderSide(color: context.borderColor),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(padding: padding, child: body),
          ),
        ),
      ),
    );
  }
}
