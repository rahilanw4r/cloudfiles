import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../ui/cloudfiles_icons.dart';
import '../ui/tokens.dart';
import 'viewer_preferences.dart';

/// Bottom sheet for photo and video viewer choices. Every toggle is saved
/// immediately into the encrypted settings table.
class ViewerSettingsSheet extends StatefulWidget {
  const ViewerSettingsSheet({
    super.key,
    required this.initial,
    required this.onChanged,
  });

  final ViewerPreferences initial;
  final Future<bool> Function(ViewerPreferences preferences) onChanged;

  @override
  State<ViewerSettingsSheet> createState() => _ViewerSettingsSheetState();
}

class _ViewerSettingsSheetState extends State<ViewerSettingsSheet> {
  late ViewerPreferences _prefs = widget.initial;
  var _saving = false;

  Future<void> _apply(ViewerPreferences next) async {
    if (_saving) return;
    final previous = _prefs;
    setState(() {
      _prefs = next;
      _saving = true;
    });
    final saved = await widget.onChanged(next);
    if (!mounted) return;
    setState(() {
      if (!saved) _prefs = previous;
      _saving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        key: const ValueKey('viewer-settings-sheet'),
        padding: const EdgeInsets.fromLTRB(
          CloudFilesSpacing.four,
          CloudFilesSpacing.two,
          CloudFilesSpacing.four,
          CloudFilesSpacing.four,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.24),
                  borderRadius: BorderRadius.circular(CloudFilesRadii.full),
                ),
              ),
            ),
            const SizedBox(height: CloudFilesSpacing.four),
            Text(
              l10n.viewerSettingsTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                color: CloudFilesViewerColors.text,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: CloudFilesSpacing.three),
            _ToggleRow(
              rowKey: const ValueKey('viewer-settings-filmstrip'),
              glyph: CloudFilesGlyph.library,
              title: l10n.viewerFilmstripTitle,
              body: l10n.viewerFilmstripBody,
              value: _prefs.showFilmstrip,
              onChanged: _saving
                  ? null
                  : (value) => _apply(_prefs.copyWith(showFilmstrip: value)),
            ),
            _ToggleRow(
              rowKey: const ValueKey('viewer-settings-autoplay'),
              glyph: CloudFilesGlyph.play,
              title: l10n.viewerAutoplayTitle,
              body: l10n.viewerAutoplayBody,
              value: _prefs.autoPlayVideo,
              onChanged: _saving
                  ? null
                  : (value) => _apply(_prefs.copyWith(autoPlayVideo: value)),
            ),
            _ToggleRow(
              rowKey: const ValueKey('viewer-settings-loop'),
              glyph: CloudFilesGlyph.loop,
              title: l10n.viewerLoopTitle,
              body: l10n.viewerLoopBody,
              value: _prefs.loopVideo,
              onChanged: _saving
                  ? null
                  : (value) => _apply(_prefs.copyWith(loopVideo: value)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.rowKey,
    required this.glyph,
    required this.title,
    required this.body,
    required this.value,
    required this.onChanged,
  });

  final Key rowKey;
  final CloudFilesGlyph glyph;
  final String title;
  final String body;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: CloudFilesViewerColors.textMuted,
    );
    return MergeSemantics(
      child: Padding(
        key: rowKey,
        padding: const EdgeInsets.symmetric(vertical: CloudFilesSpacing.two),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: CloudFilesIcon(glyph, size: 21, color: CloudFilesViewerColors.text),
            ),
            const SizedBox(width: CloudFilesSpacing.three),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: CloudFilesViewerColors.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(body, style: muted),
                ],
              ),
            ),
            const SizedBox(width: CloudFilesSpacing.two),
            Switch(
              value: value,
              onChanged: onChanged,
              activeColor: CloudFilesViewerColors.accent,
              activeTrackColor: CloudFilesViewerColors.accent.withOpacity(0.32),
              inactiveThumbColor: CloudFilesViewerColors.textMuted,
              inactiveTrackColor: Colors.white.withOpacity(0.12),
            ),
          ],
        ),
      ),
    );
  }
}
