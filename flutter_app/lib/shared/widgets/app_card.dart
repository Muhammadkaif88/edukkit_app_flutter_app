import 'package:flutter/material.dart';
import '../../core/core.dart';

/// Reusable Card component with design system styling
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final BorderRadius? borderRadius;
  final List<BoxShadow>? boxShadow;
  final VoidCallback? onTap;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.backgroundColor,
    this.borderRadius,
    this.boxShadow,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    Widget cardContent = Container(
      padding: padding ?? const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: backgroundColor ?? context.cardBg,
        borderRadius: borderRadius ?? AppRadius.borderXxl,
        border: isDark ? Border.all(color: context.borderColor, width: 1.0) : null,
        boxShadow: boxShadow ??
            (isDark
                ? const [
                    BoxShadow(
                      color: Color(0x28000000),
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ]
                : AppShadows.card),
      ),
      child: child,
    );

    if (margin != null) {
      cardContent = Padding(
        padding: margin!,
        child: cardContent,
      );
    }

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: borderRadius ?? AppRadius.borderXxl,
        child: cardContent,
      );
    }

    return cardContent;
  }
}
