import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

/// Clean flat background container with zero radial blooms or gradients.
class LiquidAmbientCanvas extends StatelessWidget {
  const LiquidAmbientCanvas({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: CloudFilesColors.background,
      child: child,
    );
  }
}

/// Clean flat neutral surface container with subtle 1px hairline border.
/// Preserves the shared widget name while removing blur, glows, and gradients.
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.borderRadius = 16,
    this.blurSigma = 0,
    this.padding,
    this.tintColor,
    this.tintOpacity,
    this.borderWidth = 1.0,
    this.showShadow = false,
  });

  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final EdgeInsetsGeometry? padding;
  final Color? tintColor;
  final double? tintOpacity;
  final double borderWidth;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final fill = tintColor != null
        ? tintColor!.withOpacity(tintOpacity ?? 1.0)
        : CloudFilesColors.surface;
    final inner = padding == null
        ? child
        : Padding(padding: padding!, child: child);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: radius,
        border: borderWidth > 0 && tintColor == null
            ? Border.all(color: CloudFilesColors.hairline, width: borderWidth)
            : null,
      ),
      child: inner,
    );
  }
}

/// Clean press target with subtle ripple feedback and zero visual shrinking.
class LiquidPress extends StatelessWidget {
  const LiquidPress({
    super.key,
    required this.child,
    this.onTap,
    this.scaleDown = 1.0,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scaleDown;
  final bool haptic;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) return child;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          if (haptic) HapticFeedback.selectionClick();
          onTap!();
        },
        child: child,
      ),
    );
  }
}

/// Minimal circular icon button on neutral surface.
class LiquidIconOrb extends StatelessWidget {
  const LiquidIconOrb({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 42,
    this.iconSize = 20,
    this.iconColor,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  final double iconSize;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final button = SizedBox(
      width: size,
      height: size,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        onPressed: onTap,
        icon: Icon(
          icon,
          size: iconSize,
          color: iconColor ?? CloudFilesColors.textPrimary,
        ),
      ),
    );
    return button;
  }
}

/// Understated circular glyph badge using a neutral flat surface.
class LiquidGlyphBadge extends StatelessWidget {
  const LiquidGlyphBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 36,
    this.iconSize = 18,
    this.tinted = false,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: CloudFilesColors.surfaceRaised,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: iconSize,
        color: CloudFilesColors.textSecondary,
      ),
    );
  }
}
