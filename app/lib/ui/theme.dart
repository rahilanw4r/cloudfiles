import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'motion.dart';
import 'tokens.dart';

/// Bundled Plus Jakarta Sans (static 400/500/600/700, OFL).
const String cloudfilesFontFamily = 'CloudFilesSans';

/// Hindi and other scripts the bundled font lacks fall through to these.
const List<String> cloudfilesFontFallback = ['Noto Sans Devanagari', 'sans-serif'];

/// Tabular figures for sizes, counts, clocks, and progress so digits do not
/// jitter as values change.
TextStyle cloudfilesTabularStyle([TextStyle? base]) =>
    (base ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

/// TextStyle with the CloudFiles family and fallback. Sub-theme styles replace
/// DefaultTextStyle instead of merging with it, so each one carries the
/// family explicitly.
TextStyle _type({
  double? fontSize,
  double? height,
  FontWeight? fontWeight,
  double? letterSpacing,
  Color? color,
}) =>
    TextStyle(
      fontFamily: cloudfilesFontFamily,
      fontFamilyFallback: cloudfilesFontFallback,
      fontSize: fontSize,
      height: height,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      color: color,
    );

/// System bars match the canvas. Reads the active palette when [dark]
/// matches it, so a wallpaper seed tints the navigation bar too.
SystemUiOverlayStyle cloudfilesOverlayStyle({required bool dark}) {
  final Color navigation;
  if (dark == CloudFilesColors.isDark) {
    navigation = CloudFilesColors.background;
  } else {
    navigation = dark ? const Color(0xFF0B0F14) : const Color(0xFFF5F8FA);
  }
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
    statusBarBrightness: dark ? Brightness.dark : Brightness.light,
    systemNavigationBarColor: navigation,
    systemNavigationBarIconBrightness:
        dark ? Brightness.light : Brightness.dark,
  );
}

/// Subtle fade-through and slide used for every push and pop. Incoming pages
/// fade in over a short horizontal slide on the M3 emphasized decelerate
/// curve while the page underneath eases back. Reduced motion drops the
/// transition completely.
class CloudFilesPageTransitionsBuilder extends PageTransitionsBuilder {
  const CloudFilesPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.of(context).disableAnimations) return child;
    return FadeTransition(
      opacity: animation.drive(
        CurveTween(
          curve: const Interval(0.1, 1, curve: Curves.easeOut),
        ),
      ),
      child: SlideTransition(
        position: animation.drive(
          Tween<Offset>(
            begin: const Offset(0.035, 0),
            end: Offset.zero,
          ).chain(CurveTween(curve: CloudFilesMotion.emphasizedDecelerate)),
        ),
        child: SlideTransition(
          position: secondaryAnimation.drive(
            Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(-0.012, 0),
            ).chain(CurveTween(curve: CloudFilesMotion.emphasized)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Material route with CloudFiles's faster timings. Zero duration when the system
/// asks for reduced motion so both the visuals and test clocks settle at once.
class CloudFilesPageRoute<T> extends MaterialPageRoute<T> {
  CloudFilesPageRoute({required super.builder, super.settings});

  bool _reduceMotion = false;

  @override
  void install() {
    final context = navigator?.context;
    _reduceMotion = context != null && MediaQuery.of(context).disableAnimations;
    super.install();
  }

  @override
  Duration get transitionDuration =>
      _reduceMotion ? Duration.zero : const Duration(milliseconds: 260);

  @override
  Duration get reverseTransitionDuration =>
      _reduceMotion ? Duration.zero : const Duration(milliseconds: 200);
}

final Map<String, ThemeData> _themeCache = {};

/// Returns the cached theme for [dark] and [dynamicSeed].
///
/// The seed is explicit on every call: `cloudfilesTheme(dark: true)` always builds
/// the default CloudFiles blue palette, and callers that honor the wallpaper pass
/// `dynamicSeed: cloudfilesDynamicSeed` (or the seed they loaded). Building
/// ThemeData runs ColorScheme.fromSeed and allocates dozens of sub-themes, so
/// rebuilding it on every app frame is wasted work and changes Theme identity
/// needlessly.
ThemeData cloudfilesTheme({bool dark = false, Color? dynamicSeed}) {
  setCloudFilesDynamicSeed(dynamicSeed);
  setCloudFilesDarkMode(dark);
  final key = '$dark:${dynamicSeed?.value}';
  final cached = _themeCache[key];
  if (cached != null) return cached;
  if (_themeCache.length >= 8) _themeCache.clear();
  return _themeCache[key] = _buildCloudFilesTheme(dark: dark, seed: dynamicSeed);
}

ThemeData _buildCloudFilesTheme({required bool dark, Color? seed}) {
  final brightness = dark ? Brightness.dark : Brightness.light;
  final base = ColorScheme.fromSeed(
    seedColor: seed ?? CloudFilesColors.accent,
    brightness: brightness,
  );
  final scheme = base.copyWith(
    primary: CloudFilesColors.accent,
    onPrimary: CloudFilesColors.onAccent,
    primaryContainer: CloudFilesColors.accentSoft,
    onPrimaryContainer: CloudFilesColors.textPrimary,
    secondary: CloudFilesColors.accentAlt,
    onSecondary: CloudFilesColors.onAccent,
    secondaryContainer: CloudFilesColors.accentSoft,
    onSecondaryContainer: CloudFilesColors.textPrimary,
    tertiary: CloudFilesColors.accentAlt,
    onTertiary: CloudFilesColors.onAccent,
    surface: CloudFilesColors.background,
    onSurface: CloudFilesColors.textPrimary,
    surfaceContainerLowest: CloudFilesColors.background,
    surfaceContainerLow: CloudFilesColors.surface,
    surfaceContainer: CloudFilesColors.surface,
    surfaceContainerHigh: CloudFilesColors.surfaceRaised,
    surfaceContainerHighest: CloudFilesColors.surfaceRaised,
    onSurfaceVariant: CloudFilesColors.textSecondary,
    inverseSurface: CloudFilesColors.toastBackground,
    onInverseSurface: CloudFilesColors.toastForeground,
    inversePrimary: CloudFilesColors.toastAction,
    error: CloudFilesColors.danger,
    onError: dark ? const Color(0xFF2C0404) : Colors.white,
    outline: CloudFilesColors.hairline,
    outlineVariant: CloudFilesColors.hairline,
    surfaceTint: Colors.transparent,
  );

  // One UI readability floor: body and label text never drop below 13sp,
  // except the 12sp uppercase section label.
  final textTheme = TextTheme(
    displayMedium: _type(
      fontSize: 36,
      height: 1.1,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.9,
      color: CloudFilesColors.textPrimary,
    ),
    displaySmall: _type(
      fontSize: 30,
      height: 1.12,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.7,
      color: CloudFilesColors.textPrimary,
    ),
    headlineMedium: _type(
      fontSize: 24,
      height: 1.18,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
      color: CloudFilesColors.textPrimary,
    ),
    headlineSmall: _type(
      fontSize: 21,
      height: 1.2,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
      color: CloudFilesColors.textPrimary,
    ),
    titleLarge: _type(
      fontSize: 19,
      height: 1.26,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
      color: CloudFilesColors.textPrimary,
    ),
    titleMedium: _type(
      fontSize: 16,
      height: 1.3,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      color: CloudFilesColors.textPrimary,
    ),
    titleSmall: _type(
      fontSize: 14.5,
      height: 1.32,
      fontWeight: FontWeight.w600,
      color: CloudFilesColors.textPrimary,
    ),
    bodyLarge: _type(
      fontSize: 16,
      height: 1.42,
      color: CloudFilesColors.textPrimary,
    ),
    bodyMedium: _type(
      fontSize: 14.5,
      height: 1.42,
      color: CloudFilesColors.textPrimary,
    ),
    bodySmall: _type(
      fontSize: 13,
      height: 1.38,
      color: CloudFilesColors.textSecondary,
    ),
    labelLarge: _type(
      fontSize: 14.5,
      height: 1.25,
      fontWeight: FontWeight.w600,
      color: CloudFilesColors.textPrimary,
    ),
    labelMedium: _type(
      fontSize: 13,
      height: 1.25,
      fontWeight: FontWeight.w600,
      color: CloudFilesColors.textSecondary,
    ),
    labelSmall: _type(
      fontSize: 12,
      height: 1.25,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.8,
      color: CloudFilesColors.textSecondary,
    ),
  );

  final snackBackground = CloudFilesColors.toastBackground;
  final snackForeground = CloudFilesColors.toastForeground;
  final snackAction = CloudFilesColors.toastAction;
  final buttonLabel = _type(fontSize: 15, fontWeight: FontWeight.w600);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: cloudfilesFontFamily,
    fontFamilyFallback: cloudfilesFontFallback,
    textTheme: textTheme,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CloudFilesPageTransitionsBuilder(),
        TargetPlatform.fuchsia: CloudFilesPageTransitionsBuilder(),
        TargetPlatform.iOS: CloudFilesPageTransitionsBuilder(),
        TargetPlatform.linux: CloudFilesPageTransitionsBuilder(),
        TargetPlatform.macOS: CloudFilesPageTransitionsBuilder(),
        TargetPlatform.windows: CloudFilesPageTransitionsBuilder(),
      },
    ),
    primaryColor: CloudFilesColors.accent,
    scaffoldBackgroundColor: CloudFilesColors.background,
    canvasColor: CloudFilesColors.background,
    iconTheme: IconThemeData(color: CloudFilesColors.textPrimary),
    // InkRipple, not InkSparkle: no fragment shader compile on low-end phones.
    splashFactory: InkRipple.splashFactory,
    splashColor: CloudFilesColors.accent.withOpacity(0.08),
    highlightColor: CloudFilesColors.accent.withOpacity(0.06),
    hoverColor: CloudFilesColors.accent.withOpacity(0.04),
    appBarTheme: AppBarTheme(
      backgroundColor: CloudFilesColors.background,
      foregroundColor: CloudFilesColors.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 60,
      systemOverlayStyle: cloudfilesOverlayStyle(dark: dark),
      titleTextStyle: _type(
        fontSize: 20,
        height: 1.2,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: CloudFilesColors.textPrimary,
      ),
      toolbarTextStyle: _type(
        fontSize: 14.5,
        color: CloudFilesColors.textPrimary,
      ),
      iconTheme: IconThemeData(color: CloudFilesColors.textPrimary),
      actionsIconTheme: IconThemeData(color: CloudFilesColors.textPrimary),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 64,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      indicatorColor: CloudFilesColors.accentSoft,
      indicatorShape: const StadiumBorder(),
      labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return _type(
          fontSize: 13,
          height: 1.2,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? CloudFilesColors.accent : CloudFilesColors.textSecondary,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        return IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected)
              ? CloudFilesColors.accent
              : CloudFilesColors.textSecondary,
        );
      }),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
      indicatorColor: CloudFilesColors.accentSoft,
      indicatorShape: const StadiumBorder(),
      useIndicator: true,
      labelType: NavigationRailLabelType.selected,
      minWidth: 72,
      selectedIconTheme: IconThemeData(color: CloudFilesColors.accent, size: 24),
      unselectedIconTheme:
          IconThemeData(color: CloudFilesColors.textSecondary, size: 24),
      selectedLabelTextStyle: _type(
        fontSize: 13,
        height: 1.2,
        fontWeight: FontWeight.w700,
        color: CloudFilesColors.accent,
      ),
      unselectedLabelTextStyle: _type(
        fontSize: 13,
        height: 1.2,
        fontWeight: FontWeight.w500,
        color: CloudFilesColors.textSecondary,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: CloudFilesColors.textPrimary,
        disabledForegroundColor: CloudFilesColors.textSecondary,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 50),
        backgroundColor: CloudFilesColors.accent,
        foregroundColor: CloudFilesColors.onAccent,
        disabledBackgroundColor: CloudFilesColors.surface,
        disabledForegroundColor: CloudFilesColors.textSecondary,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        textStyle: buttonLabel,
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 50),
        foregroundColor: CloudFilesColors.accent,
        backgroundColor: CloudFilesColors.surfaceRaised,
        disabledForegroundColor: CloudFilesColors.textSecondary,
        side: BorderSide(color: CloudFilesColors.hairline, width: 1.2),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        textStyle: buttonLabel,
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 44),
        foregroundColor: CloudFilesColors.accent,
        disabledForegroundColor: CloudFilesColors.textSecondary,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        textStyle: _type(fontSize: 14.5, fontWeight: FontWeight.w600),
        shape: const StadiumBorder(),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: CloudFilesColors.accent,
      foregroundColor: CloudFilesColors.onAccent,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      extendedIconLabelSpacing: 8,
      extendedPadding: const EdgeInsets.symmetric(horizontal: 20),
      extendedTextStyle: _type(
        fontSize: 15,
        height: 1.2,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CloudFilesRadii.medium),
      ),
    ),
    cardTheme: CardThemeData(
      color: CloudFilesColors.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(CloudFilesRadii.large)),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: CloudFilesColors.hairline,
      thickness: 1,
      space: 1,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: CloudFilesColors.textSecondary,
      textColor: CloudFilesColors.textPrimary,
      contentPadding: const EdgeInsets.symmetric(horizontal: CloudFilesSpacing.four),
      minVerticalPadding: 10,
      titleTextStyle: _type(
        fontSize: 16,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: CloudFilesColors.textPrimary,
      ),
      subtitleTextStyle: _type(
        fontSize: 13,
        height: 1.38,
        color: CloudFilesColors.textSecondary,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: CloudFilesColors.surfaceRaised,
      selectedColor: CloudFilesColors.accent,
      disabledColor: CloudFilesColors.surface,
      side: BorderSide(color: CloudFilesColors.hairline),
      shape: const StadiumBorder(),
      labelStyle: _type(
        fontSize: 13.5,
        height: 1.2,
        fontWeight: FontWeight.w600,
      ).copyWith(
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? CloudFilesColors.onAccent
              : CloudFilesColors.textPrimary,
        ),
      ),
      secondaryLabelStyle: _type(
        fontSize: 13.5,
        height: 1.2,
        fontWeight: FontWeight.w700,
        color: CloudFilesColors.onAccent,
      ),
      iconTheme: IconThemeData(size: 18, color: CloudFilesColors.textPrimary),
      checkmarkColor: CloudFilesColors.onAccent,
      showCheckmark: false,
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      elevation: 0,
      pressElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CloudFilesColors.surfaceRaised,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: _type(color: CloudFilesColors.textSecondary),
      labelStyle: _type(color: CloudFilesColors.textSecondary),
      helperStyle: _type(fontSize: 13, color: CloudFilesColors.textSecondary),
      errorStyle: _type(fontSize: 13, color: CloudFilesColors.danger),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CloudFilesRadii.medium),
        borderSide: BorderSide(color: CloudFilesColors.hairline),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CloudFilesRadii.medium),
        borderSide: BorderSide(color: CloudFilesColors.hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CloudFilesRadii.medium),
        borderSide: BorderSide(color: CloudFilesColors.accent, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CloudFilesRadii.medium),
        borderSide: BorderSide(color: CloudFilesColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CloudFilesRadii.medium),
        borderSide: BorderSide(color: CloudFilesColors.danger, width: 1.8),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: CloudFilesColors.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius:
            const BorderRadius.all(Radius.circular(CloudFilesRadii.medium)),
        side: BorderSide(color: CloudFilesColors.hairline),
      ),
      textStyle: _type(fontSize: 14.5, color: CloudFilesColors.textPrimary),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: CloudFilesColors.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CloudFilesRadii.dialog),
      ),
      titleTextStyle: _type(
        fontSize: 20,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: CloudFilesColors.textPrimary,
      ),
      contentTextStyle: _type(
        fontSize: 14.5,
        height: 1.45,
        color: CloudFilesColors.textSecondary,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: CloudFilesColors.surfaceRaised,
      modalBackgroundColor: CloudFilesColors.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalElevation: 0,
      showDragHandle: true,
      dragHandleColor: CloudFilesColors.textSecondary.withOpacity(0.44),
      dragHandleSize: const Size(36, 4),
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(CloudFilesRadii.sheet),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: snackBackground,
      contentTextStyle: _type(
        fontSize: 14.5,
        height: 1.3,
        fontWeight: FontWeight.w500,
        color: snackForeground,
      ),
      actionTextColor: snackAction,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CloudFilesRadii.toast),
      ),
      insetPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: CloudFilesColors.accent,
      inactiveTrackColor: CloudFilesColors.accentSoft,
      thumbColor: CloudFilesColors.accent,
      overlayColor: CloudFilesColors.accent.withOpacity(0.14),
      trackHeight: 4.5,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
      valueIndicatorColor: CloudFilesColors.accent,
      valueIndicatorTextStyle: cloudfilesTabularStyle(
        _type(
          color: CloudFilesColors.onAccent,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return CloudFilesColors.textSecondary.withOpacity(0.5);
        }
        return states.contains(WidgetState.selected)
            ? CloudFilesColors.onAccent
            : CloudFilesColors.textSecondary;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return CloudFilesColors.surface;
        }
        return states.contains(WidgetState.selected)
            ? CloudFilesColors.accent
            : CloudFilesColors.surface;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.transparent
            : CloudFilesColors.textSecondary.withOpacity(0.55),
      ),
      trackOutlineWidth: const WidgetStatePropertyAll(1.6),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: snackBackground,
        borderRadius: BorderRadius.circular(CloudFilesRadii.small),
      ),
      textStyle: _type(fontSize: 13, color: snackForeground),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: CloudFilesColors.accent,
      selectionColor: CloudFilesColors.accent.withOpacity(0.22),
      selectionHandleColor: CloudFilesColors.accent,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: CloudFilesColors.accent,
      linearTrackColor: CloudFilesColors.accentSoft,
      circularTrackColor: CloudFilesColors.accentSoft,
    ),
  );
}
