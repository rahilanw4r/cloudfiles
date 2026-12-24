import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core_models/models.dart';
import '../db/database.dart';
import '../l10n/l10n.dart';
import '../main.dart';
import '../transfers/transfer_queue.dart';
import '../transfers/transfer_ui.dart';
import '../ui/components.dart';
import '../ui/format.dart';
import '../ui/cloudfiles_feedback.dart';
import '../ui/cloudfiles_icons.dart';
import '../ui/theme.dart';
import '../ui/tokens.dart';

class TransfersScreen extends ConsumerStatefulWidget {
  const TransfersScreen({super.key});

  @override
  ConsumerState<TransfersScreen> createState() => _TransfersScreenState();
}

class _TransfersScreenState extends ConsumerState<TransfersScreen> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  ScaffoldMessengerState get _messenger => _messengerKey.currentState!;

  TransferQueue get _queue => ref.read(transferQueueProvider);

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final jobs = ref.watch(transferJobsProvider);
    return ScaffoldMessenger(
      key: _messengerKey,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(child: _body(context, jobs)),
      ),
    );
  }

  Widget _body(BuildContext context, AsyncValue<List<JobRow>> jobsAsync) {
    final rows = jobsAsync.valueOrNull;
    final views =
        rows == null ? const <TransferJobView>[] : transferJobsFromRows(rows);
    final active = activeTransferJobs(views);
    final completed = completedTransferJobs(views);
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final loadThumbnail = ref.read(vaultServiceProvider).thumbnailEntryFor;
    return LayoutBuilder(
      builder: (context, constraints) {
        final inset =
            constraints.maxWidth > 720 ? (constraints.maxWidth - 720) / 2 : 0.0;
        return ListView(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, 112),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                CloudFilesSpacing.four,
                CloudFilesSpacing.three,
                CloudFilesSpacing.four,
                CloudFilesSpacing.two,
              ),
              child: Row(
                children: [
                  Material(
                    color: CloudFilesColors.surfaceRaised,
                    shape: CircleBorder(
                      side: BorderSide(color: CloudFilesColors.hairline),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: IconButton(
                      key: const ValueKey('transfers-back'),
                      tooltip: l10n.actionBack,
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        ref.read(transfersOpenProvider.notifier).state = false;
                      },
                      icon: const CloudFilesIcon(CloudFilesGlyph.back),
                    ),
                  ),
                  const SizedBox(width: CloudFilesSpacing.three),
                  Expanded(
                    child: Text(
                      l10n.transfersTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.displaySmall,
                    ),
                  ),
                  if (active.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: CloudFilesSpacing.three,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: CloudFilesColors.accentSoft,
                        borderRadius: BorderRadius.circular(CloudFilesRadii.full),
                      ),
                      child: Text(
                        l10n.transfersActiveCount(active.length),
                        style: cloudfilesTabularStyle(
                          theme.textTheme.labelMedium?.copyWith(
                            color: CloudFilesColors.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (jobsAsync.hasError)
              _message(context, l10n.transfersLoadFailed)
            else if (rows == null)
              const CloudFilesLoadingBlock()
            else if (active.isEmpty && completed.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: CloudFilesSpacing.eight),
                child: CloudFilesEmptyState(
                  glyph: CloudFilesGlyph.upload,
                  title: l10n.transfersEmptyTitle,
                  body: l10n.transfersEmptyBody,
                  primaryLabel: l10n.transfersBrowseLibrary,
                  onPrimary: _browseLibrary,
                ),
              )
            else ...[
              if (active.isNotEmpty)
                for (final view in active)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      CloudFilesSpacing.four,
                      0,
                      CloudFilesSpacing.four,
                      CloudFilesSpacing.three,
                    ),
                    child: _TransferJobCard(
                      key: ValueKey('transfer-job-${view.id}'),
                      view: view,
                      loadThumbnail: loadThumbnail,
                      onPause: () => _act(() => _queue.pause(view.id)),
                      onResume: () => _act(() => _queue.resume(view.id)),
                      onCancel: () => _act(() => _queue.cancel(view.id)),
                      onRetry: () => _act(() => _queue.retry(view.id)),
                      onPrioritize: () =>
                          _act(() => _queue.prioritize(view.id)),
                    ),
                  ),
              if (completed.isNotEmpty) ...[
                SectionHeading(l10n.transfersCompletedSection),
                for (final view in completed)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      CloudFilesSpacing.four,
                      0,
                      CloudFilesSpacing.four,
                      CloudFilesSpacing.three,
                    ),
                    child: _TransferJobCard(
                      key: ValueKey('transfer-job-${view.id}'),
                      view: view,
                      loadThumbnail: loadThumbnail,
                    ),
                  ),
              ],
            ],
          ],
        );
      },
    );
  }

  Widget _message(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.all(CloudFilesSpacing.six),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context)
            .textTheme
            .bodyMedium
            ?.copyWith(color: CloudFilesColors.textSecondary),
      ),
    );
  }

  void _browseLibrary() {
    ref.read(transfersOpenProvider.notifier).state = false;
    ref.read(selectedTabProvider.notifier).state = 0;
  }

  Future<void> _act(Future<void> Function() action) async {
    try {
      await action();
    } on StateError catch (error) {
      if (!mounted) return;
      final message = error.message.toString();
      CloudFilesToast.showOn(
        _messenger,
        message.isEmpty ? context.l10n.transfersActionUnavailable : message,
      );
    }
  }
}

enum _PendingAction { pause, resume, cancel, retry, prioritize }

class _TransferJobCard extends StatefulWidget {
  const _TransferJobCard({
    super.key,
    required this.view,
    this.loadThumbnail,
    this.onPause,
    this.onResume,
    this.onCancel,
    this.onRetry,
    this.onPrioritize,
  });

  final TransferJobView view;
  final ThumbnailLoader? loadThumbnail;
  final Future<void> Function()? onPause;
  final Future<void> Function()? onResume;
  final Future<void> Function()? onCancel;
  final Future<void> Function()? onRetry;
  final Future<void> Function()? onPrioritize;

  @override
  State<_TransferJobCard> createState() => _TransferJobCardState();
}

class _TransferJobCardState extends State<_TransferJobCard> {
  DateTime? _sampleTime;
  int? _sampleBytes;
  double? _bytesPerSecond;
  _PendingAction? _pending;
  var _confirming = false;

  @override
  void initState() {
    super.initState();
    if (widget.view.state == JobState.active) _startSample();
  }

  @override
  void didUpdateWidget(covariant _TransferJobCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.view.state != JobState.active) {
      _resetSpeed();
      return;
    }
    if (oldWidget.view.state != JobState.active || _sampleTime == null) {
      _startSample();
      return;
    }
    final bytes = widget.view.job.bytesDone;
    final previous = _sampleBytes;
    if (previous != null && bytes > previous) {
      final now = DateTime.now();
      final elapsed = now.difference(_sampleTime!);
      if (elapsed > Duration.zero) {
        _bytesPerSecond = (bytes - previous) * 1000000 / elapsed.inMicroseconds;
        _sampleTime = now;
        _sampleBytes = bytes;
      }
    }
  }

  Future<void> _run(
    _PendingAction action,
    Future<void> Function() callback,
  ) async {
    if (_pending != null) return;
    HapticFeedback.selectionClick();
    setState(() => _pending = action);
    try {
      await callback();
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  Future<void> _confirmCancel(Future<void> Function() callback) async {
    if (_pending != null || _confirming) return;
    _confirming = true;
    final l10n = context.l10n;
    final view = widget.view;
    final confirmed = await CloudFilesConfirmDialog.show(
      context,
      key: ValueKey('transfer-cancel-dialog-${view.id}'),
      confirmKey: ValueKey('transfer-cancel-confirm-${view.id}'),
      cancelKey: ValueKey('transfer-cancel-dismiss-${view.id}'),
      title: l10n.cancelUploadConfirmTitle,
      body: l10n.cancelUploadConfirmBody(view.job.name),
      confirmLabel: l10n.actionCancel,
      cancelLabel: l10n.actionClose,
      destructive: true,
    );
    _confirming = false;
    if (!confirmed || !mounted) return;
    await _run(_PendingAction.cancel, callback);
  }

  String _label(_PendingAction action, String idle) {
    final l10n = context.l10n;
    return switch (_pending) {
      _PendingAction.pause when action == _PendingAction.pause =>
        l10n.transfersPausing,
      _PendingAction.resume when action == _PendingAction.resume =>
        l10n.transfersResuming,
      _PendingAction.cancel when action == _PendingAction.cancel =>
        l10n.transfersCancelling,
      _PendingAction.retry when action == _PendingAction.retry =>
        l10n.transfersRetrying,
      _PendingAction.prioritize when action == _PendingAction.prioritize =>
        l10n.transfersPrioritizing,
      _ => idle,
    };
  }

  void _startSample() {
    _sampleTime = DateTime.now();
    _sampleBytes = widget.view.job.bytesDone;
    _bytesPerSecond = null;
  }

  void _resetSpeed() {
    _sampleTime = null;
    _sampleBytes = null;
    _bytesPerSecond = null;
  }

  String _speedLabel(UploadJob job) {
    final l10n = context.l10n;
    final speed = _bytesPerSecond;
    if (speed == null || speed <= 0) return l10n.transfersEstimating;
    final remaining =
        job.bytesTotal > job.bytesDone ? job.bytesTotal - job.bytesDone : 0;
    final etaSeconds = (remaining / speed).ceil();
    return l10n.transfersSpeedLeft(
      formatTransferSpeed(speed),
      formatTransferEta(etaSeconds),
    );
  }

  Color _stateColor(JobState state) => switch (state) {
        JobState.active => CloudFilesColors.accent,
        JobState.queued => CloudFilesColors.textSecondary,
        JobState.paused => CloudFilesColors.warning,
        JobState.failed => CloudFilesColors.danger,
        JobState.complete => CloudFilesColors.success,
        JobState.cancelled => CloudFilesColors.textSecondary,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final view = widget.view;
    final job = view.job;
    final error = job.error;
    final controls = _controls();
    final progress = job.bytesTotal <= 0
        ? 0.0
        : (job.bytesDone / job.bytesTotal).clamp(0.0, 1.0);
    final color = job.staging ? CloudFilesColors.accent : _stateColor(view.state);
    return CloudFilesCard(
      child: Padding(
        padding: const EdgeInsets.all(CloudFilesSpacing.three + 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FileTile(
                  nodeId: job.nodeId,
                  name: job.name,
                  size: 44,
                  loadThumbnail: widget.loadThumbnail,
                ),
                const SizedBox(width: CloudFilesSpacing.three),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: CloudFilesSpacing.two,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(CloudFilesRadii.full),
                          border: Border.all(color: color.withOpacity(0.24)),
                        ),
                        child: Text(
                          _stateLabel(view.state, staging: job.staging),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!job.staging) ...[
                  const SizedBox(width: CloudFilesSpacing.two),
                  Text(
                    '${(progress * 100).round()}%',
                    style: cloudfilesTabularStyle(
                      theme.textTheme.titleSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (view.state == JobState.failed &&
                error != null &&
                error.isNotEmpty) ...[
              const SizedBox(height: CloudFilesSpacing.two),
              Tooltip(
                message: error,
                child: Text(
                  friendlyTransferError(error),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: CloudFilesColors.danger),
                ),
              ),
            ],
            const SizedBox(height: CloudFilesSpacing.three),
            _TransferProgressBar(progress: progress, color: color),
            const SizedBox(height: CloudFilesSpacing.two),
            if (view.job.partCount > 1) ...[
              _PartMap(segments: partSegmentStates(view)),
              const SizedBox(height: CloudFilesSpacing.two),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.transfersPartsProgress(
                      job.partsDone,
                      job.partCount,
                    ),
                    style: cloudfilesTabularStyle(theme.textTheme.bodySmall),
                  ),
                ),
                Text(
                  l10n.transfersBytesProgress(
                    formatBytes(job.bytesDone),
                    formatBytes(job.bytesTotal),
                  ),
                  style: cloudfilesTabularStyle(theme.textTheme.bodySmall),
                ),
              ],
            ),
            if (view.state == JobState.active && !job.staging) ...[
              const SizedBox(height: 2),
              Text(
                _speedLabel(job),
                key: ValueKey('transfer-speed-${view.id}'),
                style: cloudfilesTabularStyle(
                  theme.textTheme.bodySmall?.copyWith(
                    color: CloudFilesColors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (controls.isNotEmpty) ...[
              const SizedBox(height: CloudFilesSpacing.three),
              Wrap(
                spacing: CloudFilesSpacing.two,
                runSpacing: CloudFilesSpacing.two,
                children: controls,
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _stateLabel(JobState state, {bool staging = false}) {
    final l10n = context.l10n;
    if (staging) return l10n.transfersPreparing;
    return switch (state) {
      JobState.active => l10n.transfersStateUploading,
      JobState.queued => l10n.transfersStateWaiting,
      JobState.paused => l10n.transfersStatePaused,
      JobState.failed => l10n.transfersStateFailed,
      JobState.complete => l10n.transfersStateComplete,
      JobState.cancelled => l10n.transfersStateCancelled,
    };
  }

  List<Widget> _controls() {
    final l10n = context.l10n;
    final view = widget.view;
    final id = view.id;
    final name = view.job.name;
    final busy = _pending != null;
    final pending = _pending;
    if (view.job.staging) {
      return [
        _actionButton(
          key: ValueKey('transfer-cancel-$id'),
          glyph: CloudFilesGlyph.close,
          label: _label(_PendingAction.cancel, l10n.actionCancel),
          semanticLabel: l10n.transferCancelSemantics(name),
          onPressed:
              busy ? null : _callback(_PendingAction.cancel, widget.onCancel),
          secondary: true,
          pending: pending == _PendingAction.cancel,
        ),
      ];
    }
    switch (view.state) {
      case JobState.active:
        return [
          _actionButton(
            key: ValueKey('transfer-pause-$id'),
            glyph: CloudFilesGlyph.pause,
            label: _label(_PendingAction.pause, l10n.transferPause),
            semanticLabel: l10n.transferPauseSemantics(name),
            onPressed:
                busy ? null : _callback(_PendingAction.pause, widget.onPause),
            pending: pending == _PendingAction.pause,
          ),
          _actionButton(
            key: ValueKey('transfer-cancel-$id'),
            glyph: CloudFilesGlyph.close,
            label: _label(_PendingAction.cancel, l10n.actionCancel),
            semanticLabel: l10n.transferCancelSemantics(name),
            onPressed:
                busy ? null : _callback(_PendingAction.cancel, widget.onCancel),
            secondary: true,
            pending: pending == _PendingAction.cancel,
          ),
        ];
      case JobState.queued:
        return [
          _actionButton(
            key: ValueKey('transfer-prioritize-$id'),
            glyph: CloudFilesGlyph.priority,
            label: _label(
              _PendingAction.prioritize,
              l10n.transferPrioritize,
            ),
            semanticLabel: l10n.transferPrioritizeSemantics(name),
            onPressed: busy
                ? null
                : _callback(_PendingAction.prioritize, widget.onPrioritize),
            pending: pending == _PendingAction.prioritize,
          ),
          _actionButton(
            key: ValueKey('transfer-cancel-$id'),
            glyph: CloudFilesGlyph.close,
            label: _label(_PendingAction.cancel, l10n.actionCancel),
            semanticLabel: l10n.transferCancelSemantics(name),
            onPressed:
                busy ? null : _callback(_PendingAction.cancel, widget.onCancel),
            secondary: true,
            pending: pending == _PendingAction.cancel,
          ),
        ];
      case JobState.paused:
        return [
          _actionButton(
            key: ValueKey('transfer-resume-$id'),
            glyph: CloudFilesGlyph.play,
            label: _label(_PendingAction.resume, l10n.transferResume),
            semanticLabel: l10n.transferResumeSemantics(name),
            onPressed:
                busy ? null : _callback(_PendingAction.resume, widget.onResume),
            pending: pending == _PendingAction.resume,
          ),
          _actionButton(
            key: ValueKey('transfer-cancel-$id'),
            glyph: CloudFilesGlyph.close,
            label: _label(_PendingAction.cancel, l10n.actionCancel),
            semanticLabel: l10n.transferCancelSemantics(name),
            onPressed:
                busy ? null : _callback(_PendingAction.cancel, widget.onCancel),
            secondary: true,
            pending: pending == _PendingAction.cancel,
          ),
        ];
      case JobState.failed:
        return [
          _actionButton(
            key: ValueKey('transfer-retry-$id'),
            glyph: CloudFilesGlyph.rotate,
            label: _label(_PendingAction.retry, l10n.actionRetry),
            semanticLabel: l10n.transferRetrySemantics(name),
            onPressed:
                busy ? null : _callback(_PendingAction.retry, widget.onRetry),
            pending: pending == _PendingAction.retry,
          ),
          _actionButton(
            key: ValueKey('transfer-cancel-$id'),
            glyph: CloudFilesGlyph.close,
            label: _label(_PendingAction.cancel, l10n.actionCancel),
            semanticLabel: l10n.transferCancelSemantics(name),
            onPressed:
                busy ? null : _callback(_PendingAction.cancel, widget.onCancel),
            secondary: true,
            pending: pending == _PendingAction.cancel,
          ),
        ];
      case JobState.complete:
      case JobState.cancelled:
        return const [];
    }
  }

  VoidCallback? _callback(
    _PendingAction action,
    Future<void> Function()? callback,
  ) {
    if (callback == null) return null;
    if (action == _PendingAction.cancel) {
      return () => _confirmCancel(callback);
    }
    return () => _run(action, callback);
  }

  Widget _actionButton({
    required Key key,
    required CloudFilesGlyph glyph,
    required String label,
    required String semanticLabel,
    required VoidCallback? onPressed,
    bool secondary = false,
    bool pending = false,
  }) {
    final Widget iconWidget = pending
        ? SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: secondary ? CloudFilesColors.textSecondary : CloudFilesColors.accent,
            ),
          )
        : CloudFilesIcon(glyph, size: 18);
    final Widget button = secondary
        ? TextButton.icon(
            key: key,
            onPressed: onPressed,
            style: TextButton.styleFrom(
              foregroundColor: CloudFilesColors.textSecondary,
            ),
            icon: iconWidget,
            label: Text(label),
          )
        : OutlinedButton.icon(
            key: key,
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              backgroundColor: CloudFilesColors.accentSoft,
              foregroundColor: CloudFilesColors.accent,
              disabledBackgroundColor: CloudFilesColors.surface,
              disabledForegroundColor: CloudFilesColors.textSecondary,
              side: BorderSide(color: CloudFilesColors.accent.withOpacity(0.32)),
            ),
            icon: iconWidget,
            label: Text(label),
          );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Semantics(
        container: true,
        button: true,
        label: semanticLabel,
        child: button,
      ),
    );
  }
}

class _TransferProgressBar extends StatelessWidget {
  const _TransferProgressBar({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final value = progress.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(CloudFilesRadii.full),
      child: SizedBox(
        height: 6,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: CloudFilesColors.surface),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value,
              child: ColoredBox(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _PartMap extends StatelessWidget {
  const _PartMap({required this.segments});

  final List<PartSegmentState> segments;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    if (segments.isEmpty) return const SizedBox.shrink();
    if (segments.length > 80) return const SizedBox.shrink();
    final current = CloudFilesColors.accent.withOpacity(0.4);
    return ExcludeSemantics(
      child: SizedBox(
        height: 5,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < segments.length; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: switch (segments[i]) {
                      PartSegmentState.done => CloudFilesColors.success,
                      PartSegmentState.current => current,
                      PartSegmentState.pending => CloudFilesColors.hairline,
                    },
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
