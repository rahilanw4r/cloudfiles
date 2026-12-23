# CloudFiles Roadmap

## v0.1.0 — Initial Release (Current)

- [x] Independent Android package identity (`com.bootscreen.cloudfiles`), Dart package (`cloudfiles`), method channels (`cloudfiles/*`), and temp storage (`cloudfiles-tmp`).
- [x] Custom CloudFiles squircle app icon across all Android mipmap and adaptive foreground densities plus in-app logo.
- [x] Light & dark gradient splash screens with CloudFiles logo and `by bootscreen` footer.
- [x] Calm cloud-teal Material 3-inspired light (`#0B6B7A` on `#F5F8FA`) and dark (`#6AD1E0` on `#0B0F14`) palettes clearing WCAG AA contrast.
- [x] Privacy hardening: zero analytics, zero ads, zero silent startup update checks (manual-only in Settings).
- [x] Full device-side XChaCha20-Poly1305 encryption, BIP-39 24-word recovery phrase, SQLCipher index, TDLib Telegram backend, Media3 video/audio streaming, `pdfrx 3.8.2` PDF reader, Office/ZIP previews, and ML Kit OCR.
- [x] Flutter 3.50.0, AGP 9.1.1, Gradle 9.3.1 signed release APK build pipeline.

## v0.2.0 — UX & File Management Polish

- [ ] Redesign home screen layout with a streamlined Browse / Recent / Settings flow and quick-access category grid.
- [ ] Add dedicated **Local Storage & Cache Manager** screen showing encrypted cache size, offline pinned files, temp file sweep, and cache budget controls.
- [ ] Add an opt-in **Auto-Check for Updates** toggle in Settings (default off).
- [ ] Add live Telegram upload/download speed and ETA indicators inside Transfers.

## v0.3.0 — Real-Device Verification & Hardening

- [ ] Verify multi-GB chunked upload and resume after process kill on physical arm64 Android hardware.
- [ ] Verify `FLOOD_WAIT` backoff and recovery under real Telegram rate limits.
- [ ] Verify second-device restore via 24-word recovery phrase end-to-end.
- [ ] Verify `CloudFiles Parity` channel provisioning, repair, and purge against a live Telegram account.
- [ ] Verify Media3 PiP, background playback notifications, biometric App Lock, and `FLAG_SECURE` on Android 13–15 devices.
