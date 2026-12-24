import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../health/health_screen.dart';
import '../l10n/l10n.dart';
import '../library/storage_screen.dart';
import '../library/trash_screen.dart';
import '../main.dart';
import '../onboarding/telegram_signin_screen.dart';
import '../security/app_lock_store.dart';
import '../security/storage_permissions.dart';
import '../ui/components.dart';
import '../ui/locale_store.dart';
import '../ui/motion.dart';
import '../ui/cloudfiles_feedback.dart';
import '../ui/cloudfiles_icons.dart';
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

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _scrollController = ScrollController();
  var _exporting = false;
  var _savingTheme = false;
  var _savingDynamicColor = false;
  var _savingLocale = false;
  var _savingOcr = false;
  var _savingResilient = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final l10n = context.l10n;
    final mode = ref.watch(themeModeProvider).valueOrNull ?? ThemeMode.system;
    final dynamicColorEnabled =
        ref.watch(dynamicColorEnabledProvider).valueOrNull ?? false;
    final localePreference =
        ref.watch(localeProvider).valueOrNull ?? localeSystem;
    final ocrEnabled = ref.watch(ocrEnabledProvider).valueOrNull ?? false;
    final resilientEnabled =
        ref.watch(resilientModeEnabledProvider).valueOrNull ?? false;
    final update = ref.watch(updateControllerProvider);
    final telegramConnected =
        ref.watch(telegramBackendProvider).valueOrNull == vaultBackendTelegram;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(l10n.tabSettings),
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
            final versionLabel = update.currentVersion == null
                ? 'v0.7.0'
                : 'v${displayCloudFilesVersion(update.currentVersion!)}';
            return ListView(
              controller: _scrollController,
              padding: EdgeInsets.fromLTRB(inset, 4, inset, 36),
              children: [
                // Top CloudFiles summary card (matching reference style)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: CloudFilesSpacing.page,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: CloudFilesColors.surface,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'assets/img/logo.png',
                            width: 40,
                            height: 40,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CloudFiles',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                telegramConnected
                                    ? 'Telegram backup connected'
                                    : 'On-device encrypted vault',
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
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: CloudFilesColors.isDark
                                ? Colors.white.withOpacity(0.07)
                                : Colors.black.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            versionLabel,
                            style: cloudfilesTabularStyle(
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: CloudFilesColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                _section(
                  'Account & Storage',
                  children: [
                    _SettingsTile(
                      glyph: telegramConnected
                          ? CloudFilesGlyph.cloudCheck
                          : CloudFilesGlyph.cloud,
                      tint: telegramConnected
                          ? CloudFilesColors.success
                          : CloudFilesColors.textSecondary,
                      tintBackground: telegramConnected,
                      title: telegramConnected
                          ? 'Telegram connected'
                          : 'On-device vault',
                      subtitle: telegramConnected
                          ? 'Private channel backup active'
                          : 'Connect Telegram to back up',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: telegramConnected
                              ? CloudFilesColors.success.withOpacity(0.14)
                              : CloudFilesColors.isDark
                                  ? Colors.white.withOpacity(0.07)
                                  : Colors.black.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          telegramConnected ? 'Connected' : 'Local',
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: telegramConnected
                                        ? CloudFilesColors.success
                                        : CloudFilesColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ),
                      trailingIcon: null,
                      onTap: () => Navigator.of(context).push(
                        CloudFilesPageRoute<void>(
                          builder: (_) => const StorageScreen(),
                        ),
                      ),
                    ),
                    _SettingsTile(
                      key: const ValueKey('settings-storage'),
                      glyph: CloudFilesGlyph.storage,
                      tint: CloudFilesColors.textSecondary,
                      title: l10n.storageTitle,
                      subtitle: 'Vault space and cache',
                      onTap: () => Navigator.of(context).push(
                        CloudFilesPageRoute<void>(
                          builder: (_) => const StorageScreen(),
                        ),
                      ),
                    ),
                    _SettingsTile(
                      key: const ValueKey('settings-health'),
                      glyph: CloudFilesGlyph.shieldCheck,
                      tint: CloudFilesColors.success,
                      title: 'Vault check',
                      subtitle: 'Scan encrypted storage parts',
                      onTap: () => Navigator.of(context).push(
                        CloudFilesPageRoute<void>(
                          builder: (context) => const HealthScreen(),
                        ),
                      ),
                    ),
                  ],
                ),

                _appearanceSection(mode, dynamicColorEnabled),
                _languageSection(localePreference),
                const _SecuritySection(),

                _section(
                  'Privacy',
                  children: [
                    _SettingsTile(
                      key: const ValueKey('settings-privacy-dashboard'),
                      glyph: CloudFilesGlyph.lock,
                      tint: CloudFilesColors.accent,
                      title: 'Privacy & encryption',
                      subtitle: 'Protection status and encryption flow',
                      onTap: () => Navigator.of(context).push(
                        CloudFilesPageRoute<void>(
                          builder: (context) => const PrivacyDashboardScreen(),
                        ),
                      ),
                    ),
                    _SettingsTile(
                      key: const ValueKey('settings-privacy-policy'),
                      glyph: CloudFilesGlyph.shieldCheck,
                      tint: CloudFilesColors.textSecondary,
                      title: 'Privacy policy',
                      subtitle: 'No accounts, ads, or tracking',
                      onTap: () => Navigator.of(context).push(
                        CloudFilesPageRoute<void>(
                          builder: (context) => const PrivacyPolicyScreen(),
                        ),
                      ),
                    ),
                  ],
                ),

                const _BackupSection(),

                _section(
                  'Data',
                  children: [
                    _BackupSwitchTile(
                      switchKey: const ValueKey('settings-resilient-toggle'),
                      glyph: CloudFilesGlyph.shield,
                      tint: CloudFilesColors.success,
                      title: l10n.settingsResilientTitle,
                      subtitle: 'Parity shards in a second channel',
                      semanticsLabel: l10n.settingsResilientSemantics,
                      value: resilientEnabled,
                      busy: _savingResilient,
                      onChanged: _setResilientEnabled,
                    ),
                    _BackupSwitchTile(
                      switchKey: const ValueKey('settings-ocr-toggle'),
                      glyph: CloudFilesGlyph.scan,
                      tint: CloudFilesColors.textSecondary,
                      title: l10n.settingsOcrTitle,
                      subtitle: 'Search text in photos and PDFs',
                      semanticsLabel: l10n.settingsOcrSemantics,
                      value: ocrEnabled,
                      busy: _savingOcr,
                      onChanged: _setOcrEnabled,
                    ),
                    _SettingsTile(
                      key: const ValueKey('settings-trash'),
                      glyph: CloudFilesGlyph.trash,
                      tint: CloudFilesColors.danger,
                      title: l10n.settingsTrashTitle,
                      subtitle: 'Restore or delete permanently',
                      onTap: _openTrash,
                    ),
                    _SettingsTile(
                      key: const ValueKey('settings-transfers'),
                      glyph: CloudFilesGlyph.swapVert,
                      tint: CloudFilesColors.textSecondary,
                      title: l10n.transfersTitle,
                      subtitle: 'Active and completed uploads',
                      onTap: () =>
                          ref.read(transfersOpenProvider.notifier).state = true,
                    ),
                    _SettingsTile(
                      key: const ValueKey('settings-export'),
                      glyph: CloudFilesGlyph.download,
                      tint: CloudFilesColors.textSecondary,
                      title: l10n.settingsExportTitle,
                      subtitle: _exporting
                          ? l10n.settingsExportSubtitleProgress
                          : 'Save decrypted copies to a folder',
                      busy: _exporting,
                      onTap: _exporting ? null : _exportAll,
                    ),
                  ],
                ),

                _section(
                  'About',
                  children: [
                    _SettingsTile(
                      key: const ValueKey('settings-updates'),
                      glyph: CloudFilesGlyph.download,
                      tint: CloudFilesColors.textSecondary,
                      title: l10n.settingsUpdatesTitle,
                      subtitle: localizedUpdateTileSubtitle(l10n, update),
                      trailingIcon: CloudFilesGlyph.chevronRight,
                      onTap: _openUpdates,
                    ),
                    _SettingsTile(
                      key: const ValueKey('settings-files-permission'),
                      glyph: CloudFilesGlyph.folder,
                      tint: CloudFilesColors.textSecondary,
                      title: 'Files & media access',
                      subtitle: 'Permission to browse device files',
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
                    _SettingsTile(
                      glyph: CloudFilesGlyph.info,
                      tint: CloudFilesColors.textSecondary,
                      title: l10n.settingsWhereFilesTitle,
                      subtitle: l10n.settingsWhereFilesSubtitle,
                      trailingIcon: null,
                    ),
                    _SettingsTile(
                      glyph: CloudFilesGlyph.code,
                      tint: CloudFilesColors.textSecondary,
                      title: l10n.settingsSourceCodeTitle,
                      subtitle: 'github.com/rahilanw4r/cloudfiles',
                      trailingIcon: CloudFilesGlyph.copy,
                      onTap: _copySource,
                    ),
                    _SettingsTile(
                      glyph: CloudFilesGlyph.cloud,
                      tint: CloudFilesColors.textSecondary,
                      title: l10n.settingsTelegramApiTitle,
                      subtitle: 'Not affiliated with Telegram',
                      trailingIcon: null,
                    ),
                  ],
                ),

                const SizedBox(height: 24),
                Center(
                  child: Column(
                    children: [
                      Text(
                        'CloudFiles $versionLabel',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: CloudFilesColors.textSecondary,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'MIT License',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: CloudFilesColors.textSecondary
                                  .withOpacity(0.75),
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

  Widget _vaultStatusHero(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final telegramConnected =
        ref.watch(telegramBackendProvider).valueOrNull == vaultBackendTelegram;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
    final tintWash = Color.alphaBlend(
      CloudFilesColors.accent.withOpacity(CloudFilesColors.isDark ? 0.12 : 0.055),
      CloudFilesColors.surfaceRaised,
    );
    final rimOpacity = CloudFilesColors.isDark ? 0.55 : 0.65;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CloudFilesSpacing.page,
        0,
        CloudFilesSpacing.page,
        2,
      ),
      child: Material(
        color: tintWash,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CloudFilesRadii.large),
          side: BorderSide(color: CloudFilesColors.hairline.withOpacity(rimOpacity)),
        ),
        child: InkWell(
          key: const ValueKey('settings-vault-hero'),
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).push(
              CloudFilesPageRoute<void>(builder: (_) => const StorageScreen()),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: CloudFilesColors.accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: CloudFilesIcon(
                        CloudFilesGlyph.shieldCheck,
                        size: 20,
                        filled: true,
                        color: CloudFilesColors.onAccent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: CloudFilesSpacing.three),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        telegramConnected
                            ? l10n.restoreTelegramConnected
                            : l10n.libraryEncryptedOnPhone,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: CloudFilesColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        l10n.storageStoredInVault,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                          color: CloudFilesColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: CloudFilesSpacing.two),
                Container(
                  padding: largeText
                      ? const EdgeInsets.all(8)
                      : const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                  decoration: ShapeDecoration(
                    color: CloudFilesColors.accentSoft,
                    shape: const StadiumBorder(),
                  ),
                  child: largeText
                      ? CloudFilesIcon(
                          CloudFilesGlyph.chevronRight,
                          size: 14,
                          color: CloudFilesColors.accent,
                          semanticLabel: l10n.storageTitle,
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.storageTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: CloudFilesColors.accent,
                              ),
                            ),
                            const SizedBox(width: 2),
                            CloudFilesIcon(
                              CloudFilesGlyph.chevronRight,
                              size: 14,
                              color: CloudFilesColors.accent,
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _appearanceSection(ThemeMode mode, bool dynamicColorEnabled) {
    final l10n = context.l10n;
    return _section(
      l10n.settingsAppearanceSection,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: CloudFilesSpacing.four,
            vertical: CloudFilesSpacing.three,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SegmentedPills<ThemeMode>(
                value: mode,
                busy: _savingTheme,
                onSelected: _setThemeMode,
                options: [
                  _PillOption(
                    value: ThemeMode.system,
                    label: l10n.themeSystem,
                    glyph: CloudFilesGlyph.contrast,
                    key: const ValueKey('theme-system'),
                  ),
                  _PillOption(
                    value: ThemeMode.light,
                    label: l10n.themeLight,
                    glyph: CloudFilesGlyph.brightness,
                    key: const ValueKey('theme-light'),
                  ),
                  _PillOption(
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
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
        _BackupSwitchTile(
          switchKey: const ValueKey('settings-dynamic-color-toggle'),
          glyph: CloudFilesGlyph.palette,
          tint: CloudFilesColors.textSecondary,
          title: l10n.settingsDynamicColorTitle,
          subtitle: 'Match wallpaper colors on Android 12+',
          semanticsLabel: l10n.settingsDynamicColorSemantics,
          value: dynamicColorEnabled,
          busy: _savingDynamicColor,
          onChanged: _setDynamicColorEnabled,
        ),
      ],
    );
  }

  Widget _languageSection(String preference) {
    final l10n = context.l10n;
    return _section(
      l10n.settingsLanguageSection,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: CloudFilesSpacing.four,
            vertical: CloudFilesSpacing.three,
          ),
          child: _SegmentedPills<String>(
            value: preference,
            busy: _savingLocale,
            onSelected: _setLocale,
            options: [
              _PillOption(
                value: localeSystem,
                label: l10n.languageSystem,
                key: const ValueKey('language-system'),
              ),
              _PillOption(
                value: 'en',
                label: l10n.languageEnglish,
                key: const ValueKey('language-en'),
              ),
              _PillOption(
                value: 'es',
                label: l10n.languageSpanish,
                key: const ValueKey('language-es'),
              ),
              _PillOption(
                value: 'hi',
                label: l10n.languageHindi,
                key: const ValueKey('language-hi'),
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

  Future<void> _setDynamicColorEnabled(bool enabled) async {
    if (_savingDynamicColor) return;
    final l10n = context.l10n;
    setState(() => _savingDynamicColor = true);
    try {
      await ref.read(dynamicColorStoreProvider).save(enabled);
    } on Object {
      if (!mounted) return;
      CloudFilesToast.show(context, l10n.themeSaveFailed);
    } finally {
      if (mounted) setState(() => _savingDynamicColor = false);
    }
  }

  Future<void> _setLocale(String preference) async {
    if (_savingLocale) return;
    if ((ref.read(localeProvider).valueOrNull ?? localeSystem) == preference) {
      return;
    }
    final l10n = context.l10n;
    setState(() => _savingLocale = true);
    try {
      await ref.read(localeStoreProvider).save(preference);
    } on Object {
      if (!mounted) return;
      CloudFilesToast.show(context, l10n.languageSaveFailed);
    } finally {
      if (mounted) setState(() => _savingLocale = false);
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

  Widget _section(String title, {required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionLabel(title),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: CloudFilesSpacing.page),
          child: Material(
            color: CloudFilesColors.surface,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: 66,
                      endIndent: 16,
                      color: CloudFilesColors.hairline.withOpacity(0.55),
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

  Future<void> _copySource() async {
    await Clipboard.setData(const ClipboardData(text: cloudfilesSourceUrl));
    if (!mounted) return;
    CloudFilesToast.show(context, context.l10n.settingsSourceCopied);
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionLabel(l10n.settingsSecuritySection),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: CloudFilesSpacing.page),
          child: Material(
            color: CloudFilesColors.surface,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _SettingsTile(
                  key: const ValueKey('settings-recovery-phrase'),
                  glyph: CloudFilesGlyph.key,
                  tint: CloudFilesColors.accent,
                  tintBackground: true,
                  title: l10n.recoveryPhraseTitle,
                  subtitle: '24 words to restore this vault',
                  onTap: () => Navigator.of(context).push(
                    CloudFilesPageRoute<void>(
                      builder: (context) => const RecoveryPhraseScreen(),
                    ),
                  ),
                ),
                Divider(
                  height: 1,
                  indent: 66,
                  endIndent: 16,
                  color: CloudFilesColors.hairline.withOpacity(0.55),
                ),
                _SettingsTile(
                  glyph: CloudFilesGlyph.lock,
                  tint: CloudFilesColors.textSecondary,
                  title: l10n.settingsLocalIndexTitle,
                  subtitle: 'Encrypted SQLCipher index on device',
                  trailingIcon: null,
                ),
                Divider(
                  height: 1,
                  indent: 66,
                  endIndent: 16,
                  color: CloudFilesColors.hairline.withOpacity(0.55),
                ),
                _BackupSwitchTile(
                  switchKey: const ValueKey('settings-app-lock-toggle'),
                  glyph: CloudFilesGlyph.fingerprint,
                  tint: CloudFilesColors.textSecondary,
                  title: l10n.settingsAppLockTitle,
                  subtitle: 'Require screen lock to open',
                  semanticsLabel: l10n.settingsAppLockTitle,
                  value: appLockEnabled,
                  enabled: !_busy,
                  busy: _appLockBusy,
                  onChanged: _setAppLock,
                ),
                Divider(
                  height: 1,
                  indent: 66,
                  endIndent: 16,
                  color: CloudFilesColors.hairline.withOpacity(0.55),
                ),
                _BackupSwitchTile(
                  switchKey: const ValueKey('settings-screenshot-toggle'),
                  glyph: CloudFilesGlyph.scan,
                  tint: CloudFilesColors.textSecondary,
                  title: l10n.settingsBlockScreenshotsTitle,
                  subtitle: 'Hide in screenshots and recents',
                  semanticsLabel: l10n.settingsBlockScreenshotsTitle,
                  value: screenshotEnabled,
                  enabled: appLockEnabled && !_busy,
                  busy: _screenshotBusy,
                  onChanged: _setScreenshot,
                ),
                if (appLockEnabled) ...[
                  const CloudFilesRowDivider(indent: 64),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: CloudFilesSpacing.four,
                      vertical: CloudFilesSpacing.three,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.settingsLockAfter,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: CloudFilesSpacing.two),
                        _SegmentedPills<int>(
                          value: settings.timeoutSeconds,
                          busy: _busy,
                          onSelected: _setTimeout,
                          options: [
                            for (final (seconds, label) in [
                              (0, l10n.settingsLockImmediately),
                              (60, l10n.settingsLockOneMinute),
                              (300, l10n.settingsLockFiveMinutes),
                            ])
                              _PillOption(
                                value: seconds,
                                label: label,
                                key: ValueKey('app-lock-timeout-$seconds'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BackupSection extends ConsumerStatefulWidget {
  const _BackupSection();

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionLabel('Backup & Sync'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: CloudFilesSpacing.page),
          child: Material(
            color: CloudFilesColors.surface,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                if (!telegramConnected) ...[
                  _SettingsTile(
                    key: const ValueKey('settings-telegram-backup'),
                    glyph: CloudFilesGlyph.cloud,
                    tint: CloudFilesColors.accent,
                    tintBackground: true,
                    title: l10n.settingsTelegramBackupTitle,
                    subtitle: 'Back up encrypted files to Telegram',
                    trailingIcon: CloudFilesGlyph.chevronRight,
                    busy: _migrating,
                    onTap: !telegramAvailable || _migrating
                        ? null
                        : _connectTelegramBackup,
                  ),
                  Divider(
                    height: 1,
                    indent: 66,
                    endIndent: 16,
                    color: CloudFilesColors.hairline.withOpacity(0.55),
                  ),
                ],
                _BackupSwitchTile(
                  switchKey: const ValueKey('backup-wifi-only'),
                  glyph: CloudFilesGlyph.wifi,
                  tint: CloudFilesColors.textSecondary,
                  title: l10n.settingsBackupWifiTitle,
                  subtitle: 'Pause uploads on mobile data',
                  semanticsLabel: l10n.settingsBackupWifiSemantics,
                  value: rules.wifiOnly,
                  enabled: !_busy,
                  busy: _wifiBusy,
                  onChanged: _saveWifi,
                ),
                Divider(
                  height: 1,
                  indent: 66,
                  endIndent: 16,
                  color: CloudFilesColors.hairline.withOpacity(0.55),
                ),
                _BackupSwitchTile(
                  switchKey: const ValueKey('backup-charging-only'),
                  glyph: CloudFilesGlyph.battery,
                  tint: CloudFilesColors.textSecondary,
                  title: l10n.settingsBackupChargingTitle,
                  subtitle: 'Upload only while charging',
                  semanticsLabel: l10n.settingsBackupChargingSemantics,
                  value: rules.chargingOnly,
                  enabled: !_busy,
                  busy: _chargingBusy,
                  onChanged: _saveCharging,
                ),
                Divider(
                  height: 1,
                  indent: 66,
                  endIndent: 16,
                  color: CloudFilesColors.hairline.withOpacity(0.55),
                ),
                _SettingsTile(
                  key: const ValueKey('backup-camera-folder'),
                  glyph: CloudFilesGlyph.image,
                  tint: CloudFilesColors.textSecondary,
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
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CloudFilesSpacing.page + 4,
        20,
        CloudFilesSpacing.page,
        8,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: CloudFilesColors.textSecondary,
            ),
      ),
    );
  }
}

class _PillOption<T> {
  const _PillOption({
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

class _SegmentedPills<T> extends StatelessWidget {
  const _SegmentedPills({
    required this.options,
    required this.value,
    required this.onSelected,
    this.busy = false,
  });

  final List<_PillOption<T>> options;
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
          child: Material(
            color: CloudFilesColors.surface,
            borderRadius: BorderRadius.circular(CloudFilesRadii.full),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: largeText
                  ? Wrap(
                      spacing: CloudFilesSpacing.one,
                      runSpacing: CloudFilesSpacing.one,
                      children: [
                        for (final option in options) _pill(context, option),
                      ],
                    )
                  : Row(
                      children: [
                        for (final option in options)
                          Expanded(
                            child: _pill(context, option, compactRow: true),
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

  Widget _pill(
    BuildContext context,
    _PillOption<T> option, {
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
            size: 16,
            color: selected ? CloudFilesColors.onAccent : CloudFilesColors.textSecondary,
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
                  fontWeight: FontWeight.w600,
                  color:
                      selected ? CloudFilesColors.onAccent : CloudFilesColors.textPrimary,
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
      child: InkWell(
        key: option.key,
        borderRadius: BorderRadius.circular(CloudFilesRadii.full),
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                onSelected(option.value);
              }
            : null,
        child: AnimatedContainer(
          duration: CloudFilesMotion.duration(context, CloudFilesMotion.medium),
          curve: CloudFilesMotion.emphasized,
          padding: EdgeInsets.symmetric(
            horizontal: compactRow ? 6 : 14,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: selected ? CloudFilesColors.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(CloudFilesRadii.full),
          ),
          child: compactRow
              ? FittedBox(fit: BoxFit.scaleDown, child: labelRow)
              : labelRow,
        ),
      ),
    );
  }
}

class _SettingsCircleIcon extends StatelessWidget {
  const _SettingsCircleIcon({
    required this.glyph,
    required this.tint,
    this.tinted = false,
  });

  final CloudFilesGlyph glyph;
  final Color tint;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    final bg = tinted
        ? tint.withOpacity(CloudFilesColors.isDark ? 0.18 : 0.12)
        : CloudFilesColors.isDark
            ? Colors.white.withOpacity(0.06)
            : Colors.black.withOpacity(0.05);
    final fg = tinted ? tint : CloudFilesColors.textSecondary;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: CloudFilesIcon(glyph, size: 18, color: fg),
    );
  }
}

class _BackupSwitchTile extends StatelessWidget {
  const _BackupSwitchTile({
    required this.switchKey,
    required this.glyph,
    required this.tint,
    this.tintBackground = false,
    required this.title,
    this.titleTrailing,
    required this.subtitle,
    required this.semanticsLabel,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.busy = false,
  });

  final Key switchKey;
  final CloudFilesGlyph glyph;
  final Color tint;
  final bool tintBackground;
  final String title;
  final Widget? titleTrailing;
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
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: CloudFilesSpacing.four,
            vertical: 10,
          ),
          child: Row(
            children: [
              _SettingsCircleIcon(
                glyph: glyph,
                tint: tint,
                tinted: tintBackground,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (titleTrailing == null)
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: CloudFilesSpacing.two),
                          titleTrailing!,
                        ],
                      ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12.5,
                        color: CloudFilesColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: CloudFilesSpacing.two),
              Semantics(
                container: true,
                label: semanticsLabel,
                toggled: value,
                child: SizedBox(
                  width: 48,
                  height: 40,
                  child: Center(
                    child: busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Transform.scale(
                            scale: 0.88,
                            child: Switch(
                              key: switchKey,
                              value: value,
                              onChanged: interactive ? onChanged : null,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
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
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    super.key,
    required this.glyph,
    this.tint,
    this.tintBackground = false,
    required this.title,
    required this.subtitle,
    this.trailingIcon = CloudFilesGlyph.chevronRight,
    this.trailing,
    this.busy = false,
    this.onTap,
  });

  final CloudFilesGlyph glyph;
  final Color? tint;
  final bool tintBackground;
  final String title;
  final String subtitle;
  final CloudFilesGlyph? trailingIcon;
  final Widget? trailing;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: CloudFilesSpacing.four,
          vertical: 10,
        ),
        child: Row(
          children: [
            _SettingsCircleIcon(
              glyph: glyph,
              tint: tint ?? CloudFilesColors.textSecondary,
              tinted: tintBackground,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12.5,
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
                const SizedBox(width: 4),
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
