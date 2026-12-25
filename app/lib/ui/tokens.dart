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
    required this.folder,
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
  final Color folder;
}

// Restrained, neutral light palette — Google Files-level clarity, zero neon.
const _lightPalette = _CloudFilesPalette(
  background: Color(0xFFF6F7F9),
  surface: Color(0xFFFFFFFF),
  surfaceRaised: Color(0xFFF0F2F5),
  hairline: Color(0xFFDDE1E8),
  textPrimary: Color(0xFF17191E),
  textSecondary: Color(0xFF5B6270),
  accent: Color(0xFF355C8A),
  onAccent: Color(0xFFFFFFFF),
  accentSoft: Color(0xFFE6EEF8),
  accentAlt: Color(0xFF355C8A),
  accentEdge: Color(0xFF6B94C7),
  danger: Color(0xFFC53030),
  success: Color(0xFF1F7A4D),
  warning: Color(0xFF9A5B0F),
  heroStart: Color(0xFFFFFFFF),
  heroMid: Color(0xFFFFFFFF),
  heroEnd: Color(0xFFFFFFFF),
  heroBorder: Color(0xFFDDE1E8),
  toastBackground: Color(0xFF1C1F26),
  toastForeground: Color(0xFFF5F6F8),
  toastAction: Color(0xFF8BB0DC),
  folder: Color(0xFF5A6577),
);

// Restrained, neutral dark palette with subtle surface separation and zero neon.
const _darkPalette = _CloudFilesPalette(
  background: Color(0xFF121316),
  surface: Color(0xFF1A1C21),
  surfaceRaised: Color(0xFF22252C),
  hairline: Color(0xFF2C3038),
  textPrimary: Color(0xFFECEDF0),
  textSecondary: Color(0xFF9297A3),
  accent: Color(0xFF8BB0DC),
  onAccent: Color(0xFF10151C),
  accentSoft: Color(0xFF222A35),
  accentAlt: Color(0xFF8BB0DC),
  accentEdge: Color(0xFFA0C0E5),
  danger: Color(0xFFE57373),
  success: Color(0xFF66BB8A),
  warning: Color(0xFFDCA956),
  heroStart: Color(0xFF1A1C21),
  heroMid: Color(0xFF1A1C21),
  heroEnd: Color(0xFF1A1C21),
  heroBorder: Color(0xFF2C3038),
  toastBackground: Color(0xFF242830),
  toastForeground: Color(0xFFECEDF0),
  toastAction: Color(0xFF8BB0DC),
  folder: Color(0xFF8E97A6),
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
      ? _mix(base.surface, scheme.primary, 0.18)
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
    folder: base.folder,
  );
}

/// Semantic colors for CloudFiles minimal design system.
abstract final class CloudFilesColors {
  static bool get isDark => _cloudfilesDark;
  static _CloudFilesPalette get _p => _activePalette();

  /// CloudFiles identity color (sky blue, matches the app icon background).
  static const Color brand = Color(0xFF8BB0DC);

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
  static Color get folder => _p.folder;

  static LinearGradient get accentGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accent, accentAlt],
      );

  static LinearGradient get heroGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [heroStart, heroEnd],
      );

  static LinearGradient get cardGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [surface, surfaceRaised],
      );

  static Color get glassTint =>
      isDark ? const Color(0xFF1E222B).withOpacity(0.58) : Colors.white.withOpacity(0.72);
  static Color get glassBorder =>
      isDark ? Colors.white.withOpacity(0.14) : Colors.white.withOpacity(0.82);
  static Color get glassHighlight =>
      isDark ? Colors.white.withOpacity(0.22) : Colors.white.withOpacity(0.95);
}

/// Liquid Glass radius ramp: smooth continuous squircle-like curves.
abstract final class CloudFilesRadii {
  static const small = 12.0;
  static const tile = 14.0;
  static const gridTile = 16.0;
  static const medium = 18.0;
  static const large = 22.0;
  static const dialog = 26.0;
  static const xl = 28.0;
  static const sheet = 28.0;
  static const toast = 18.0;
  static const nav = 32.0;
  static const full = 999.0;
}

/// Fixed dark chrome used over edge-to-edge media in either app theme.
abstract final class CloudFilesViewerColors {
  static const Color chrome = Color(0xFF0B0D12);
  static const Color menu = Color(0xFF161922);
  static const Color menuRaised = Color(0xFF1E222E);
  static const Color text = Color(0xFFF2F4F8);
  static const Color textMuted = Color(0xFF9AA3B2);
  static const Color accent = Color(0xFFFF6A2B);
  static const Color divider = Color(0xFF282D3A);
  static const Color danger = Color(0xFFFF6B66);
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

/// Smooth tactile fade timing.
Duration cloudfilesFade(BuildContext context) =>
    MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 220);
