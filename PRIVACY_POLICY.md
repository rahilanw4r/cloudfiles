# CloudFiles Privacy Policy

**Last updated:** December 2026  
**Package:** `com.bootscreen.cloudfiles`

CloudFiles is built on a simple principle: **your files belong only to you.**

## 1. End-to-End Device Encryption & Recovery
Every file, filename, folder structure, thumbnail, and metadata log is encrypted on your device using **XChaCha20-Poly1305** before being stored or uploaded. Keys are derived locally from a 32-byte master key (also viewable as a 24-word BIP-39 recovery phrase in **Settings → Security → Recovery phrase**) via **HKDF-SHA256**. By default, **Auto-recover with Telegram** saves a recovery copy of that key in your own Telegram **Saved Messages** chat so signing back in with your Phone + OTP restores your vault automatically; note that when this setting is ON, anyone with full access to your Telegram account (or Telegram itself) could access that recovery key. You can turn it off in **Settings → Security** to use strictly device-key-only recovery (24-word phrase required).

## 2. No CloudFiles Servers, Ads, or Tracking
CloudFiles operates **no** storage servers, user accounts, subscriptions, analytics, telemetry, advertising SDKs, or crash-reporting trackers. We cannot view, scan, share, sell, or reset your data or recovery phrase.

## 3. Your Own Telegram Account
When you connect Telegram, the app communicates directly from your phone to Telegram using TDLib and stores only encrypted ciphertext parts inside a private channel owned by your account. CloudFiles is not affiliated with or endorsed by Telegram. Telegram's own privacy policy, file-size limits, and rate limits apply.

## 4. Files & Media Permissions
Storage and media permissions (`READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`, `READ_MEDIA_AUDIO`, or `READ_EXTERNAL_STORAGE` on Android 8–12) are requested solely so you can browse, select, and back up files from your device. You may decline these permissions and continue using Android's system document picker.

## 5. Local Storage & Disabled Cloud Backup
The local file index is encrypted with **SQLCipher** inside app-private storage. Android cloud backup and device-to-device transfer are explicitly disabled (`android:allowBackup="false"`) so encryption keys and local metadata are never uploaded to backup services.

## 6. Temporary Outbound Sharing
Sharing or opening a file in another app temporarily decrypts a copy into app-private cache only after explicit confirmation. Those temporary copies are cleared before the next share and automatically on app startup.

## 7. Your Control & Recovery Phrase
You hold sole control over your 24-word recovery phrase. Nobody can recover encrypted data if both your device and recovery phrase are lost. You can erase local keys and data anytime via **Start over** or by uninstalling CloudFiles.

## 8. No Silent Startup Network Calls
CloudFiles does not contact update servers automatically on startup. Network connections occur only when you use Telegram or manually check for updates in **Settings**.
