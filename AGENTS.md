# CloudFiles: rules for coding agents

CloudFiles is a minimal, private Android file manager that stores encrypted files on the
phone or in the user's own private Telegram channel. Flutter UI, Kotlin bridges.

## Read before working
1. `docs/PROJECT.md`: vision, features, real status, architecture, stack, backlog.
2. `docs/DESIGN_SYSTEM.md`: before any UI, copy or motion change.
3. `docs/AGENT_GUIDE.md`: subsystem map, recipes, debugging.
4. `docs/DATA_FORMAT.md` and `docs/adr/`: before crypto, schema or gateway changes.

If docs and code disagree, the code is what happens today. Say so and fix the doc.

## Invariants
- Encrypt on device before anything is stored remotely. No plaintext names in captions.
- Never log or commit keys, phrases, Telegram credentials, tokens or keystores.
- No CloudFiles server, analytics, ads or crash SDK. No new network destination without asking.
- Existing vaults stay readable: schema and format changes need migration, tests and docs.
- `android:allowBackup` stays false. Loopback server stays on 127.0.0.1 with a session token.
- Release builds never fall back to the debug key.
- Never claim a protection the code does not implement.

## Commands (from `app/`)
    flutter pub get
    flutter gen-l10n
    flutter analyze
    flutter test --concurrency=1
    flutter build apk --debug
CI uses Flutter 3.50.0 and Java 21. Recovery CLI, from `tool/cloudfiles_cli/`:
`dart pub get && dart analyze && dart test`.

## How to work
- State a short plan before a change that touches several files.
- Small, focused changes. No drive-by refactors or new dependencies without a reason.
- Use `ui/tokens.dart` and shared components. No literal colors in screens.
- Every user-facing string goes in `app_en.arb`, `app_es.arb` and `app_hi.arb`.
- Ask before changing crypto, data format, key handling or anything destructive.
- Finish by saying what you ran, what passed, and what you could not verify on a device.
