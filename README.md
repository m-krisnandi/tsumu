# Tsumu

Smart Flashcards for Better Memory.

Aplikasi flashcard dengan algoritma **SM-2 Spaced Repetition System** untuk Android dan iOS. Dibuat dengan Flutter.

## Fitur Utama

### Deck Management
- Buat deck dengan nama, emoji icon, dan warna custom
- Upload icon custom dari gallery
- Drag-to-reorder untuk mengatur urutan deck
- Edit dan hapus deck dengan konfirmasi

### Flashcard
- Tambah kartu satu per satu atau bulk import (dengan delimiter custom)
- Edit dan hapus kartu yang sudah ada
- Swipe-to-delete dengan undo
- Bulk select dan bulk delete dengan undo
- Search dan sort kartu (terbaru, terlama, A-Z, favorites first)
- Favorit/bookmark kartu penting

### Study Mode
- Animasi flip kartu 3D
- Swipe kiri/kanan untuk navigasi
- Heart (favorit) = kartu lebih sering muncul (SRS hard rating)
- Progress bar: "X studied, Y remaining"
- Shuffle mode
- Session complete summary dengan statistik
- Study due cards atau study all cards

### Import & Export
- **Import**: CSV, Excel (.xlsx), Anki (.apkg)
- **Export**: CSV, Excel — user pilih lokasi simpan via file picker
- **Template**: Download template CSV/Excel untuk format yang benar
- **Backup & Restore**: Backup seluruh database, restore dengan validasi file

### Spaced Repetition (SM-2)
Algoritma SM-2 berjalan otomatis di background berdasarkan interaksi user:

| Aksi | Rating | Interval | Easiness Factor |
|------|--------|----------|-----------------|
| Heart (favorit) | Hard | Reset ke 1 hari | EF - 0.2 |
| Next (tanpa heart) | Easy | interval x EF x 1.3 | EF + 0.1 |

- EF dibatasi antara 1.3 - 2.5 (default 2.5)
- Kartu yang belum pernah direview: interval 1 hari, lalu 6 hari, lalu dihitung otomatis
- Mastery percentage dihitung dari kartu yang sudah punya `next_review_date`

### Text-to-Speech
- Auto-detect bahasa: Jepang, Myanmar, Mandarin, Indonesia, Inggris
- Feedback toast jika bahasa tidak tersedia di device
- Menggunakan Google TTS engine di Android

### Daily Reminder
- Notifikasi harian untuk mengingatkan review kartu
- Pilih jam via time picker
- On/off dari menu utama
- Otomatis reschedule saat app dibuka atau setelah reboot

### Statistik
- Total kartu, total reviewed, favorites, jumlah deck
- Grafik aktivitas belajar (weekly/monthly)
- Navigasi antar periode (minggu/bulan sebelumnya)

### Lainnya
- Dark mode dan light mode (toggle dari home screen, preference tersimpan)
- Splash screen menyesuaikan dark/light mode device
- About dialog dengan info versi

## Tech Stack

| Komponen | Library |
|----------|---------|
| State Management | `provider` |
| Database | `sqflite` (SQLite) |
| Charts | `fl_chart` |
| File Picker | `file_picker` |
| Excel | `excel` |
| CSV | `csv` |
| TTS | `flutter_tts` |
| Notifications | `flutter_local_notifications` + `timezone` + `flutter_timezone` |
| Preferences | `shared_preferences` |
| App Info | `package_info_plus` |

## Identitas Aplikasi

| | |
|---|---|
| App Name | Tsumu |
| Tagline | Smart Flashcards for Better Memory |
| Package Name (Dart) | `tsumu` |
| Application ID (Android) | `com.tsumu.app` |
| Bundle ID (iOS) | `com.tsumu.app` |
| Database | `tsumu.db` (auto-migrate dari `flashcard_maker.db`) |

## Struktur Proyek

```
lib/
├── core/
│   ├── database/          # DatabaseHelper (SQLite, migrations, foreign keys)
│   ├── services/
│   │   ├── anki_import_service.dart    # Parser .apkg (ZIP + SQLite)
│   │   ├── import_export_service.dart  # CSV/Excel import, export, templates
│   │   ├── notification_service.dart   # Daily reminder scheduling
│   │   └── tts_service.dart            # Text-to-speech dengan language detection
│   ├── theme/             # AppTheme (dark + light)
│   └── utils/
│       ├── app_provider.dart    # ChangeNotifier (state management)
│       └── srs_algorithm.dart   # SM-2 algorithm implementation
├── data/
│   ├── models/            # Deck, FlashCard, SrsData, SrsRating
│   └── repositories/
│       ├── card_repository.dart        # CRUD kartu + due cards query
│       ├── deck_repository.dart        # CRUD deck + mastery calculation
│       ├── srs_repository.dart         # Apply rating, reset progress
│       └── statistics_repository.dart  # Stats + activity data
├── presentation/
│   ├── screens/
│   │   ├── home/          # Daftar deck, backup/restore, reminder, about
│   │   ├── study/         # Study mode + flip animation + SRS
│   │   ├── add_card/      # Tambah/edit kartu (single + bulk import)
│   │   ├── manage/        # Manage cards (search, sort, select, delete)
│   │   ├── favorites/     # Daftar kartu favorit
│   │   └── statistics/    # Dashboard + bar chart
│   └── widgets/
│       ├── card_face_widget.dart    # Tampilan kartu (front/back) + TTS
│       ├── deck_card_widget.dart    # Card widget untuk deck di home
│       └── create_deck_dialog.dart  # Dialog buat deck baru
└── main.dart              # Entry point + bottom navigation
```

## Database Schema

```sql
-- Version 5
decks (id, name, icon, color, is_public, sort_order, created_at)
cards (id, deck_id FK, front_text, back_text, image_path, is_favorite, created_at)
srs_data (id, card_id FK UNIQUE, easiness_factor, interval_days, repetitions, next_review_date)
study_log (id, card_id FK, deck_id FK, rating, studied_at)

-- Foreign keys: ON DELETE CASCADE (enabled via PRAGMA foreign_keys = ON)
-- Indexes: cards.deck_id, srs_data.next_review_date, study_log.studied_at
-- Auto-migrate: flashcard_maker.db → tsumu.db on first launch
```

## Setup & Development

### Prasyarat
- Flutter SDK >= 3.0.0
- Android Studio / Xcode
- JDK 17 (untuk Android build)

### Instalasi

```bash
git clone <repo-url>
cd tsumu
flutter pub get
flutter run
```

### Build Release (Android)

```bash
# Menggunakan script (otomatis rename APK dengan versi)
chmod +x build_release.sh
./build_release.sh

# Output: build/app/outputs/flutter-apk/Tsumu-v1.1.0.apk
```

Untuk signed release, buat file `android/key.properties`:
```properties
storePassword=<password>
keyPassword=<password>
keyAlias=<alias>
storeFile=<path-to-keystore>
```

### Build Release (iOS)

```bash
flutter build ios --release
```

### Generate App Icon

```bash
# Ganti assets/Tsumu.png (1024x1024) lalu jalankan:
flutter pub run flutter_launcher_icons
```

## Permissions

### Android (`AndroidManifest.xml`)
- `INTERNET` — network access
- `READ_EXTERNAL_STORAGE` (maxSdkVersion 32) — file import pada Android lama
- `POST_NOTIFICATIONS` — daily reminder notification
- `RECEIVE_BOOT_COMPLETED` — reschedule notification setelah reboot
- `SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM` — jadwal notifikasi

### iOS (`Info.plist`)
- `NSPhotoLibraryUsageDescription` — upload custom deck icon
- `NSDocumentsFolderUsageDescription` — import/export flashcard data

## Versioning

- Version diatur di `pubspec.yaml` (`version: X.Y.Z+build`)
- Changelog di `CHANGELOG.md`
- About dialog menampilkan versi dari `package_info_plus`
- Build script otomatis rename APK dengan nomor versi

## Store Listing

- Play Store: lihat `PLAYSTORE.md`
- App Store: lihat `APPSTORE.md`
