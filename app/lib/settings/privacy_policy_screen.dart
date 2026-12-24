import 'package:flutter/material.dart';

import '../ui/tokens.dart';

/// Clean, readable in-app Privacy Policy screen for CloudFiles.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const String lastUpdated = 'December 2026';

  static const List<({IconData icon, String title, String body})> _sections = [
    (
      icon: Icons.lock_outline_rounded,
      title: 'End-to-end device encryption',
      body:
          'Every file, filename, folder structure, thumbnail, and metadata log is encrypted directly on your phone using XChaCha20-Poly1305 before leaving your device. Encryption keys are derived locally from your 24-word recovery phrase and never leave your phone.',
    ),
    (
      icon: Icons.dns_outlined,
      title: 'No CloudFiles servers or tracking',
      body:
          'CloudFiles does not operate cloud storage servers, user accounts, subscriptions, advertising SDKs, analytics, telemetry, or crash-reporting trackers. We cannot see, access, scan, sell, or reset your files or recovery phrase.',
    ),
    (
      icon: Icons.send_outlined,
      title: 'Your own Telegram account',
      body:
          'When you sign in with Telegram, CloudFiles connects directly from your device to Telegram servers using TDLib and stores only encrypted ciphertext parts inside a private channel owned by your account. CloudFiles is not affiliated with Telegram. Telegram applies its own privacy policy, file-size limits, and rate limits.',
    ),
    (
      icon: Icons.folder_outlined,
      title: 'Files & media permissions',
      body:
          'Storage and media permissions are requested only so you can browse, select, and back up photos, videos, audio, and documents from your device. You may deny these permissions and still import files manually using Android’s system file picker.',
    ),
    (
      icon: Icons.phonelink_lock_outlined,
      title: 'Local storage & Android backups',
      body:
          'Your local file index is encrypted with SQLCipher inside app-private storage. Android cloud backup and device-to-device transfer are explicitly disabled (allowBackup="false") so encryption keys and local metadata are never copied to Google Drive or other backup services.',
    ),
    (
      icon: Icons.ios_share_outlined,
      title: 'Temporary sharing warning',
      body:
          'When you choose Share or Open with another app, CloudFiles decrypts a temporary copy into app-private cache only after showing a confirmation warning. Those temporary files are cleared before the next share and automatically on app startup.',
    ),
    (
      icon: Icons.vpn_key_outlined,
      title: 'Recovery phrase & control',
      body:
          'You hold sole control over your 24-word recovery phrase. Nobody—including CloudFiles—can recover your data if you lose both your device and your phrase. You can remove local keys and data at any time via Start over or uninstalling the app.',
    ),
    (
      icon: Icons.update_outlined,
      title: 'No silent network calls',
      body:
          'CloudFiles does not check for updates automatically on startup. Network access happens only when you actively connect to Telegram or manually tap Check for updates in Settings.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: CloudFilesColors.background,
      appBar: AppBar(
        backgroundColor: CloudFilesColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Privacy Policy'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: CloudFilesColors.accentSoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  color: CloudFilesColors.accent,
                  size: 32,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Zero-knowledge by design',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: CloudFilesColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Updated $lastUpdated · No ads, no tracking, no CloudFiles servers.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: CloudFilesColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final section in _sections) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: CloudFilesColors.surfaceRaised,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: CloudFilesColors.hairline),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: CloudFilesColors.surface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      section.icon,
                      size: 20,
                      color: CloudFilesColors.accent,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          section.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: CloudFilesColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          section.body,
                          style: theme.textTheme.bodySmall?.copyWith(
                            height: 1.45,
                            color: CloudFilesColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'CloudFiles · com.bootscreen.cloudfiles\nOpen source under the MIT License.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: CloudFilesColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
