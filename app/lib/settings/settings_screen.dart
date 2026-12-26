import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../health/health_screen.dart';
import '../l10n/l10n.dart';
import '../library/add_files_helper.dart';
import '../library/favorites_store.dart';
import '../library/storage_screen.dart';
import '../library/trash_screen.dart';
import '../main.dart';
import '../onboarding/telegram_signin_screen.dart';
import '../security/app_lock_store.dart';
import '../security/safe_folder_lock.dart';
import '../security/safe_folder_lock_screen.dart';
import '../security/storage_permissions.dart';
import '../ui/cloudfiles_feedback.dart';
import '../ui/cloudfiles_icons.dart';
import '../ui/motion.dart';
import '../ui/theme.dart';
import '../ui/tokens.dart';
import '../updates/update_controller.dart';
import '../updates/update_sheet.dart';
import '../vault/secret_store.dart';
import '../vault/telegram_migration.dart';
import '../vault/vault_service.dart';
import 'backup_rules.dart';
import 'privacy_dashboard_screen.dart';
import 'privacy_policy_screen.dart';
import 'recovery_phrase_screen.dart';

const String cloudfilesSourceUrl = 'https://github.com/rahilanw4r/cloudfiles';

final telegramBackendProvider = FutureProvider<String>((ref) async {
  final store = ref.watch(telegramCredentialStoreProvider);
  return await store.readBackend() ?? vaultBackendLocal;
});

final telegramAutoRecoverProvider = FutureProvider<bool>((ref) async {
  final store = ref.watch(telegramCredentialStoreProvider);
  return store.readAutoRecover();
});

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _scrollController = ScrollController();
  var _exporting = false;
  var _savingTheme = false;
  var _savingOcr = false;
  var _savingResilient = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _openUrl(String url) async {
    try {
      final opened = await const MethodChannel('cloudfiles/share_inbox')
          .invokeMethod<bool>('openUrl', {'url': url});
      if (opened == true) return;
    } on Object {
      // Fallback to clipboard copy below.
    }
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) {
      CloudFilesToast.show(context, 'Link copied: $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final l10n = context.l10n;
    final mode = ref.watch(themeModeProvider).valueOrNull ?? ThemeMode.system;
    final ocrEnabled = ref.watch(ocrEnabledProvider).valueOrNull ?? false;
    final resilientEnabled =
        ref.watch(resilientModeEnabledProvider).valueOrNull ?? false;
    final update = ref.watch(updateControllerProvider);

    return Scaffold(
      backgroundColor: CloudFilesColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.actionBack,
          icon: const CloudFilesIcon(CloudFilesGlyph.back),
          onPressed: () {
            HapticFeedback.selectionClick();
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              ref.read(selectedTabProvider.notifier).state = 0;
            }
          },
        ),
        title: Text(
          l10n.tabSettings,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.4,
                color: CloudFilesColors.textPrimary,
              ),
        ),
        backgroundColor: CloudFilesColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 56,
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final inset = constraints.maxWidth > 720
                ? (constraints.maxWidth - 720) / 2
                : 0.0;
            return ListView(
              controller: _scrollController,
              padding: EdgeInsets.fromLTRB(inset, 8, inset, 40),
              children: [
                _StorageHeaderCard(
                  title: l10n.storageTitle,
                  subtitle: 'Manage vault space and cache',
                  onTap: () => Navigator.of(context).push(
                    CloudFilesPageRoute<void>(
                      builder: (_) => const StorageScreen(),
                    ),
                  ),
                ),

                _appearanceSection(mode),

                _BackupSection(
                  resilientEnabled: resilientEnabled,
                  savingResilient: _savingResilient,
                  onResilientChanged: _setResilientEnabled,
                  onOpenHealth: () => Navigator.of(context).push(
                    CloudFilesPageRoute<void>(
                      builder: (_) => const HealthScreen(),
                    ),
                  ),
                  onOpenTransfers: () =>
                      ref.read(transfersOpenProvider.notifier).state = true,
                  onOpenStorage: () => Navigator.of(context).push(
                    CloudFilesPageRoute<void>(
                      builder: (_) => const StorageScreen(),
                    ),
                  ),
                ),

                const _SecuritySection(),

                _SettingsGroup(
                  title: l10n.settingsDataSection,
                  children: [
                    _SettingsRow(
                      key: const ValueKey('settings-trash'),
                      title: l10n.settingsTrashTitle,
                      subtitle: 'Restore or delete permanently',
                      onTap: _openTrash,
                    ),
                    _SettingsSwitchRow(
                      switchKey: const ValueKey('settings-ocr-toggle'),
                      title: l10n.settingsOcrTitle,
                      subtitle: 'Search text inside photos and PDFs',
                      semanticsLabel: l10n.settingsOcrSemantics,
                      value: ocrEnabled,
                      busy: _savingOcr,
                      onChanged: _setOcrEnabled,
                    ),
                    _SettingsRow(
                      key: const ValueKey('settings-files-permission'),
                      title: 'Files & media access',
                      subtitle: 'Manage device storage permission',
                      onTap: () async {
                        final granted = await StoragePermissions.isGranted();
                        if (!granted) {
                          final requested = await StoragePermissions.request();
                          if (!requested && context.mounted) {
                            await StoragePermissions.openSettings();
                          }
                        } else if (context.mounted) {
                          CloudFilesToast.show(
                            context,
                            'Files & media access is allowed',
                          );
                        }
                      },
                    ),
                    _SettingsRow(
                      key: const ValueKey('settings-export'),
                      title: l10n.settingsExportTitle,
                      subtitle: _exporting
                          ? l10n.settingsExportSubtitleProgress
                          : 'Save decrypted copies to a folder',
                      busy: _exporting,
                      onTap: _exporting ? null : _exportAll,
                    ),
                  ],
                ),

                _SettingsGroup(
                  title: 'About & Support',
                  children: [
                    _SettingsRow(
                      key: const ValueKey('settings-updates'),
                      title: l10n.settingsUpdatesTitle,
                      subtitle: localizedUpdateTileSubtitle(l10n, update),
                      onTap: _openUpdates,
                    ),
                    _SettingsRow(
                      key: const ValueKey('settings-channel'),
                      title: 'Announcements Channel',
                      subtitle: 't.me/BootScreenlabs',
                      onTap: () => _openUrl('https://t.me/BootScreenlabs'),
                    ),
                    _SettingsRow(
                      key: const ValueKey('settings-coffee'),
                      title: 'Buy me a coffee',
                      subtitle:
                          'Built solo with no ads or subscriptions. If CloudFiles feels like home for your files, a coffee keeps it going · buymeacoffee.com/RahilAnwar',
                      onTap: () =>
                          _openUrl('https://buymeacoffee.com/RahilAnwar'),
                    ),
                    _SettingsRow(
                      key: const ValueKey('settings-developer'),
                      title: 'Developer contact',
                      subtitle:
                          'Features, suggestions, feedback or complaints · t.me/RahilAnw4r',
                      onTap: () => _openUrl('https://t.me/RahilAnw4r'),
                    ),
                    _SettingsRow(
                      key: const ValueKey('settings-github'),
                      title: l10n.settingsSourceCodeTitle,
                      subtitle: 'github.com/rahilanw4r/cloudfiles',
                      onTap: () => _openUrl(cloudfilesSourceUrl),
                    ),
                    _SettingsRow(
                      key: const ValueKey('settings-privacy-policy'),
                      title: 'Privacy policy',
                      subtitle: 'No accounts, ads, or tracking',
                      onTap: () => Navigator.of(context).push(
                        CloudFilesPageRoute<void>(
                          builder: (_) => const PrivacyPolicyScreen(),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: CloudFilesSpacing.six),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: CloudFilesSpacing.six,
                  ),
                  child: Column(
                    children: [
                      Text(
                        'CloudFiles by BootScreen Labs',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: CloudFilesColors.textSecondary,
                            ),
                      ),
                      const SizedBox(height: CloudFilesSpacing.one),
                      Text(
                        'Not affiliated with or endorsed by Telegram.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontSize: 12,
                              height: 1.4,
                              color: CloudFilesColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _appearanceSection(ThemeMode mode) {
    final l10n = context.l10n;
    return _SettingsGroup(
      title: l10n.settingsAppearanceSection,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            CloudFilesSpacing.four,
            14,
            CloudFilesSpacing.four,
            14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SegmentedControl<ThemeMode>(
                value: mode,
                busy: _savingTheme,
                onSelected: _setThemeMode,
                options: [
                  _SegmentOption(
                    value: ThemeMode.system,
                    label: l10n.themeSystem,
                    glyph: CloudFilesGlyph.contrast,
                    key: const ValueKey('theme-system'),
                  ),
                  _SegmentOption(
                    value: ThemeMode.light,
                    label: l10n.themeLight,
                    glyph: CloudFilesGlyph.brightness,
                    key: const ValueKey('theme-light'),
                  ),
                  _SegmentOption(
                    value: ThemeMode.dark,
                    label: l10n.themeDark,
                    glyph: CloudFilesGlyph.moon,
                    key: const ValueKey('theme-dark'),
                  ),
                ],
              ),
              const SizedBox(height: CloudFilesSpacing.two),
              AnimatedSwitcher(
                duration: cloudfilesFade(context),
                child: Text(
                  mode == ThemeMode.system
                      ? l10n.themeFollowingPhone
                      : mode == ThemeMode.dark
                          ? l10n.themeDarkOn
                          : l10n.themeLightOn,
                  key: ValueKey(mode),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12.5,
                        color: CloudFilesColors.textSecondary,
                      ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _setThemeMode(ThemeMode mode) async {
    if (_savingTheme) return;
    if ((ref.read(themeModeProvider).valueOrNull ?? ThemeMode.system) == mode) {
      return;
    }
    final l10n = context.l10n;
    setState(() => _savingTheme = true);
    try {
      await ref.read(themeModeStoreProvider).save(mode);
    } on Object {
      if (!mounted) return;
      CloudFilesToast.show(context, l10n.themeSaveFailed);
    } finally {
      if (mounted) setState(() => _savingTheme = false);
    }
  }

  Future<void> _setOcrEnabled(bool enabled) async {
    if (_savingOcr) return;
    final l10n = context.l10n;
    setState(() => _savingOcr = true);
    try {
      await ref.read(ocrSettingsStoreProvider).save(enabled);
    } on Object {
      if (!mounted) return;
      CloudFilesToast.show(context, l10n.settingsOcrSaveFailed);
    } finally {
      if (mounted) setState(() => _savingOcr = false);
    }
  }

  Future<void> _setResilientEnabled(bool enabled) async {
    if (_savingResilient) return;
    final l10n = context.l10n;
    setState(() => _savingResilient = true);
    try {
      await ref.read(resilientModeStoreProvider).save(enabled);
    } on Object {
      if (!mounted) return;
      CloudFilesToast.show(context, l10n.settingsResilientSaveFailed);
    } finally {
      if (mounted) setState(() => _savingResilient = false);
    }
  }

  Future<void> _openUpdates() async {
    final controller = ref.read(updateControllerProvider.notifier);
    final current = ref.read(updateControllerProvider);
    if (current.release != null && current.phase != UpdatePhase.checking) {
      await showUpdateSheet(context);
      return;
    }
    await controller.checkForUpdate();
    if (!mounted) return;
    final next = ref.read(updateControllerProvider);
    if (next.release != null && next.phase == UpdatePhase.available) {
      await showUpdateSheet(context);
    }
  }

  void _openTrash() {
    Navigator.of(context).push(
      CloudFilesPageRoute<void>(builder: (context) => const TrashScreen()),
    );
  }

  Future<void> _exportAll() async {
    if (_exporting) return;
    final l10n = context.l10n;
    final confirmed = await CloudFilesConfirmDialog.show(
      context,
      key: const ValueKey('export-confirm-dialog'),
      confirmKey: const ValueKey('export-confirm'),
      title: l10n.exportConfirmTitle,
      body: l10n.exportConfirmBody,
      confirmLabel: l10n.exportConfirmAction,
    );
    if (!confirmed || !mounted) return;
    setState(() => _exporting = true);
    try {
      String? target;
      try {
        target = await FilePicker.platform.getDirectoryPath();
      } on Object {
        if (!mounted) return;
        CloudFilesToast.show(context, l10n.folderPickerFailed);
        return;
      }
      if (target == null || !mounted) return;
      final manifest =
          await ref.read(vaultServiceProvider).exportAll(Directory(target));
      if (!mounted) return;
      final failed = manifest.failed.length;
      CloudFilesToast.show(
        context,
        failed == 0
            ? l10n.exportFailedCount(manifest.exported.length, target)
            : l10n.exportFailedPartial(manifest.exported.length, failed),
      );
    } on VaultServiceException catch (error) {
      if (!mounted) return;
      CloudFilesToast.show(context, error.message);
    } on Object {
      if (!mounted) return;
      CloudFilesToast.show(context, l10n.exportVaultFailed);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }
}

class _StorageHeaderCard extends StatelessWidget {
  const _StorageHeaderCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CloudFilesSpacing.page,
        0,
        CloudFilesSpacing.page,
        4,
      ),
      child: Material(
        color: CloudFilesColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: CloudFilesColors.hairline),
        ),
        child: InkWell(
          key: const ValueKey('settings-storage-header'),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: CloudFilesSpacing.four,
              vertical: 16,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.storage_outlined,
                  size: 24,
                  color: CloudFilesColors.accent,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: CloudFilesColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                          color: CloudFilesColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: CloudFilesSpacing.two),
                CloudFilesIcon(
                  CloudFilesGlyph.chevronRight,
                  size: 18,
                  color: CloudFilesColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SecuritySection extends ConsumerStatefulWidget {
  const _SecuritySection();

  @override
  ConsumerState<_SecuritySection> createState() => _SecuritySectionState();
}

class _SecuritySectionState extends ConsumerState<_SecuritySection> {
  var _appLockBusy = false;
  var _screenshotBusy = false;
  var _timeoutBusy = false;

  bool get _busy => _appLockBusy || _screenshotBusy || _timeoutBusy;

  Future<void> _setAppLock(bool enabled) async {
    if (_busy) return;
    final l10n = context.l10n;
    final store = ref.read(appLockStoreProvider);
    final service = ref.read(appLockServiceProvider);
    setState(() => _appLockBusy = true);
    try {
      if (!enabled) {
        final current = await store.load();
        await store.save(current.copyWith(enabled: false));
        await service.setSecureFlag(false);
        return;
      }
      final secure = await service.isDeviceSecure();
      if (!mounted) return;
      if (!secure) {
        CloudFilesToast.show(context, l10n.settingsAppLockNoScreenLock);
        return;
      }
      final ok = await service.authenticate(
        title: l10n.settingsAppLockEnableTitle,
        subtitle: l10n.settingsAppLockConfirmSubtitle,
        description: l10n.settingsAppLockConfirmDescription,
      );
      if (!mounted) return;
      if (!ok) {
        CloudFilesToast.show(context, l10n.settingsAppLockVerifyFailed);
        return;
      }
      final current = await store.load();
      await store.save(current.copyWith(enabled: true));
    } on Object {
      if (!mounted) return;
      CloudFilesToast.show(context, l10n.settingsAppLockSaveFailed);
    } finally {
      if (mounted) setState(() => _appLockBusy = false);
    }
  }

  Future<void> _setScreenshot(bool enabled) async {
    if (_busy) return;
    final l10n = context.l10n;
    final store = ref.read(appLockStoreProvider);
    final service = ref.read(appLockServiceProvider);
    setState(() => _screenshotBusy = true);
    try {
      final current = await store.load();
      if (!current.enabled) return;
      await store.save(current.copyWith(screenshotProtection: enabled));
      await service.setSecureFlag(enabled);
    } on Object {
      if (!mounted) return;
      CloudFilesToast.show(context, l10n.settingsAppLockSaveFailed);
    } finally {
      if (mounted) setState(() => _screenshotBusy = false);
    }
  }

  Future<void> _setTimeout(int seconds) async {
    if (_busy) return;
    final l10n = context.l10n;
    final store = ref.read(appLockStoreProvider);
    setState(() => _timeoutBusy = true);
    try {
      final current = await store.load();
      await store.save(current.copyWith(timeoutSeconds: seconds));
    } on Object {
      if (!mounted) return;
      CloudFilesToast.show(context, l10n.settingsAppLockSaveFailed);
    } finally {
      if (mounted) setState(() => _timeoutBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final l10n = context.l10n;
    final settings = ref.watch(appLockSettingsProvider).valueOrNull ??
        const AppLockSettings();
    final appLockEnabled = settings.enabled;
    final screenshotEnabled = appLockEnabled && settings.screenshotProtection;
    return _SettingsGroup(
      title: l10n.settingsSecuritySection,
      children: [
        _SettingsSwitchRow(
          switchKey: const ValueKey('settings-app-lock-toggle'),
          title: l10n.settingsAppLockTitle,
          subtitle: l10n.settingsAppLockSubtitle,
          semanticsLabel: l10n.settingsAppLockTitle,
          value: appLockEnabled,
          enabled: !_busy,
          busy: _appLockBusy,
          onChanged: _setAppLock,
        ),
        if (appLockEnabled)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              CloudFilesSpacing.four,
              12,
              CloudFilesSpacing.four,
              14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.settingsLockAfter,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: CloudFilesColors.textSecondary,
                      ),
                ),
                const SizedBox(height: CloudFilesSpacing.two),
                _SegmentedControl<int>(
                  value: settings.timeoutSeconds,
                  busy: _busy,
                  onSelected: _setTimeout,
                  options: [
                    for (final (seconds, label) in [
                      (0, l10n.settingsLockImmediately),
                      (60, l10n.settingsLockOneMinute),
                      (300, l10n.settingsLockFiveMinutes),
                    ])
                      _SegmentOption(
                        value: seconds,
                        label: label,
                        key: ValueKey('app-lock-timeout-$seconds'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        _SettingsSwitchRow(
          switchKey: const ValueKey('settings-screenshot-toggle'),
          title: l10n.settingsBlockScreenshotsTitle,
          subtitle: l10n.settingsBlockScreenshotsSubtitle,
          semanticsLabel: l10n.settingsBlockScreenshotsTitle,
          value: screenshotEnabled,
          enabled: appLockEnabled && !_busy,
          busy: _screenshotBusy,
          onChanged: _setScreenshot,
        ),
        _SettingsRow(
          key: const ValueKey('settings-recovery-phrase'),
          title: l10n.recoveryPhraseTitle,
          subtitle: l10n.settingsRecoveryPhraseSubtitle,
          onTap: () => Navigator.of(context).push(
            CloudFilesPageRoute<void>(
              builder: (_) => const RecoveryPhraseScreen(),
            ),
          ),
        ),
        Consumer(
          builder: (context, ref, _) {
            final enabled =
                ref.watch(telegramAutoRecoverProvider).valueOrNull ?? true;
            return _SettingsSwitchRow(
              switchKey: const ValueKey('settings-auto-recover-toggle'),
              title: 'Auto-recover with Telegram',
              subtitle: enabled
                  ? 'Recovery key saved in Saved Messages (Phone + OTP restores)'
                  : 'Off — 24-word recovery phrase required on new phones',
              semanticsLabel: 'Auto-recover with Telegram',
              value: enabled,
              onChanged: (next) async {
                if (!next) {
                  final confirmed = await CloudFilesConfirmDialog.show(
                    context,
                    key: const ValueKey('auto-recover-off-dialog'),
                    confirmKey: const ValueKey('auto-recover-off-confirm'),
                    title: 'Turn off auto-recover?',
                    body:
                        'You will need your 24-word recovery phrase from Settings to restore this vault on another device. Make sure you have saved it.',
                    confirmLabel: 'Turn off',
                  );
                  if (!confirmed || !context.mounted) return;
                }
                await ref
                    .read(telegramCredentialStoreProvider)
                    .saveAutoRecover(next);
                ref.invalidate(telegramAutoRecoverProvider);
                if (context.mounted) {
                  CloudFilesToast.show(
                    context,
                    next
                        ? 'Auto-recover enabled.'
                        : 'Auto-recover turned off. Keep your 24-word phrase safe.',
                  );
                }
              },
            );
          },
        ),
        _SettingsRow(
          key: const ValueKey('settings-safe-folder-lock'),
          title: 'Safe Folder lock',
          subtitle: 'Set or change PIN, pattern, or fingerprint',
          onTap: () async {
            final current =
                await ref.read(safeFolderLockStoreProvider).load();
            if (!context.mounted) return;
            await Navigator.of(context).push(
              CloudFilesPageRoute<void>(
                builder: (ctx) => SafeFolderLockScreen(
                  isSetup: true,
                  existingConfig: current,
                  onUnlocked: () => Navigator.of(ctx).pop(),
                ),
              ),
            );
            ref.invalidate(safeFolderLockConfigProvider);
          },
        ),
        Consumer(
          builder: (context, ref, _) {
            final config =
                ref.watch(safeFolderLockConfigProvider).valueOrNull;
            if (config == null) return const SizedBox.shrink();
            return _SettingsSwitchRow(
              switchKey: const ValueKey('settings-safe-folder-biometric'),
              title: 'Safe Folder fingerprint',
              subtitle: config.useBiometrics
                  ? 'Fingerprint unlock enabled'
                  : 'Off — PIN or pattern only',
              semanticsLabel: 'Safe Folder fingerprint unlock',
              value: config.useBiometrics,
              onChanged: (enabled) async {
                await ref
                    .read(safeFolderLockStoreProvider)
                    .updateBiometrics(enabled);
                ref.invalidate(safeFolderLockConfigProvider);
              },
            );
          },
        ),
        _SettingsRow(
          key: const ValueKey('settings-safe-folder-reset'),
          title: 'Reset Safe Folder',
          subtitle: 'Remove lock and permanently delete all hidden files',
          onTap: () async {
            final confirmed = await CloudFilesConfirmDialog.show(
              context,
              key: const ValueKey('safe-folder-reset-dialog'),
              confirmKey: const ValueKey('safe-folder-reset-confirm'),
              title: 'Reset Safe Folder?',
              body:
                  'This removes your Safe Folder lock and permanently deletes every file inside Safe Folder. This cannot be undone.',
              confirmLabel: 'Reset & delete',
              destructive: true,
            );
            if (!confirmed || !context.mounted) return;
            try {
              final db = ref.read(databaseProvider);
              final hiddenIds = await db.watchHiddenIds().first;
              final hiddenStore = HiddenStore(db);
              final vault = ref.read(vaultServiceProvider);
              for (final id in hiddenIds) {
                try {
                  await vault.purge(id);
                } on Object {
                  // Continue clearing remaining items and the lock.
                }
                try {
                  await hiddenStore.show(id);
                } on Object {
                  // Ignore if already removed.
                }
              }
              await ref.read(safeFolderLockStoreProvider).clear();
              ref.invalidate(safeFolderLockConfigProvider);
              if (context.mounted) {
                CloudFilesToast.show(context, 'Safe Folder has been reset.');
              }
            } on Object {
              if (context.mounted) {
                CloudFilesToast.show(context, 'Could not reset Safe Folder.');
              }
            }
          },
        ),
        _SettingsRow(
          key: const ValueKey('settings-privacy-dashboard'),
          title: 'Privacy & encryption',
          subtitle: 'Protection status and encryption flow',
          onTap: () => Navigator.of(context).push(
            CloudFilesPageRoute<void>(
              builder: (_) => const PrivacyDashboardScreen(),
            ),
          ),
        ),
      ],
    );
  }
}

class _BackupSection extends ConsumerStatefulWidget {
  const _BackupSection({
    required this.resilientEnabled,
    required this.savingResilient,
    required this.onResilientChanged,
    required this.onOpenHealth,
    required this.onOpenTransfers,
    required this.onOpenStorage,
  });

  final bool resilientEnabled;
  final bool savingResilient;
  final ValueChanged<bool> onResilientChanged;
  final VoidCallback onOpenHealth;
  final VoidCallback onOpenTransfers;
  final VoidCallback onOpenStorage;

  @override
  ConsumerState<_BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends ConsumerState<_BackupSection> {
  var _wifiBusy = false;
  var _chargingBusy = false;
  var _cameraBusy = false;
  var _migrating = false;

  bool get _busy => _wifiBusy || _chargingBusy || _cameraBusy || _migrating;

  Future<void> _connectTelegramBackup() async {
    if (_busy) return;
    final l10n = context.l10n;
    final navigator = Navigator.of(context, rootNavigator: true);
    final confirmed = await CloudFilesConfirmDialog.show(
      context,
      key: const ValueKey('settings-telegram-confirm-dialog'),
      confirmKey: const ValueKey('settings-telegram-confirm'),
      title: l10n.settingsTelegramConfirmTitle,
      body: l10n.settingsTelegramConfirmBody,
      confirmLabel: l10n.settingsTelegramConfirmAction,
    );
    if (!confirmed || !mounted) return;
    final store = ref.read(telegramCredentialStoreProvider);
    final support = ref.read(appDirectoryProvider);
    final authFactory = ref.read(telegramAuthFactoryProvider);
    final transportFactory = ref.read(telegramTransportFactoryProvider);
    final result = await navigator.push<TelegramSignInResult>(
      CloudFilesPageRoute<TelegramSignInResult>(
        builder: (_) => TelegramSignInScreen(
          credentialStore: store,
          authFactory: authFactory,
          transportFactory: transportFactory,
          supportDirectory: support,
          persistOnReady: false,
        ),
      ),
    );
    if (!mounted || result == null) return;
    final session = ref.read(vaultSessionProvider);
    final db = ref.read(databaseProvider);
    final vaultRoot = ref.read(vaultServiceProvider).vaultRoot ?? support;
    final localGateway = ref.read(telegramGatewayProvider);
    final environmentOpener = ref.read(telegramEnvironmentOpenerProvider);
    final reopen = ref.read(vaultReopenProvider);
    final queue = ref.read(transferQueueProvider);
    setState(() => _migrating = true);
    final progress =
        ValueNotifier<({int done, int total})>((done: 0, total: 0));
    var dialogOpen = true;
    final dialogClosed = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: AlertDialog(
          key: const ValueKey('settings-telegram-progress-dialog'),
          title: Text(dialogContext.l10n.settingsTelegramProgressTitle),
          content: ValueListenableBuilder<({int done, int total})>(
            valueListenable: progress,
            builder: (context, value, _) {
              final l10n = context.l10n;
              final total = value.total;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.settingsTelegramProgressBody),
                  const SizedBox(height: CloudFilesSpacing.three),
                  LinearProgressIndicator(
                    value: total > 0 ? value.done / total : 0,
                  ),
                  const SizedBox(height: CloudFilesSpacing.two),
                  Text(
                    total > 0
                        ? l10n.settingsTelegramProgressCount(
                            value.done,
                            value.total,
                          )
                        : l10n.settingsTelegramProgressPreparing,
                    key: const ValueKey('settings-telegram-progress-text'),
                    style: cloudfilesTabularStyle(
                      Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ).whenComplete(() => dialogOpen = false);
    var migrated = false;
    try {
      if (session == null) throw StateError('no vault session');
      await queue.freezeForMigration();
      await migrateLocalVaultToTelegram(
        session: session,
        db: db,
        vaultRoot: vaultRoot,
        localGateway: localGateway,
        credentialStore: store,
        credentials: TelegramAppCredentials(
          apiId: result.apiId,
          apiHash: result.apiHash,
        ),
        environmentOpener: environmentOpener,
        support: support,
        onProgress: (done, total) {
          progress.value = (done: done, total: total);
        },
      );
      migrated = true;
    } on Object {
      if (mounted) CloudFilesToast.show(context, l10n.settingsTelegramMigrateFailed);
    } finally {
      if (!migrated) queue.thaw();
      if (dialogOpen && navigator.mounted) navigator.pop();
      unawaited(dialogClosed.whenComplete(progress.dispose));
      if (mounted) setState(() => _migrating = false);
    }
    if (!migrated) return;
    try {
      await reopen();
    } finally {
      queue.thaw();
    }
  }

  Future<void> _saveWifi(bool value) async {
    if (_busy) return;
    final l10n = context.l10n;
    final store = ref.read(backupRulesStoreProvider);
    setState(() => _wifiBusy = true);
    try {
      final current = await store.load();
      await store.save(current.copyWith(wifiOnly: value));
    } on Object {
      if (!mounted) return;
      CloudFilesToast.show(context, l10n.cameraFolderSaveFailed);
    } finally {
      if (mounted) setState(() => _wifiBusy = false);
    }
  }

  Future<void> _saveCharging(bool value) async {
    if (_busy) return;
    final l10n = context.l10n;
    final store = ref.read(backupRulesStoreProvider);
    setState(() => _chargingBusy = true);
    try {
      final current = await store.load();
      await store.save(current.copyWith(chargingOnly: value));
    } on Object {
      if (!mounted) return;
      CloudFilesToast.show(context, l10n.cameraFolderSaveFailed);
    } finally {
      if (mounted) setState(() => _chargingBusy = false);
    }
  }

  Future<void> _removeCameraFolder(String path) async {
    if (_busy) return;
    final l10n = context.l10n;
    final confirmed = await CloudFilesConfirmDialog.show(
      context,
      key: const ValueKey('backup-camera-remove-dialog'),
      confirmKey: const ValueKey('backup-camera-remove-confirm'),
      title: l10n.cameraFolderRemoveConfirmTitle,
      body: l10n.cameraFolderRemoveConfirmBody(path),
      confirmLabel: l10n.settingsBackupCameraRemove,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _cameraBusy = true);
    final store = ref.read(backupRulesStoreProvider);
    try {
      final current = await store.load();
      await store.save(current.copyWith(cameraFolderPath: null));
    } on Object {
      if (!mounted) return;
      CloudFilesToast.show(context, l10n.cameraFolderSaveFailed);
    } finally {
      if (mounted) setState(() => _cameraBusy = false);
    }
  }

  Future<void> _pickCameraFolder() async {
    if (_busy) return;
    final l10n = context.l10n;
    final store = ref.read(backupRulesStoreProvider);
    setState(() => _cameraBusy = true);
    try {
      String? target;
      try {
        target = await FilePicker.platform.getDirectoryPath();
      } on Object {
        if (!mounted) return;
        CloudFilesToast.show(context, l10n.folderPickerFailed);
        return;
      }
      if (target == null || !mounted) return;
      final current = await store.load();
      await store.save(current.copyWith(cameraFolderPath: target));
    } on Object {
      if (!mounted) return;
      CloudFilesToast.show(context, l10n.cameraFolderSaveFailed);
    } finally {
      if (mounted) setState(() => _cameraBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final l10n = context.l10n;
    final rules =
        ref.watch(backupRulesProvider).valueOrNull ?? const BackupRules();
    final cameraPath = rules.cameraFolderPath;
    final telegramBackend = ref.watch(telegramBackendProvider);
    final telegramConnected =
        telegramBackend.valueOrNull == vaultBackendTelegram;
    final telegramAvailable = !telegramBackend.isLoading &&
        !telegramBackend.hasError &&
        !telegramConnected;

    return _SettingsGroup(
      title: l10n.settingsBackupSection,
      children: [
        _SettingsRow(
          key: const ValueKey('settings-telegram-backup'),
          title: telegramConnected
              ? l10n.settingsTelegramConnectedTitle
              : l10n.settingsTelegramBackupTitle,
          subtitle: telegramConnected
              ? l10n.settingsTelegramConnectedSubtitle
              : l10n.settingsTelegramBackupSubtitle,
          maxSubtitleLines: 2,
          trailingIcon: telegramConnected ? null : CloudFilesGlyph.chevronRight,
          busy: _migrating,
          onTap: telegramConnected || !telegramAvailable || _migrating
              ? null
              : _connectTelegramBackup,
        ),
        _SettingsRow(
          key: const ValueKey('backup-google-photos'),
          title: 'Photos & videos backup',
          subtitle: 'Select device photos or Google Photos exports',
          onTap: () => pickAndAddFiles(context, ref),
        ),
        _SettingsRow(
          key: const ValueKey('backup-camera-folder'),
          title: l10n.settingsBackupCameraTitle,
          subtitle: cameraPath ?? l10n.settingsBackupCameraNotSet,
          trailingIcon:
              cameraPath == null ? CloudFilesGlyph.chevronRight : null,
          trailing: cameraPath == null
              ? null
              : SizedBox(
                  height: 36,
                  child: TextButton(
                    key: const ValueKey('backup-camera-remove'),
                    onPressed: _busy
                        ? null
                        : () => _removeCameraFolder(cameraPath),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: CloudFilesColors.danger,
                      textStyle: Theme.of(context)
                          .textTheme
                          .labelMedium
                          ?.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    child: Text(l10n.settingsBackupCameraRemove),
                  ),
                ),
          busy: _cameraBusy,
          onTap: _busy ? null : _pickCameraFolder,
        ),
        _SettingsSwitchRow(
          switchKey: const ValueKey('backup-wifi-only'),
          title: l10n.settingsBackupWifiTitle,
          subtitle: l10n.settingsBackupWifiSubtitle,
          semanticsLabel: l10n.settingsBackupWifiSemantics,
          value: rules.wifiOnly,
          enabled: !_busy,
          busy: _wifiBusy,
          onChanged: _saveWifi,
        ),
        _SettingsSwitchRow(
          switchKey: const ValueKey('backup-charging-only'),
          title: l10n.settingsBackupChargingTitle,
          subtitle: l10n.settingsBackupChargingSubtitle,
          semanticsLabel: l10n.settingsBackupChargingSemantics,
          value: rules.chargingOnly,
          enabled: !_busy,
          busy: _chargingBusy,
          onChanged: _saveCharging,
        ),
        _SettingsSwitchRow(
          switchKey: const ValueKey('settings-resilient-toggle'),
          title: l10n.settingsResilientTitle,
          subtitle: 'Mirror parity shards to a second private channel',
          semanticsLabel: l10n.settingsResilientSemantics,
          value: widget.resilientEnabled,
          busy: widget.savingResilient,
          onChanged: widget.onResilientChanged,
        ),
        _SettingsRow(
          key: const ValueKey('settings-health'),
          title: l10n.settingsHealthTitle,
          subtitle: l10n.settingsHealthSubtitle,
          onTap: widget.onOpenHealth,
        ),
        _SettingsRow(
          key: const ValueKey('settings-transfers'),
          title: l10n.transfersTitle,
          subtitle: l10n.settingsTransfersSubtitle,
          onTap: widget.onOpenTransfers,
        ),
        _SettingsRow(
          key: const ValueKey('settings-storage'),
          title: l10n.storageTitle,
          subtitle: 'Vault space and cache',
          onTap: widget.onOpenStorage,
        ),
      ],
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            CloudFilesSpacing.page + 4,
            CloudFilesSpacing.six,
            CloudFilesSpacing.page,
            CloudFilesSpacing.two,
          ),
          child: Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.1,
                  color: CloudFilesColors.textSecondary,
                ),
          ),
        ),
        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: CloudFilesSpacing.page),
          child: Material(
            color: CloudFilesColors.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: CloudFilesColors.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: CloudFilesSpacing.four,
                      endIndent: CloudFilesSpacing.four,
                      color: CloudFilesColors.hairline,
                    ),
                  children[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    super.key,
    required this.title,
    required this.subtitle,
    this.maxSubtitleLines = 1,
    this.trailingIcon = CloudFilesGlyph.chevronRight,
    this.trailing,
    this.busy = false,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final int maxSubtitleLines;
  final CloudFilesGlyph? trailingIcon;
  final Widget? trailing;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 62),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: CloudFilesSpacing.four,
          vertical: 12,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: CloudFilesColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: maxSubtitleLines,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      height: 1.3,
                      color: CloudFilesColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (busy)
              const Padding(
                padding: EdgeInsets.only(left: CloudFilesSpacing.two),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else ...[
              if (trailing != null) ...[
                const SizedBox(width: CloudFilesSpacing.two),
                trailing!,
              ],
              if (onTap != null && trailingIcon != null) ...[
                const SizedBox(width: CloudFilesSpacing.two),
                CloudFilesIcon(
                  trailingIcon!,
                  size: 18,
                  color: CloudFilesColors.textSecondary,
                ),
              ],
            ],
          ],
        ),
      ),
    );
    if (onTap == null || busy) return content;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap!();
      },
      child: content,
    );
  }
}

class _SettingsSwitchRow extends StatelessWidget {
  const _SettingsSwitchRow({
    required this.switchKey,
    required this.title,
    required this.subtitle,
    required this.semanticsLabel,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.busy = false,
  });

  final Key switchKey;
  final String title;
  final String subtitle;
  final String semanticsLabel;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool enabled;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final interactive = enabled && !busy;
    return InkWell(
      onTap: interactive ? () => onChanged(!value) : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 62),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: CloudFilesSpacing.four,
            vertical: 12,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: interactive
                            ? CloudFilesColors.textPrimary
                            : CloudFilesColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        height: 1.3,
                        color: CloudFilesColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: CloudFilesSpacing.three),
              Semantics(
                container: true,
                label: semanticsLabel,
                toggled: value,
                child: SizedBox(
                  width: 52,
                  height: 36,
                  child: Center(
                    child: busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Switch(
                            key: switchKey,
                            value: value,
                            onChanged: interactive ? onChanged : null,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentOption<T> {
  const _SegmentOption({
    required this.value,
    required this.label,
    required this.key,
    this.glyph,
  });

  final T value;
  final String label;
  final Key key;
  final CloudFilesGlyph? glyph;
}

class _SegmentedControl<T> extends StatelessWidget {
  const _SegmentedControl({
    required this.options,
    required this.value,
    required this.onSelected,
    this.busy = false,
  });

  final List<_SegmentOption<T>> options;
  final T value;
  final ValueChanged<T> onSelected;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
    return Row(
      children: [
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: CloudFilesColors.surfaceRaised,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: CloudFilesColors.hairline),
            ),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: largeText
                  ? Wrap(
                      spacing: CloudFilesSpacing.one,
                      runSpacing: CloudFilesSpacing.one,
                      children: [
                        for (final option in options) _segment(context, option),
                      ],
                    )
                  : Row(
                      children: [
                        for (final option in options)
                          Expanded(
                            child: _segment(
                              context,
                              option,
                              compactRow: true,
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ),
        if (busy) ...[
          const SizedBox(width: CloudFilesSpacing.two),
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ],
      ],
    );
  }

  Widget _segment(
    BuildContext context,
    _SegmentOption<T> option, {
    bool compactRow = false,
  }) {
    final selected = option.value == value;
    final enabled = !busy;
    final glyph = option.glyph;
    final labelRow = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (glyph != null) ...[
          CloudFilesIcon(
            glyph,
            size: 15,
            color: selected
                ? CloudFilesColors.onAccent
                : CloudFilesColors.textSecondary,
          ),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            option.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontSize: 13,
                  height: 1.2,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected
                      ? CloudFilesColors.onAccent
                      : CloudFilesColors.textPrimary,
                ),
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: option.key,
          borderRadius: BorderRadius.circular(8),
          onTap: enabled
              ? () {
                  HapticFeedback.selectionClick();
                  onSelected(option.value);
                }
              : null,
          child: AnimatedContainer(
            duration:
                CloudFilesMotion.duration(context, CloudFilesMotion.medium),
            curve: CloudFilesMotion.emphasized,
            padding: EdgeInsets.symmetric(
              horizontal: compactRow ? 6 : 12,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: selected ? CloudFilesColors.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: compactRow
                ? FittedBox(fit: BoxFit.scaleDown, child: labelRow)
                : labelRow,
          ),
        ),
      ),
    );
  }
}
