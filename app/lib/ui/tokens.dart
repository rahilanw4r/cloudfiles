import 'package:flutter/material.dart';

class _CloudFilesPalette {
  const _CloudFilesPalette({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.hairline,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.accentAlt,
    required this.accentEdge,
    required this.danger,
    required this.success,
    required this.warning,
    required this.heroStart,
    required this.heroMid,
    required this.heroEnd,
    required this.heroBorder,
    required this.toastBackground,
    required this.toastForeground,
    required this.toastAction,
  });

  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color hairline;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color accentAlt;
  final Color accentEdge;
  final Color danger;
  final Color success;
  final Color warning;
  final Color heroStart;
  final Color heroMid;
  final Color heroEnd;
  final Color heroBorder;
  final Color toastBackground;
  final Color toastForeground;
  final Color toastAction;
}

// Flat minimal light palette.
const _lightPalette = _CloudFilesPalette(
  background: Color(0xFFF4F4F1),
  surface: Color(0xFFFFFFFF),
  surfaceRaised: Color(0xFFFFFFFF),
  hairline: Color(0xFFDEDED8),
  textPrimary: Color(0xFF161616),
  textSecondary: Color(0xFF6B6B66),
  accent: Color(0xFFD9480F),
  onAccent: Color(0xFFFFFFFF),
  accentSoft: Color(0xFFF8E6DE),
  accentAlt: Color(0xFFD9480F),
  accentEdge: Color(0xFFD9480F),
  danger: Color(0xFFB3261E),
  success: Color(0xFF1E6B45),
  warning: Color(0xFF8F4700),
  heroStart: Color(0xFFFFFFFF),
  heroMid: Color(0xFFFFFFFF),
  heroEnd: Color(0xFFFFFFFF),
  heroBorder: Color(0xFFDEDED8),
  toastBackground: Color(0xFF161616),
  toastForeground: Color(0xFFEDEDE8),
  toastAction: Color(0xFFFF6A2B),
);

// Flat minimal dark palette.
const _darkPalette = _CloudFilesPalette(
  background: Color(0xFF121212),
  surface: Color(0xFF1A1A1A),
  surfaceRaised: Color(0xFF1A1A1A),
  hairline: Color(0xFF2E2E2B),
  textPrimary: Color(0xFFEDEDE8),
  textSecondary: Color(0xFF9A9A93),
  accent: Color(0xFFFF6A2B),
  onAccent: Color(0xFF121212),
  accentSoft: Color(0xFF2B1C14),
  accentAlt: Color(0xFFFF6A2B),
  accentEdge: Color(0xFFFF6A2B),
  danger: Color(0xFFFF7B76),
  success: Color(0xFF66C291),
  warning: Color(0xFFF2B84B),
  heroStart: Color(0xFF1A1A1A),
  heroMid: Color(0xFF1A1A1A),
  heroEnd: Color(0xFF1A1A1A),
  heroBorder: Color(0xFF2E2E2B),
  toastBackground: Color(0xFF242422),
  toastForeground: Color(0xFFEDEDE8),
  toastAction: Color(0xFFFF6A2B),
);

bool _cloudfilesDark = false;
Color? _cloudfilesDynamicSeed;
_CloudFilesPalette? _seededLight;
_CloudFilesPalette? _seededDark;

bool get cloudfilesDarkMode => _cloudfilesDark;

void setCloudFilesDarkMode(bool dark) {
  _cloudfilesDark = dark;
}

Color? get cloudfilesDynamicSeed => _cloudfilesDynamicSeed;

void setCloudFilesDynamicSeed(Color? seed) {
  if (seed?.value == _cloudfilesDynamicSeed?.value) return;
  _cloudfilesDynamicSeed = seed;
  _seededLight = null;
  _seededDark = null;
}

_CloudFilesPalette _activePalette() {
  final seed = _cloudfilesDynamicSeed;
  if (seed == null) return _cloudfilesDark ? _darkPalette : _lightPalette;
  if (_cloudfilesDark) {
    return _seededDark ??= _derivePalette(seed, dark: true);
  }
  return _seededLight ??= _derivePalette(seed, dark: false);
}

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

double _minContrast(Color foreground, List<Color> backgrounds) {
  var lowest = double.infinity;
  for (final background in backgrounds) {
    final ratio = _contrastRatio(foreground, background);
    if (ratio < lowest) lowest = ratio;
  }
  return lowest;
}

Color _ensureContrast(
  Color foreground,
  List<Color> backgrounds, {
  double minRatio = 4.5,
}) {
  if (_minContrast(foreground, backgrounds) >= minRatio) return foreground;
  var brightest = 0.0;
  for (final background in backgrounds) {
    final luminance = background.computeLuminance();
    if (luminance > brightest) brightest = luminance;
  }
  final lighten = brightest < 0.18;
  var hsl = HSLColor.fromColor(foreground.withAlpha(0xFF));
  for (var step = 0; step < 120; step++) {
    final next = (hsl.lightness + (lighten ? 0.01 : -0.01)).clamp(0.0, 1.0);
    hsl = hsl.withLightness(next);
    final candidate = hsl.toColor();
    if (_minContrast(candidate, backgrounds) >= minRatio) return candidate;
    if (next == 0.0 || next == 1.0) break;
  }
  return lighten ? Colors.white : Colors.black;
}

Color _mix(Color base, Color tint, double amount) =>
    Color.lerp(base, tint, amount)!.withAlpha(0xFF);

_CloudFilesPalette _derivePalette(Color seed, {required bool dark}) {
  final base = dark ? _darkPalette : _lightPalette;
  final scheme = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: dark ? Brightness.dark : Brightness.light,
  );
  final darkScheme = dark
      ? scheme
      : ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark);
  final surfaces = [base.background, base.surface, base.surfaceRaised];
  final accentSoft = dark
      ? _mix(base.surface, scheme.primary, 0.16)
      : _mix(base.background, scheme.primary, 0.12);
  final accent = _ensureContrast(scheme.primary, [...surfaces, accentSoft]);
  final onAccent = _ensureContrast(scheme.onPrimary, [accent]);

  return _CloudFilesPalette(
    background: base.background,
    surface: base.surface,
    surfaceRaised: base.surfaceRaised,
    hairline: base.hairline,
    textPrimary: base.textPrimary,
    textSecondary: base.textSecondary,
    accent: accent,
    onAccent: onAccent,
    accentSoft: accentSoft,
    accentAlt: accent,
    accentEdge: accent,
    danger: _ensureContrast(base.danger, surfaces),
    success: _ensureContrast(base.success, surfaces),
    warning: _ensureContrast(base.warning, surfaces),
    heroStart: base.surface,
    heroMid: base.surface,
    heroEnd: base.surface,
    heroBorder: base.hairline,
    toastBackground: base.toastBackground,
    toastForeground: base.toastForeground,
    toastAction: _ensureContrast(darkScheme.primary, [base.toastBackground]),
  );
}

/// Semantic colors. Light is the default; dark tokens use the same names.
abstract final class CloudFilesColors {
  static bool get isDark => _cloudfilesDark;
  static _CloudFilesPalette get _p => _activePalette();

  static Color? get dynamicSeed => _cloudfilesDynamicSeed;
  static void setDynamicSeed(Color? seed) => setCloudFilesDynamicSeed(seed);

  static Color get background => _p.background;
  static Color get surface => _p.surface;
  static Color get surfaceRaised => _p.surfaceRaised;
  static Color get hairline => _p.hairline;
  static Color get textPrimary => _p.textPrimary;
  static Color get textSecondary => _p.textSecondary;
  static Color get accent => _p.accent;
  static Color get onAccent => _p.onAccent;
  static Color get accentSoft => _p.accentSoft;
  static Color get accentAlt => _p.accentAlt;
  static Color get accentEdge => _p.accentEdge;
  static Color get danger => _p.danger;
  static Color get success => _p.success;
  static Color get warning => _p.warning;
  static Color get heroStart => _p.heroStart;
  static Color get heroMid => _p.heroMid;
  static Color get heroEnd => _p.heroEnd;
  static Color get heroBorder => _p.heroBorder;
  static Color get toastBackground => _p.toastBackground;
  static Color get toastForeground => _p.toastForeground;
  static Color get toastAction => _p.toastAction;

  /// Flat solid accent (kept as LinearGradient for source compatibility).
  static LinearGradient get accentGradient => LinearGradient(
        colors: [accent, accent],
      );

  /// Flat solid surface (kept as LinearGradient for source compatibility).
  static LinearGradient get heroGradient => LinearGradient(
        colors: [surface, surface],
      );

  /// Flat solid surface (kept as LinearGradient for source compatibility).
  static LinearGradient get cardGradient => LinearGradient(
        colors: [surface, surface],
      );

  static Color get glassTint => surface;
  static Color get glassBorder => hairline;
  static Color get glassHighlight => Colors.transparent;
}

/// Unified 8dp corner radius system. No pills or oversized rounds.
abstract final class CloudFilesRadii {
  static const small = 8.0;
  static const tile = 8.0;
  static const gridTile = 8.0;
  static const medium = 8.0;
  static const large = 8.0;
  static const dialog = 8.0;
  static const xl = 8.0;
  static const sheet = 8.0;
  static const toast = 8.0;
  static const nav = 0.0;
  static const full = 8.0;
}

/// Fixed dark chrome used over edge-to-edge media in either app theme.
abstract final class CloudFilesViewerColors {
  static const Color chrome = Color(0xFF121212);
  static const Color menu = Color(0xFF1A1A1A);
  static const Color menuRaised = Color(0xFF242422);
  static const Color text = Color(0xFFEDEDE8);
  static const Color textMuted = Color(0xFF9A9A93);
  static const Color accent = Color(0xFFFF6A2B);
  static const Color divider = Color(0xFF2E2E2B);
  static const Color danger = Color(0xFFFF7B76);
}

abstract final class CloudFilesSpacing {
  static const one = 4.0;
  static const two = 8.0;
  static const three = 12.0;
  static const four = 16.0;
  static const five = 20.0;
  static const six = 24.0;
  static const eight = 32.0;
  static const twelve = 48.0;
  static const page = 16.0;
  static const row = 12.0;
  static const section = 20.0;
}

/// 180ms is the shared fade and press timing.
Duration cloudfilesFade(BuildContext context) =>
    MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 180);
