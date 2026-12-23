import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core_models/models.dart';
import '../l10n/l10n.dart';
import '../main.dart';
import '../ui/components.dart';
import '../ui/format.dart';
import '../ui/cloudfiles_feedback.dart';
import '../ui/cloudfiles_icons.dart';
import '../ui/tokens.dart';

String historyOpLabel(CloudFilesOp op, AppLocalizations l10n) {
  switch (op.kind) {
    case OpKind.createFolder:
      return l10n.historyOpFolderCreated;
    case OpKind.putVersion:
      return l10n.historyOpVersionAdded;
    case OpKind.rename:
      return op.name == null
          ? l10n.historyOpRenamed
          : l10n.historyOpRenamedTo(op.name!);
    case OpKind.move:
      return l10n.historyOpMoved;
    case OpKind.deleteTombstone:
      return l10n.historyOpMovedToTrashLower;
    case OpKind.restore:
      return l10n.historyOpRestored;
    case OpKind.purge:
      return l10n.historyOpPermanentlyDeleted;
  }
}

CloudFilesGlyph historyOpIcon(OpKind kind) => switch (kind) {
      OpKind.createFolder => CloudFilesGlyph.folderPlus,
      OpKind.putVersion => CloudFilesGlyph.upload,
      OpKind.rename => CloudFilesGlyph.edit,
      OpKind.move => CloudFilesGlyph.move,
      OpKind.deleteTombstone => CloudFilesGlyph.trash,
      OpKind.restore => CloudFilesGlyph.restore,
      OpKind.purge => CloudFilesGlyph.trash,
    };

/// Per-node metadata history read from the encrypted op log.
class NodeHistoryScreen extends ConsumerStatefulWidget {
  const NodeHistoryScreen({
    super.key,
    required this.nodeId,
    required this.name,
  });

  final String nodeId;
  final String name;

  @override
  ConsumerState<NodeHistoryScreen> createState() => _NodeHistoryScreenState();
}

class _NodeHistoryScreenState extends ConsumerState<NodeHistoryScreen> {
  late Future<List<CloudFilesOp>> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(vaultServiceProvider).nodeHistory(widget.nodeId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      key: const ValueKey('history-screen'),
      backgroundColor: CloudFilesColors.background,
      appBar: AppBar(
        leading: IconButton(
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
        child: FutureBuilder<List<CloudFilesOp>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CloudFilesLoadingBlock());
            }
            if (snapshot.hasError) {
              return CloudFilesEmptyState(
                glyph: CloudFilesGlyph.alert,
                title: l10n.historyLoadFailedTitle,
                body: l10n.searchFailedBody,
                primaryLabel: l10n.actionTryAgain,
                onPrimary: () => setState(() {
                  _future =
                      ref.read(vaultServiceProvider).nodeHistory(widget.nodeId);
                }),
              );
            }
            final ops = [...?snapshot.data].reversed.toList();
            if (ops.isEmpty) {
              return CloudFilesEmptyState(
                glyph: CloudFilesGlyph.history,
                title: l10n.historyEmptyTitle,
                body: l10n.historyEmptyBody,
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                CloudFilesSpacing.two,
                CloudFilesSpacing.three,
                CloudFilesSpacing.two,
                CloudFilesSpacing.six,
              ),
              itemCount: ops.length,
              separatorBuilder: (context, index) =>
                  const CloudFilesRowDivider(indent: 56),
              itemBuilder: (context, index) {
                final op = ops[index];
                return Padding(
                  key: ValueKey('history-op-$index'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: CloudFilesSpacing.two,
                    vertical: CloudFilesSpacing.three - 2,
                  ),
                  child: Row(
                    children: [
                      IconBadge(
                        glyph: historyOpIcon(op.kind),
                        color: CloudFilesColors.accent,
                        size: 36,
                      ),
                      const SizedBox(width: CloudFilesSpacing.three),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              historyOpLabel(op, l10n),
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatFullDate(
                                op.clock.physicalMillis,
                                l10n: l10n,
                              ),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
