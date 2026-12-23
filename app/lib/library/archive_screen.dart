import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../main.dart';
import '../ui/components.dart';
import '../ui/format.dart';
import '../ui/cloudfiles_feedback.dart';
import '../ui/cloudfiles_icons.dart';
import '../ui/tokens.dart';
import '../vault/vault_service.dart';
import 'archive_service.dart';

class ArchiveScreen extends ConsumerStatefulWidget {
  const ArchiveScreen({
    super.key,
    required this.nodeId,
    required this.name,
    required this.parentId,
    this.service,
  });

  final String nodeId;
  final String name;

  /// Folder where extracted entries are imported. Null means vault root.
  final String? parentId;

  /// Injectable service for tests; production reads the vault providers.
  final ArchiveService? service;

  @override
  ConsumerState<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends ConsumerState<ArchiveScreen> {
  late final ArchiveService _archive;
  late Future<List<ArchiveEntryInfo>> _entriesFuture;

  var _extracting = false;
  var _done = 0;
  var _total = 0;
  ArchiveExtractResult? _result;

  @override
  void initState() {
    super.initState();
    _archive = widget.service ??
        ArchiveService(
          db: ref.read(databaseProvider),
          vault: ref.read(vaultServiceProvider),
        );
    _entriesFuture = _loadEntries();
  }

  Future<List<ArchiveEntryInfo>> _loadEntries() =>
      _archive.listEntries(widget.nodeId, name: widget.name);

  void _retry() {
    setState(() {
      _result = null;
      _entriesFuture = _loadEntries();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      key: const ValueKey('archive-screen'),
      backgroundColor: CloudFilesColors.background,
      appBar: AppBar(
        leading: IconButton(
          key: const ValueKey('archive-back'),
          tooltip: l10n.actionBack,
          icon: const CloudFilesIcon(CloudFilesGlyph.back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          widget.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        top: false,
        child: FutureBuilder<List<ArchiveEntryInfo>>(
          future: _entriesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CloudFilesLoadingBlock());
            }
            if (snapshot.hasError) {
              return _errorView(snapshot.error!);
            }
            final entries = snapshot.data ?? const <ArchiveEntryInfo>[];
            return Column(
              children: [
                Expanded(child: _content(context, entries)),
                _extractBar(context, entries),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _content(BuildContext context, List<ArchiveEntryInfo> entries) {
    final l10n = context.l10n;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            CloudFilesSpacing.four,
            CloudFilesSpacing.three,
            CloudFilesSpacing.four,
            CloudFilesSpacing.two,
          ),
          sliver: SliverToBoxAdapter(child: _summaryCard(context, entries)),
        ),
        if (_result != null)
          SliverToBoxAdapter(child: _resultCard(context, _result!)),
        if (entries.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: CloudFilesEmptyState(
              key: const ValueKey('archive-empty'),
              glyph: CloudFilesGlyph.archive,
              title: l10n.archiveEmptyTitle,
              body: l10n.archiveEmptyBody,
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              CloudFilesSpacing.four,
              CloudFilesSpacing.two,
              CloudFilesSpacing.four,
              CloudFilesSpacing.six,
            ),
            sliver: SliverList.builder(
              itemCount: entries.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: CloudFilesSpacing.two),
                child: _entryRow(context, entries[index], index),
              ),
            ),
          ),
      ],
    );
  }

  Widget _summaryCard(BuildContext context, List<ArchiveEntryInfo> entries) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    var files = 0;
    var folders = 0;
    var totalSize = 0;
    for (final entry in entries) {
      if (entry.isDirectory) {
        folders++;
      } else {
        files++;
        totalSize += entry.size;
      }
    }
    return CloudFilesCard(
      child: Padding(
        padding: const EdgeInsets.all(CloudFilesSpacing.four),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: CloudFilesSpacing.two),
            Wrap(
              spacing: CloudFilesSpacing.three,
              runSpacing: CloudFilesSpacing.one,
              children: [
                _stat(
                  context,
                  CloudFilesGlyph.file,
                  l10n.filesCount(files),
                ),
                _stat(
                  context,
                  CloudFilesGlyph.folder,
                  l10n.foldersCount(folders),
                ),
                _stat(
                  context,
                  CloudFilesGlyph.storage,
                  formatBytes(totalSize),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(BuildContext context, CloudFilesGlyph glyph, String label) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CloudFilesIcon(glyph, size: 16, color: CloudFilesColors.textSecondary),
        const SizedBox(width: CloudFilesSpacing.one),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: CloudFilesColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _entryRow(
    BuildContext context,
    ArchiveEntryInfo entry,
    int index,
  ) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final segments =
        entry.path.split('/').where((segment) => segment.isNotEmpty).toList();
    final leaf = segments.isEmpty ? entry.path : segments.last;
    return Material(
      key: ValueKey('archive-entry-$index'),
      color: CloudFilesColors.surfaceRaised,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CloudFilesRadii.large),
        side: BorderSide(color: CloudFilesColors.hairline.withOpacity(0.7)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(CloudFilesSpacing.three),
        child: Row(
          children: [
            TypeTile(
              name: leaf,
              folder: entry.isDirectory,
              size: 44,
            ),
            const SizedBox(width: CloudFilesSpacing.three),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.path,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.isDirectory
                        ? l10n.commonFolder
                        : formatBytes(entry.size),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _resultCard(BuildContext context, ArchiveExtractResult result) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final shownErrors = result.errors.take(5).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CloudFilesSpacing.four,
        0,
        CloudFilesSpacing.four,
        CloudFilesSpacing.two,
      ),
      child: CloudFilesCard(
        child: Padding(
          key: const ValueKey('archive-result'),
          padding: const EdgeInsets.all(CloudFilesSpacing.four),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CloudFilesIcon(
                    CloudFilesGlyph.checkCircle,
                    color: CloudFilesColors.success,
                    size: 22,
                  ),
                  const SizedBox(width: CloudFilesSpacing.two),
                  Expanded(
                    child: Text(
                      l10n.archiveExtractionComplete,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: CloudFilesSpacing.two),
              Text(
                _extractSummary(result, l10n),
                style: theme.textTheme.bodyMedium,
              ),
              for (final error in shownErrors)
                Padding(
                  padding: const EdgeInsets.only(top: CloudFilesSpacing.one),
                  child: Text(
                    error,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: CloudFilesColors.danger,
                    ),
                  ),
                ),
              if (result.errors.length > shownErrors.length)
                Padding(
                  padding: const EdgeInsets.only(top: CloudFilesSpacing.one),
                  child: Text(
                    l10n.archiveMoreErrors(
                      result.errors.length - shownErrors.length,
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: CloudFilesColors.textSecondary,
                    ),
                  ),
                ),
              const SizedBox(height: CloudFilesSpacing.three),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: OutlinedButton(
                  key: const ValueKey('archive-open-library'),
                  onPressed: () => Navigator.of(context).maybePop(result),
                  child: Text(l10n.archiveOpenLibrary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorView(Object error) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(CloudFilesSpacing.six),
        child: Column(
          key: const ValueKey('archive-error'),
          mainAxisSize: MainAxisSize.min,
          children: [
            CloudFilesIcon(
              CloudFilesGlyph.alert,
              size: 48,
              color: CloudFilesColors.danger,
            ),
            const SizedBox(height: CloudFilesSpacing.four),
            Text(
              l10n.archiveOpenFailedTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: CloudFilesSpacing.two),
            Text(
              _describeError(error, l10n),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: CloudFilesColors.textSecondary,
              ),
            ),
            const SizedBox(height: CloudFilesSpacing.six),
            FilledButton.icon(
              key: const ValueKey('archive-retry'),
              onPressed: _retry,
              icon: const CloudFilesIcon(CloudFilesGlyph.rotate),
              label: Text(l10n.actionRetry),
            ),
          ],
        ),
      ),
    );
  }

  Widget _extractBar(BuildContext context, List<ArchiveEntryInfo> entries) {
    final l10n = context.l10n;
    final enabled = entries.isNotEmpty && !_extracting;
    final label = _extracting
        ? (_total > 0
            ? l10n.archiveExtractingProgress(_done, _total)
            : l10n.archiveExtracting)
        : l10n.archiveExtractAll;
    return Container(
      decoration: BoxDecoration(
        color: CloudFilesColors.background,
        border: Border(top: BorderSide(color: CloudFilesColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            CloudFilesSpacing.four,
            CloudFilesSpacing.three,
            CloudFilesSpacing.four,
            CloudFilesSpacing.three,
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const ValueKey('archive-extract-all'),
              onPressed: enabled ? _extractAll : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                padding: const EdgeInsets.symmetric(
                  horizontal: CloudFilesSpacing.four,
                  vertical: CloudFilesSpacing.three,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_extracting)
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: CloudFilesColors.onAccent,
                      ),
                    )
                  else
                    const CloudFilesIcon(CloudFilesGlyph.unarchive),
                  const SizedBox(width: CloudFilesSpacing.two),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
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

  Future<void> _extractAll() async {
    if (_extracting) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _extracting = true;
      _done = 0;
      _total = 0;
      _result = null;
    });
    try {
      final result = await _archive.extractAll(
        widget.nodeId,
        parentId: widget.parentId,
        name: widget.name,
        onProgress: (done, total) {
          if (!mounted) return;
          setState(() {
            _done = done;
            _total = total;
          });
        },
      );
      if (!mounted) return;
      setState(() {
        _extracting = false;
        _result = result;
      });
      CloudFilesToast.showOn(
        messenger,
        _extractSummary(result, l10n),
        bottomOffset: CloudFilesToast.barClearance,
      );
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _extracting = false;
      });
      CloudFilesToast.showOn(
        messenger,
        _describeError(error, l10n),
        bottomOffset: CloudFilesToast.barClearance,
      );
    }
  }
}

String _describeError(Object error, AppLocalizations l10n) {
  if (error is FormatException && error.message.isNotEmpty) {
    return error.message;
  }
  if (error is VaultServiceException) return error.message;
  return l10n.archiveReadFailed;
}

String _extractSummary(ArchiveExtractResult result, AppLocalizations l10n) {
  final files = l10n.filesCount(result.extractedFiles);
  final folders = l10n.foldersCount(result.extractedFolders);
  final buffer = StringBuffer(l10n.archiveExtractedSummary(files, folders));
  if (result.skippedEntries > 0) {
    final entries = l10n.archiveEntriesCount(result.skippedEntries);
    buffer.write(' ${l10n.archiveSkippedSummary(entries)}');
  }
  if (result.errors.isNotEmpty) {
    buffer.write(' ${result.errors.first}');
    if (result.errors.length > 1) {
      buffer.write(l10n.archiveMoreErrorsInline(result.errors.length - 1));
    }
  }
  return buffer.toString();
}
