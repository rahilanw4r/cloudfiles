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
        const Spacer(flex: 2),
        const Center(
          child: SizedBox(width: 56, height: 56, child: _LogoFrame()),
        ),
        const SizedBox(height: CloudFilesSpacing.three),
        Semantics(
          header: true,
          child: Text(
            'CloudFiles',
            key: const ValueKey('welcome-wordmark'),
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.two),
        Text(
          'Encrypted files stored in your own Telegram channel. Not affiliated with Telegram.',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(
            color: CloudFilesColors.textSecondary,
          ),
        ),
        const Spacer(flex: 3),
        FilledButton(
          key: const ValueKey('telegram-sign-in'),
          onPressed: saving ? null : onTelegramSignIn,
          child: Text(l10n.welcomeTelegramSignIn),
        ),
        const SizedBox(height: CloudFilesSpacing.two),
        OutlinedButton(
          key: const ValueKey('restore-instead'),
          onPressed: saving ? null : onRestore,
          child: Text(l10n.welcomeRestoreVault),
        ),
        if (onCreateVault != null) ...[
          const SizedBox(height: CloudFilesSpacing.two),
          OutlinedButton(
            key: const ValueKey('create-vault'),
            onPressed: saving ? null : onCreateVault,
            child: Text(
              saving ? l10n.welcomeCreatingVault : l10n.welcomeCreateVault,
            ),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: CloudFilesSpacing.three),
          _InlineError(
            key: const ValueKey('create-error'),
            text: error!,
          ),
        ],
        const SizedBox(height: CloudFilesSpacing.three),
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

class SavePhraseStep extends StatelessWidget {
  const SavePhraseStep({
    super.key,
    required this.phrase,
    required this.onBack,
    required this.onCopy,
    required this.onContinue,
    this.copied = false,
  });

  final String phrase;
  final VoidCallback onBack;
  final VoidCallback onCopy;
  final VoidCallback onContinue;
  final bool copied;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final words = phrase.trim().split(RegExp(r'\s+'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            key: const ValueKey('phrase-back'),
            onPressed: onBack,
            tooltip: l10n.actionBack,
            icon: const CloudFilesIcon(CloudFilesGlyph.back, size: 22),
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.two),
        Semantics(
          header: true,
          child: Text(
            l10n.phraseSaveTitle,
            key: const ValueKey('phrase-title'),
            style: textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.two),
        Text(
          l10n.recoveryNeedWords,
          style: textTheme.bodyMedium?.copyWith(
            color: CloudFilesColors.textSecondary,
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.three),
        Container(
          key: const ValueKey('saved-phrase'),
          decoration: BoxDecoration(
            color: CloudFilesColors.surface,
            borderRadius: BorderRadius.circular(CloudFilesRadii.small),
            border: Border.all(color: CloudFilesColors.hairline),
          ),
          padding: const EdgeInsets.all(CloudFilesSpacing.three),
          child: Column(
            children: [
              for (var r = 0; r < (words.length / 2).ceil(); r++)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: r == (words.length / 2).ceil() - 1
                        ? 0
                        : CloudFilesSpacing.two,
                  ),
                  child: Row(
                    children: [
                      for (var c = 0; c < 2; c++) ...[
                        if (c > 0)
                          const SizedBox(width: CloudFilesSpacing.three),
                        Expanded(
                          child: (r * 2 + c < words.length)
                              ? Row(
                                  children: [
                                    SizedBox(
                                      width: 24,
                                      child: Text(
                                        '${r * 2 + c + 1}.',
                                        style: textTheme.bodySmall?.copyWith(
                                          color: CloudFilesColors.textSecondary,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        words[r * 2 + c],
                                        key: ValueKey(
                                          'recovery-word-${r * 2 + c}',
                                        ),
                                        style: textTheme.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.three),
        Text(
          l10n.recoveryWarning,
          style: textTheme.bodySmall?.copyWith(
            color: CloudFilesColors.warning,
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.four),
        OutlinedButton(
          key: const ValueKey('copy-saved-phrase'),
          onPressed: onCopy,
          child: Text(copied ? l10n.recoveryCopied : l10n.recoveryCopy),
        ),
        const SizedBox(height: CloudFilesSpacing.two),
        FilledButton(
          key: const ValueKey('phrase-saved-continue'),
          onPressed: onContinue,
          child: Text(l10n.phraseSavedContinue),
        ),
        const SizedBox(height: CloudFilesSpacing.two),
      ],
    );
  }
}

class ConfirmPhraseStep extends StatelessWidget {
  const ConfirmPhraseStep({
    super.key,
    required this.positions,
    required this.controllers,
    required this.onBack,
    required this.onSubmit,
    this.saving = false,
    this.error,
  });

  final List<int> positions;
  final List<TextEditingController> controllers;
  final VoidCallback onBack;
  final VoidCallback onSubmit;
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
          child: IconButton(
            key: const ValueKey('confirm-phrase-back'),
            onPressed: saving ? null : onBack,
            tooltip: l10n.actionBack,
            icon: const CloudFilesIcon(CloudFilesGlyph.back, size: 22),
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.two),
        Semantics(
          header: true,
          child: Text(
            l10n.phraseConfirmTitle,
            key: const ValueKey('confirm-phrase-title'),
            style: textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.two),
        Text(
          l10n.phraseConfirmSubtitle,
          style: textTheme.bodyMedium?.copyWith(
            color: CloudFilesColors.textSecondary,
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.four),
        for (var i = 0; i < positions.length; i++) ...[
          TextField(
            key: ValueKey('confirm-word-$i'),
            controller: controllers[i],
            enabled: !saving,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: i == positions.length - 1
                ? TextInputAction.done
                : TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.phraseConfirmWordLabel(positions[i]),
            ),
            onSubmitted:
                i == positions.length - 1 && !saving ? (_) => onSubmit() : null,
          ),
          if (i != positions.length - 1)
            const SizedBox(height: CloudFilesSpacing.three),
        ],
        if (error != null) ...[
          const SizedBox(height: CloudFilesSpacing.three),
          _InlineError(
            key: const ValueKey('create-error'),
            text: error!,
          ),
        ],
        const Spacer(),
        const SizedBox(height: CloudFilesSpacing.four),
        FilledButton(
          key: const ValueKey('confirm-phrase-submit'),
          onPressed: saving ? null : onSubmit,
          child: Text(
            saving ? l10n.welcomeCreatingVault : l10n.phraseConfirmSubmit,
          ),
        ),
        const SizedBox(height: CloudFilesSpacing.two),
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
