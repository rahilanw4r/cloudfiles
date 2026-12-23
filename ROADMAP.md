# CloudFiles Roadmap

## Phase 1 — Foundation & Independent Identity (Current)

- [x] Thorough audit of the Orbit v0.31.1 reference architecture, crypto, TDLib gateway, SQLCipher schema, viewers, and UI.
- [x] Independent package identity (`com.bootscreen.cloudfiles`, `cloudfiles` Dart package, `cloudfiles/*` method channels, `cloudfiles-tmp`).
- [x] Custom CloudFiles app icon generated for all Android mipmap and adaptive foreground densities plus in-app logo.
- [x] Fresh CloudFiles calm teal-cyan Material 3-inspired light and dark color palette (`#0B6B7A` / `#6AD1E0`).
- [x] Privacy hardening: removed silent startup update checks to GitHub; manual checks only pointing to `rahilanw4r/cloudfiles`.
- [x] Renamed default Telegram channels (`CloudFiles Storage`, `CloudFiles Parity`) and build-time credential defines (`CLOUDFILES_TELEGRAM_API_*`).
- [x] MIT license preservation, `ATTRIBUTION.md`, `README.md`, and `SECURITY.md`.

## Phase 2 — Google Files-Inspired UX Refinement

- [ ] Redesign home screen layout with a cleaner "Browse / Recent / Settings" flow and quick-access category grid inspired by modern Android file managers (without copying third-party branding).
- [ ] Add dedicated **Local Storage & Cache Manager** screen showing encrypted cache size, offline pinned files, temp file sweep, and cache budget slider.
- [ ] Add an opt-in **Background Auto-Check for Updates** toggle in Settings (default off).
- [ ] Improve onboarding copy to clearly explain Telegram's practical file-size limits, FloodWait behavior, and recovery phrase best practices.
- [ ] Add live Telegram upload/download speed and ETA indicators inside the Transfers overlay.

## Phase 3 — Reliability & Real-Device Verification

- [ ] Verify multi-GB chunked upload and resume after process kill on physical arm64 Android hardware.
- [ ] Verify `FLOOD_WAIT` backoff and recovery under real Telegram rate limits.
- [ ] Verify second-device restore via 24-word recovery phrase end-to-end.
- [ ] Verify `CloudFiles Parity` channel provisioning, repair, and purge against a live Telegram account.
- [ ] Verify Media3 PiP, background playback notifications, biometric App Lock, and `FLAG_SECURE` on physical Android 13–15 devices.

## Phase 4 — Security & Quality Hardening

- [ ] Expand automated unit/widget tests for CloudFiles theme contrast, package/channel symmetry, and zero-startup-network guarantees.
- [ ] Run the 1M-node benchmark suite on physical arm64 hardware.
- [ ] Prepare for an independent third-party cryptographic and security review.
