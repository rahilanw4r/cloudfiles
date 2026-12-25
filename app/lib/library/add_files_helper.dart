import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../core_models/file_kinds.dart';
import '../core_models/models.dart';
import '../db/database.dart';
import '../main.dart';
import '../transfers/transfer_queue.dart';
import '../ui/cloudfiles_feedback.dart';
import '../ui/liquid_surface.dart';
import '../ui/tokens.dart';
import 'favorites_store.dart';

const List<String> _documentExtensions = [
  'pdf',
  'doc',
  'docx',
  'txt',
  'md',
  'rtf',
  'csv',
  'xls',
  'xlsx',
  'ppt',
  'pptx',
  'odt',
  'ods',
  'odp',
  'epub',
];

/// Opens the system multi-select file picker filtered for [categoryFilter]
/// (or APK only when [appsOnly] is true), enqueues encrypted uploads into
/// [parentId], and optionally marks them as favorite or hides them in the
/// Safe folder using the existing [HiddenStore].
Future<int> pickAndAddFiles(
  BuildContext context,
  WidgetRef ref, {
  String? parentId,
  FileFilter? categoryFilter,
  bool appsOnly = false,
  bool favorite = false,
  bool safeFolder = false,
}) async {
  FileType type = FileType.any;
  List<String>? allowedExtensions;
  if (appsOnly) {
    type = FileType.custom;
    allowedExtensions = const ['apk'];
  } else {
    switch (categoryFilter) {
      case FileFilter.images:
        type = FileType.image;
      case FileFilter.videos:
        type = FileType.video;
      case FileFilter.audio:
        type = FileType.audio;
      case FileFilter.documents:
        type = FileType.custom;
        allowedExtensions = _documentExtensions;
      case FileFilter.other:
      case FileFilter.all:
      case null:
        type = FileType.any;
    }
  }

  FilePickerResult? result;
  try {
    result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: false,
      type: type,
      allowedExtensions: allowedExtensions,
    );
  } on Object {
    if (context.mounted) {
      CloudFilesToast.show(context, 'Could not open file picker.');
    }
    return 0;
  }

  if (result == null || result.files.isEmpty) return 0;

  final queue = ref.read(transferQueueProvider);
  final db = ref.read(databaseProvider);
  final favorites = FavoritesStore(db);
  final hidden = HiddenStore(db);

  var added = 0;
  for (final picked in result.files) {
    final path = picked.path;
    if (path == null || path.isEmpty) continue;
    final file = File(path);
    final name = picked.name.isNotEmpty ? picked.name : p.basename(path);
    try {
      final jobId = await queue.enqueueUpload(
        parentId: parentId,
        name: name,
        source: file,
        stageInBackground: true,
      );
      if (favorite || safeFolder) {
        final row = await (db.select(db.jobs)
              ..where((t) => t.id.equals(jobId)))
            .getSingleOrNull();
        if (row != null) {
          final decoded = jsonDecode(row.payload);
          if (decoded is Map<String, dynamic>) {
            final nodeId = UploadJob.fromJson(decoded).nodeId;
            if (favorite) await favorites.addFavorite(nodeId);
            if (safeFolder) await hidden.hide(nodeId);
          }
        }
      }
      added++;
    } on Object {
      // Skip unreadable file and keep processing remaining picks.
    }
  }

  if (context.mounted) {
    if (added > 0) {
      CloudFilesToast.show(
        context,
        added == 1 ? 'Added 1 file.' : 'Added $added files.',
      );
    } else {
      CloudFilesToast.show(context, 'No files were added.');
    }
  }
  return added;
}

/// Shared minimal Add button used across Library, Recent, categories,
/// folders, Favorites, and Safe folder.
class CloudFilesAddButton extends StatelessWidget {
  const CloudFilesAddButton({
    super.key,
    required this.onPressed,
    this.busy = false,
  });

  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final bg = CloudFilesColors.accent;
    final fg = CloudFilesColors.onAccent;
    return SizedBox(
      height: 48,
      child: FilledButton.icon(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: busy
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: fg,
                ),
              )
            : Icon(Icons.add_rounded, size: 20, color: fg),
        label: Text(
          'Add',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
              ),
        ),
      ),
    );
  }
}
