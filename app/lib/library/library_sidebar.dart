import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../ui/components.dart';
import '../ui/cloudfiles_icons.dart';
import '../ui/tokens.dart';
import 'library_view_store.dart';

/// Wide-layout side panel with quick access and recent folders.
class LibrarySidebar extends StatelessWidget {
  const LibrarySidebar({
    super.key,
    required this.recentFolders,
    required this.currentFolderId,
    required this.onOpenFolder,
    required this.onOpenFavorites,
    required this.onOpenCategories,
    required this.onOpenHidden,
    required this.onOpenStorage,
    required this.onOpenTags,
  });

  final List<FolderPathEntry> recentFolders;
  final String? currentFolderId;
  final ValueChanged<String> onOpenFolder;
  final VoidCallback onOpenFavorites;
  final VoidCallback onOpenCategories;
  final VoidCallback onOpenHidden;
  final VoidCallback onOpenStorage;
  final VoidCallback onOpenTags;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Container(
      key: const ValueKey('library-sidebar'),
      width: 260,
      decoration: BoxDecoration(
        color: CloudFilesColors.surface,
        border: Border(
          right: BorderSide(color: CloudFilesColors.hairline.withOpacity(0.5)),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          CloudFilesSpacing.three,
          CloudFilesSpacing.four,
          CloudFilesSpacing.three,
          CloudFilesSpacing.eight,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              CloudFilesSpacing.two,
              0,
              CloudFilesSpacing.two,
              CloudFilesSpacing.two,
            ),
            child: Text(
              l10n.sidebarQuickAccess,
              style: theme.textTheme.labelSmall,
            ),
          ),
          _quickTile(
            context,
            key: const ValueKey('sidebar-favorites'),
            glyph: CloudFilesGlyph.star,
            label: l10n.favoritesTitle,
            onTap: onOpenFavorites,
          ),
          _quickTile(
            context,
            key: const ValueKey('sidebar-categories'),
            glyph: CloudFilesGlyph.grid,
            label: l10n.sidebarCategories,
            onTap: onOpenCategories,
          ),
          _quickTile(
            context,
            key: const ValueKey('sidebar-hidden'),
            glyph: CloudFilesGlyph.visibilityOff,
            label: l10n.hiddenItemsTitle,
            onTap: onOpenHidden,
          ),
          _quickTile(
            context,
            key: const ValueKey('sidebar-storage'),
            glyph: CloudFilesGlyph.storage,
            label: l10n.storageTitle,
            onTap: onOpenStorage,
          ),
          _quickTile(
            context,
            key: const ValueKey('sidebar-tags'),
            glyph: CloudFilesGlyph.tag,
            label: l10n.ocrTagsLabel,
            onTap: onOpenTags,
          ),
          if (recentFolders.isNotEmpty) ...[
            _sectionLabel(context, l10n.sidebarRecentFolders),
            for (final folder in recentFolders)
              ListTile(
                key: ValueKey('sidebar-recent-${folder.id}'),
                dense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: CloudFilesSpacing.two,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(CloudFilesRadii.medium),
                ),
                leading: TypeTile(
                  name: folder.name,
                  folder: true,
                  size: 32,
                ),
                title: Text(
                  folder.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: folder.id == currentFolderId
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: folder.id == currentFolderId
                        ? CloudFilesColors.accent
                        : CloudFilesColors.textPrimary,
                  ),
                ),
                onTap: () {
                  HapticFeedback.selectionClick();
                  onOpenFolder(folder.id);
                },
              ),
          ],
        ],
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CloudFilesSpacing.two,
        CloudFilesSpacing.four,
        CloudFilesSpacing.two,
        CloudFilesSpacing.one,
      ),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }

  Widget _quickTile(
    BuildContext context, {
    required Key key,
    required CloudFilesGlyph glyph,
    required String label,
    required VoidCallback onTap,
  }) {
    return ListTile(
      key: key,
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: CloudFilesSpacing.two),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CloudFilesRadii.medium),
      ),
      leading: CloudFilesIcon(glyph, size: 20, color: CloudFilesColors.textSecondary),
      title: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleSmall,
      ),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
    );
  }
}
