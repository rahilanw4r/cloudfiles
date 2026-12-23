import 'package:cloudfiles/sharing/share_service.dart';
import 'package:cloudfiles/telegram_gateway/bundled_telegram_credentials.dart';
import 'package:cloudfiles/telegram_gateway/tdlib_gateway.dart';
import 'package:cloudfiles/ui/theme.dart';
import 'package:cloudfiles/ui/tokens.dart';
import 'package:cloudfiles/updates/update_service.dart';
import 'package:cloudfiles/vault/resilient_channel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('CloudFiles branding & identity', () {
    test('uses CloudFiles Telegram channel titles and temp directory', () {
      expect(orbitVaultChannelTitle, 'CloudFiles Storage');
      expect(orbitParityChannelTitle, 'CloudFiles Parity');
      expect(shareTempDirectoryName, 'cloudfiles-tmp');
      expect(orbitFontFamily, 'CloudFilesSans');
    });

    test('uses CloudFiles updater channel and repository URL', () {
      expect(updateChannelName, 'cloudfiles/updater');
      expect(
        updateLatestReleaseUrl,
        'https://api.github.com/repos/rahilanw4r/cloudfiles/releases/latest',
      );
    });

    test('bundledTelegramCredentials returns null when unset', () {
      expect(bundledTelegramCredentials(apiId: '', apiHash: ''), isNull);
      expect(bundledTelegramCredentials(apiId: '0', apiHash: 'abc'), isNull);
      expect(bundledTelegramCredentials(apiId: '123', apiHash: ''), isNull);
    });
  });

  group('CloudFiles palette WCAG AA contrast', () {
    for (final dark in [false, true]) {
      final mode = dark ? 'dark' : 'light';
      test('$mode palette clears 4.5:1 contrast for text and accent', () {
        setOrbitDynamicSeed(null);
        setOrbitDarkMode(dark);
        final surfaces = [
          OrbitColors.background,
          OrbitColors.surface,
          OrbitColors.surfaceRaised,
        ];
        for (final bg in surfaces) {
          expect(
            _contrastRatio(OrbitColors.textPrimary, bg),
            greaterThanOrEqualTo(4.5),
            reason: '$mode textPrimary vs $bg',
          );
          expect(
            _contrastRatio(OrbitColors.textSecondary, bg),
            greaterThanOrEqualTo(4.5),
            reason: '$mode textSecondary vs $bg',
          );
          expect(
            _contrastRatio(OrbitColors.accent, bg),
            greaterThanOrEqualTo(4.5),
            reason: '$mode accent vs $bg',
          );
        }
        expect(
          _contrastRatio(OrbitColors.onAccent, OrbitColors.accent),
          greaterThanOrEqualTo(4.5),
          reason: '$mode onAccent vs accent',
        );
      });
    }
  });
}
