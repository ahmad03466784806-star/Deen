# DEEN — Your Islamic Digital World

DEEN is a Flutter Islamic app with a premium dark emerald, teal and gold interface.

## Main areas

- **Islamic Home:** digital clock, Tasbih, prayer-time dashboard and shortcuts to Islamic tools.
- **Worship & learning:** Quran reader, six Kalimas, Ayatul Kursi, Durood, Duas, Janazah guide, Islamic calendar, Qibla bearing and Zakat estimate.
- **Personal Files:** local document library with folders, search, image/PDF preview, rename, move, share and delete.
- **Document scanner:** capture up to 30 pages, manually crop/rotate each page, and save the combined A4 PDF in the encrypted local library.
- **Community:** local feed with posts, likes, comments and sharing.

## Privacy and storage

- Personal Files are stored on the device in an encrypted Hive database; the encryption key is held in platform secure storage.
- Exported Personal Files backups are password-protected using PBKDF2-HMAC-SHA256 key derivation and AES-256-GCM encryption. The password cannot be recovered.
- Local Community posts, likes and comments are stored on the same device and are not visible to other users.
- Browser storage quotas and device storage availability still apply. Do not rely on any local-only data as a cloud backup.

## Current limitations

- The Community is **not yet a shared social network**: Firebase Authentication, Firestore app integration, Cloud Storage uploads and moderation workflows remain to be connected.
- Qibla includes GPS/manual bearing calculation and a live device-heading compass with WMM2025 true-north correction; compass accuracy and calibration still require testing on the target phone.
- The scanner provides manual crop and rotation; automatic page-edge detection is not implemented. Android and browser camera/crop flows need device testing.
- Prayer times and alarms are implemented in code but require physical Android testing for permissions, timezone, notifications, battery restrictions and launcher widgets.
- Quran text, bookmarks, reading progress and audio features are implemented in code; background playback and offline behaviour still need physical-device validation.
- Sahih al-Bukhari and Sahih Muslim are read in-app from the Hadith API in Arabic, Urdu and English, with whole-book offline download and reading-position restore. The books are downloaded into local storage rather than bundled in the app. The API metadata does not identify the Urdu translator, and edition provenance/licensing and scholarly proofreading still need confirmation; do not treat the Urdu attribution as verified.
- Duas are currently a small Quran-sourced selection with verse references. Kalimas and Ayatul Kursi/Durood are included with explanatory references; pronunciation and source review should continue. Copy actions are available on these text cards. Check local mosque timings and consult qualified scholars for detailed rulings.
- Zakat is an estimate only; nisab, lunar-year conditions and individual circumstances need qualified scholarly review.

## Islamic guidance

Educational content aims to follow Ahl-e-Sunnat wal-Jamaat guidance and the commonly followed Hanafi method in Pakistan where a fiqhi method is needed. Legitimate scholarly differences should be noted; verify detailed rulings with qualified scholars.

## Development

Flutter project. For local development:

```bash
flutter pub get
flutter analyze
flutter test
flutter build web --release
```

Firebase Hosting is configured separately. Manual deployment is performed by the project maintainer after verification. Android release signing and APK/AAB distribution are planned through Codemagic.

## Repository

[ahmad03466784806-star/Deen](https://github.com/ahmad03466784806-star/Deen)
