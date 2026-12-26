import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../main.dart';
import '../ui/tokens.dart';
import 'safe_folder_lock.dart';

/// Full-screen lock & setup flow for Safe Folder supporting 4-digit PIN,
/// 3x3 pattern, optional fingerprint/biometric unlock, and a backup security
/// question for resetting a forgotten lock.
class SafeFolderLockScreen extends ConsumerStatefulWidget {
  const SafeFolderLockScreen({
    super.key,
    required this.isSetup,
    required this.onUnlocked,
    this.existingConfig,
    this.allowCancel = true,
  });

  final bool isSetup;
  final SafeFolderLockConfig? existingConfig;
  final VoidCallback onUnlocked;
  final bool allowCancel;

  @override
  ConsumerState<SafeFolderLockScreen> createState() =>
      _SafeFolderLockScreenState();
}

enum _SetupStage { chooseType, enterSecret, confirmSecret, securityQuestion }

class _SafeFolderLockScreenState extends ConsumerState<SafeFolderLockScreen> {
  // Setup state
  _SetupStage _stage = _SetupStage.chooseType;
  SafeFolderLockType _selectedType = SafeFolderLockType.pin;
  String _firstSecret = '';
  bool _useBiometrics = false;
  String _question = safeFolderSecurityQuestions.first;
  final _answerController = TextEditingController();

  // Unlock / forgot state
  String _pin = '';
  bool _forgotMode = false;
  bool _biometricBusy = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingConfig;
    if (existing != null) {
      _useBiometrics = existing.useBiometrics;
      _selectedType = existing.type;
    }
    if (!widget.isSetup && existing != null && existing.useBiometrics) {
      Future<void>.delayed(const Duration(milliseconds: 300), () {
        if (mounted) _tryBiometric(auto: true);
      });
    }
  }

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  Future<void> _tryBiometric({bool auto = false}) async {
    if (!mounted || _biometricBusy) return;
    _biometricBusy = true;
    try {
      final service = ref.read(appLockServiceProvider);
      final secure = await service.isDeviceSecure();
      if (!mounted) return;
      if (!secure) {
        if (!auto) {
          setState(
            () => _error = 'Set up a phone screen lock or fingerprint first.',
          );
        }
        return;
      }
      final ok = await service.authenticate(
        title: 'Unlock Safe Folder',
        subtitle: 'Verify your fingerprint or screen lock',
        description: 'Access your protected hidden files',
      );
      if (!mounted) return;
      if (ok) {
        widget.onUnlocked();
      } else if (!auto) {
        setState(
          () => _error = 'Fingerprint did not match or was cancelled.',
        );
      }
    } on Object {
      if (mounted && !auto) {
        setState(() => _error = 'Could not start fingerprint prompt.');
      }
    } finally {
      _biometricBusy = false;
    }
  }

  Future<void> _handleSecretEntered(String value) async {
    if (_saving) return;
    if (widget.isSetup) {
      if (_stage == _SetupStage.enterSecret) {
        if (value.length < 4) {
          setState(() => _error = _selectedType == SafeFolderLockType.pin
              ? 'Enter a 4-digit PIN'
              : 'Connect at least 4 dots');
          return;
        }
        setState(() {
          _firstSecret = value;
          _pin = '';
          _error = null;
          _stage = _SetupStage.confirmSecret;
        });
        return;
      }
      if (_stage == _SetupStage.confirmSecret) {
        if (value != _firstSecret) {
          HapticFeedback.heavyImpact();
          setState(() {
            _pin = '';
            _error = _selectedType == SafeFolderLockType.pin
                ? 'PINs do not match. Try again.'
                : 'Patterns do not match. Try again.';
          });
          return;
        }
        setState(() {
          _pin = '';
          _error = null;
          _stage = _SetupStage.securityQuestion;
        });
        return;
      }
      return;
    }

    // Unlock verification
    final ok = await ref.read(safeFolderLockStoreProvider).verifySecret(value);
    if (!mounted) return;
    if (ok) {
      HapticFeedback.lightImpact();
      widget.onUnlocked();
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _pin = '';
        _error = widget.existingConfig?.type == SafeFolderLockType.pattern
            ? 'Wrong pattern. Try again.'
            : 'Wrong PIN. Try again.';
      });
    }
  }

  Future<void> _finishSetup() async {
    final answer = _answerController.text.trim();
    if (answer.length < 2) {
      setState(() => _error = 'Enter a backup answer (at least 2 characters)');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(safeFolderLockStoreProvider).setLock(
            type: _selectedType,
            secret: _firstSecret,
            useBiometrics: _useBiometrics,
            securityQuestion: _question,
            securityAnswer: answer,
          );
      ref.invalidate(safeFolderLockConfigProvider);
      if (!mounted) return;
      widget.onUnlocked();
    } on Object {
      if (mounted) {
        setState(() => _error = 'Could not save lock. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _verifyForgotAnswer() async {
    final answer = _answerController.text.trim();
    if (answer.isEmpty) {
      setState(() => _error = 'Enter your backup answer');
      return;
    }
    final ok = await ref
        .read(safeFolderLockStoreProvider)
        .verifySecurityAnswer(answer);
    if (!mounted) return;
    if (!ok) {
      HapticFeedback.heavyImpact();
      setState(() => _error = 'Incorrect answer. Try again.');
      return;
    }
    // Replace screen with fresh setup flow.
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SafeFolderLockScreen(
          isSetup: true,
          onUnlocked: widget.onUnlocked,
        ),
      ),
    );
  }

  void _onDigit(String digit) {
    if (_pin.length >= 4) return;
    HapticFeedback.selectionClick();
    final next = _pin + digit;
    setState(() {
      _pin = next;
      _error = null;
    });
    if (next.length == 4) {
      Future<void>.delayed(
        const Duration(milliseconds: 120),
        () => _handleSecretEntered(next),
      );
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUnlock = !widget.isSetup;
    final activeType =
        isUnlock ? (widget.existingConfig?.type ?? SafeFolderLockType.pin) : _selectedType;

    String heading;
    String subheading;
    if (_forgotMode) {
      heading = 'Reset Safe Folder lock';
      subheading = widget.existingConfig?.securityQuestion ?? '';
    } else if (isUnlock) {
      heading = 'Safe Folder locked';
      subheading = activeType == SafeFolderLockType.pin
          ? 'Enter your 4-digit PIN'
          : 'Draw your unlock pattern';
    } else {
      switch (_stage) {
        case _SetupStage.chooseType:
          heading = 'Lock Safe Folder';
          subheading = 'Choose how you want to protect hidden files.';
        case _SetupStage.enterSecret:
          heading = _selectedType == SafeFolderLockType.pin
              ? 'Create a 4-digit PIN'
              : 'Draw a pattern';
          subheading = _selectedType == SafeFolderLockType.pin
              ? 'You will use this PIN to open Safe Folder.'
              : 'Connect at least 4 dots.';
        case _SetupStage.confirmSecret:
          heading = _selectedType == SafeFolderLockType.pin
              ? 'Confirm your PIN'
              : 'Draw pattern again';
          subheading = 'Re-enter to confirm.';
        case _SetupStage.securityQuestion:
          heading = 'Backup question';
          subheading = 'Used to reset your lock if you forget it.';
      }
    }

    return Scaffold(
      backgroundColor: CloudFilesColors.background,
      appBar: AppBar(
        backgroundColor: CloudFilesColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: widget.allowCancel
            ? IconButton(
                icon: Icon(Icons.close_rounded,
                    color: CloudFilesColors.textPrimary),
                onPressed: () {
                  if (_forgotMode) {
                    setState(() {
                      _forgotMode = false;
                      _error = null;
                      _answerController.clear();
                    });
                  } else {
                    Navigator.of(context).maybePop();
                  }
                },
              )
            : null,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Icon(
                Icons.lock_outline_rounded,
                size: 36,
                color: CloudFilesColors.accent,
              ),
              const SizedBox(height: 14),
              Text(
                heading,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: CloudFilesColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subheading,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: CloudFilesColors.textSecondary,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: CloudFilesColors.danger,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 28),
              Expanded(
                child: _forgotMode
                    ? _buildForgotBody(theme)
                    : (widget.isSetup && _stage == _SetupStage.chooseType)
                        ? _buildChooseTypeBody(theme)
                        : (widget.isSetup &&
                                _stage == _SetupStage.securityQuestion)
                            ? _buildSecurityQuestionBody(theme)
                            : activeType == SafeFolderLockType.pin
                                ? _buildPinPad(theme)
                                : _PatternPad(
                                    onComplete: _handleSecretEntered,
                                  ),
              ),
              if (isUnlock && !_forgotMode) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.existingConfig?.useBiometrics == true)
                      TextButton.icon(
                        key: const ValueKey('safe-folder-biometric'),
                        onPressed: _tryBiometric,
                        icon: const Icon(Icons.fingerprint_rounded, size: 20),
                        label: const Text('Use fingerprint'),
                      ),
                    TextButton(
                      key: const ValueKey('safe-folder-forgot'),
                      onPressed: () => setState(() {
                        _forgotMode = true;
                        _error = null;
                        _pin = '';
                      }),
                      child: const Text('Forgot lock?'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChooseTypeBody(ThemeData theme) {
    Widget option({
      required Key key,
      required IconData icon,
      required String title,
      required String subtitle,
      required SafeFolderLockType type,
    }) {
      return Material(
        color: CloudFilesColors.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: key,
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() {
              _selectedType = type;
              _stage = _SetupStage.enterSecret;
              _error = null;
              _pin = '';
            });
          },
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: CloudFilesColors.hairline),
            ),
            child: Row(
              children: [
                Icon(icon, size: 24, color: CloudFilesColors.accent),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: CloudFilesColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: CloudFilesColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded,
                    color: CloudFilesColors.textSecondary),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        option(
          key: const ValueKey('safe-folder-choose-pin'),
          icon: Icons.pin_outlined,
          title: 'PIN',
          subtitle: '4-digit numeric code',
          type: SafeFolderLockType.pin,
        ),
        const SizedBox(height: 12),
        option(
          key: const ValueKey('safe-folder-choose-pattern'),
          icon: Icons.pattern_rounded,
          title: 'Pattern',
          subtitle: '3×3 dot unlock pattern',
          type: SafeFolderLockType.pattern,
        ),
        const SizedBox(height: 16),
        Material(
          color: CloudFilesColors.surface,
          borderRadius: BorderRadius.circular(14),
          child: SwitchListTile(
            key: const ValueKey('safe-folder-setup-biometric'),
            value: _useBiometrics,
            onChanged: (v) async {
              setState(() => _useBiometrics = v);
              if (widget.existingConfig != null) {
                await ref
                    .read(safeFolderLockStoreProvider)
                    .updateBiometrics(v);
                ref.invalidate(safeFolderLockConfigProvider);
              }
            },
            title: Text(
              'Allow fingerprint / biometrics',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
                color: CloudFilesColors.textPrimary,
              ),
            ),
            subtitle: Text(
              widget.existingConfig != null
                  ? (_useBiometrics
                      ? 'Enabled for Safe Folder unlock'
                      : 'Off — PIN or pattern only')
                  : 'Applies after you save your PIN or pattern',
              style: theme.textTheme.bodySmall?.copyWith(
                color: CloudFilesColors.textSecondary,
              ),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: CloudFilesColors.hairline),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSecurityQuestionBody(ThemeData theme) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            value: _question,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Security question',
              filled: true,
              fillColor: CloudFilesColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: CloudFilesColors.hairline),
              ),
            ),
            items: [
              for (final q in safeFolderSecurityQuestions)
                DropdownMenuItem(value: q, child: Text(q)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _question = v);
            },
          ),
          const SizedBox(height: 14),
          TextField(
            key: const ValueKey('safe-folder-answer-input'),
            controller: _answerController,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _finishSetup(),
            decoration: InputDecoration(
              labelText: 'Your answer',
              filled: true,
              fillColor: CloudFilesColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: CloudFilesColors.hairline),
              ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            key: const ValueKey('safe-folder-save-lock'),
            onPressed: _saving ? null : _finishSetup,
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save lock'),
          ),
        ],
      ),
    );
  }

  Widget _buildForgotBody(ThemeData theme) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('safe-folder-forgot-input'),
            controller: _answerController,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _verifyForgotAnswer(),
            decoration: InputDecoration(
              labelText: 'Backup answer',
              filled: true,
              fillColor: CloudFilesColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: CloudFilesColors.hairline),
              ),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            key: const ValueKey('safe-folder-forgot-submit'),
            onPressed: _verifyForgotAnswer,
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Verify & change lock'),
          ),
        ],
      ),
    );
  }

  Widget _buildPinPad(ThemeData theme) {
    Widget keyButton(String label, {VoidCallback? onTap, Widget? icon}) {
      return SizedBox(
        width: 72,
        height: 72,
        child: Material(
          color: CloudFilesColors.surface,
          shape: CircleBorder(
            side: BorderSide(color: CloudFilesColors.hairline),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Center(
              child: icon ??
                  Text(
                    label,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: CloudFilesColors.textPrimary,
                    ),
                  ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 4; i++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < _pin.length
                      ? CloudFilesColors.accent
                      : Colors.transparent,
                  border: Border.all(
                    color: i < _pin.length
                        ? CloudFilesColors.accent
                        : CloudFilesColors.textSecondary,
                    width: 1.5,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 36),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ]) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final digit in row)
                keyButton(digit, onTap: () => _onDigit(digit)),
            ],
          ),
          const SizedBox(height: 16),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const SizedBox(width: 72, height: 72),
            keyButton('0', onTap: () => _onDigit('0')),
            keyButton(
              '',
              onTap: _onBackspace,
              icon: Icon(
                Icons.backspace_outlined,
                color: CloudFilesColors.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Interactive 3x3 dot pattern pad.
class _PatternPad extends StatefulWidget {
  const _PatternPad({required this.onComplete});

  final ValueChanged<String> onComplete;

  @override
  State<_PatternPad> createState() => _PatternPadState();
}

class _PatternPadState extends State<_PatternPad> {
  final List<int> _selected = [];
  Offset? _dragPos;

  static const double _size = 280;

  Offset _dotCenter(int index) {
    final row = index ~/ 3;
    final col = index % 3;
    const step = _size / 3;
    return Offset(step * col + step / 2, step * row + step / 2);
  }

  void _checkHit(Offset local) {
    for (var i = 0; i < 9; i++) {
      if (_selected.contains(i)) continue;
      final dist = (local - _dotCenter(i)).distance;
      if (dist <= 30) {
        HapticFeedback.selectionClick();
        _selected.add(i);
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: _size,
        height: _size,
        child: GestureDetector(
          onPanStart: (details) {
            setState(() {
              _selected.clear();
              _dragPos = details.localPosition;
              _checkHit(details.localPosition);
            });
          },
          onPanUpdate: (details) {
            setState(() {
              _dragPos = details.localPosition;
              _checkHit(details.localPosition);
            });
          },
          onPanEnd: (_) {
            final value = _selected.join('-');
            setState(() {
              _dragPos = null;
              _selected.clear();
            });
            if (value.isNotEmpty) {
              widget.onComplete(value);
            }
          },
          child: CustomPaint(
            painter: _PatternPainter(
              selected: List<int>.of(_selected),
              dragPos: _dragPos,
              dotColor: CloudFilesColors.textSecondary,
              activeColor: CloudFilesColors.accent,
            ),
          ),
        ),
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  _PatternPainter({
    required this.selected,
    required this.dragPos,
    required this.dotColor,
    required this.activeColor,
  });

  final List<int> selected;
  final Offset? dragPos;
  final Color dotColor;
  final Color activeColor;

  Offset _center(int index, Size size) {
    final step = size.width / 3;
    return Offset(step * (index % 3) + step / 2, step * (index ~/ 3) + step / 2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = activeColor
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < selected.length - 1; i++) {
      canvas.drawLine(
        _center(selected[i], size),
        _center(selected[i + 1], size),
        linePaint,
      );
    }
    if (selected.isNotEmpty && dragPos != null) {
      canvas.drawLine(
        _center(selected.last, size),
        dragPos!,
        linePaint,
      );
    }

    for (var i = 0; i < 9; i++) {
      final active = selected.contains(i);
      final c = _center(i, size);
      if (active) {
        canvas.drawCircle(
          c,
          18,
          Paint()..color = activeColor.withOpacity(0.18),
        );
      }
      canvas.drawCircle(
        c,
        active ? 8 : 6,
        Paint()..color = active ? activeColor : dotColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PatternPainter oldDelegate) => true;
}
