# CloudFiles

**Your files, encrypted on your device and stored in your own private Telegram channel.**

CloudFiles combines the simplicity and familiarity of a modern Android file manager with personal cloud storage backed by your own Telegram account — no CloudFiles-operated storage servers, no subscriptions, no analytics, and no ads.

## Key features

- **Device-side encryption**: Every file, filename, folder structure, thumbnail, and metadata log is encrypted locally with **XChaCha20-Poly1305** before upload.
- **24-word recovery phrase**: Keys are derived via **HKDF-SHA256** from a BIP-39 24-word recovery phrase so you stay in control of your data and can restore it on another device.
- **Telegram-powered personal storage**: Uses your own Telegram account and a private channel (`CloudFiles Storage`) via TDLib — or works locally on-device.
- **Built-in viewers & playback**:
  - Photo viewer with swipe, zoom, filmstrip, rotation, and details sheet.
  - Video & audio player via Android Media3 (ExoPlayer 1.8.1) streaming over a private loopback range server with speed control, subtitles/tracks, PiP, background playback, and brightness/volume gestures.
  - Continuous PDF reader (`pdfrx`/PDFium) with search, outline, text selection, and night mode.
  - Previews for Office/OpenDocument/text/code files and ZIP archive browsing, extraction, and creation.
  - Optional on-device OCR (ML Kit) with encrypted tags.
- **Familiar file manager experience**: Categories, recent files, folders, FTS5 search, favorites, hidden items, sorting, filtering, selection batch actions, sharing, Trash with Undo, storage dashboard, and folder rewind.
- **Privacy by default**:
  - Zero analytics, telemetry, or crash-reporting SDKs.
  - Zero silent startup update checks (update checks are manual-only in Settings).
  - Android cloud backup and device transfer are disabled (`android:allowBackup="false"`).
  - Optional App Lock (PIN/pattern/password/biometrics) and screenshot blocking.

## Important limitations (honest disclosure)

CloudFiles does **not** advertise "unlimited storage." Because storage uses your own Telegram account:

- **File-size & part limits**: Telegram enforces per-file limits (approximately 2 GB for standard accounts, ~4 GB for Premium accounts). Large files are split into encrypted parts below those limits.
- **Rate limits**: Telegram enforces `FLOOD_WAIT` throttling on heavy upload/download activity.
- **Account & Terms risk**: CloudFiles is not affiliated with or endorsed by Telegram. See `docs/TELEGRAM_CONSTRAINTS.md` and `docs/adr/ADR-005-telegram-terms-risk.md`.
- **Backup your recovery phrase**: Nobody can reset a lost 24-word phrase. Keep extra copies of irreplaceable files.
- **Pre-release status**: CloudFiles has not yet undergone an independent third-party security audit.

## Architecture

```mermaid
flowchart LR
  UI[CloudFiles Flutter UI] --> DB[(SQLCipher Local Index)]
  UI --> Service[VaultService]
  Service --> Crypto[XChaCha20-Poly1305 / libsodium]
  Service --> Local[Local Encrypted Cache]
  Service --> TG[(Private Telegram Channel via TDLib)]
  Service --> Stream[Loopback Range Server]
  Stream --> Player[Media3 / Photo / PDF / Doc Viewers]
```

- **App package**: `com.bootscreen.cloudfiles` (`cloudfiles` in Dart)
- **Method channels**: `cloudfiles/*`
- **Local temp directory**: `cloudfiles-tmp` (swept before next share and on startup)
- **Build-time Telegram credentials** (never commit real secrets):
  - `--dart-define=CLOUDFILES_TELEGRAM_API_ID=<id>`
  - `--dart-define=CLOUDFILES_TELEGRAM_API_HASH=<hash>`

## Development

```bash
cd app
flutter pub get
flutter gen-l10n
flutter analyze
flutter test --concurrency=1
flutter build apk --debug
```

Recovery CLI:

```bash
cd tool/cloudfiles_cli
dart pub get
dart analyze
dart test
```

## License & Attribution

CloudFiles is released under the [MIT License](LICENSE). It builds upon the open-source engineering foundation of [Orbit](https://github.com/SachinD6/orbit) by SachinD6. See [ATTRIBUTION.md](ATTRIBUTION.md) for details on what was reused and what CloudFiles changed.
