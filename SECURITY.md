# Security Policy

CloudFiles is a privacy-focused, device-encrypted file manager backed by your own Telegram account or local storage.

## Reporting a Vulnerability

Please report security issues privately through GitHub Security Advisories on the `rahilanw4r/cloudfiles` repository rather than opening a public issue.

## Scope

In scope:
- Cryptographic construction, nonce handling, and HKDF key derivation.
- Plaintext leakage into Telegram captions, logs, or uncleaned temporary files.
- Path traversal in import, export, archive extraction, or local storage gateways.
- Authentication bypass in the loopback HTTP range streaming server.
- Cross-vault isolation between different recovery phrases on one device.
- Dependency vulnerabilities affecting shipped Android builds.

## Security & Privacy Guarantees

- **No CloudFiles servers**: We operate no cloud storage backend, authentication server, analytics, or crash-reporting SDK.
- **No silent startup network calls**: Update checks are manual-only from Settings.
- **Device-side encryption**: Files, names, folders, thumbnails, and metadata logs are encrypted with XChaCha20-Poly1305 before upload.
- **No Android backup**: `android:allowBackup="false"` and explicit backup/data-extraction exclusion rules prevent keys and local indexes from leaving the device.
- **Scoped outbound sharing**: Sharing or opening a file in another app temporarily decrypts it into app-private `cloudfiles-tmp` only after an explicit warning dialog; the folder is swept before the next share and on startup.

## Known Limitations

- CloudFiles has **not** yet undergone an independent third-party security audit.
- App Lock is optional and off by default; when enabled it gates the UI with Android device credentials or biometrics and optional screenshot blocking (`FLAG_SECURE`).
- Telegram-backed storage relies on Telegram's infrastructure, account access, and API terms. Keep independent backups of critical files.
