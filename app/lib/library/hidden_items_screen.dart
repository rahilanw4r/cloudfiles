import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../db/database.dart';
import '../l10n/l10n.dart';
import '../main.dart';
import '../security/safe_folder_lock.dart';
import '../security/safe_folder_lock_screen.dart';
import '../ui/components.dart';
import '../ui/cloudfiles_feedback.dart';
import '../ui/cloudfiles_icons.dart';
import '../ui/tokens.dart';
import 'add_files_helper.dart';
import 'favorites_store.dart';

/// Lists nodes hidden from the library with PIN/pattern/fingerprint lock
/// protection and a one-tap Unhide action.
class HiddenItemsScreen extends ConsumerStatefulWidget {
  const HiddenItemsScreen({super.key});

  @override
  ConsumerState<HiddenItemsScreen> createState() => _HiddenItemsScreenState();
}

class _HiddenItemsScreenState extends ConsumerState<HiddenItemsScreen> {
  StreamSubscription<Set<String>>? _hiddenSub;
  StreamSubscription<List<NodeRow>>? _nodesSub;
  Set<String> _hiddenIds = const {};
  List<NodeRow> _nodes = const [];
  var _hiddenLoaded = false;
  var _nodesLoaded = false;
  var _lockChecked = false;
  var _unlocked = false;
  SafeFolderLockConfig? _lockConfig;
  final Set<String> _unhiding = <String>{};

  bool get _loaded => _hiddenLoaded && _nodesLoaded;

  @override
  void initState() {
    super.initState();
    _checkLock();
    final db = ref.read(databaseProvider);
    _hiddenSub = db.watchHiddenIds().listen((ids) {
      if (!mounted) return;
      setState(() {
        _hiddenIds = ids;
        _hiddenLoaded = true;
      });
    });
    _nodesSub = db.select(db.nodes).watch().listen((rows) {
      if (!mounted) return;
      setState(() {
        _nodes = rows;
        _nodesLoaded = true;
      });
    });
  }

  Future<void> _checkLock() async {
    final config = await ref.read(safeFolderLockStoreProvider).load();
    if (!mounted) return;
    setState(() {
      _lockConfig = config;
      _lockChecked = true;
    });
  }

  Future<void> _changeLock() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (ctx) => SafeFolderLockScreen(
          isSetup: true,
          onUnlocked: () => Navigator.of(ctx).pop(true),
        ),
      ),
    );
    if (ok == true && mounted) {
      await _checkLock();
    }
  }

  @override
  void dispose() {
    _hiddenSub?.cancel();
    _nodesSub?.cancel();
    super.dispose();
  }

  Future<void> _unhide(NodeRow row) async {
    if (_unhiding.contains(row.id)) return;
    HapticFeedback.selectionClick();
    final l10n = context.l10n;
    setState(() => _unhiding.add(row.id));
    try {
      await HiddenStore(ref.read(databaseProvider)).show(row.id);
      if (!mounted) return;
      CloudFilesToast.show(context, l10n.hiddenItemShown(row.name));
    } on Object {
      if (mounted) CloudFilesToast.show(context, l10n.hiddenUnhideFailed);
    } finally {
      if (mounted) setState(() => _unhiding.remove(row.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_lockChecked) {
      return Scaffold(
        backgroundColor: CloudFilesColors.background,
        body: const Center(child: CloudFilesLoadingBlock()),
      );
    }
    if (!_unlocked) {
      return SafeFolderLockScreen(
        isSetup: _lockConfig == null,
        existingConfig: _lockConfig,
        onUnlocked: () async {
          final updated = await ref.read(safeFolderLockStoreProvider).load();
          if (!mounted) return;
          setState(() {
            _lockConfig = updated;
            _unlocked = true;
          });
        },
      );
    }
    final l10n = context.l10n;
    final loadThumbnail = ref.read(vaultServiceProvider).thumbnailEntryFor;
    final items = [
      for (final node in _nodes)
        if (_hiddenIds.contains(node.id) && node.deletedPhysical == null) node,
    ]..sort((a, b) {
        final byKind = a.kind.compareTo(b.kind);
        return byKind != 0 ? byKind : a.name.compareTo(b.name);
      });
    return Scaffold(
      key: const ValueKey('hidden-items-screen'),
      backgroundColor: CloudFilesColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.actionBack,
          icon: const CloudFilesIcon(CloudFilesGlyph.back),
          onPressed: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).maybePop();
          },
        ),
        title: const Text('Safe folder'),
        actions: [
          IconButton(
            key: const ValueKey('safe-folder-change-lock'),
            tooltip: 'Change lock',
            icon: Icon(
              Icons.lock_reset_rounded,
              color: CloudFilesColors.textPrimary,
            ),
            onPressed: _changeLock,
          ),
        ],
      ),
      floatingActionButton: CloudFilesAddButton(
        onPressed: () => pickAndAddFiles(
          context,
          ref,
          safeFolder: true,
        ),
      ),
      body: SafeArea(
        top: false,
        child: !_loaded
            ? const Center(child: CloudFilesLoadingBlock())
            : items.isEmpty
                ? CloudFilesEmptyState(
                    glyph: CloudFilesGlyph.visibilityOff,
                    title: 'Safe folder is empty',
                    body: '',
                    primaryLabel: 'Add',
                    onPrimary: () => pickAndAddFiles(
                      context,
                      ref,
                      safeFolder: true,
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 88),
                    separatorBuilder: (_, __) =>
                        Divider(height: 1, color: CloudFilesColors.hairline),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final row = items[index];
                      final folder = row.kind == 0;
                      final unhiding = _unhiding.contains(row.id);
                      return ConstrainedBox(
                        key: ValueKey('hidden-item-${row.id}'),
                        constraints: const BoxConstraints(minHeight: 60),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: CloudFilesSpacing.two,
                            vertical: CloudFilesSpacing.two,
                          ),
                          child: Row(
                            children: [
                              if (folder)
                                TypeTile(
                                  name: row.name,
                                  folder: true,
                                  size: 44,
                                )
                              else
                                FileTile(
                                  nodeId: row.id,
                                  name: row.name,
                                  size: 44,
                                  loadThumbnail: loadThumbnail,
                                ),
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
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      folder
                                          ? l10n.commonFolder
                                          : l10n.hiddenItemSubtitle,
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: CloudFilesSpacing.two),
                              TextButton(
                                key: ValueKey('unhide-${row.id}'),
                                onPressed: unhiding ? null : () => _unhide(row),
                                child: unhiding
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(l10n.hiddenUnhideButton),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
