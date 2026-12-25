import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../security/app_lock_service.dart';
import '../ui/motion.dart';
import '../ui/theme.dart';
import '../vault/recovery_phrase.dart';
import '../vault/secret_store.dart';
import 'onboarding_steps.dart';
import 'onboarding_theme.dart';
import 'telegram_signin_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.secretStore,
    required this.onVaultCreated,
    this.telegramCredentialStore,
    this.telegramAuthFactory,
    this.telegramTransportFactory,
    this.supportDirectory,
    this.appLockService,
  });

  final SecretStore secretStore;
  final void Function(VaultSession, VaultOpenIntent) onVaultCreated;
  final TelegramCredentialStore? telegramCredentialStore;
  final TelegramAuthFactory? telegramAuthFactory;
  final TelegramTransportFactory? telegramTransportFactory;
  final Directory? supportDirectory;
  final AppLockService? appLockService;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

enum OnboardingStep {
  welcome,
  restore,
  telegramConfirm,
  savePhrase,
  confirmPhrase,
}

const bool _cloudfilesE2E = bool.fromEnvironment('CLOUDFILES_E2E') ||
    String.fromEnvironment('CLOUDFILES_E2E') == '1';

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final AppLockService _appLockService = widget.appLockService ??
      (Platform.isAndroid
          ? const MethodChannelAppLockService()
          : const UnavailableAppLockService());

  TelegramSignInResult? _pendingTelegram;
  Uint8List? _pendingMasterKey;
  String? _pendingPhrase;
  List<int> _confirmPositions = const [];
  OnboardingStep _pendingOrigin = OnboardingStep.welcome;
  var _secureFlagForced = false;
  var _phraseCopied = false;

  final TextEditingController _restoreInput = TextEditingController();
  final List<TextEditingController> _confirmControllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];

  var _step = OnboardingStep.welcome;
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    _discardPendingVault();
    _restoreInput.dispose();
    for (final controller in _confirmControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _forceSecureFlag() {
    if (_secureFlagForced) return;
    _secureFlagForced = true;
    unawaited(
      _appLockService.setSecureFlag(true).catchError((Object _) => false),
    );
  }

  void _restoreSecureFlag() {
    if (!_secureFlagForced) return;
    _secureFlagForced = false;
    unawaited(
      _appLockService.setSecureFlag(false).catchError((Object _) => false),
    );
  }

  void _discardPendingVault() {
    final key = _pendingMasterKey;
    if (key != null) {
      key.fillRange(0, key.length, 0);
      _pendingMasterKey = null;
    }
    _pendingPhrase = null;
    _confirmPositions = const [];
    _phraseCopied = false;
    for (final controller in _confirmControllers) {
      controller.clear();
    }
    _restoreSecureFlag();
  }

  void _goTo(OnboardingStep next, {bool forward = false}) {
    if (_saving || next == _step) return;
    if (forward) HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _step = next;
      _error = null;
      if (next == OnboardingStep.welcome) _pendingTelegram = null;
    });
  }

  void _startLocalCreate() {
    _pendingTelegram = null;
    _beginVaultCreation(origin: OnboardingStep.welcome);
  }

  void _startTelegramCreate() {
    _beginVaultCreation(origin: OnboardingStep.telegramConfirm);
  }

  /// Generates a candidate key in memory only. Nothing is written to storage
  /// and no VaultSession is created until the user confirms 3 phrase words.
  void _beginVaultCreation({required OnboardingStep origin}) {
    if (_saving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    _discardPendingVault();
    final key = generateMasterKey();
    final phrase = encodePhrase(key);
    _pendingMasterKey = key;
    _pendingPhrase = phrase;
    _confirmPositions = pickConfirmationWords(phrase, Random.secure());
    _pendingOrigin = origin;
    _phraseCopied = false;
    _forceSecureFlag();
    _goTo(OnboardingStep.savePhrase, forward: true);
  }

  Future<TelegramSignInResult?> _pushTelegramSignIn({
    bool autoRecoverKey = false,
  }) {
    return Navigator.of(context).push<TelegramSignInResult>(
      CloudFilesPageRoute<TelegramSignInResult>(
        builder: (_) => TelegramSignInScreen(
          credentialStore:
              widget.telegramCredentialStore ?? TelegramCredentialStore(),
          authFactory: widget.telegramAuthFactory,
          transportFactory: widget.telegramTransportFactory,
          supportDirectory: widget.supportDirectory,
          persistOnReady: false,
          autoRecoverKey: autoRecoverKey,
        ),
      ),
    );
  }

  Future<void> _openTelegramSignIn() async {
    if (_saving) return;
    final result = await _pushTelegramSignIn(autoRecoverKey: true);
    if (!mounted || result == null) return;
    _pendingTelegram = result;
    final recoveredKey = result.recoveredMasterKey;
    if (recoveredKey != null) {
      final intent = result.restoredFromTelegram
          ? VaultOpenIntent.restoreFromPhrase
          : VaultOpenIntent.createNew;
      setState(() {
        _saving = true;
        _error = null;
      });
      try {
        await widget.secretStore.writeMasterKey(recoveredKey);
        await _saveBackendForVault(intent);
        if (!mounted) return;
        widget.onVaultCreated(VaultSession.fromMasterKey(recoveredKey), intent);
        if (mounted) setState(() => _saving = false);
        return;
      } on Object {
        if (!mounted) return;
        setState(() {
          _saving = false;
          _error = context.l10n.onboardingCreateFailed;
        });
      } finally {
        recoveredKey.fillRange(0, recoveredKey.length, 0);
      }
    }
    _goTo(OnboardingStep.telegramConfirm, forward: true);
  }

  Future<void> _connectTelegramForRestore() async {
    if (_saving) return;
    final result = await _pushTelegramSignIn(autoRecoverKey: false);
    if (!mounted || result == null) return;
    setState(() => _pendingTelegram = result);
  }

  void _back() {
    if (_saving) return;
    switch (_step) {
      case OnboardingStep.welcome:
        break;
      case OnboardingStep.restore:
      case OnboardingStep.telegramConfirm:
        _goTo(OnboardingStep.welcome);
      case OnboardingStep.savePhrase:
        _discardPendingVault();
        _goTo(_pendingOrigin);
      case OnboardingStep.confirmPhrase:
        _goTo(OnboardingStep.savePhrase);
    }
  }

  Future<void> _copyPendingPhrase() async {
    final phrase = _pendingPhrase;
    if (phrase == null) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.phraseCopyWarnTitle),
        content: Text(l10n.phraseCopyWarnBody),
        actions: [
          TextButton(
            key: const ValueKey('copy-phrase-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            key: const ValueKey('copy-phrase-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.phraseCopyConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final copied = await _appLockService.copySensitiveText(phrase);
    if (!mounted || !copied) return;
    HapticFeedback.selectionClick();
    setState(() => _phraseCopied = true);
  }

  Future<void> _confirmAndCreateVault() async {
    if (_saving) return;
    final phrase = _pendingPhrase;
    final key = _pendingMasterKey;
    if (phrase == null || key == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final answers = [for (final c in _confirmControllers) c.text];
    if (!confirmWords(phrase, _confirmPositions, answers)) {
      setState(() => _error = context.l10n.phraseConfirmMismatch);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.secretStore.writeMasterKey(key);
      await _saveBackendForVault(VaultOpenIntent.createNew);
      if (!mounted) return;
      final session = VaultSession.fromMasterKey(key);
      _discardPendingVault();
      widget.onVaultCreated(session, VaultOpenIntent.createNew);
      if (mounted) setState(() => _saving = false);
    } on Object {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = context.l10n.onboardingCreateFailed;
      });
    }
  }

  Future<void> _restoreVault() async {
    if (_saving) return;
    final Uint8List key;
    try {
      key = decodePhrase(_restoreInput.text);
    } on RecoveryPhraseError catch (error) {
      setState(() => _error = _restoreMessage(error.kind, context.l10n));
      return;
    } on Object {
      setState(
        () => _error = context.l10n.onboardingPhraseReadFailed,
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.secretStore.writeMasterKey(key);
      await _saveBackendForVault(VaultOpenIntent.restoreFromPhrase);
      if (!mounted) return;
      widget.onVaultCreated(
        VaultSession.fromMasterKey(key),
        VaultOpenIntent.restoreFromPhrase,
      );
      if (mounted) setState(() => _saving = false);
    } on Object {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = context.l10n.onboardingSaveKeyFailed;
      });
    } finally {
      key.fillRange(0, key.length, 0);
    }
  }

  String _restoreMessage(
    RecoveryPhraseErrorKind kind,
    AppLocalizations l10n,
  ) =>
      switch (kind) {
        RecoveryPhraseErrorKind.wrongWordCount =>
          l10n.restoreErrorWrongWordCount,
        RecoveryPhraseErrorKind.unknownWord => l10n.restoreErrorUnknownWord,
        RecoveryPhraseErrorKind.badChecksum => l10n.restoreErrorBadChecksum,
      };

  Future<void> _saveBackendForVault(VaultOpenIntent intent) async {
    final store = widget.telegramCredentialStore;
    var telegram = _pendingTelegram;
    if (telegram == null &&
        store != null &&
        await store.readBackend() == vaultBackendTelegram) {
      final credentials = await store.readCredentials();
      if (credentials != null) {
        telegram = TelegramSignInResult(
          apiId: credentials.apiId,
          apiHash: credentials.apiHash,
          chatId: await store.readChatId(),
        );
      }
    }
    if (telegram != null) {
      final credentialStore = store ?? TelegramCredentialStore();
      await credentialStore.saveCredentials(
        apiId: telegram.apiId,
        apiHash: telegram.apiHash,
        chatId: intent == VaultOpenIntent.createNew ? null : telegram.chatId,
        backend: vaultBackendTelegram,
      );
      if (intent == VaultOpenIntent.createNew) {
        await credentialStore.clearChatId();
      }
    } else if (store != null) {
      await store.saveBackend(vaultBackendLocal);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: cloudfilesOverlayStyle(dark: CloudFilesColors.isDark),
      child: Theme(
        data: cloudfilesOnboardingTheme(),
        child: PopScope<Object?>(
          canPop: _step == OnboardingStep.welcome && !_saving,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _back();
          },
          child: Scaffold(
            backgroundColor: CloudFilesColors.background,
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(
                    horizontal: CloudFilesSpacing.five,
                    vertical: CloudFilesSpacing.five,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight:
                          constraints.maxHeight - CloudFilesSpacing.five * 2,
                      maxWidth: 520,
                    ),
                    child: IntrinsicHeight(
                      child: AnimatedSwitcher(
                        duration: CloudFilesMotion.duration(
                          context,
                          CloudFilesMotion.medium,
                        ),
                        switchInCurve: CloudFilesMotion.emphasizedDecelerate,
                        switchOutCurve: CloudFilesMotion.emphasizedAccelerate,
                        layoutBuilder: (current, previous) => Stack(
                          alignment: Alignment.topCenter,
                          children: [
                            ...previous,
                            if (current != null) current,
                          ],
                        ),
                        transitionBuilder: (child, animation) {
                          if (reduceMotion) return child;
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.025),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey(_step),
                          child: _buildStep(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep() => switch (_step) {
        OnboardingStep.welcome => WelcomeStep(
            onTelegramSignIn: _openTelegramSignIn,
            onRestore: () => _goTo(OnboardingStep.restore, forward: true),
            onCreateVault: _cloudfilesE2E ? _startLocalCreate : null,
            saving: _saving,
            error: _error,
          ),
        OnboardingStep.telegramConfirm => TelegramConfirmStep(
            onBack: _back,
            onCreateVault: _startTelegramCreate,
            onRestoreExisting: () =>
                _goTo(OnboardingStep.restore, forward: true),
            saving: _saving,
            error: _error,
          ),
        OnboardingStep.savePhrase => SavePhraseStep(
            phrase: _pendingPhrase ?? '',
            copied: _phraseCopied,
            onBack: _back,
            onCopy: _copyPendingPhrase,
            onContinue: () => _goTo(OnboardingStep.confirmPhrase, forward: true),
          ),
        OnboardingStep.confirmPhrase => ConfirmPhraseStep(
            positions: _confirmPositions,
            controllers: _confirmControllers,
            saving: _saving,
            error: _error,
            onBack: _back,
            onSubmit: _confirmAndCreateVault,
          ),
        OnboardingStep.restore => RestoreStep(
            controller: _restoreInput,
            saving: _saving,
            error: _error,
            onBack: _back,
            onRestore: _restoreVault,
            telegramConnected: _pendingTelegram != null,
            onTelegramSignIn: _connectTelegramForRestore,
          ),
      };
}
