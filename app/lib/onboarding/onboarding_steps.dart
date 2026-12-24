import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../settings/privacy_policy_screen.dart';
import '../ui/components.dart';
import '../ui/cloudfiles_icons.dart';
import 'onboarding_theme.dart';

class WelcomeStep extends StatelessWidget {
  const WelcomeStep({
    super.key,
    required this.onTelegramSignIn,
    required this.onRestore,
    this.onCreateVault,
    this.saving = false,
    this.error,
  });

  final VoidCallback onTelegramSignIn;
  final VoidCallback onRestore;

  /// E2E builds only. Normal builds never expose local-only vault creation.
  final VoidCallback? onCreateVault;
  final bool saving;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: CloudFilesSpacing.two),
        const Spacer(flex: 2),
        const Center(child: _LogoFrame()),
        const SizedBox(height: CloudFilesSpacing.four),
        Semantics(
          header: true,
          child: Text(
            'CloudFiles',
            key: const ValueKey('welcome-wordmark'),
            textAlign: TextAlign.center,
            style: textTheme.displaySmall?.copyWith(
              fontSize: 38,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.9,
            ),
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.two),
        Text(
          l10n.welcomeTagline,
          textAlign: TextAlign.center,
          style: textTheme.bodyLarge?.copyWith(
            color: CloudFilesColors.textSecondary,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.three),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: CloudFilesColors.accentSoft,
              borderRadius: BorderRadius.circular(CloudFilesRadii.full),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: CloudFilesIcon(
                    CloudFilesGlyph.lock,
                    size: 14,
                    color: CloudFilesColors.accent,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    l10n.welcomeNoAccount,
                    style: textTheme.labelMedium?.copyWith(
                      color: CloudFilesColors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Spacer(flex: 3),
        _PrimaryButton(
          key: const ValueKey('telegram-sign-in'),
          label: l10n.welcomeTelegramSignIn,
          busy: saving,
          glyph: CloudFilesGlyph.send,
          onPressed: saving ? null : onTelegramSignIn,
        ),
        const SizedBox(height: CloudFilesSpacing.two),
        SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            key: const ValueKey('restore-instead'),
            onPressed: saving ? null : onRestore,
            style: TextButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
            ),
            icon: const CloudFilesIcon(CloudFilesGlyph.restore, size: 18),
            label: Text(l10n.welcomeRestoreVault),
          ),
        ),
        if (onCreateVault != null) ...[
          const SizedBox(height: CloudFilesSpacing.two),
          _PrimaryButton(
            key: const ValueKey('create-vault'),
            label: l10n.welcomeCreateVault,
            busyLabel: l10n.welcomeCreatingVault,
            busy: saving,
            glyph: CloudFilesGlyph.lock,
            onPressed: saving ? null : onCreateVault,
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: CloudFilesSpacing.three),
          _InlineError(
            key: const ValueKey('create-error'),
            text: error!,
          ),
        ],
        const SizedBox(height: CloudFilesSpacing.two),
        Center(
          child: TextButton(
            key: const ValueKey('welcome-privacy-policy'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PrivacyPolicyScreen(),
              ),
            ),
            child: Text(
              'Privacy Policy · Encrypted locally',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: CloudFilesColors.textSecondary,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.two),
      ],
    );
  }
}

class TelegramConfirmStep extends StatelessWidget {
  const TelegramConfirmStep({
    super.key,
    required this.onBack,
    required this.onCreateVault,
    required this.onRestoreExisting,
    this.saving = false,
    this.error,
  });

  final VoidCallback onBack;
  final VoidCallback onCreateVault;
  final VoidCallback onRestoreExisting;
  final bool saving;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Material(
            color: CloudFilesColors.surfaceRaised,
            shape: CircleBorder(
              side: BorderSide(color: CloudFilesColors.hairline),
            ),
            clipBehavior: Clip.antiAlias,
            child: IconButton(
              key: const ValueKey('telegram-confirm-back'),
              onPressed: saving ? null : onBack,
              tooltip: l10n.restoreBackTooltip,
              icon: const CloudFilesIcon(CloudFilesGlyph.back, size: 21),
            ),
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.three),
        Center(
          child: IconBadge(
            glyph: CloudFilesGlyph.check,
            color: CloudFilesColors.accent,
            filled: true,
            size: 44,
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.three),
        Semantics(
          header: true,
          child: Text(
            l10n.telegramConfirmTitle,
            key: const ValueKey('telegram-confirm-title'),
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.four),
        _PrimaryButton(
          key: const ValueKey('telegram-create-vault'),
          label: l10n.telegramCreateVault,
          busyLabel: l10n.telegramCreatingVault,
          busy: saving,
          glyph: CloudFilesGlyph.add,
          onPressed: saving ? null : onCreateVault,
        ),
        const SizedBox(height: CloudFilesSpacing.one),
        Text(
          l10n.telegramCreateVaultHelper,
          textAlign: TextAlign.center,
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: CloudFilesSpacing.four),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const ValueKey('telegram-restore-existing'),
            onPressed: saving ? null : onRestoreExisting,
            icon: const CloudFilesIcon(CloudFilesGlyph.restore, size: 18),
            label: Text(l10n.telegramRestoreExisting),
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.one),
        Text(
          l10n.telegramRestoreExistingHelper,
          textAlign: TextAlign.center,
          style: textTheme.bodySmall,
        ),
        if (error != null) ...[
          const SizedBox(height: CloudFilesSpacing.three),
          _InlineError(
            key: const ValueKey('create-error'),
            text: error!,
          ),
        ],
        const SizedBox(height: CloudFilesSpacing.four),
      ],
    );
  }
}

class _LogoFrame extends StatelessWidget {
  const _LogoFrame();

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final isDark = CloudFilesColors.isDark;
    return Container(
      width: 112,
      height: 112,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: CloudFilesColors.accent.withOpacity(isDark ? 0.10 : 0.07),
      ),
      child: Container(
        width: 88,
        height: 88,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: CloudFilesColors.accent.withOpacity(isDark ? 0.18 : 0.12),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(CloudFilesRadii.medium),
          child: Image.asset(
            'assets/img/logo.png',
            key: const ValueKey('welcome-logo'),
            width: 64,
            height: 64,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}

class RestoreStep extends StatelessWidget {
  const RestoreStep({
    super.key,
    required this.controller,
    required this.saving,
    required this.error,
    required this.onBack,
    required this.onRestore,
    this.telegramConnected = false,
    this.onTelegramSignIn,
  });

  final TextEditingController controller;
  final bool saving;
  final String? error;
  final VoidCallback onBack;
  final VoidCallback onRestore;
  final bool telegramConnected;
  final Future<void> Function()? onTelegramSignIn;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Material(
            color: CloudFilesColors.surfaceRaised,
            shape: CircleBorder(
              side: BorderSide(color: CloudFilesColors.hairline),
            ),
            clipBehavior: Clip.antiAlias,
            child: IconButton(
              key: const ValueKey('restore-back'),
              onPressed: saving ? null : onBack,
              tooltip: l10n.restoreBackTooltip,
              icon: const CloudFilesIcon(CloudFilesGlyph.back, size: 21),
            ),
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.three),
        Semantics(
          header: true,
          child: Text(
            l10n.restoreTitle,
            key: const ValueKey('restore-title'),
            style: textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.two),
        Text(
          telegramConnected
              ? l10n.restoreTelegramConnectedDetail
              : l10n.restoreSubtitle,
          style:
              textTheme.bodyLarge?.copyWith(color: CloudFilesColors.textSecondary),
        ),
        const SizedBox(height: CloudFilesSpacing.four),
        TextField(
          key: const ValueKey('restore-phrase'),
          controller: controller,
          autofocus: true,
          minLines: 4,
          maxLines: 8,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.none,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: l10n.recoveryPhraseTitle,
            helperText: l10n.restorePhraseHelper,
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: CloudFilesSpacing.three),
          _InlineError(
            key: const ValueKey('restore-error'),
            text: error!,
          ),
        ],
        const Spacer(),
        _PrimaryButton(
          key: const ValueKey('restore-vault-submit'),
          label: l10n.welcomeRestoreVault,
          busyLabel: l10n.restoringVault,
          busy: saving,
          glyph: CloudFilesGlyph.restore,
          onPressed: saving ? null : onRestore,
        ),
        const SizedBox(height: CloudFilesSpacing.one),
        TextButton(
          onPressed: saving ? null : onBack,
          child: Text(l10n.actionBack),
        ),
        if (onTelegramSignIn != null) ...[
          const SizedBox(height: CloudFilesSpacing.four),
          CloudFilesCard(
            child: Padding(
              padding: const EdgeInsets.all(CloudFilesSpacing.three),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: IconBadge(
                      glyph: telegramConnected
                          ? CloudFilesGlyph.check
                          : CloudFilesGlyph.send,
                      color: CloudFilesColors.accent,
                      filled: true,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: CloudFilesSpacing.two),
                  if (!telegramConnected) ...[
                    Text(
                      l10n.restoreTelegramConnectDetail,
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: CloudFilesSpacing.three),
                  ],
                  OutlinedButton.icon(
                    key: const ValueKey('restore-telegram-sign-in'),
                    onPressed: saving ? null : onTelegramSignIn,
                    icon: CloudFilesIcon(
                      telegramConnected
                          ? CloudFilesGlyph.checkCircle
                          : CloudFilesGlyph.send,
                      size: 17,
                    ),
                    label: Text(
                      telegramConnected
                          ? l10n.restoreTelegramConnected
                          : l10n.restoreTelegramConnect,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(CloudFilesSpacing.three),
        decoration: BoxDecoration(
          color: CloudFilesColors.danger.withOpacity(0.09),
          borderRadius: BorderRadius.circular(CloudFilesRadii.medium),
          border: Border.all(color: CloudFilesColors.danger.withOpacity(0.28)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: CloudFilesIcon(
                CloudFilesGlyph.alert,
                size: 18,
                color: CloudFilesColors.danger,
              ),
            ),
            const SizedBox(width: CloudFilesSpacing.two),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: CloudFilesColors.danger),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    super.key,
    required this.label,
    this.busyLabel,
    this.busy = false,
    this.glyph,
    required this.onPressed,
  });

  final String label;
  final String? busyLabel;
  final bool busy;
  final CloudFilesGlyph? glyph;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final glyph = this.glyph;
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: busy ? null : onPressed,
        icon: busy || glyph == null
            ? const SizedBox(height: 18, width: 18)
            : CloudFilesIcon(glyph, size: 18),
        label: busy
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: CloudFilesColors.onAccent,
                    ),
                  ),
                  const SizedBox(width: CloudFilesSpacing.two),
                  Flexible(
                    child: Text(
                      busyLabel ?? label,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              )
            : Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}
