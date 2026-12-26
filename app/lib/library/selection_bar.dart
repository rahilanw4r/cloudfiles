import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ui/motion.dart';
import '../ui/cloudfiles_icons.dart';
import '../ui/tokens.dart';

class SelectionAction {
  const SelectionAction({
    required this.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
    this.glyph,
    this.filledGlyph = false,
  });

  final Key key;
  final IconData icon;
  final CloudFilesGlyph? glyph;
  final bool filledGlyph;
  final String label;
  final VoidCallback onTap;
  final bool danger;
}

/// Bottom contextual action bar shared by Library and Category selection mode.
class FileSelectionBar extends StatelessWidget {
  const FileSelectionBar({
    super.key,
    required this.actions,
    this.busyKey,
  });

  final List<SelectionAction> actions;
  final Key? busyKey;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final isDark = CloudFilesColors.isDark;
    final radius = BorderRadius.circular(CloudFilesRadii.nav);
    return Material(
      key: const ValueKey('selection-bar'),
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(
          CloudFilesSpacing.three,
          0,
          CloudFilesSpacing.three,
          CloudFilesSpacing.three,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: ClipRRect(
                borderRadius: radius,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1C2029).withOpacity(0.58)
                          : Colors.white.withOpacity(0.72),
                      borderRadius: radius,
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withOpacity(0.14)
                            : Colors.black.withOpacity(0.08),
                        width: 0.75,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(
                            isDark ? 0.28 : 0.12,
                          ),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: CloudFilesSpacing.two,
                        vertical: CloudFilesSpacing.one + 2,
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: CloudFilesSpacing.one,
                        runSpacing: CloudFilesSpacing.one,
                        children: [
                          for (final action in actions)
                            _ActionButton(
                              action: action,
                              busy: action.key == busyKey,
                              enabled: busyKey == null,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatefulWidget {
  const _ActionButton({
    required this.action,
    required this.busy,
    required this.enabled,
  });

  final SelectionAction action;
  final bool busy;
  final bool enabled;

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  var _pressed = false;

  void _handleTap() {
    if (!widget.enabled || widget.busy) return;
    if (widget.action.danger) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    widget.action.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final action = widget.action;
    final color =
        action.danger ? CloudFilesViewerColors.danger : CloudFilesColors.toastForeground;
    final enabled = widget.enabled && !widget.busy;
    final radius = BorderRadius.circular(CloudFilesRadii.medium);
    final labelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        );
    return Semantics(
      button: true,
      enabled: enabled,
      label: action.label,
      onTap: enabled ? _handleTap : null,
      excludeSemantics: true,
      child: AnimatedScale(
        scale: _pressed && enabled ? 0.94 : 1.0,
        duration: CloudFilesMotion.duration(context, CloudFilesMotion.fast),
        curve: CloudFilesMotion.emphasizedDecelerate,
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: action.key,
            borderRadius: radius,
            onTap: enabled ? _handleTap : null,
            onHighlightChanged: (value) {
              if (_pressed == value) return;
              setState(() => _pressed = value);
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: 64,
                maxWidth: 132,
                minHeight: 52,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: CloudFilesSpacing.two,
                  vertical: CloudFilesSpacing.one,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.busy)
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: color,
                        ),
                      )
                    else if (action.glyph != null)
                      CloudFilesIcon(
                        action.glyph!,
                        size: 22,
                        color: color,
                        filled: action.filledGlyph,
                      )
                    else
                      Icon(action.icon, size: 22, color: color),
                    const SizedBox(height: 2),
                    Text(
                      action.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: labelStyle,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
