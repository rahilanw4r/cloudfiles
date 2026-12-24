import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../db/database.dart';
import '../l10n/l10n.dart';
import '../main.dart';
import '../ui/components.dart';
import '../ui/format.dart';
import '../ui/masonry_grid.dart';
import '../ui/motion.dart';
import '../ui/cloudfiles_feedback.dart';
import '../ui/cloudfiles_icons.dart';
import '../ui/tokens.dart';
import '../viewer/gallery_entry.dart';
import '../viewer/viewer_screen.dart';
import 'add_files_helper.dart';
import 'library_file_actions.dart';
import 'library_view_store.dart';
import 'move_copy_picker.dart';
import 'selection_bar.dart';

final _categoryFilesProvider =
    StreamProvider.autoDispose.family<List<CategoryFileEntry>, FileFilter>(
  (ref, filter) => ref.watch(databaseProvider).watchCategoryFiles(filter),
);

class CategoryDateGroup {
  CategoryDateGroup(this.label, this.entries);

  final String label;
  final List<CategoryFileEntry> entries;
}

String categoryDateHeading(
  int millis, {
  AppLocalizations? l10n,
}) =>
    formatTimelineDate(millis, l10n: l10n);

List<CategoryDateGroup> groupCategoryEntriesByDate(
  List<CategoryFileEntry> entries, {
  AppLocalizations? l10n,
}) {
  final groups = <CategoryDateGroup>[];
  String? label;
  for (final entry in entries) {
    final next = categoryDateHeading(
      entry.row.updatedPhysical,
      l10n: l10n,
    );
    if (next != label) {
      label = next;
      groups.add(CategoryDateGroup(next, [entry]));
    } else {
      groups.last.entries.add(entry);
    }
  }
  return groups;
}

/// Dedicated page for one file category across the whole vault, newest first.
class CategoryScreen extends ConsumerStatefulWidget {
  const CategoryScreen({
    super.key,
    required this.filter,
    this.appsOnly = false,
  });

  final FileFilter filter;
  final bool appsOnly;

  @override
  ConsumerState<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends ConsumerState<CategoryScreen> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final _scrollController = ScrollController();
  final _headerKeys = <String, GlobalKey>{};
  var _grid = true;
  StreamSubscription<Set<String>>? _hiddenSub;
  StreamSubscription<Set<String>>? _favoriteSub;
  Set<String> _hiddenIds = const {};
  Set<String> _favoriteIds = const {};
  final Set<String> _selected = {};
  Key? _selectionBusyKey;
  var _selectionActionInFlight = false;
  var _selecting = false;
  var _isDragging = false;

  ScaffoldMessengerState get _messenger => _messengerKey.currentState!;

  GlobalKey _headerKeyFor(String label) =>
      _headerKeys.putIfAbsent(label, GlobalKey.new);

  void _onTabSelect(FileFilter filter) {
    if (filter == widget.filter) return;
    HapticFeedback.selectionClick();
    if (filter == FileFilter.all) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => CategoryScreen(filter: filter),
        ),
      );
    }
  }

  void _toggleSection(List<CategoryFileEntry> entries) {
    HapticFeedback.selectionClick();
    setState(() {
      _selecting = true;
      final ids = [for (final entry in entries) entry.row.id];
      if (ids.every(_selected.contains)) {
        _selected.removeAll(ids);
      } else {
        _selected.addAll(ids);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    final db = ref.read(databaseProvider);
    _hiddenSub = db.watchHiddenIds().listen((ids) {
      if (!mounted) return;
      setState(() {
        _hiddenIds = ids;
        _selected.removeWhere(ids.contains);
      });
    });
    _favoriteSub = db.watchFavoriteIds().listen((ids) {
      if (mounted) setState(() => _favoriteIds = ids);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _hiddenSub?.cancel();
    _favoriteSub?.cancel();
    super.dispose();
  }

  void _enterSelection(NodeRow row) {
    HapticFeedback.mediumImpact();
    setState(() {
      _selecting = true;
      _selected.add(row.id);
    });
  }

  void _endSelection() {
    if (!mounted) return;
    if (_selecting || _selected.isNotEmpty) {
      setState(() {
        _selecting = false;
        _selected.clear();
        _selectionBusyKey = null;
        _selectionActionInFlight = false;
      });
    }
  }

  void _toggleSelected(NodeRow row) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!_selected.add(row.id)) _selected.remove(row.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final files = ref.watch(_categoryFilesProvider(widget.filter));
    final settings = ref.watch(libraryViewProvider);
    final loadThumbnail = ref.read(vaultServiceProvider).thumbnailEntryFor;
    final rawEntries = files.hasError ? null : files.valueOrNull;
    final entries = rawEntries == null
        ? null
        : sortCategoryEntries(
            [
              for (final entry in rawEntries)
                if (!_hiddenIds.contains(entry.row.id)) entry,
            ],
            settings,
          );
    String? countLabel;
    if (entries != null) {
      final filesLabel = l10n.filesCount(entries.length);
      final totalSize = _totalSize(entries);
      countLabel = totalSize == null
          ? filesLabel
          : '$filesLabel · ${formatBytes(totalSize)}';
    }
    final scale =
        MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 3.0).toDouble();
    final toolbarHeight = 70 + (scale - 1) * 34;
    final tabsHeight =
        (CloudFilesFilterTabs.baseHeight * scale).clamp(48.0, 96.0).toDouble();
    final visible = entries ?? const <CategoryFileEntry>[];
    final allSelected = visible.isNotEmpty &&
        visible.every((entry) => _selected.contains(entry.row.id));
    final groups = entries == null
        ? const <CategoryDateGroup>[]
        : groupCategoryEntriesByDate(entries, l10n: l10n);
    final sections = [
      for (final group in groups)
        TimelineSection(
          _headerKeyFor(group.label),
          DateTime.fromMillisecondsSinceEpoch(
            group.entries.first.row.updatedPhysical,
          ),
        ),
    ];
    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !_selecting) return;
        _endSelection();
      },
      child: ScaffoldMessenger(
        key: _messengerKey,
        child: CloudFilesBackdrop(
          child: Scaffold(
            key: const ValueKey('category-page'),
            backgroundColor: Colors.transparent,
            floatingActionButton: _selecting
                ? null
                : CloudFilesAddButton(
                    onPressed: () => pickAndAddFiles(
                      context,
                      ref,
                      categoryFilter: widget.filter,
                      appsOnly: widget.appsOnly,
                    ),
                  ),
            bottomNavigationBar: _selecting
                ? CloudFilesScrollVisibility(
                    visible: !_isDragging,
                    child: FileSelectionBar(
                      actions: _selectionActions(context),
                      busyKey: _selectionBusyKey,
                    ),
                  )
                : null,
            body: SafeArea(
              top: false,
              child: CloudFilesTimelineScroll(
                controller: _scrollController,
                sections: sections,
                topOffset: toolbarHeight + tabsHeight,
                labelFor: (date) =>
                    '${monthShort(l10n, date.month)} ${date.year}',
                child: CloudFilesScrollActivityTracker(
                  onDraggingChanged: (dragging) {
                    if (_isDragging != dragging && mounted) {
                      setState(() => _isDragging = dragging);
                    }
                  },
                  child: LayoutBuilder(
                    builder: (context, constraints) => CustomScrollView(
                      controller: _scrollController,
                      slivers: [
                        SliverAppBar(
                          pinned: true,
                          toolbarHeight: toolbarHeight,
                          bottom: CloudFilesFilterTabs(
                            active: widget.filter,
                            onSelect: _onTabSelect,
                            height: tabsHeight,
                          ),
                          backgroundColor: CloudFilesColors.background,
                          surfaceTintColor: Colors.transparent,
                          scrolledUnderElevation: 0,
                          flexibleSpace: DecoratedBox(
                            decoration: BoxDecoration(
                              color: CloudFilesColors.background,
                              border: Border(
                                bottom: BorderSide(
                                  color: CloudFilesColors.hairline.withOpacity(
                                    CloudFilesColors.isDark ? 0.65 : 0.75,
                                  ),
                                ),
                              ),
                            ),
                            child: const SizedBox.expand(),
                          ),
                          leading: _selecting
                              ? IconButton(
                                  key: const ValueKey('selection-close'),
                                  tooltip: l10n.actionCloseSelection,
                                  onPressed: _endSelection,
                                  icon: const CloudFilesIcon(CloudFilesGlyph.close),
                                )
                              : IconButton(
                                  tooltip: l10n.actionBack,
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    Navigator.of(context).maybePop();
                                  },
                                  icon: const CloudFilesIcon(CloudFilesGlyph.back),
                                ),
                          titleSpacing: 0,
                          title: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  _selecting
                                      ? l10n.selectionCount(_selected.length)
                                      : localizedFilterLabel(
                                          widget.filter, l10n),
                                  key: const ValueKey('category-title'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.headlineSmall,
                                ),
                              ),
                              if (countLabel != null && !_selecting)
                                Text(
                                  countLabel,
                                  key: const ValueKey('category-count'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: CloudFilesColors.textSecondary,
                                      ),
                                ),
                            ],
                          ),
                          actions: [
                            if (_selecting) ...[
                              TextButton(
                                key: const ValueKey('selection-select-all'),
                                onPressed: _toggleSelectAll,
                                child: Text(
                                  allSelected
                                      ? l10n.actionClearAll
                                      : l10n.actionSelectAll,
                                  style: TextStyle(
                                    color: CloudFilesColors.accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: CloudFilesSpacing.two),
                            ] else ...[
                              if (entries != null && entries.isNotEmpty)
                                _viewToggle(),
                              const SizedBox(width: CloudFilesSpacing.two),
                            ],
                          ],
                        ),
                        ..._body(
                          context,
                          files,
                          entries,
                          groups,
                          loadThumbnail,
                          constraints.maxWidth,
                        ),
                        const SliverToBoxAdapter(
                          child: SizedBox(height: 124),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _toggleSelectAll() {
    final files = ref.read(_categoryFilesProvider(widget.filter)).valueOrNull;
    if (files == null) return;
    final settings = ref.read(libraryViewProvider);
    final visible = sortCategoryEntries(
      [
        for (final entry in files)
          if (!_hiddenIds.contains(entry.row.id)) entry,
      ],
      settings,
    );
    final allSelected = visible.isNotEmpty &&
        visible.every((entry) => _selected.contains(entry.row.id));
    setState(() {
      if (allSelected) {
        _selected.clear();
      } else {
        _selected.addAll([for (final entry in visible) entry.row.id]);
      }
    });
  }

  List<CategoryFileEntry> _selectedEntries() {
    final files = ref.read(_categoryFilesProvider(widget.filter)).valueOrNull;
    if (files == null) return const [];
    return [
      for (final entry in files)
        if (_selected.contains(entry.row.id) &&
            !_hiddenIds.contains(entry.row.id))
          entry,
    ];
  }

  List<SelectionAction> _selectionActions(BuildContext context) {
    final l10n = context.l10n;
    final entries = _selectedEntries();
    final rows = [for (final entry in entries) entry.row];
    final allFavorite =
        rows.isNotEmpty && rows.every((row) => _favoriteIds.contains(row.id));
    return [
      SelectionAction(
        key: const ValueKey('selection-move'),
        icon: Icons.drive_file_move_outlined,
        glyph: CloudFilesGlyph.folder,
        label: l10n.actionMove,
        onTap: () => _moveSelection(entries, moving: true),
      ),
      SelectionAction(
        key: const ValueKey('selection-copy'),
        icon: Icons.copy_outlined,
        glyph: CloudFilesGlyph.copy,
        label: l10n.actionCopy,
        onTap: () => _moveSelection(entries, moving: false),
      ),
      SelectionAction(
        key: const ValueKey('selection-rename'),
        icon: Icons.edit_outlined,
        glyph: CloudFilesGlyph.edit,
        label: l10n.actionRename,
        onTap: () => _renameSelection(entries),
      ),
      SelectionAction(
        key: const ValueKey('selection-share'),
        icon: Icons.ios_share_rounded,
        glyph: CloudFilesGlyph.share,
        label: l10n.actionShare,
        onTap: () => _shareSelection(entries),
      ),
      SelectionAction(
        key: const ValueKey('selection-favorite'),
        icon: allFavorite ? Icons.star_rounded : Icons.star_border_rounded,
        glyph: CloudFilesGlyph.heart,
        filledGlyph: allFavorite,
        label: l10n.actionFavorite,
        onTap: () => _favoriteSelection(rows, allFavorite),
      ),
      SelectionAction(
        key: const ValueKey('selection-hide'),
        icon: Icons.visibility_off_outlined,
        glyph: CloudFilesGlyph.visibilityOff,
        label: l10n.actionHide,
        onTap: () => _hideSelection(rows),
      ),
      SelectionAction(
        key: const ValueKey('selection-compress'),
        icon: Icons.archive_outlined,
        glyph: CloudFilesGlyph.archive,
        label: l10n.actionCompress,
        onTap: () => _compressSelection(rows),
      ),
      SelectionAction(
        key: const ValueKey('selection-delete'),
        icon: Icons.delete_outline,
        glyph: CloudFilesGlyph.trash,
        label: l10n.actionDelete,
        danger: true,
        onTap: () => _deleteSelection(rows),
      ),
    ];
  }

  void _setSelectionBusy(Key key, bool busy) {
    if (!mounted) return;
    setState(() => _selectionBusyKey = busy ? key : null);
  }

  Future<void> _moveSelection(
    List<CategoryFileEntry> entries, {
    required bool moving,
  }) async {
    if (_selectionActionInFlight ||
        _selectionBusyKey != null ||
        entries.isEmpty) {
      return;
    }
    _selectionActionInFlight = true;
    try {
      final outcome = await Navigator.of(context).push<MoveCopyOutcome>(
        MaterialPageRoute(
          builder: (_) => MoveCopyPicker(
            nodeIds: [for (final entry in entries) entry.row.id],
            moving: moving,
          ),
        ),
      );
      if (!mounted || outcome == null) return;
      CloudFilesToast.showOn(_messenger, outcome.message);
      if (outcome.success) _endSelection();
    } finally {
      _selectionActionInFlight = false;
    }
  }

  Future<void> _renameSelection(List<CategoryFileEntry> entries) async {
    if (_selectionActionInFlight ||
        _selectionBusyKey != null ||
        entries.isEmpty) {
      return;
    }
    _selectionActionInFlight = true;
    const key = ValueKey('selection-rename');
    try {
      final rows = [for (final entry in entries) entry.row];
      if (rows.length == 1) {
        await renameNodeWithDialog(
          context,
          ref,
          _messenger,
          rows.single,
          onBusy: (busy) => _setSelectionBusy(key, busy),
          onRenamed: () {
            if (mounted) _endSelection();
          },
        );
        return;
      }
      final ok = await batchRenameNodes(
        context,
        ref,
        _messenger,
        rows,
        onBusy: (busy) => _setSelectionBusy(key, busy),
      );
      if (ok && mounted) _endSelection();
    } finally {
      _selectionActionInFlight = false;
    }
  }

  Future<void> _shareSelection(List<CategoryFileEntry> entries) async {
    if (_selectionActionInFlight ||
        _selectionBusyKey != null ||
        entries.isEmpty) {
      return;
    }
    _selectionActionInFlight = true;
    const key = ValueKey('selection-share');
    try {
      final ok = await shareNodes(
        context,
        ref,
        _messenger,
        [for (final entry in entries) entry.row],
        onBusy: (busy) => _setSelectionBusy(key, busy),
      );
      if (ok && mounted) _endSelection();
    } finally {
      _selectionActionInFlight = false;
    }
  }

  Future<void> _favoriteSelection(
    List<NodeRow> rows,
    bool allFavorite,
  ) async {
    if (_selectionActionInFlight || _selectionBusyKey != null || rows.isEmpty) {
      return;
    }
    _selectionActionInFlight = true;
    const key = ValueKey('selection-favorite');
    try {
      final ok = await setFavoriteNodes(
        ref,
        _messenger,
        [for (final row in rows) row.id],
        !allFavorite,
        context.l10n,
        onBusy: (busy) => _setSelectionBusy(key, busy),
      );
      if (ok && mounted) _endSelection();
    } finally {
      _selectionActionInFlight = false;
    }
  }

  Future<void> _hideSelection(List<NodeRow> rows) async {
    if (_selectionActionInFlight || _selectionBusyKey != null || rows.isEmpty) {
      return;
    }
    _selectionActionInFlight = true;
    const key = ValueKey('selection-hide');
    try {
      final ok = await hideNodes(
        ref,
        _messenger,
        rows,
        context.l10n,
        onBusy: (busy) => _setSelectionBusy(key, busy),
      );
      if (ok && mounted) _endSelection();
    } finally {
      _selectionActionInFlight = false;
    }
  }

  Future<void> _compressSelection(List<NodeRow> rows) async {
    if (_selectionActionInFlight || _selectionBusyKey != null || rows.isEmpty) {
      return;
    }
    _selectionActionInFlight = true;
    const key = ValueKey('selection-compress');
    try {
      final ok = await compressNodes(
        ref,
        _messenger,
        rows,
        context.l10n,
        parentId: null,
        onBusy: (busy) => _setSelectionBusy(key, busy),
      );
      if (ok && mounted) _endSelection();
    } finally {
      _selectionActionInFlight = false;
    }
  }

  Future<void> _deleteSelection(List<NodeRow> rows) async {
    if (_selectionActionInFlight || _selectionBusyKey != null || rows.isEmpty) {
      return;
    }
    _selectionActionInFlight = true;
    const key = ValueKey('selection-delete');
    try {
      final ok = await deleteNodes(
        context,
        ref,
        _messenger,
        rows,
        onBusy: (busy) => _setSelectionBusy(key, busy),
      );
      if (ok && mounted) _endSelection();
    } finally {
      _selectionActionInFlight = false;
    }
  }

  Future<void> _openActions(CategoryFileEntry entry) async {
    final row = entry.row;
    await openNodeActionSheet(
      context: context,
      ref: ref,
      messenger: _messenger,
      row: row,
      size: entry.size,
      archiveParentId: row.parentId,
      loadThumbnail: ref.read(vaultServiceProvider).thumbnailEntryFor,
    );
  }

  int? _totalSize(List<CategoryFileEntry> entries) {
    var total = 0;
    var hasSize = false;
    for (final entry in entries) {
      final size = entry.size;
      if (size != null) {
        total += size;
        hasSize = true;
      }
    }
    return hasSize ? total : null;
  }

  Widget _viewToggle() {
    return Material(
      color: CloudFilesColors.surfaceRaised,
      clipBehavior: Clip.antiAlias,
      shape: StadiumBorder(
        side: BorderSide(color: CloudFilesColors.hairline),
      ),
      child: IconButton(
        key: const ValueKey('category-view-toggle'),
        tooltip: _grid
            ? context.l10n.libraryShowListTooltip
            : context.l10n.libraryShowGridTooltip,
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        padding: EdgeInsets.zero,
        onPressed: () => setState(() => _grid = !_grid),
        icon: CloudFilesIcon(
          _grid ? CloudFilesGlyph.list : CloudFilesGlyph.library,
          size: 21,
        ),
      ),
    );
  }

  List<Widget> _body(
    BuildContext context,
    AsyncValue<List<CategoryFileEntry>> files,
    List<CategoryFileEntry>? entries,
    List<CategoryDateGroup> groups,
    ThumbnailLoader loadThumbnail,
    double width,
  ) {
    final l10n = context.l10n;
    if (files.hasError) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: CloudFilesEmptyState(
            glyph: CloudFilesGlyph.alert,
            title: l10n.categoryLoadFailedTitle,
            body: l10n.categoryLoadFailedBody,
            primaryLabel: l10n.actionTryAgain,
            onPrimary: () =>
                ref.invalidate(_categoryFilesProvider(widget.filter)),
          ),
        ),
      ];
    }
    if (entries == null) {
      return const [
        SliverToBoxAdapter(
          child: CloudFilesLoadingBlock(key: ValueKey('category-loading')),
        ),
      ];
    }
    if (entries.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: CloudFilesEmptyState(
            key: const ValueKey('category-empty'),
            icon: filterIcon(widget.filter),
            iconColor: filterTint(widget.filter),
            title: _emptyTitle(l10n),
            body: '',
            primaryLabel: 'Add',
            onPrimary: () => pickAndAddFiles(
              context,
              ref,
              categoryFilter: widget.filter,
              appsOnly: widget.appsOnly,
            ),
          ),
        ),
      ];
    }
    return _grid
        ? _gridSlivers(context, groups, loadThumbnail, width)
        : _listSlivers(context, groups, loadThumbnail);
  }

  String _emptyTitle(AppLocalizations l10n) => switch (widget.filter) {
        FileFilter.images => l10n.categoryEmptyImages,
        FileFilter.videos => l10n.categoryEmptyVideos,
        FileFilter.audio => l10n.categoryEmptyAudio,
        FileFilter.documents => l10n.categoryEmptyDocuments,
        FileFilter.other => l10n.categoryEmptyOther,
        FileFilter.all => l10n.categoryEmptyAll,
      };

  Widget _sectionHeader(BuildContext context, CategoryDateGroup group) {
    return buildTimelineDateHeader(
      headerKey: _headerKeyFor(group.label),
      label: group.label,
      textKey: ValueKey('category-date-${group.label}'),
      allSelected:
          group.entries.every((entry) => _selected.contains(entry.row.id)),
      onToggle: () => _toggleSection(group.entries),
      extent: timelineDateHeaderExtent(context),
    );
  }

  List<Widget> _gridSlivers(
    BuildContext context,
    List<CategoryDateGroup> groups,
    ThumbnailLoader loadThumbnail,
    double width,
  ) {
    final columns = width >= 900
        ? 6
        : width >= 720
            ? 5
            : width >= 520
                ? 4
                : 3;
    final aspects = ref.watch(thumbnailAspectProvider);

    Widget tileFor(CategoryFileEntry entry) {
      return CloudFilesPhotoTile(
        key: ValueKey('category-item-${entry.row.id}'),
        nodeId: entry.row.id,
        name: entry.row.name,
        bytes: entry.size,
        isVideo: matchesFileFilter(entry.row.name, FileFilter.videos),
        loadThumbnail: loadThumbnail,
        aspectRatio: aspects[entry.row.id] ?? 1.0,
        onAspectRatio: (ratio) =>
            rememberThumbnailAspect(ref, entry.row.id, ratio),
        heroTag: 'category-${entry.row.id}',
        onTap: () => _onEntryTap(entry),
        onLongPress: () => _enterSelection(entry.row),
        selecting: _selecting,
        selected: _selected.contains(entry.row.id),
      );
    }

    return [
      for (final group in groups) ...[
        _sectionHeader(context, group),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          sliver: CloudFilesMasonrySliver(
            layout: CloudFilesMasonryLayout.compute(
              itemCount: group.entries.length,
              columns: columns,
              width: (width - 8).clamp(0.0, double.infinity),
              spacing: 4,
              aspectRatioAt: (index) {
                final entry = group.entries[index];
                return aspects[entry.row.id] ?? 1.0;
              },
            ),
            itemBuilder: (context, index) => tileFor(group.entries[index]),
          ),
        ),
      ],
    ];
  }

  void _onEntryTap(CategoryFileEntry entry) {
    if (_selecting) {
      _toggleSelected(entry.row);
      return;
    }
    final files =
        ref.read(_categoryFilesProvider(widget.filter)).valueOrNull ?? const [];
    final settings = ref.read(libraryViewProvider);
    final entries = sortCategoryEntries(
      [
        for (final item in files)
          if (!_hiddenIds.contains(item.row.id)) item,
      ],
      settings,
    );
    _openEntry(entries, entry);
  }

  Widget _rowMenuButton(CategoryFileEntry entry) {
    return IconButton(
      key: ValueKey('menu-${entry.row.id}'),
      tooltip: context.l10n.libraryMoreActionsTooltip(entry.row.name),
      icon: const CloudFilesIcon(CloudFilesGlyph.more, size: 20),
      onPressed: () => _openActions(entry),
    );
  }

  List<Widget> _listSlivers(
    BuildContext context,
    List<CategoryDateGroup> groups,
    ThumbnailLoader loadThumbnail,
  ) {
    return [
      for (final group in groups) ...[
        _sectionHeader(context, group),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              CloudFilesSpacing.four,
              0,
              CloudFilesSpacing.four,
              CloudFilesSpacing.two,
            ),
            child: CloudFilesCard(
              child: Column(
                children: [
                  for (var i = 0; i < group.entries.length; i++) ...[
                    if (i > 0) const CloudFilesRowDivider(indent: 68),
                    _listRow(context, group.entries[i], loadThumbnail),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    ];
  }

  Widget _listRow(
    BuildContext context,
    CategoryFileEntry entry,
    ThumbnailLoader loadThumbnail,
  ) {
    final row = entry.row;
    final selected = _selected.contains(row.id);
    final isVideo = matchesFileFilter(row.name, FileFilter.videos);
    final isAudio = matchesFileFilter(row.name, FileFilter.audio);
    Widget thumb = ThumbnailImage(
      nodeId: row.id,
      name: row.name,
      size: 44,
      borderRadius: CloudFilesRadii.small,
      loadThumbnail: loadThumbnail,
    );
    if (isVideo) {
      thumb = Stack(
        alignment: Alignment.center,
        children: [
          thumb,
          ExcludeSemantics(
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: CloudFilesViewerColors.chrome.withOpacity(0.55),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const CloudFilesIcon(
                CloudFilesGlyph.play,
                size: 13,
                color: CloudFilesViewerColors.text,
              ),
            ),
          ),
        ],
      );
    }
    return Material(
      color: selected ? CloudFilesColors.accentSoft : Colors.transparent,
      child: InkWell(
        key: ValueKey('category-item-${row.id}'),
        onTap: () => _onEntryTap(entry),
        onLongPress: () => _enterSelection(row),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: CloudFilesSpacing.three,
              vertical: CloudFilesSpacing.two,
            ),
            child: Row(
              children: [
                if (_selecting) ...[
                  TimelineSelectionCheck(
                    key: ValueKey('select-check-${row.id}'),
                    selected: selected,
                  ),
                  const SizedBox(width: CloudFilesSpacing.two),
                ],
                thumb,
                const SizedBox(width: CloudFilesSpacing.three),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _meta(entry),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (isAudio) ...[
                  const SizedBox(width: CloudFilesSpacing.two),
                  ExcludeSemantics(
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: CloudFilesColors.accentSoft,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: CloudFilesIcon(
                        CloudFilesGlyph.play,
                        size: 18,
                        color: CloudFilesColors.accent,
                      ),
                    ),
                  ),
                ],
                if (!_selecting) _rowMenuButton(entry),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _meta(CategoryFileEntry entry) {
    final time = timelineTimeLabel(entry.row.updatedPhysical, context.l10n);
    final size = entry.size;
    return size == null ? time : '${formatBytes(size)} · $time';
  }

  void _openEntry(List<CategoryFileEntry> entries, CategoryFileEntry entry) {
    final row = entry.row;
    HapticFeedback.selectionClick();
    List<GalleryEntry>? gallery;
    var initialIndex = 0;
    final images = [
      for (final item in entries)
        if (matchesFileFilter(item.row.name, FileFilter.images))
          GalleryEntry(nodeId: item.row.id, name: item.row.name),
    ];
    final tapped = images.indexWhere((item) => item.nodeId == row.id);
    if (tapped >= 0) {
      gallery = images;
      initialIndex = tapped;
    }
    Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => ViewerScreen(
          nodeId: row.id,
          name: row.name,
          gallery: gallery,
          initialIndex: initialIndex,
          heroTag: tapped >= 0 ? 'category-${row.id}' : null,
        ),
      ),
    );
  }
}

/// Time label for a row under a dated section heading.
String timelineTimeLabel(int millis, AppLocalizations l10n) {
  final time = DateTime.fromMillisecondsSinceEpoch(millis);
  final now = DateTime.now();
  final sameDay =
      time.year == now.year && time.month == now.month && time.day == now.day;
  return sameDay ? formatClock(time) : relativeDate(millis, l10n: l10n);
}

/// Height for the compact pinned date header, growing with text scale.
double timelineDateHeaderExtent(BuildContext context) {
  final scaled = MediaQuery.textScalerOf(context).scale(15);
  return (scaled * 1.25 + 12).clamp(48.0, 120.0).toDouble();
}

/// Pinned, compact date heading shared by the Recent and Category timelines.
SliverPersistentHeader buildTimelineDateHeader({
  required GlobalKey headerKey,
  required String label,
  required Key textKey,
  required bool allSelected,
  required VoidCallback onToggle,
  required double extent,
}) {
  return SliverPersistentHeader(
    pinned: true,
    delegate: _TimelineDateHeaderDelegate(
      headerKey: headerKey,
      label: label,
      textKey: textKey,
      allSelected: allSelected,
      onToggle: onToggle,
      extent: extent,
    ),
  );
}

class _TimelineDateHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _TimelineDateHeaderDelegate({
    required this.headerKey,
    required this.label,
    required this.textKey,
    required this.allSelected,
    required this.onToggle,
    required this.extent,
  });

  final GlobalKey headerKey;
  final String label;
  final Key textKey;
  final bool allSelected;
  final VoidCallback onToggle;
  final double extent;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return SizedBox.expand(
      key: headerKey,
      child: Semantics(
        header: true,
        child: ColoredBox(
          color: CloudFilesColors.background,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: CloudFilesColors.hairline.withOpacity(0.7),
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                start: CloudFilesSpacing.page,
                end: CloudFilesSpacing.one,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      key: textKey,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 15,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.1,
                        color: CloudFilesColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    key: ValueKey('section-select-$label'),
                    tooltip: l10n.actionSelectAll,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 48,
                      height: 48,
                    ),
                    onPressed: onToggle,
                    icon: TimelineSelectionCheck(
                      selected: allSelected,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _TimelineDateHeaderDelegate oldDelegate) =>
      oldDelegate.headerKey != headerKey ||
      oldDelegate.label != label ||
      oldDelegate.textKey != textKey ||
      oldDelegate.allSelected != allSelected ||
      oldDelegate.onToggle != onToggle ||
      oldDelegate.extent != extent;
}

/// Circle check indicator used for section, row and tile selection.
class TimelineSelectionCheck extends StatelessWidget {
  const TimelineSelectionCheck({
    super.key,
    required this.selected,
    this.size = 22,
  });

  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: selected ? CloudFilesColors.accent : CloudFilesColors.surfaceRaised,
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? CloudFilesColors.accent : CloudFilesColors.textSecondary,
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: selected
          ? CloudFilesIcon(
              CloudFilesGlyph.check,
              size: size * 0.68,
              color: CloudFilesColors.onAccent,
            )
          : null,
    );
  }
}
