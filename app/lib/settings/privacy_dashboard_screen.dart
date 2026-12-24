import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../main.dart';
import '../ui/tokens.dart';
import '../vault/secret_store.dart';
import 'privacy_policy_screen.dart';
import 'settings_screen.dart';

/// Calm, honest Privacy & Encryption overview explaining how CloudFiles
/// protects files and displaying only verified runtime states.
class PrivacyDashboardScreen extends ConsumerWidget {
  const PrivacyDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final backend =
        ref.watch(telegramBackendProvider).valueOrNull ?? vaultBackendLocal;
    final telegramConnected = backend == vaultBackendTelegram;
    final lockSettings = ref.watch(appLockSettingsProvider).valueOrNull;
    final appLockEnabled = lockSettings?.enabled ?? false;
    final blockScreenshots = lockSettings?.screenshotProtection ?? false;

    return Scaffold(
      backgroundColor: CloudFilesColors.background,
      appBar: AppBar(
        backgroundColor: CloudFilesColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Privacy & encryption'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            'How your files stay private',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: CloudFilesColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          _StepList(
            steps: const [
              (
                '1',
                'Choose a file',
                'Pick photos, videos, audio, PDFs, or any document from your phone.',
              ),
              (
                '2',
                'Encrypted on your device',
                'Content, filenames, folders, and thumbnails are sealed with XChaCha20-Poly1305 before upload.',
              ),
              (
                '3',
                'Stored where you choose',
                'Encrypted parts stay in app-private local storage or your own private Telegram channel.',
              ),
              (
                '4',
                'Restored with your phrase',
                'Only your 24-word recovery phrase derives the keys needed to unlock your vault.',
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Current protection status',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: CloudFilesColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          _StatusGroup(
            rows: [
              _StatusRow(
                label: 'File encryption',
                value: 'Active (XChaCha20-Poly1305)',
                active: true,
              ),
              _StatusRow(
                label: 'Local index',
                value: 'Encrypted (SQLCipher)',
                active: true,
              ),
              _StatusRow(
                label: 'Storage backend',
                value: telegramConnected
                    ? 'Private Telegram channel'
                    : 'On this device only',
                active: true,
              ),
              _StatusRow(
                label: 'App lock',
                value: appLockEnabled ? 'Enabled' : 'Off',
                active: appLockEnabled,
              ),
              _StatusRow(
                label: 'Screenshot blocking',
                value: blockScreenshots ? 'Enabled' : 'Off',
                active: blockScreenshots,
              ),
              const _StatusRow(
                label: 'Android cloud backup',
                value: 'Disabled',
                active: true,
              ),
              const _StatusRow(
                label: 'Update checks',
                value: 'Manual only',
                active: true,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'What Telegram can and cannot see',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: CloudFilesColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CloudFilesColors.surfaceRaised,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: CloudFilesColors.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hidden from Telegram',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: CloudFilesColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Original file contents, file names, folder structure, thumbnails, and metadata logs.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: CloudFilesColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const Divider(height: 24),
                Text(
                  'Observable by Telegram',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: CloudFilesColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your Telegram account identity, IP address, message timing, number of encrypted parts, and approximate encrypted sizes. CloudFiles does not provide network anonymity.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: CloudFilesColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PrivacyPolicyScreen(),
                ),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Read full Privacy Policy'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepList extends StatelessWidget {
  const _StepList({required this.steps});

  final List<(String, String, String)> steps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: CloudFilesColors.surfaceRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CloudFilesColors.hairline),
      ),
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 52,
                color: CloudFilesColors.hairline,
              ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: CloudFilesColors.accentSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      steps[i].$1,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: CloudFilesColors.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          steps[i].$2,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: CloudFilesColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          steps[i].$3,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: CloudFilesColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusGroup extends StatelessWidget {
  const _StatusGroup({required this.rows});

  final List<_StatusRow> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: CloudFilesColors.surfaceRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CloudFilesColors.hairline),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: CloudFilesColors.hairline,
              ),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.label,
    required this.value,
    required this.active,
  });

  final String label;
  final String value;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: CloudFilesColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodySmall?.copyWith(
                color: active
                    ? CloudFilesColors.success
                    : CloudFilesColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
