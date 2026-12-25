import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

/// Soft atmospheric background that gives Liquid Glass surfaces real depth
/// and subtle light refraction in both dark and light modes.
class LiquidAmbientCanvas extends StatelessWidget {
  const LiquidAmbientCanvas({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = CloudFilesColors.isDark;
    return ColoredBox(
      color: CloudFilesColors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.85, -0.92),
                  radius: 1.15,
                  colors: [
                    CloudFilesColors.accent.withOpacity(isDark ? 0.16 : 0.11),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.95, 0.35),
                  radius: 1.1,
                  colors: [
                    (isDark
                            ? const Color(0xFF3A5BFF)
                            : const Color(0xFF6B8AFF))
                        .withOpacity(isDark ? 0.10 : 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Core Apple Liquid Glass surface: translucent frosted blur, specular rim
/// highlight gradient, and subtle depth tint.
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.borderRadius = 22.0,
    this.blurSigma = 18.0,
    this.padding,
    this.margin,
    this.tintColor,
    this.tintOpacity,
    this.showShadow = false,
  });

  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? tintColor;
  final double? tintOpacity;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final isDark = CloudFilesColors.isDark;
    final radius = BorderRadius.circular(borderRadius);
    final fillBase = tintColor ?? (isDark ? const Color(0xFF1E222B) : Colors.white);
    final alpha = tintOpacity ?? (isDark ? 0.56 : 0.68);
    final topBorder = isDark
        ? Colors.white.withOpacity(0.20)
        : Colors.white.withOpacity(0.90);
    final bottomBorder = isDark
        ? Colors.white.withOpacity(0.05)
        : Colors.black.withOpacity(0.07);

    Widget content = Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            fillBase.withOpacity((alpha + 0.08).clamp(0.0, 1.0)),
            fillBase.withOpacity(alpha),
          ],
        ),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.11)
              : Colors.black.withOpacity(0.06),
          width: 0.8,
        ),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border(
          top: BorderSide(color: topBorder, width: 0.9),
          bottom: BorderSide(color: bottomBorder, width: 0.6),
        ),
      ),
      padding: padding,
      child: child,
    );

    Widget clipped = ClipRRect(
      borderRadius: radius,
      child: blurSigma > 0
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
              child: content,
            )
          : content,
    );

    if (showShadow) {
      clipped = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.42 : 0.12),
              blurRadius: 28,
              offset: const Offset(0, 12),
              spreadRadius: -4,
            ),
          ],
        ),
        child: clipped,
      );
    }

    if (margin != null) {
      clipped = Padding(padding: margin!, child: clipped);
    }
    return clipped;
  }
}

/// Spring-tactile press wrapper for Liquid Glass buttons and tiles.
class LiquidPress extends StatefulWidget {
  const LiquidPress({
    super.key,
    required this.child,
    this.onTap,
    this.scaleDown = 0.96,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scaleDown;

  @override
  State<LiquidPress> createState() => _LiquidPressState();
}

class _LiquidPressState extends State<LiquidPress> {
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _pressed = false);
              HapticFeedback.selectionClick();
              widget.onTap?.call();
            },
      onTapCancel: widget.onTap == null ? null : () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: (_pressed && !reduce) ? widget.scaleDown : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Frosted circular icon orb button used in headers and floating toolbars.
class LiquidIconOrb extends StatelessWidget {
  const LiquidIconOrb({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 42,
    this.iconSize = 20,
    this.iconColor,
    this.accent = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final double size;
  final double iconSize;
  final Color? iconColor;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final fg = iconColor ??
        (accent ? CloudFilesColors.onAccent : CloudFilesColors.textPrimary);
    final orb = LiquidPress(
      onTap: onTap,
      scaleDown: 0.90,
      child: LiquidGlass(
        borderRadius: size / 2,
        blurSigma: 16,
        tintColor: accent ? CloudFilesColors.accent : null,
        tintOpacity: accent ? 0.92 : null,
        child: SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Icon(icon, size: iconSize, color: fg),
          ),
        ),
      ),
    );
    if (tooltip == null) return orb;
    return Tooltip(message: tooltip!, child: orb);
  }
}

/// Small frosted circular badge behind leading row icons.
class LiquidGlyphBadge extends StatelessWidget {
  const LiquidGlyphBadge({
    super.key,
    required this.icon,
    this.color,
    this.size = 36,
    this.iconSize = 18,
    this.tinted = false,
  });

  final IconData icon;
  final Color? color;
  final double size;
  final double iconSize;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    final isDark = CloudFilesColors.isDark;
    final tint = color ?? CloudFilesColors.accent;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: tinted
              ? [
                  tint.withOpacity(isDark ? 0.28 : 0.18),
                  tint.withOpacity(isDark ? 0.14 : 0.08),
                ]
              : [
                  (isDark ? Colors.white : Colors.black)
                      .withOpacity(isDark ? 0.10 : 0.07),
                  (isDark ? Colors.white : Colors.black)
                      .withOpacity(isDark ? 0.04 : 0.03),
                ],
        ),
        border: Border.all(
          color: tinted
              ? tint.withOpacity(isDark ? 0.30 : 0.22)
              : (isDark ? Colors.white : Colors.black)
                  .withOpacity(isDark ? 0.10 : 0.06),
          width: 0.7,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: iconSize,
        color: tinted ? tint : CloudFilesColors.textPrimary.withOpacity(0.84),
      ),
    );
  }
}
