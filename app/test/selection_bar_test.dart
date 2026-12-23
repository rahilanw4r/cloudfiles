import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloudfiles/library/selection_bar.dart';
import 'package:cloudfiles/ui/cloudfiles_icons.dart';
import 'package:cloudfiles/ui/theme.dart';

void main() {
  testWidgets('selection bar floats and fits 320dp at 200 percent text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final taps = <String>[];
    final actions = <SelectionAction>[
      SelectionAction(
        key: const ValueKey('action-move'),
        icon: Icons.drive_file_move_outlined,
        glyph: CloudFilesGlyph.folder,
        label: 'Move',
        onTap: () => taps.add('move'),
      ),
      SelectionAction(
        key: const ValueKey('action-copy'),
        icon: Icons.copy_outlined,
        label: 'Copy',
        onTap: () => taps.add('copy'),
      ),
      SelectionAction(
        key: const ValueKey('action-rename'),
        icon: Icons.edit_outlined,
        glyph: CloudFilesGlyph.edit,
        label: 'Rename',
        onTap: () => taps.add('rename'),
      ),
      SelectionAction(
        key: const ValueKey('action-share'),
        icon: Icons.ios_share_rounded,
        glyph: CloudFilesGlyph.share,
        label: 'Share',
        onTap: () => taps.add('share'),
      ),
      SelectionAction(
        key: const ValueKey('action-favorite'),
        icon: Icons.star_border_rounded,
        glyph: CloudFilesGlyph.heart,
        label: 'Favorite',
        onTap: () => taps.add('favorite'),
      ),
      SelectionAction(
        key: const ValueKey('action-hide'),
        icon: Icons.visibility_off_outlined,
        label: 'Hide',
        onTap: () => taps.add('hide'),
      ),
      SelectionAction(
        key: const ValueKey('action-compress'),
        icon: Icons.archive_outlined,
        label: 'Compress',
        onTap: () => taps.add('compress'),
      ),
      SelectionAction(
        key: const ValueKey('action-delete'),
        icon: Icons.delete_outline,
        glyph: CloudFilesGlyph.trash,
        label: 'Delete',
        danger: true,
        onTap: () => taps.add('delete'),
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        theme: cloudfilesTheme(),
        home: Scaffold(
          body: const SizedBox.expand(),
          bottomNavigationBar: FileSelectionBar(actions: actions),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final bar = find.byKey(const ValueKey('selection-bar'));
    expect(bar, findsOneWidget);
    final rect = tester.getRect(bar);
    expect(rect.left, greaterThanOrEqualTo(0));
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.right, lessThanOrEqualTo(320));
    expect(rect.bottom, lessThanOrEqualTo(640));
    expect(find.byType(CloudFilesIcon), findsNWidgets(5));

    await tester.tap(find.byKey(const ValueKey('action-delete')));
    expect(taps, ['delete']);

    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Favorite'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('selection bar busy state shows progress and blocks taps',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: cloudfilesTheme(),
        home: Scaffold(
          body: const SizedBox.expand(),
          bottomNavigationBar: FileSelectionBar(
            busyKey: const ValueKey('action-rename'),
            actions: [
              SelectionAction(
                key: const ValueKey('action-rename'),
                icon: Icons.edit_outlined,
                glyph: CloudFilesGlyph.edit,
                label: 'Rename',
                onTap: () => taps++,
              ),
              SelectionAction(
                key: const ValueKey('action-share'),
                icon: Icons.ios_share_rounded,
                label: 'Share',
                onTap: () => taps++,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(CloudFilesIcon), findsNothing);

    await tester.tap(find.byKey(const ValueKey('action-rename')));
    await tester.tap(find.byKey(const ValueKey('action-share')));
    await tester.pump();
    expect(taps, 0);
  });
}
