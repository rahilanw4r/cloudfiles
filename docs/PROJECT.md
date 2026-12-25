# CloudFiles project reference

Written against version 0.4.0+10 (commit 6aab7d7). Status below comes from reading the
code. Nothing was built or run while writing it.

## 1. Purpose and vision
A file manager that feels like a normal Android one, with a personal cloud the user
already owns: their Telegram account. Everything is encrypted on the phone first.
The product should feel calm, small and carefully made. Privacy claims are factual.

**For:** Android users who want private backup without a subscription.

**Non-goals:** our own servers or accounts, social features, ads, analytics,
"unlimited storage" marketing, plaintext uploads.

## 2. Requirements
- Android 8.0 (API 26) or newer. ABIs: arm64-v8a and x86_64.
- Offline use works with a local vault. Telegram is optional.
- Telegram sign-in: phone, code, optional two-step password. Builds without bundled API
  credentials ask the user for their own API ID and hash.
- Recovery: a 24-word BIP-39 phrase restores the vault. Nobody can reset it.
- Languages: English, Spanish, Hindi.
- Accessibility: 4.5:1 contrast, 200% text, reduced motion, 48dp touch targets.
- Telegram limits and terms apply (`TELEGRAM_CONSTRAINTS.md`). Handle FLOOD_WAIT.

## 3. Features (present in code)
| Area | What exists |
| --- | --- |
| Onboarding | Create vault with 24-word recovery phrase backup & 3-word confirmation, restore from phrase, Telegram sign-in and discovery |
| Library | Category rows, Favorites, Safe folder, folders and files, sort, filter, list/grid |
| Add | Multi-select picker from Library, folders, Recent, categories, Safe folder; camera folder import; Android share-in |
| Organize | New folder, rename, batch rename, move, copy, tags, favorite, hide |
| Find | FTS5 search of names, plus OCR text and tags |
| History | Trash with undo, node history, folder rewind |
| Viewers | Images, video/audio (Media3), PDF, Office/OpenDocument/text/code, ZIP browse/extract/create |
| Transfers | Persistent queue, pause, resume, retry, prioritize, cancel, foreground service, Wi-Fi/charging rules |
| Safety | App lock, screenshot blocking, Vault check, optional parity channel (Resilient mode) |
| Other | Storage screen, export decrypted, manual GitHub update check, recovery CLI |

## 4. Known gaps (fix in this order)
1. ~~**Recovery phrase is never shown when a vault is created.**~~ **Resolved:** Both local and Telegram vault creation keep the generated key in memory only, show the 24-word phrase with `FLAG_SECURE` and a clipboard warning dialog, and only write the master key and backend settings after 3 words are confirmed via `pickConfirmationWords` / `confirmWords`. Back discards and zeroes the key.
2. **Safe folder is only a hidden flag.** `HiddenItemsScreen` uses `HiddenStore`: no unlock,
   no separate key. Favorites does not filter hidden items. Either add real protection
   or rename it "Hidden".
3. **UI still uses orange** in `ui/tokens.dart` (including viewer colors). Target is
   monochrome, see `DESIGN_SYSTEM.md`.
4. **Settings grouping** needs the order in `DESIGN_SYSTEM.md`.
5. **Hardcoded English** ("Add", "Safe folder", "Vault check", "Privacy & encryption",
   permission sheet, add-file toasts).
6. **Leftover old UI:** unused bento cards with a "coming soon" Safe folder in
   `library_screen.dart`, gradients and `liquid_glass.dart`, per-category colors in
   `ui/format.dart`.
7. ~~**Dynamic color default disagrees:**~~ **Resolved:** Both `DynamicColorStore` and `settings_screen.dart` now default to `false`.
8. ~~**Release workflow** signs with a temporary random key if secrets are unset.~~ **Resolved:** `.github/workflows/release.yml` now fails loudly if any of the four Android signing secrets are missing.
9. ~~**No test CI.**~~ **Resolved:** Added `.github/workflows/ci.yml` running `flutter analyze`, `flutter test --concurrency=1`, `flutter build apk --debug`, and recovery CLI `dart analyze` + `dart test` on PRs and pushes to `main`.
10. **x86_64:** `libtdjson.so` is committed for arm64 release only, so Telegram on an
    x86_64 release build is unlikely to work.

11. **Favorites has no Add button**, although `pickAndAddFiles` supports `favorite: true`.
12. **Debug builds from a fresh clone have no `libtdjson.so`** (only the release arm64
    copy is committed), so Telegram needs the library supplied for debug.

Unproven on real devices (see `ROADMAP.md`): multi-GB resume after process kill,
FLOOD_WAIT recovery, second-device restore, parity repair, PiP, app lock on Android 13+.
No independent security audit. `SECURITY_AUDIT.md` is internal and partly outdated.

## 5. Architecture
    UI (Flutter, Riverpod)
      -> VaultService
           -> core_crypto (XChaCha20-Poly1305, libsodium)
           -> Drift + SQLCipher index (schema 6)
           -> TransferQueue
           -> TelegramGateway: LocalGateway | TdlibGateway (TDLib JSON FFI)
           -> Loopback range server -> Media3 / viewers

- Keys: 32-byte master key, shown as 24 words; HKDF-SHA256 derives purpose keys.
- Content: 256 KiB plaintext blocks, 16 blocks per part by default.
- Sync: encrypted operation log plus snapshots; hybrid logical clock, last write wins.
- Boot: `main.dart` reads the key, opens `VaultEnvironment`, shows onboarding or `AppShell`.
- Native: `app/android/app/src/main/kotlin/com/bootscreen/cloudfiles/`.
- Details: `DATA_FORMAT.md`, `AGENT_GUIDE.md`, `adr/`.

## 6. Technology decision
**Keep Flutter with Kotlin bridges.**

| Option | Verdict |
| --- | --- |
| Flutter (current) | Working app, large test suite, shared Dart crypto with the recovery CLI, full control of a custom minimal UI |
| Kotlin + Jetpack Compose | Best native feel and platform integration, and the choice for a new Android-only app. Here it means rewriting crypto, sync, TDLib, viewers and tests with real risk to existing vaults |
| React Native or web wrapper | No advantage for FFI, streaming or polish |

The current UI problems are design problems, which a rewrite would not solve.
Revisit only if measured jank or a platform feature Flutter cannot reach appears.

Stack: Flutter 3.50.0, Dart, Riverpod, Drift/SQLCipher, libsodium, TDLib, Media3 1.8.1,
pdfrx, ML Kit. AGP 9.1.1, Gradle 9.3.1, Kotlin 2.4.10, compileSdk 36, minSdk 26.

## 7. Build and release
Telegram credentials are build-time only:
`--dart-define=CLOUDFILES_TELEGRAM_API_ID=... --dart-define=CLOUDFILES_TELEGRAM_API_HASH=...`
Release needs `app/android/key.properties` (`RELEASE.md`). Tag `v*` runs the release.

## 8. Keeping this current
When behavior changes, update sections 3 and 4 in the same commit.
