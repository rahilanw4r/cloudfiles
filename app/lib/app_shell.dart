import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'db/database.dart';
import 'l10n/l10n.dart';
import 'library/library_screen.dart';
import 'library/recent_screen.dart';
import 'library/search_screen.dart';
import 'library/transfers_screen.dart';
import 'main.dart';
import 'security/storage_permissions.dart';
import 'settings/privacy_policy_screen.dart';
import 'settings/settings_screen.dart';
import 'transfers/transfer_ui.dart';
import 'ui/components.dart';
import 'ui/motion.dart';
import 'ui/cloudfiles_icons.dart';
import 'ui/theme.dart';
import 'ui/tokens.dart';
import 'updates/update_controller.dart';
import 'updates/update_sheet.dart';

/// Three bottom tabs: Library, Recent, Settings. Transfers opens over the
/// current tab from the top bar or the progress pill so it stays one tap
/// away without taking a permanent bottom bar seat.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  // Build each tab on first visit and keep it alive afterwards. Settings and
  // Recent then add zero startup queries, while returning to a tab stays
  // instant with its scroll position and loaded pages intact.
  final Set<int> _visitedTabs = {0};
  static bool _checkedPermissionThisSession = false;

  @override
  void initState() {
    super.initState();
    // Tabs selected from elsewhere (Recent View all, onboarding) bypass
    // _select, so visited tracking has to follow the provider itself.
    ref.listenManual<int>(selectedTabProvider, (_, next) {
      if (_visitedTabs.add(next)) setState(() {});
    });
    if (Platform.isAndroid && !_checkedPermissionThisSession) {
      _checkedPermissionThisSession = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _maybePromptStoragePermission();
      });
    }
  }

  Future<void> _maybePromptStoragePermission() async {
    final granted = await StoragePermissions.isGranted();
    if (granted || !mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: CloudFilesColors.surfaceRaised,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: CloudFilesColors.hairline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: CloudFilesColors.accentSoft,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    Icons.folder_open_rounded,
                    size: 28,
                    color: CloudFilesColors.accent,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Allow access to files & media',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'CloudFiles needs permission to find and back up your photos, videos, audio, and files. Everything is encrypted on your phone before upload.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: CloudFilesColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey('permission-allow'),
                    onPressed: () async {
                      Navigator.of(sheetContext).pop();
                      await StoragePermissions.request();
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text('Allow access'),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        Navigator.of(context).push(
                          CloudFilesPageRoute<void>(
                            builder: (_) => const PrivacyPolicyScreen(),
                          ),
                        );
                      },
                      child: const Text('Privacy Policy'),
                    ),
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: Text(
                        'Not now',
                        style: TextStyle(color: CloudFilesColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _select(int index) {
    final transfersOpen = ref.read(transfersOpenProvider);
    if (!transfersOpen && ref.read(selectedTabProvider) == index) return;
    HapticFeedback.selectionClick();
    _visitedTabs.add(index);
    if (transfersOpen) ref.read(transfersOpenProvider.notifier).state = false;
    ref.read(selectedTabProvider.notifier).state = index;
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final l10n = context.l10n;
    final index = ref.watch(selectedTabProvider);
    final path = ref.watch(libraryPathProvider);
    final transfersOpen = ref.watch(transfersOpenProvider);
    final showUpdateBanner = ref.watch(
      updateControllerProvider.select((state) => state.showBanner),
    );
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final tabStack = IndexedStack(
      index: index,
      children: [
        const LibraryScreen(),
        if (_visitedTabs.contains(1))
          RecentScreen(onBrowseLibrary: () => _select(0))
        else
          const SizedBox.shrink(),
        if (_visitedTabs.contains(2))
          const SettingsScreen()
        else
          const SizedBox.shrink(),
      ],
    );
    // Keep the tab stack mounted under Transfers so opening it and coming
    // back never reloads page one, counts, sizes, or thumbnail state.
    final screen = Stack(
      children: [
        Positioned.fill(
          child: Offstage(
            offstage: transfersOpen,
            child: TickerMode(enabled: !transfersOpen, child: tabStack),
          ),
        ),
        if (transfersOpen) const Positioned.fill(child: _TransfersOverlay()),
      ],
    );
    final navSegments = [
      (
        key: 'library',
        glyph: CloudFilesGlyph.library,
        label: l10n.tabLibrary,
      ),
      (
        key: 'recent',
        glyph: CloudFilesGlyph.recent,
        label: l10n.tabRecent,
      ),
      (
        key: 'settings',
        glyph: CloudFilesGlyph.settings,
        label: l10n.tabSettings,
      ),
    ];
    final rimOpacity = CloudFilesColors.isDark ? 0.65 : 0.75;
    final railGlass = Container(
      decoration: BoxDecoration(
        color: CloudFilesColors.surfaceRaised,
        borderRadius: const BorderRadius.all(Radius.circular(CloudFilesRadii.nav)),
        border: Border.all(
          color: CloudFilesColors.hairline.withOpacity(rimOpacity),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(CloudFilesColors.isDark ? 0.28 : 0.07),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: NavigationRail(
        selectedIndex: index,
        onDestinationSelected: _select,
        leading: const Padding(
          padding: EdgeInsets.fromLTRB(0, 14, 0, 8),
          child: _CloudFilesMark(),
        ),
        destinations: [
          NavigationRailDestination(
            icon: const CloudFilesIcon(
              CloudFilesGlyph.library,
              key: ValueKey('rail-library'),
              size: 22,
            ),
            selectedIcon: const CloudFilesIcon(
              CloudFilesGlyph.library,
              size: 22,
              filled: true,
            ),
            label: Text(l10n.tabLibrary),
          ),
          NavigationRailDestination(
            icon: const CloudFilesIcon(
              CloudFilesGlyph.recent,
              key: ValueKey('rail-recent'),
              size: 22,
            ),
            selectedIcon: const CloudFilesIcon(
              CloudFilesGlyph.recent,
              size: 22,
              filled: true,
            ),
            label: Text(l10n.tabRecent),
          ),
          NavigationRailDestination(
            icon: const CloudFilesIcon(
              CloudFilesGlyph.settings,
              key: ValueKey('rail-settings'),
              size: 22,
            ),
            selectedIcon: const CloudFilesIcon(
              CloudFilesGlyph.settings,
              size: 22,
              filled: true,
            ),
            label: Text(l10n.tabSettings),
          ),
        ],
      ),
    );
    final body = wide
        ? Row(
            children: [
              SafeArea(
                right: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
                  child: railGlass,
                ),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: _TabTransition(index: index, child: screen),
                  ),
                ),
              ),
            ],
          )
        : _TabTransition(index: index, child: screen);
    final navRadius = BorderRadius.circular(CloudFilesRadii.nav);
    final navGlass = Container(
      decoration: BoxDecoration(
        color: CloudFilesColors.surfaceRaised,
        borderRadius: navRadius,
        border: Border.all(
          color: CloudFilesColors.hairline.withOpacity(rimOpacity),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(CloudFilesColors.isDark ? 0.30 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 62,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              for (var i = 0; i < navSegments.length; i++)
                Flexible(
                  flex: i == index ? 3 : 2,
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    label: navSegments[i].label,
                    child: InkWell(
                      key: ValueKey('tab-${navSegments[i].key}'),
                      customBorder: const StadiumBorder(),
                      onTap: () => _select(i),
                      child: Center(
                        child: AnimatedContainer(
                          duration: CloudFilesMotion.duration(
                            context,
                            CloudFilesMotion.medium,
                          ),
                          curve: CloudFilesMotion.emphasizedDecelerate,
                          height: 46,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          decoration: BoxDecoration(
                            color: i == index
                                ? CloudFilesColors.accentSoft
                                : Colors.transparent,
                            borderRadius:
                                BorderRadius.circular(CloudFilesRadii.full),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CloudFilesIcon(
                                  navSegments[i].glyph,
                                  size: 23,
                                  filled: i == index,
                                  color: i == index
                                      ? CloudFilesColors.accent
                                      : CloudFilesColors.textSecondary,
                                ),
                                if (i == index) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    navSegments[i].label,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(
                                          color: CloudFilesColors.accent,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.1,
                                        ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    final mainBody = wide
        ? SafeArea(
            top: false,
            bottom: false,
            child: Column(
              children: [
                Expanded(child: body),
                if (!transfersOpen)
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: const _TransferPill(),
                    ),
                  ),
              ],
            ),
          )
        : body;
    final scaffoldBody = showUpdateBanner
        ? Column(
            children: [
              const _UpdateBanner(),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  child: mainBody,
                ),
              ),
            ],
          )
        : mainBody;
    final scaffold = CloudFilesBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: wide
            ? scaffoldBody
            : Stack(
                children: [
                  Positioned.fill(child: scaffoldBody),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 22,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              CloudFilesColors.background.withOpacity(0.0),
                              CloudFilesColors.background,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
        bottomNavigationBar: wide
            ? null
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!transfersOpen) const _TransferPill(),
                      if (!transfersOpen)
                        const SizedBox(height: CloudFilesSpacing.one),
                      Row(
                        children: [
                          Expanded(child: navGlass),
                          const SizedBox(width: 12),
                          const _NavSearchButton(),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
    return PopScope(
      canPop: !transfersOpen && (index != 0 || path.isEmpty),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (transfersOpen) {
          ref.read(transfersOpenProvider.notifier).state = false;
          return;
        }
        if (index != 0 || path.isEmpty) return;
        ref.read(libraryPathProvider.notifier).state =
            path.sublist(0, path.length - 1);
      },
      child: scaffold,
    );
  }
}

class _NavSearchButton extends ConsumerStatefulWidget {
  const _NavSearchButton();

  @override
  ConsumerState<_NavSearchButton> createState() => _NavSearchButtonState();
}

class _NavSearchButtonState extends ConsumerState<_NavSearchButton> {
  var _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final disableAnimations = MediaQuery.of(context).disableAnimations;
    return Semantics(
      label: context.l10n.librarySearchTooltip,
      button: true,
      child: AnimatedScale(
        scale: _pressed && !disableAnimations ? 0.92 : 1.0,
        duration: CloudFilesMotion.duration(context, CloudFilesMotion.fast),
        curve: CloudFilesMotion.emphasizedDecelerate,
        child: Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            color: CloudFilesColors.surfaceRaised,
            shape: BoxShape.circle,
            border: Border.all(
              color: CloudFilesColors.hairline.withOpacity(
                CloudFilesColors.isDark ? 0.65 : 0.75,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(
                  CloudFilesColors.isDark ? 0.30 : 0.08,
                ),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: const ValueKey('nav-search'),
              customBorder: const CircleBorder(),
              onHighlightChanged: _setPressed,
              onTap: () async {
                HapticFeedback.selectionClick();
                final folder = await Navigator.of(context).push<NodeRow>(
                  MaterialPageRoute<NodeRow>(
                    builder: (_) => const SearchScreen(),
                  ),
                );
                if (folder == null || !context.mounted) return;
                await revealFolder(ref, folder.id);
                ref.read(selectedTabProvider.notifier).state = 0;
              },
              child: SizedBox.expand(
                child: Center(
                  child: CloudFilesIcon(
                    CloudFilesGlyph.search,
                    size: 25,
                    color: CloudFilesColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UpdateBanner extends ConsumerWidget {
  const _UpdateBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateControllerProvider);
    final release = state.release;
    if (!state.showBanner || release == null) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final radius = BorderRadius.circular(CloudFilesRadii.large);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          CloudFilesSpacing.page,
          CloudFilesSpacing.two,
          CloudFilesSpacing.page,
          CloudFilesSpacing.two,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: CloudFilesColors.surfaceRaised,
                borderRadius: radius,
                border: Border.all(
                  color: CloudFilesColors.hairline.withOpacity(
                    CloudFilesColors.isDark ? 0.55 : 0.65,
                  ),
                ),
              ),
              child: Material(
                type: MaterialType.transparency,
                borderRadius: radius,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: const ValueKey('update-banner'),
                  borderRadius: radius,
                  onTap: () => showUpdateSheet(context),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final largeText =
                          MediaQuery.textScalerOf(context).scale(14) > 19;
                      final stacked = constraints.maxWidth < 360 || largeText;
                      final badge = IconBadge(
                        glyph: CloudFilesGlyph.download,
                        color: CloudFilesColors.accent,
                        size: 32,
                      );
                      final title = Text(
                        l10n.updateBannerTitle(release.version),
                        style: theme.textTheme.titleSmall,
                      );
                      final updateButton = TextButton(
                        key: const ValueKey('update-now'),
                        onPressed: () => showUpdateSheet(context),
                        child: Text(l10n.actionUpdate),
                      );
                      final dismissButton = IconButton(
                        key: const ValueKey('update-dismiss'),
                        tooltip: l10n.updateBannerDismissTooltip,
                        onPressed: () => ref
                            .read(updateControllerProvider.notifier)
                            .dismissBanner(),
                        icon: const CloudFilesIcon(CloudFilesGlyph.close, size: 20),
                      );
                      if (stacked) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(
                            CloudFilesSpacing.three,
                            CloudFilesSpacing.two,
                            CloudFilesSpacing.one,
                            CloudFilesSpacing.one,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  badge,
                                  const SizedBox(width: CloudFilesSpacing.two),
                                  Expanded(child: title),
                                ],
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [updateButton, dismissButton],
                              ),
                            ],
                          ),
                        );
                      }
                      return ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 52),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            CloudFilesSpacing.three,
                            CloudFilesSpacing.one,
                            CloudFilesSpacing.one,
                            CloudFilesSpacing.one,
                          ),
                          child: Row(
                            children: [
                              badge,
                              const SizedBox(width: CloudFilesSpacing.two),
                              Expanded(child: title),
                              updateButton,
                              dismissButton,
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabTransition extends StatefulWidget {
  const _TabTransition({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_TabTransition> createState() => _TabTransitionState();
}

class _TabTransitionState extends State<_TabTransition>
    with SingleTickerProviderStateMixin {
  static const _transitionDuration = Duration(milliseconds: 220);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _transitionDuration,
    value: 1,
  );
  double _direction = 1.0;

  @override
  void didUpdateWidget(covariant _TabTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index) return;
    _direction = widget.index > oldWidget.index ? 1.0 : -1.0;
    final duration = CloudFilesMotion.duration(context, _transitionDuration);
    _controller.duration = duration;
    if (duration == Duration.zero) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = CloudFilesMotion.emphasizedDecelerate.transform(_controller.value);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(_direction * 10.0 * (1.0 - t), 0),
            child: child,
          ),
        );
      },
    );
  }
}

class _TransfersOverlay extends StatelessWidget {
  const _TransfersOverlay();

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 240);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(24 * (1 - value), 0),
          child: child,
        ),
      ),
      child: const TransfersScreen(),
    );
  }
}

class _CloudFilesMark extends StatelessWidget {
  const _CloudFilesMark();

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.asset(
          'assets/img/logo.png',
          width: 44,
          height: 44,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

class _TransferPill extends ConsumerWidget {
  const _TransferPill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(transferJobsProvider).valueOrNull;
    if (rows == null) return const SizedBox.shrink();
    final info = transferPillInfo(rows);
    if (info == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final label = l10n.transfersPillLabel(info.count, info.percent);
    void open() {
      HapticFeedback.selectionClick();
      ref.read(transfersOpenProvider.notifier).state = true;
    }

    final radius = BorderRadius.circular(CloudFilesRadii.large);
    return Padding(
      padding:
          const EdgeInsets.fromLTRB(CloudFilesSpacing.four, 0, CloudFilesSpacing.four, 0),
      child: Semantics(
        container: true,
        button: true,
        label: label,
        hint: l10n.transfersPillHint,
        excludeSemantics: true,
        onTap: open,
        child: Material(
          color: CloudFilesColors.surfaceRaised,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: CloudFilesColors.hairline.withOpacity(
                CloudFilesColors.isDark ? 0.55 : 0.65,
              ),
            ),
          ),
          child: InkWell(
            key: const ValueKey('transfer-pill'),
            onTap: open,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: CloudFilesColors.accentSoft,
                            borderRadius:
                                BorderRadius.circular(CloudFilesRadii.small),
                          ),
                          child: CloudFilesIcon(
                            CloudFilesGlyph.upload,
                            size: 17,
                            color: CloudFilesColors.accent,
                          ),
                        ),
                        const SizedBox(width: CloudFilesSpacing.three),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: cloudfilesTabularStyle(
                              Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(fontSize: 13),
                            ),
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
                  ClipRRect(
                    borderRadius: BorderRadius.circular(CloudFilesRadii.full),
                    child: LinearProgressIndicator(
                      value: info.progress,
                      minHeight: 2.5,
                      backgroundColor: CloudFilesColors.hairline,
                      color: CloudFilesColors.accent,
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
}
