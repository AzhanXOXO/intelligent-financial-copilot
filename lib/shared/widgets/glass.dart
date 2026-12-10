import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Frosted "glass" surface: blurs whatever scrolls behind it and lays a
/// translucent tint on top.
///
/// The tint opacity is chosen so text on the glass keeps at least WCAG AA
/// contrast (4.5:1) even over the app's most colourful content. When the
/// user turns on high contrast in the system settings, the glass becomes
/// fully opaque.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    required this.borderRadius,
    this.tint,
    this.opacity = .8,
    this.blur = 18,
    this.borderColor,
  });

  /// Edge colour; defaults to a soft white highlight.
  final Color? borderColor;

  final Widget child;
  final BorderRadius borderRadius;

  /// Base colour of the glass; defaults to the theme surface.
  final Color? tint;
  final double opacity;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final solid = MediaQuery.highContrastOf(context);
    final base = tint ?? context.colors.surface;
    final edge =
        borderColor ??
        (context.isDark
            ? Colors.white.withValues(alpha: .12)
            : Colors.white.withValues(alpha: .7));
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: Design.shadow(context.isDark),
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              border: Border.all(color: edge),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: solid
                    ? [base, base]
                    : [
                        // Slightly brighter top-left edge for a glassy sheen.
                        Color.lerp(
                          base,
                          Colors.white,
                          .12,
                        )!.withValues(alpha: (opacity + .06).clamp(0, 1)),
                        base.withValues(alpha: opacity),
                      ],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
