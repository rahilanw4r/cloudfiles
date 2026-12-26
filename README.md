<p>
  <img src="app/android/app/src/main/res/drawable-xxxhdpi/splash_logo.png" width="88" height="88" alt="CloudFiles app icon" />
</p>

# CloudFiles

**Your files, encrypted on your device and stored in your own private Telegram channel.**

CloudFiles is an open-source, privacy-first Android file manager that gives you personal cloud storage using your own Telegram account — with **no CloudFiles servers, no subscriptions, no ads, and no analytics**.

Every file, filename, folder structure, thumbnail, and metadata log is encrypted on your phone with **XChaCha20-Poly1305** *before* it ever touches Telegram.

> **Version:** `0.15.2+23` &nbsp;|&nbsp; **Platform:** Android 8.0+ (arm64-v8a / x86_64) &nbsp;|&nbsp; **License:** [MIT](LICENSE)

---

## Why CloudFiles?

Most "free cloud" apps trade your privacy, throttle your downloads, or lock you into a proprietary server. CloudFiles takes a different approach:

- **Zero-knowledge by construction:** Encryption happens locally using `libsodium` (**XChaCha20-Poly1305** per 256 KiB block) with keys derived from your **24-word BIP-39 recovery phrase** via **HKDF-SHA256**. Nobody — not us, not Telegram — can read your files or filenames.
- **No middleman servers:** CloudFiles operates **zero** storage backends, user accounts, trackers, or crash SDKs. Your phone talks directly to Telegram via **TDLib**.
- **Built like a real file manager:** Categories, Recent, folders, FTS5 search, Favorites, Hidden items, multi-select batch actions (move, copy, rename, share, compress, delete), Trash with Undo, sorting, filtering, storage dashboard, per-file History, and folder rewind.
- **Built-in private viewers:**
  - **Photos:** Swipe, pinch zoom, filmstrip, rotation, and details sheet.
  - **Video & audio:** Android Media3 (ExoPlayer 1.8.1) streaming directly over a private `127.0.0.1` loopback range server — only the blocks you need are downloaded and decrypted. Includes speed control, subtitles/audio tracks, PiP, background playback, brightness/volume gestures, and resume position.
  - **PDFs:** Continuous scroll (`pdfrx`/PDFium), search, outline, text selection, links, password prompt, and night mode.
  - **Documents & archives:** Previews for Office/OpenDocument/text/code/RTF/EPUB, plus ZIP browsing, extraction, and creation.
  - **Optional on-device OCR:** ML Kit (Latin script) runs 100% offline; recognized text and tags stay inside your encrypted database.
- **Resilient transfers:** Persistent upload/download queue with pause, resume, retry, prioritize, cancel, foreground service, and Wi-Fi / charging rules.
- **Offline recovery:** Includes a standalone [Recovery CLI](tool/cloudfiles_cli/README.md) (`cloudfiles-recover`) to decrypt local gateway vaults without the Android app.

---

## Where your data goes

CloudFiles has **no CloudFiles-operated servers**. Here is every single place data ever lives or travels:

| Data | Where it goes | Encrypted? |
| --- | --- | --- |
| **Files & folders** | Your own private Telegram channel (no username) — or local app storage in local mode | **Yes** — XChaCha20-Poly1305 per 256 KiB block, wrapped per-file keys |
| **Captions & metadata** | Encrypted `o1:` envelope headers + append-only encrypted operation log & snapshots in your private channel | **Yes** — zero plaintext filenames or folder names |
| **Local file index** | App-private SQLCipher database on your phone | **Yes** — raw HKDF-derived 256-bit key |
| **Thumbnail cache** | App-private encrypted cache on your phone | **Yes** — derived `thumb` key with per-node AAD |
| **24-word recovery key** | Android keystore-backed secure storage on your phone | **Yes** — excluded from Android backup & device transfer |
| **Streaming playback** | In-memory loopback server on `127.0.0.1` with a random port and 256-bit per-session token | Decrypted in memory only — never written to a disk cache |
| **Outbound Share / Open with** | App-private `cloudfiles-tmp` folder (only after an explicit warning dialog) | **Temporary plaintext** — swept before the next share and on app startup |
| **App updates** | GitHub Releases (`api.github.com`) **only when you manually tap Check for updates** in Settings | HTTPS only, SHA-256 verified before install; **zero startup network calls** |
| **Analytics / ads / telemetry** | **Nowhere.** None exist in the codebase. | N/A |

Android cloud backup and device-to-device transfer are explicitly disabled (`android:allowBackup="false"` plus strict `backup_rules.xml` and `data_extraction_rules.xml`), so keys, indexes, and staging files never leak to Google Drive or device migration tools.

---

## How safe is your data?

### Cryptographic design
- **Master key:** 32 random bytes generated on device, encoded as a **24-word BIP-39 recovery phrase**. During setup you confirm 3 random words before keys are saved.
- **Purpose-separated keys:** Derived via **HKDF-SHA256** (`deriveCloudFilesKey`) with distinct domain labels: `metadata`, `snapshot`, `filewrap`, `dedup`, `vaultid`, `thumb`, and `database`.
- **Authenticated encryption:** Every block uses **XChaCha20-Poly1305** with an HMAC-SHA256 derived per-block nonce and associated data binding format version, block index, total blocks, final flag, and plaintext length.
- **Empty-file & truncation protection:** Empty files are stored as one sole final empty block; non-final empty blocks are rejected.
- **Per-file keys:** Every file version and small-file bundle gets a fresh 32-byte content key wrapped with the `filewrap` key.
- **Local index:** **SQLCipher** (WAL mode, schema v6) with a `PRAGMA cipher_version` check to prevent silent fallback to plaintext SQLite.
- **Optional App Lock:** Protect the UI with your device PIN, pattern, password, or biometric plus auto-lock timeout and optional screenshot blocking (`FLAG_SECURE`).

See [docs/DATA_FORMAT.md](docs/DATA_FORMAT.md) for the exact specification.

### Honest known limitations
We never claim protections the code does not implement:

- **No independent third-party audit yet:** [docs/SECURITY_AUDIT.md](docs/SECURITY_AUDIT.md) is an internal static review, not an external audit.
- **Lost phrase = lost data:** Nobody can reset or recover a forgotten 24-word recovery phrase.
- **Hidden / "Safe folder" is not a separate lock:** It currently sets a hidden flag rather than requiring a separate passphrase or key.
- **App Lock is optional and off by default:** While enabled it gates the UI with Android device credentials/biometrics; keys remain in memory until lock/dispose or process exit.
- **Outbound Share/Open with decrypts temporarily:** Handing a file to another app moves plaintext outside CloudFiles's encryption boundary.
- **Device verification status:** Core crypto, streaming, sync, and UI have a large automated test suite, while some real-device scenarios (multi-GB resume after process kill, live `FLOOD_WAIT` recovery, second-device restore, parity repair, PiP) are still tracked for full field verification in [ROADMAP.md](ROADMAP.md).

---

## How safe are your Telegram account and uploads?

- **Direct official library (TDLib):** CloudFiles talks directly from your phone to Telegram using TDLib. Your phone number, login code, and two-step verification password go straight to Telegram — never to us.
- **Private channel with no username:** Files are stored in a private channel (`CloudFiles Storage`) owned by your Telegram account with no public username.
- **Zero plaintext leaked in captions or documents:** Each uploaded part is raw ciphertext carrying only an encrypted `o1:` header with numeric/ID metadata (`vaultId`, `uploadId`, `fileId`, `versionId`, part/block counts). No file names, folder names, MIME titles, or captions ever appear in plaintext.
- **Respects Telegram limits & rate limits:**
  - Telegram enforces per-file limits (~2 GB for standard accounts, ~4 GB for Telegram Premium). CloudFiles splits files into encrypted parts well below those ceilings.
  - Telegram enforces `FLOOD_WAIT` (HTTP 420) throttling on heavy activity. CloudFiles parses the wait duration and backs off instead of hammering Telegram.
  - Uploads are resumable with idempotent `uploadId`s and part verification before finalizing so interrupted uploads don't silently lose data.
  - Optional **Resilient mode** mirrors encrypted parity shards to a second private channel for extra protection against missing parts.
- **Not affiliated with Telegram:** CloudFiles is an independent project. Telegram's Terms of Service, rate limits, and account policies apply. Excessive flooding on any unofficial client can risk temporary or permanent account limits — keep independent backups of irreplaceable files.
- **API credentials:** Official release builds may bundle CloudFiles's Telegram API ID/hash at build time via `--dart-define`. Source builds without bundled credentials ask you to enter your own free `api_id` and `api_hash` from [my.telegram.org](https://my.telegram.org).

See [docs/TELEGRAM_CONSTRAINTS.md](docs/TELEGRAM_CONSTRAINTS.md) and [docs/adr/ADR-005-telegram-terms-risk.md](docs/adr/ADR-005-telegram-terms-risk.md) for full details.

---

## How to use CloudFiles

### 1. Install
Download the latest signed APK from [GitHub Releases](https://github.com/rahilanw4r/cloudfiles/releases/latest) (Android 8.0+, 64-bit). Allow installs from your browser when prompted. See [docs/INSTALL.md](docs/INSTALL.md) for step-by-step instructions and troubleshooting.

### 2. First-time setup
1. Open CloudFiles and tap **Sign in with Telegram** (enter your phone number, Telegram code, and two-step password if enabled).
   - If you compiled from source without bundled API credentials, enter your own `api_id` and `api_hash` from `my.telegram.org`.
2. Choose **Create new vault** (or **Restore existing vault** if you already have a 24-word phrase).
3. **Write down your 24-word recovery phrase on paper** (`FLAG_SECURE` protects this screen) and confirm the 3 requested words. CloudFiles only writes your master key after confirmation.

### 3. Add & organize files
- Tap **Import** (or share files directly into CloudFiles from any Android app) to encrypt and queue uploads.
- Browse by **Categories** (Images, Videos, Audio, Documents, Apps, Other), **Recent**, **Folders**, **Favorites**, **Tags**, or **Search**.
- Long-press any item to move, copy, batch rename, share, compress to ZIP, favorite, hide, or delete to **Trash** (with Undo).
- Track or pause/resume uploads inside **Transfers**.

### 4. View, share, and export
- Tap files to preview them in-app without leaving the encrypted vault.
- Use **Save a copy** to export a decrypted copy to a folder you choose, or **Share / Open with** (after the confirmation warning) to send a file to another app.

### 5. Security & settings
- Enable **Settings > App lock** (PIN/pattern/password/biometrics) and **Block screenshots** (`FLAG_SECURE`).
- Check **Settings > Recovery phrase** anytime to verify your backup.
- Run **Vault check** to inspect file integrity.
- Tap **Settings > App updates > Check for updates** to check GitHub manually (never runs automatically on startup).

### 6. Restore on a new phone
1. Install CloudFiles on the new device.
2. Tap **Restore existing vault**, connect the same Telegram account, and enter your 24-word recovery phrase.
3. CloudFiles replays the encrypted metadata snapshots and operation log from your private channel to rebuild your library.

### 7. Offline recovery CLI
For local-gateway vault backups, use the standalone recovery tool in [tool/cloudfiles_cli/](tool/cloudfiles_cli/README.md):

```bash
cd tool/cloudfiles_cli
dart pub get
dart run bin/cloudfiles_recover.dart \
  --phrase-file /path/to/phrase.txt \
  --data /path/to/support/cloudfiles/<vaultId> \
  --out /path/to/export
```

---

## Architecture

```mermaid
flowchart LR
  UI[CloudFiles Flutter UI] --> DB[(SQLCipher Local Index)]
  UI --> Service[VaultService]
  Service --> Crypto[XChaCha20-Poly1305 / libsodium]
  Service --> Local[Local Encrypted Cache]
  Service --> TG[(Private Telegram Channel via TDLib)]
  Service --> Stream[Loopback Range Server 127.0.0.1]
  Stream --> Player[Media3 / Photo / PDF / Doc Viewers]
```

- **Android package:** `com.bootscreen.cloudfiles`
- **Dart package:** `cloudfiles`
- **Method channels:** `cloudfiles/*`
- **Temp directory:** `cloudfiles-tmp` (swept before next share and on startup)

---

## Build from source

Requires Flutter `3.50.0` and Java `21`.

```bash
cd app
flutter pub get
flutter gen-l10n
flutter analyze
flutter test --concurrency=1
flutter build apk --debug
```

To build with your own Telegram API credentials (never commit real values):

```bash
flutter build apk --release \
  --dart-define=CLOUDFILES_TELEGRAM_API_ID=<id> \
  --dart-define=CLOUDFILES_TELEGRAM_API_HASH=<hash>
```

Release builds require `app/android/key.properties` and **never** fall back to the debug key. See [docs/RELEASE.md](docs/RELEASE.md).

Recovery CLI checks:

```bash
cd tool/cloudfiles_cli
dart pub get
dart analyze
dart test
```

---

## Documentation

| File | Contents |
| --- | --- |
| [docs/INSTALL.md](docs/INSTALL.md) | Step-by-step install, first run, troubleshooting, honest limits |
| [PRIVACY_POLICY.md](PRIVACY_POLICY.md) | Privacy policy |
| [SECURITY.md](SECURITY.md) | Vulnerability reporting, security scope, guarantees, limitations |
| [ROADMAP.md](ROADMAP.md) | Current status and upcoming milestones |
| [docs/DATA_FORMAT.md](docs/DATA_FORMAT.md) | Keys, content blocks, envelopes, SQLCipher schema v6 |
| [docs/TELEGRAM_CONSTRAINTS.md](docs/TELEGRAM_CONSTRAINTS.md) | Verified TDLib limits, `FLOOD_WAIT`, and Terms risks |
| [docs/RELEASE.md](docs/RELEASE.md) | Signing, CI/CD, and release checklist |
| [docs/PROJECT.md](docs/PROJECT.md) | Project reference, architecture, and known gaps |
| [docs/AGENT_GUIDE.md](docs/AGENT_GUIDE.md) | Code map, recipes, and debugging guide |
| [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) | UI, typography, color, and motion guidelines |
| [tool/cloudfiles_cli/README.md](tool/cloudfiles_cli/README.md) | Offline recovery CLI usage |

---

## License

Released under the [MIT License](LICENSE).
