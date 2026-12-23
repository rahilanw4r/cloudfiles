import 'package:flutter/material.dart';

import '../ui/theme.dart';
import '../ui/tokens.dart';

export '../ui/tokens.dart' show CloudFilesColors, CloudFilesRadii, CloudFilesSpacing;

/// Onboarding shares the app theme so buttons, inputs, sheets and toasts stay
/// consistent with the rest of CloudFiles.
ThemeData cloudfilesOnboardingTheme() => cloudfilesTheme(
      dark: CloudFilesColors.isDark,
      dynamicSeed: cloudfilesDynamicSeed,
    );
