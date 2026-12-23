import '../vault/secret_store.dart';

/// Telegram API credentials compiled into official CloudFiles builds through
/// `--dart-define=CLOUDFILES_TELEGRAM_API_ID=...` and
/// `--dart-define=CLOUDFILES_TELEGRAM_API_HASH=...`. Never commit real values.
const String bundledTelegramApiId = String.fromEnvironment(
  'CLOUDFILES_TELEGRAM_API_ID',
);

const String bundledTelegramApiHash = String.fromEnvironment(
  'CLOUDFILES_TELEGRAM_API_HASH',
);

/// Build-time CloudFiles API credentials, or null when the build has none and
/// sign-in should keep asking the user for their own app credentials.
TelegramAppCredentials? bundledTelegramCredentials({
  String apiId = bundledTelegramApiId,
  String apiHash = bundledTelegramApiHash,
}) {
  final parsedId = int.tryParse(apiId.trim());
  final hash = apiHash.trim();
  if (parsedId == null || parsedId <= 0 || hash.isEmpty) return null;
  return TelegramAppCredentials(apiId: parsedId, apiHash: hash);
}
