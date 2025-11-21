import 'dart:ui';

import 'package:flutter/material.dart';

/// Widgets utilitaires pour appliquer un effet glassmorphism cohérent.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.padding,
    this.margin,
    this.blur = 18,
    this.opacity = 0.14,
    this.borderOpacity = 0.35,
    this.tintColor,
    this.gradient,
    this.shadow,
    this.strokeWidth = 1.2,
  });

  final Widget child;
  final BorderRadiusGeometry borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double blur;
  final double opacity;
  final double borderOpacity;
  final Color? tintColor;
  final Gradient? gradient;
  final List<BoxShadow>? shadow;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final baseColor = tintColor ?? Colors.white;
    final decoration = BoxDecoration(
      borderRadius: borderRadius,
      gradient: gradient ??
          LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              baseColor.withOpacity(opacity + 0.12),
              baseColor.withOpacity(opacity),
            ],
          ),
      border: Border.all(
        color: Colors.white.withOpacity(borderOpacity),
        width: strokeWidth,
      ),
      boxShadow: shadow ??
          [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
    );

    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding ?? const EdgeInsets.all(16),
            decoration: decoration,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Fond translucide utilisé pour des AppBar/NavigationBar façon verre dépoli.
class GlassChromeBar extends StatelessWidget implements PreferredSizeWidget {
  const GlassChromeBar({
    super.key,
    this.height = kToolbarHeight,
    this.child,
    this.borderRadius = BorderRadius.zero,
    this.blur = 20,
    this.opacity = 0.18,
  });

  final double height;
  final Widget? child;
  final BorderRadiusGeometry borderRadius;
  final double blur;
  final double opacity;

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            color: Colors.white.withOpacity(opacity),
            border: Border(
              bottom: BorderSide(color: Colors.white.withOpacity(0.3)),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

