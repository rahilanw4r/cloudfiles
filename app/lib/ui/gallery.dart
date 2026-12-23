import 'package:flutter/material.dart';

import 'components.dart';
import 'liquid_glass.dart';
import 'cloudfiles_icons.dart';
import 'theme.dart';
import 'tokens.dart';

/// Living reference for the palette, type scale, dual-state icons, and shared
/// One UI x Material 3 focus-block components.
class DesignGalleryScreen extends StatelessWidget {
  const DesignGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: CloudFilesColors.background,
      appBar: AppBar(title: const Text('Design gallery')),
      body: SafeArea(
        top: false,
        child: ListView(
          key: const ValueKey('design-gallery'),
          padding: const EdgeInsets.only(bottom: CloudFilesSpacing.twelve),
          children: [
            const SectionHeading('Colour'),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: CloudFilesSpacing.four),
              child: CloudFilesCard(
                padding: const EdgeInsets.all(CloudFilesSpacing.three),
                child: Wrap(
                  spacing: CloudFilesSpacing.three,
                  runSpacing: CloudFilesSpacing.three,
                  children: [
                    _Swatch('Background', CloudFilesColors.background),
                    _Swatch('Surface', CloudFilesColors.surface),
                    _Swatch('Raised', CloudFilesColors.surfaceRaised),
                    _Swatch('Accent', CloudFilesColors.accent),
                    _Swatch('Soft accent', CloudFilesColors.accentSoft),
                    _Swatch('Accent hover', CloudFilesColors.accentAlt),
                    _Swatch('Danger', CloudFilesColors.danger),
                    _Swatch('Success', CloudFilesColors.success),
                    _Swatch('Warning', CloudFilesColors.warning),
                  ],
                ),
              ),
            ),
            const SectionHeading('Hero surface'),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: CloudFilesSpacing.four),
              child: _HeroPreview(),
            ),
            const SectionHeading('Dual-state icons'),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: CloudFilesSpacing.four),
              child: CloudFilesCard(
                padding: EdgeInsets.all(CloudFilesSpacing.four),
                child: Wrap(
                  spacing: CloudFilesSpacing.four,
                  runSpacing: CloudFilesSpacing.three,
                  children: [
                    _IconPair(CloudFilesGlyph.library, 'Library'),
                    _IconPair(CloudFilesGlyph.recent, 'Recent'),
                    _IconPair(CloudFilesGlyph.settings, 'Settings'),
                    _IconPair(CloudFilesGlyph.folder, 'Folder'),
                    _IconPair(CloudFilesGlyph.shieldCheck, 'Shield'),
                    _IconPair(CloudFilesGlyph.lock, 'Lock'),
                    _IconPair(CloudFilesGlyph.cloudCheck, 'Cloud'),
                    _IconPair(CloudFilesGlyph.heart, 'Heart'),
                  ],
                ),
              ),
            ),
            const SectionHeading('Grouped rows'),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: CloudFilesSpacing.four),
              child: CloudFilesCard(
                child: Column(
                  children: [
                    CloudFilesPressable(
                      onTap: () {},
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 64),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: CloudFilesSpacing.four,
                            vertical: CloudFilesSpacing.three,
                          ),
                          child: Row(
                            children: [
                              IconBadge(
                                glyph: CloudFilesGlyph.lock,
                                color: CloudFilesColors.accent,
                                size: 40,
                              ),
                              const SizedBox(width: CloudFilesSpacing.three),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Encrypted index',
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Names and folders stay sealed.',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              CloudFilesIcon(
                                CloudFilesGlyph.chevronRight,
                                size: 20,
                                color: CloudFilesColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const CloudFilesRowDivider(),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 64),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: CloudFilesSpacing.four,
                          vertical: CloudFilesSpacing.three,
                        ),
                        child: Row(
                          children: [
                            IconBadge(
                              glyph: CloudFilesGlyph.shieldCheck,
                              color: CloudFilesColors.success,
                              size: 40,
                            ),
                            const SizedBox(width: CloudFilesSpacing.three),
                            Expanded(
                              child: Text(
                                'Tinted icon tiles and inset dividers',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SectionHeading('Liquid glass'),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: CloudFilesSpacing.four),
              child: Container(
                constraints: const BoxConstraints(minHeight: 84),
                padding: const EdgeInsets.all(CloudFilesSpacing.four),
                decoration: BoxDecoration(
                  gradient: CloudFilesColors.accentGradient,
                  borderRadius: BorderRadius.circular(CloudFilesRadii.xl),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: CloudFilesSpacing.three,
                  runSpacing: CloudFilesSpacing.three,
                  children: [
                    GlassPill(
                      selected: true,
                      onTap: () {},
                      child: const Text('Selected'),
                    ),
                    GlassPill(
                      onTap: () {},
                      child: const Text('Quiet'),
                    ),
                    GlassIconButton(
                      icon: Icons.add_rounded,
                      tooltip: 'Add',
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
            const SectionHeading('Typography'),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: CloudFilesSpacing.four),
              child: CloudFilesCard(
                padding: const EdgeInsets.all(CloudFilesSpacing.four),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Display', style: theme.textTheme.displaySmall),
                    const SizedBox(height: CloudFilesSpacing.two),
                    Text('Headline', style: theme.textTheme.headlineSmall),
                    const SizedBox(height: CloudFilesSpacing.two),
                    Text('Title', style: theme.textTheme.titleMedium),
                    const SizedBox(height: CloudFilesSpacing.two),
                    Text(
                      'Body text stays readable at 14.5 pixels with '
                      'comfortable line height.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: CloudFilesSpacing.two),
                    Text(
                      'Secondary detail · 128.4 MB',
                      style: cloudfilesTabularStyle(theme.textTheme.bodySmall),
                    ),
                  ],
                ),
              ),
            ),
            const SectionHeading('Buttons and chips'),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: CloudFilesSpacing.four),
              child: CloudFilesCard(
                padding: const EdgeInsets.all(CloudFilesSpacing.four),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: CloudFilesSpacing.three,
                      runSpacing: CloudFilesSpacing.three,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        FilledButton(
                          onPressed: () {},
                          child: const Text('Primary'),
                        ),
                        OutlinedButton(
                          onPressed: () {},
                          child: const Text('Secondary'),
                        ),
                        TextButton(
                          onPressed: () {},
                          child: const Text('Text action'),
                        ),
                        IconButton(
                          tooltip: 'Add',
                          onPressed: () {},
                          icon: const CloudFilesIcon(CloudFilesGlyph.add),
                        ),
                      ],
                    ),
                    const SizedBox(height: CloudFilesSpacing.four),
                    Wrap(
                      spacing: CloudFilesSpacing.two,
                      runSpacing: CloudFilesSpacing.two,
                      children: [
                        FilterChip(
                          label: const Text('All'),
                          selected: true,
                          onSelected: (_) {},
                        ),
                        FilterChip(
                          label: const Text('Images'),
                          selected: false,
                          onSelected: (_) {},
                        ),
                        ChoiceChip(
                          avatar: const CloudFilesIcon(
                            CloudFilesGlyph.moon,
                            size: 18,
                          ),
                          label: const Text('Dark'),
                          selected: true,
                          onSelected: (_) {},
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SectionHeading('Controls'),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: CloudFilesSpacing.four),
              child: _ControlsPreview(),
            ),
            const SectionHeading('File tiles'),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: CloudFilesSpacing.four,
              ),
              child: CloudFilesCard(
                padding: const EdgeInsets.all(CloudFilesSpacing.four),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Wrap(
                      spacing: CloudFilesSpacing.four,
                      runSpacing: CloudFilesSpacing.three,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        TypeTile(name: 'Folder', folder: true),
                        TypeTile(name: 'photo.png'),
                        TypeTile(name: 'clip.mp4'),
                        TypeTile(name: 'song.mp3'),
                        TypeTile(name: 'notes.txt'),
                        TypeTile(name: 'data.bin'),
                      ],
                    ),
                    const SizedBox(height: CloudFilesSpacing.four),
                    Wrap(
                      spacing: CloudFilesSpacing.three,
                      runSpacing: CloudFilesSpacing.three,
                      children: [
                        IconBadge(
                          glyph: CloudFilesGlyph.lock,
                          color: CloudFilesColors.accent,
                          filled: true,
                          size: 44,
                        ),
                        IconBadge(
                          glyph: CloudFilesGlyph.image,
                          color: CloudFilesColors.success,
                          size: 44,
                        ),
                        IconBadge(
                          glyph: CloudFilesGlyph.movie,
                          color: CloudFilesColors.warning,
                          size: 44,
                        ),
                        IconBadge(
                          glyph: CloudFilesGlyph.musicNote,
                          color: CloudFilesColors.accent,
                          size: 44,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SectionHeading('Progress'),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: CloudFilesSpacing.four),
              child: CloudFilesCard(
                padding: const EdgeInsets.all(CloudFilesSpacing.four),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(CloudFilesRadii.full),
                      child: LinearProgressIndicator(
                        value: 0.62,
                        minHeight: 7,
                        backgroundColor: CloudFilesColors.surface,
                      ),
                    ),
                    const SizedBox(height: CloudFilesSpacing.three),
                    const Row(
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: CloudFilesSpacing.three),
                        Expanded(child: Text('Working on it')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SectionHeading('Large title'),
            PageTitle(
              'Large title',
              subtitle: 'Back affordance and a trailing action.',
              onBack: () {},
              trailing: GlassIconButton(
                icon: Icons.add_rounded,
                tooltip: 'Add',
                onPressed: () {},
              ),
            ),
            const SectionHeading('Empty state'),
            CloudFilesEmptyState(
              glyph: CloudFilesGlyph.folder,
              title: 'Nothing here yet',
              body: 'Plain words, one clear action, and plenty of breathing '
                  'room. This is the empty state pattern used across screens.',
              primaryLabel: 'Primary action',
              onPrimary: () {},
            ),
          ],
        ),
      ),
    );
  }
}

class _ControlsPreview extends StatefulWidget {
  const _ControlsPreview();

  @override
  State<_ControlsPreview> createState() => _ControlsPreviewState();
}

class _ControlsPreviewState extends State<_ControlsPreview> {
  var _enabled = true;
  var _value = 0.6;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CloudFilesCard(
      padding: const EdgeInsets.all(CloudFilesSpacing.four),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Dynamic wallpaper color',
                  style: theme.textTheme.titleSmall,
                ),
              ),
              Switch(
                value: _enabled,
                onChanged: (value) => setState(() => _enabled = value),
              ),
            ],
          ),
          const SizedBox(height: CloudFilesSpacing.two),
          Slider(
            value: _value,
            onChanged: (value) => setState(() => _value = value),
          ),
        ],
      ),
    );
  }
}

class _IconPair extends StatelessWidget {
  const _IconPair(this.glyph, this.label);

  final CloudFilesGlyph glyph;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 66,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CloudFilesIcon(glyph, size: 22, color: CloudFilesColors.textSecondary),
              const SizedBox(width: 6),
              CloudFilesIcon(
                glyph,
                size: 22,
                filled: true,
                color: CloudFilesColors.accent,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _HeroPreview extends StatelessWidget {
  const _HeroPreview();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CloudFilesCard(
      padding: const EdgeInsets.all(CloudFilesSpacing.four),
      child: Row(
        children: [
          IconBadge(
            glyph: CloudFilesGlyph.lock,
            color: CloudFilesColors.accent,
            filled: true,
            size: 48,
          ),
          const SizedBox(width: CloudFilesSpacing.three),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Encrypted on this phone',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  '12 files · 3 folders',
                  style: cloudfilesTabularStyle(theme.textTheme.bodySmall),
                ),
              ],
            ),
          ),
          CloudFilesIcon(
            CloudFilesGlyph.chevronRight,
            color: CloudFilesColors.accent,
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final onColor =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark
            ? Colors.white
            : const Color(0xFF131528);
    return SizedBox(
      width: 88,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 46,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(CloudFilesRadii.tile),
              border: Border.all(color: CloudFilesColors.hairline),
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: onColor,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _hex(color),
            style: cloudfilesTabularStyle(Theme.of(context).textTheme.labelSmall),
          ),
        ],
      ),
    );
  }

  String _hex(Color color) =>
      '#${color.value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
}
