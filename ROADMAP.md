# DEEN roadmap status

Last reviewed: 11 December 2026 (Firebase app initialization, authentication and Firestore Community integration)

This document distinguishes features that are present in the code from features that still need device validation, external service setup, or additional content licensing.

## Islamic home

| Feature | Status | Notes |
|---|---|---|
| Premium Islamic home UI | Implemented | Dark emerald/teal theme with gold accents. |
| Digital clock | Implemented | Live clock card. |
| Android home-screen clock/prayer widgets | Implemented in code | Must be installed and tested on a physical Android launcher. |
| Prayer times | Implemented in code | Location and manual city options, Hanafi Asr setting and cached service data. Verify GPS permissions, timezone and calculations on-device. |
| Prayer alarms | Implemented in code | Scheduling and notification flow; physical-device and reboot/battery tests remain. |
| Personal alarms | Implemented in code; device validation pending | Add/edit/delete, repeat days, full-screen intent request, ringing screen, 5-minute snooze and dismiss actions. Android lock-screen display and notification actions require physical-device verification. |
| Tasbih | Implemented | Counter, target and progress saved locally. |
| Qibla | Implemented in code; device test pending | GPS/manual coordinates, live device heading, WMM2025 true-north correction, sensor availability and calibration guidance. Verify on the target phone; browsers need HTTPS and motion-sensor support. |
| Islamic calendar | Implemented in code | Hijri month data is cached; local moon-sighting may differ. |
| Six Kalimas, Ayatul Kursi and Durood-e-Ibrahimi | Text included | Continue source/pronunciation review. Darood audio auto-play on app launch is not yet implemented; a verified recording/source is required. |

## Quran

| Feature | Status | Notes |
|---|---|---|
| Arabic, Urdu and English reading | Implemented | Current translation labels and source information appear in the reader. |
| Zoom, copy ayah, bookmarks and last-read position | Implemented | Stored locally on the device. |
| Offline Quran text | Implemented in code | Complete Arabic, Urdu and English Surah cache now uses Hive/IndexedDB rather than the small SharedPreferences/localStorage quota; previous SharedPreferences cache is migrated once. Download complete text/translations before going offline. Device/browser storage quota still applies. |
| Offline ayah audio download | Implemented in code | Downloaded ayah files are stored on-device. |
| Background audio and Android media controls | Implemented in code | Shared audio service merged; real Android lock-screen, notification and battery behaviour still needs device testing. |
| Continuous full-Surah/playlist playback | Implemented in code | Selecting an ayah builds a playlist from that ayah to the end of the current Surah; verify next-ayah transitions and background playback on a physical Android device. |

## Other Islamic pages

| Feature | Status | Notes |
|---|---|---|
| Duas & Azkar | Expanded | Search by title, meaning, transliteration or Quran reference; save favourites locally; copy Arabic and meaning. Ten Quranic selections now include verse references. Continue review of transliteration and translations. |
| Janazah adult method and duas | Implemented in code | Hanafi procedure, full adult duas and links to hadith/fiqh sources. |
| Janazah child duas | Implemented in code | Boy/girl forms included and labelled as Hanafi fiqh wording, not misrepresented as a direct Prophetic hadith. |
| Janazah visual step guide | Implemented as a non-figurative four-stage visual summary | It summarizes the takbeer sequence; detailed Hanafi instructions and duas remain in text. It is not a depiction of body positions. |
| Deen ka Khazana | In-app reading and whole-book offline download implemented | Bukhari and Muslim chapters are fetched in-app in Arabic, Urdu and English; download-all progress and chapter cache are available. The chapter/catalog cache uses Hive/IndexedDB with one-time migration from SharedPreferences. Whole-book downloads resume by skipping chapters already cached; the reader restores the last visible Hadith position when reopening a chapter. Catalog and language-edition responses are checked for missing data before being cached. The upstream API does not identify the Urdu translator in its metadata; scholarly text/edition proofreading and final attribution review remain required. |

## Personal Files

| Feature | Status | Notes |
|---|---|---|
| Add, search, rename, share and delete files | Implemented | Files are stored as binary data in Hive local storage (native local files; browser IndexedDB on web). |
| Folders and move-between-folders | Implemented | Folder names are saved locally. |
| Image preview | Implemented | In-app image preview. |
| PDF preview | Implemented | In-app PDF viewer merged. |
| Storage limits | Improved | Removed the old 350 KB per-file and 1 MB total caps; current per-file guard is 100 MB. Actual available device/browser storage quota still applies. |
| Manual export and restore | Implemented in code | Password-protected JSON backup uses PBKDF2-HMAC-SHA256 and AES-256-GCM. Restore validates each file (up to 100 MB), stages imported files before replacing the library, and still accepts legacy unencrypted v1 backups. Passwords cannot be recovered. Physical Android and web restore tests remain. |
| Encrypted file storage | Implemented in code; migration validation pending | Hive AES-256 encryption with a random key stored through platform secure storage. Existing unencrypted Hive v2 entries are migrated into the encrypted v3 box; verify on Android and web before relying on it for sensitive documents. |
| Document scanning | Multi-page PDF with manual crop implemented in code | Capture up to 30 camera pages, manually adjust the crop box and rotate/position pages, then save one A4 PDF in encrypted local storage. Automatic edge detection (auto-detect page corners) is not included. Android camera/crop UI and web camera/crop flow still need physical browser/device testing. |
| Firebase backup and account sync | Not included | Personal Files intentionally remain on-device in encrypted local storage; no cloud backup or file upload is planned at this stage. |

## Islamic Community

| Feature | Status | Notes |
|---|---|---|
| Account sign-in | Implemented in code | Firebase Authentication email/password and Google provider entry point; verify sign-in on Android and web with the configured Firebase providers. |
| Shared text posts, likes and comments | Implemented in code; live validation pending | CommunityPage reads/writes Firestore posts, likes and comments for signed-in users. Verify cross-account visibility and deployed Firestore rules before production use. |
| User profiles and account controls | Implemented in code; live validation pending | A profile document is created in Firestore after sign-in/registration; Settings shows accurate storage/privacy details and provides sign-out. Profile editing remains future work. |
| Post reporting and Firestore security rules | Reporting UI implemented; rules deployment/verification pending | Users can report another member's post with a reason. Rules validate report ownership, target post existence and prevent self-reporting; moderator-only report access is defined. Deploy and test rules in Firebase Console before production. |
| Image/video uploads | Deferred | Cloudinary will be configured later from the user's laptop. Keep media upload disabled until an unsigned preset with format/size restrictions and server-side abuse controls are reviewed. Firebase Storage is not used on the free Spark plan. |
| Reels and live streaming | Future scope | Requires additional media infrastructure, moderation, bandwidth planning and safety controls. |

## Firebase, deployment and release

- Firebase Android and Web app configuration files are present in the repository, and Firebase is initialized in `main()` using the generated platform options.
- Firebase Authentication and Cloud Firestore packages are connected in Dart. Email/password registration/sign-in and a Google provider sign-in entry point are present; verify both on real Android and web sessions.
- Community text posts, likes, comments and profile creation use Firestore. Firestore rules are present in the repository; deployment and live permission tests still need confirmation.
- Firebase Storage is intentionally not used. The project remains on the Firebase Spark plan; Community media uploads are deferred to Cloudinary setup later.
- Personal Files remain on-device in encrypted local storage; no personal-file cloud sync or backup is planned at this stage.
- GitHub Actions currently runs verification only: dependency install, analysis, tests and Web release build. Firebase Hosting deployment is intentionally manual and is not part of CI.
- GitHub Actions run 48498807470 completed successfully after the Hadith cache and reader updates (analysis, tests and Web release build). Personal-alarm fallback and saved-record validation changes are now in later commits; their newest Actions runs are still in progress and must pass before those changes are called verified. This does not replace physical Android testing. Firebase deployment remains manual.
- Android release APK/AAB is planned through Codemagic after the remaining app work and physical-device tests; do not use a terminal release build as the final release process.

## Current delivery gate (11 December 2026; widget tests passed locally, web release build pending)

- Multi-page scanner, manual cropper and encrypted PDF save are present in the app code. Automatic edge detection is not implemented.
- Community has been migrated in code from local-only posts to Firebase Authentication + Firestore shared text posts, likes, comments and author-owned post management. Live cross-user and security-rule validation is still required.
- Qibla now includes a live sensor compass with an offline WMM2025 true-north correction and a calculated-bearing fallback. Sensor accuracy and calibration still require a physical-phone check.
- Qibla bearing math has dedicated tests for Lahore coordinates and invalid inputs.
- Personal Files backup descriptions now correctly state that exports are password-protected with AES-256-GCM; the user-selected password is unrecoverable if lost.
- README and privacy copy have been aligned with actual local-only Community and backup behaviour.
- GitHub Actions run 48491320963 completed successfully after the dua search/favourites changes: dependency install, analysis, tests and Web release build all passed. GitHub Actions performs verification only; Firebase Hosting deployment remains manual by design.
- Copy controls are now available on the Quranic dua cards, six Kalimas, Ayatul Kursi and Durood text cards. Duas page now also has local favourites and text/reference search.
- Cloudinary account is created on the Free plan (cloud name `scmzhht9`); upload preset has not yet been created. Community image/video upload remains deferred until the user can configure Cloudinary from a laptop. Never request or store the API Secret in Flutter.
- Manual device checks remain required for camera permissions/cropping, encryption key migration, backup/restore, alarm notifications, home-screen widgets, live Qibla sensor calibration and background Quran playback.
- Hadith whole-book cache has been moved from SharedPreferences into Hive/IndexedDB; existing catalog and chapter entries migrate once and are removed from the legacy store only after Hive flush succeeds. Offline whole-book downloads now resume by skipping cached chapters, and the reader saves/restores the last visible Hadith position. Catalog and all three language editions are validated before new cache entries are accepted.
- Personal alarm scheduling now preserves the notification payload when exact-alarm scheduling falls back to inexact scheduling, so the ringing/snooze/dismiss flow can still identify the alarm. Saved alarm records are validated and malformed entries are skipped without discarding other valid alarms. Unit tests cover valid times, weekday normalization and invalid records.
- Janazah visual test now checks repeated stage labels safely; a separate Hadith catalog metadata test covers section labels and hadith-number ranges.

## Next development order

1. Finish code-level review of Community profile, report and moderation flows; deploy Firestore rules and verify two-account, cross-device text posts, likes and comments.
2. Configure Cloudinary upload preset from a laptop later; then implement and test Community image/video upload with strict file type/size controls. Do not enable Firebase Storage or move Personal Files to cloud.
3. Run `flutter build web --release` after the latest passing widget tests and fix any remaining build errors.
4. Perform physical Android validation for prayer alarms, personal alarm full-screen/snooze/dismiss actions, home widgets, Qibla sensor, Quran background playback, encrypted local storage, scanner and backup/restore.
5. Continue scholarly/source and pronunciation review for Duas, Kalimas, Janazah and prayer guidance; confirm hadith edition and Urdu translation attribution.
6. Complete Codemagic signing and final release validation.
