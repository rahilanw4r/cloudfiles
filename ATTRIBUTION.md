# Attribution

CloudFiles is built on top of the open-source engineering foundation of [Orbit](https://github.com/SachinD6/orbit) (v0.31.1), licensed under the MIT License by **SachinD6**.

## What is reused from Orbit (MIT License)

- End-to-end encryption primitives (`app/lib/core_crypto/` — XChaCha20-Poly1305 AEAD, libsodium native backend, HMAC-SHA256 dedup hashing).
- Key derivation & 24-word BIP-39 recovery phrase (`app/lib/vault/recovery_phrase.dart`, `app/lib/vault/secret_store.dart`).
- Encrypted metadata log, snapshot compaction, and op-log reducer (`app/lib/core_sync/`, `app/lib/vault/metadata_sync.dart`).
- Drift + SQLCipher encrypted local database schema and migrations (`app/lib/db/`).
- Streaming upload/download transfer engine, part envelopes, foreground service, and Reed-Solomon parity (`app/lib/core_transfer/`, `app/lib/transfers/`, `app/lib/vault/parity.dart`).
- TDLib JSON FFI gateway and authentication state machine (`app/lib/telegram_gateway/`).
- Loopback encrypted HTTP range streaming server (`app/lib/streaming_server/`).
- Built-in viewers and native Android bridges (Media3 ExoPlayer 1.8.1, `pdfrx`/PDFium, Office/text/ZIP previews, ML Kit on-device OCR, App Lock, Thumbnail & Document Picker bridges).
- Core file manager screens and localization infrastructure (English, Spanish, Hindi).

## What CloudFiles changed and added

- **Independent product identity & package architecture**:
  - New Dart package name (`cloudfiles`), Android `applicationId` and `namespace` (`com.bootscreen.cloudfiles`), Kotlin package hierarchy (`com.bootscreen.cloudfiles`), and renamed Android components (`CloudFilesMedia3Bridge`, `CloudFilesPlaybackService`, `CloudFilesFileProviders`).
  - Renamed platform method channels to `cloudfiles/*` and temporary share directory to `cloudfiles-tmp`.
  - Renamed default Telegram storage channel titles to `CloudFiles Storage` and `CloudFiles Parity`.
  - Renamed build-time credential environment variables to `CLOUDFILES_TELEGRAM_API_ID` and `CLOUDFILES_TELEGRAM_API_HASH`.
  - Renamed bundled font family declaration to `CloudFilesSans`.
  - Renamed recovery CLI tool to `tool/cloudfiles_cli` (`cloudfiles_recover`).
- **Original branding, icon & design system**:
  - Original CloudFiles app icon (rounded white cloud with layered teal/aqua folder tabs) generated across all Android mipmap and adaptive foreground densities plus bundled `assets/img/logo.png`.
  - New CloudFiles calm teal-cyan Material 3-inspired light (`#0B6B7A` on `#F5F8FA`) and dark (`#6AD1E0` on `#0B0F14`) palettes with WCAG AA contrast targets.
- **Privacy & control improvements**:
  - Disabled Orbit's unconditional silent startup update check to GitHub; update checks in CloudFiles are now manual-only and point to `rahilanw4r/cloudfiles` with `User-Agent: CloudFiles`.
  - Removed Orbit's website, release history, and Orbit-branded screenshots.
- **Documentation & governance**:
  - Rewrote `README.md`, `ROADMAP.md`, `SECURITY.md`, and `ATTRIBUTION.md` specifically for CloudFiles, including honest disclosure of Telegram's practical storage, file-size, and rate limits.
