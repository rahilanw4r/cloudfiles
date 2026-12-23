import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloudfiles/ui/components.dart';
import 'package:cloudfiles/ui/format.dart';
import 'package:cloudfiles/ui/motion.dart';
import 'package:cloudfiles/ui/cloudfiles_feedback.dart';
import 'package:cloudfiles/ui/cloudfiles_icons.dart';
import 'package:cloudfiles/ui/theme.dart';
import 'package:cloudfiles/ui/tokens.dart';
import 'package:cloudfiles/viewer/gallery_entry.dart';
import 'package:cloudfiles/viewer/viewer_screen.dart';

import 'ui_harness.dart';

const _png = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk'
    '+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('palette pairs clear WCAG AA in light and dark', () {
    addTearDown(() => setCloudFilesDarkMode(false));
    for (final dark in [false, true]) {
      setCloudFilesDarkMode(dark);
      final surfaces = [
        CloudFilesColors.background,
        CloudFilesColors.surface,
        CloudFilesColors.surfaceRaised,
      ];
      for (final surface in surfaces) {
        for (final foreground in [
          CloudFilesColors.textPrimary,
          CloudFilesColors.textSecondary,
          CloudFilesColors.accent,
          CloudFilesColors.danger,
          CloudFilesColors.success,
          CloudFilesColors.warning,
        ]) {
          expect(
            _contrast(foreground, surface),
            greaterThanOrEqualTo(4.5),
            reason: 'dark=$dark foreground=$foreground surface=$surface',
          );
        }
      }
      expect(
        _contrast(CloudFilesColors.onAccent, CloudFilesColors.accent),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(CloudFilesColors.accent, CloudFilesColors.accentSoft),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  test('filter tints clear WCAG AA in light and dark', () {
    addTearDown(() => setCloudFilesDarkMode(false));
    for (final dark in [false, true]) {
      setCloudFilesDarkMode(dark);
      final surfaces = [
        CloudFilesColors.background,
        CloudFilesColors.surface,
        CloudFilesColors.surfaceRaised,
      ];
      for (final filter in FileFilter.values) {
        for (final surface in surfaces) {
          expect(
            _contrast(filterTint(filter), surface),
            greaterThanOrEqualTo(4.5),
            reason: 'dark=$dark filter=$filter surface=$surface',
          );
        }
      }
    }
  });

  test('theme configures page transitions, sheets, dialogs and snackbars', () {
    addTearDown(() => setCloudFilesDarkMode(false));
    for (final dark in [false, true]) {
      final theme = cloudfilesTheme(dark: dark);
      expect(theme.brightness, dark ? Brightness.dark : Brightness.light);
      for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
        expect(
          theme.pageTransitionsTheme.builders[platform],
          isA<CloudFilesPageTransitionsBuilder>(),
        );
      }
      final sheet = theme.bottomSheetTheme;
      expect(sheet.showDragHandle, isTrue);
      expect(sheet.elevation, 0);
      expect(sheet.modalElevation, 0);
      expect(sheet.backgroundColor, CloudFilesColors.surfaceRaised);
      expect(sheet.dragHandleColor, isNotNull);
      expect(sheet.dragHandleSize, const Size(36, 4));
      final sheetShape = sheet.shape! as RoundedRectangleBorder;
      expect(
        sheetShape.borderRadius,
        const BorderRadius.vertical(
          top: Radius.circular(CloudFilesRadii.sheet),
        ),
      );
      final dialogShape = theme.dialogTheme.shape! as RoundedRectangleBorder;
      expect(
        dialogShape.borderRadius,
        BorderRadius.circular(CloudFilesRadii.dialog),
      );
      expect(theme.dialogTheme.elevation, 0);
      expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
      expect(theme.snackBarTheme.elevation, 0);
    }
  });

  testWidgets('page route fades in and drops to zero duration when reduced',
      (tester) async {
    addTearDown(() => setCloudFilesDarkMode(false));
    CloudFilesPageRoute<void>? route;
    await tester.pumpWidget(
      MaterialApp(
        theme: cloudfilesTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () {
                  route = CloudFilesPageRoute<void>(
                    builder: (_) =>
                        const Scaffold(body: Center(child: Text('Second'))),
                  );
                  Navigator.of(context).push(route!);
                },
                child: const Text('Go'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Go'));
    await tester.pump();
    expect(route!.transitionDuration, const Duration(milliseconds: 260));
    expect(route!.reverseTransitionDuration, const Duration(milliseconds: 200));
    expect(find.byType(FadeTransition), findsWidgets);
    expect(find.byType(SlideTransition), findsWidgets);
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsOneWidget);

    route = null;
    await tester.pumpWidget(const SizedBox.shrink());
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: cloudfilesTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () {
                  route = CloudFilesPageRoute<void>(
                    builder: (_) =>
                        const Scaffold(body: Center(child: Text('Instant'))),
                  );
                  Navigator.of(context).push(route!);
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pump();
    expect(route!.transitionDuration, Duration.zero);
    expect(route!.reverseTransitionDuration, Duration.zero);
    await tester.pumpAndSettle();
    expect(find.text('Instant'), findsOneWidget);
  });

  testWidgets('empty state, title and grouped divider stay accessible',
      (tester) async {
    var taps = 0;
    var backs = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: cloudfilesTheme(),
        home: Scaffold(
          body: Column(
            children: [
              PageTitle(
                'Title',
                subtitle: 'Quiet subtitle',
                onBack: () => backs++,
                trailing: const Icon(Icons.more_horiz_rounded),
              ),
              const CloudFilesRowDivider(indent: 60),
              Expanded(
                child: CloudFilesEmptyState(
                  icon: Icons.folder_open_outlined,
                  title: 'Nothing here yet',
                  body: 'Plain words and one clear action.',
                  primaryLabel: 'Primary',
                  onPrimary: () => taps++,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Title'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is CloudFilesIcon && widget.glyph == CloudFilesGlyph.back,
      ),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    expect(backs, 1);
    expect(find.text('Nothing here yet'), findsOneWidget);
    await tester.tap(find.text('Primary'));
    await tester.pump();
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('recent image rows pass the image gallery to the viewer',
      (tester) async {
    final app = await startUi(tester);
    final png = base64Decode(_png);
    final first = await app.service.importFile(null, 'first.png', png);
    final second = await app.service.importFile(null, 'second.png', png);
    await app.service.importFile(null, 'note.txt', utf8.encode('hello'));
    await tester.runAsync(() async {
      await app.service.thumbnailFor(first);
      await app.service.thumbnailFor(second);
    });
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('tab-recent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('recent-file-$first')));
    await tester.pumpAndSettle();

    final viewer = tester.widget<ViewerScreen>(find.byType(ViewerScreen));
    final List<GalleryEntry> gallery = viewer.gallery!;
    expect(gallery, hasLength(2));
    expect(
      gallery.map((entry) => entry.nodeId).toSet(),
      {first, second},
    );
    final expectedIndex = gallery.indexWhere((entry) => entry.nodeId == first);
    expect(viewer.initialIndex, expectedIndex);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Image && widget.semanticLabel == 'first.png',
      ),
      findsOneWidget,
    );
    await stopUi(tester);
  });

  testWidgets('search image results open the viewer with a gallery',
      (tester) async {
    final app = await startUi(tester);
    final png = base64Decode(_png);
    final a = await app.service.importFile(null, 'photo-a.png', png);
    final b = await app.service.importFile(null, 'photo-b.png', png);
    await app.service.importFile(null, 'report.txt', utf8.encode('hello'));
    await tester.runAsync(() async {
      await app.service.thumbnailFor(a);
      await app.service.thumbnailFor(b);
    });
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('nav-search')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('search-field')), 'photo');
    await tester.pumpAndSettle();
    await tester.tap(find.text('photo-a.png'));
    await tester.pumpAndSettle();

    final viewer = tester.widget<ViewerScreen>(find.byType(ViewerScreen));
    final List<GalleryEntry> gallery = viewer.gallery!;
    expect(gallery, hasLength(2));
    expect(
      gallery.map((entry) => entry.nodeId).toSet(),
      {a, b},
    );
    final expectedIndex = gallery.indexWhere((entry) => entry.nodeId == a);
    expect(viewer.initialIndex, expectedIndex);
    await stopUi(tester);
  });

  testWidgets('search shows recent queries after clearing', (tester) async {
    final app = await startUi(tester);
    await app.service.importFile(null, 'notes.txt', utf8.encode('hello'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-search')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('search-field')),
      'notes',
    );
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('search-clear')));
    await tester.pumpAndSettle();

    expect(find.text('Recent searches'), findsOneWidget);
    final chip = find.widgetWithText(ActionChip, 'notes');
    expect(chip, findsOneWidget);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.text('notes.txt'), findsOneWidget);
    await stopUi(tester);
  });

  test('dynamic wallpaper seeds clear WCAG AA in light and true dark', () {
    addTearDown(() {
      setCloudFilesDynamicSeed(null);
      setCloudFilesDarkMode(false);
    });
    const seeds = <Color>[
      Color(0xFF2563EB), // blue
      Color(0xFF16A34A), // green
      Color(0xFF7C3AED), // purple
      Color(0xFFDC2626), // red
      Color(0xFFD97706), // amber
      Color(0xFF0D9488), // teal
    ];
    for (final seed in seeds) {
      setCloudFilesDynamicSeed(seed);
      for (final dark in [false, true]) {
        setCloudFilesDarkMode(dark);
        if (dark) {
          expect(CloudFilesColors.background.computeLuminance(), lessThan(0.02));
        }
        final surfaces = [
          CloudFilesColors.background,
          CloudFilesColors.surface,
          CloudFilesColors.surfaceRaised,
        ];
        for (final surface in surfaces) {
          for (final foreground in [
            CloudFilesColors.textPrimary,
            CloudFilesColors.textSecondary,
            CloudFilesColors.accent,
            CloudFilesColors.danger,
            CloudFilesColors.success,
            CloudFilesColors.warning,
          ]) {
            expect(
              _contrast(foreground, surface),
              greaterThanOrEqualTo(4.5),
              reason: 'seed=$seed dark=$dark fg=$foreground surface=$surface',
            );
          }
        }
        expect(
          _contrast(CloudFilesColors.onAccent, CloudFilesColors.accent),
          greaterThanOrEqualTo(4.5),
          reason: 'seed=$seed dark=$dark onAccent/accent',
        );
        expect(
          _contrast(CloudFilesColors.accent, CloudFilesColors.accentSoft),
          greaterThanOrEqualTo(4.5),
          reason: 'seed=$seed dark=$dark accent/accentSoft',
        );
      }
    }
  });

  testWidgets('confirm dialog anchors to bottom on phones and centers on wide',
      (tester) async {
    addTearDown(tester.view.reset);

    Future<Rect> openAt(Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: cloudfilesTheme(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => CloudFilesConfirmDialog.show(
                    context,
                    key: const ValueKey('confirm-layout-test'),
                    title: 'Delete file?',
                    body: 'This moves the file to Trash.',
                    confirmLabel: 'Delete',
                    destructive: true,
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final rect =
          tester.getRect(find.byKey(const ValueKey('confirm-layout-test')));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      return rect;
    }

    final phoneRect = await openAt(const Size(360, 800));
    expect(phoneRect.bottom, greaterThan(720),
        reason: 'compact phones should anchor confirm dialogs at the bottom');

    final wideRect = await openAt(const Size(900, 800));
    expect((wideRect.center.dy - 400).abs(), lessThan(80),
        reason: 'wide screens should center confirm dialogs');
  });

  testWidgets('expandable header fits 1x and 2x text and collapses on scroll',
      (tester) async {
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;

    for (final scale in [1.0, 2.0]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: cloudfilesTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                final metrics = CloudFilesExpandableHeader.metricsFor(
                  context,
                  hasSubtitle: true,
                );
                return CloudFilesExpandableHeaderSnap(
                  controller: controller,
                  collapseExtent: metrics.collapseExtent,
                  child: CustomScrollView(
                    controller: controller,
                    slivers: [
                      const CloudFilesExpandableHeader(
                        title: 'Settings',
                        subtitle: 'CloudFiles vault preferences',
                        titleKey: ValueKey('expandable-title'),
                      ),
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => ListTile(
                            title: Text('Row $index'),
                          ),
                          childCount: 40,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('expandable-title')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'scale=$scale initial');

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('expandable-title')), findsOneWidget);
      expect(controller.offset, greaterThan(0));
      expect(tester.takeException(), isNull, reason: 'scale=$scale scrolled');
    }
  });
}
