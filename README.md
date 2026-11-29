# Foxio — *Grow your day, one task at a time*

**Foxio** adalah aplikasi produktivitas (*Offline-First Todo + Habit Tracker*) yang dirancang dengan pendekatan hangat, tenang, dan *low-stress* (**Cozy Fox Paper**), ditemani karakter maskot 3D interaktif **Mini Fox**.

---

## Fitur Utama

- **Offline-First Todo Manager:** Buat, ubah, filter (*Semua / Belum Selesai / Selesai*), beri deadline, dan hapus tugas harian secara instan dengan cache lokal Hive (`foxio_todos`) + sinkronisasi ke backend.
- **Daily & Weekly Habit Tracker + Streak Counter:** Catat kebiasaan harian atau mingguan dengan penghitung streak aktif, rekor terpanjang (`LongestStreak`), dan indikator hari produktif.
- **Gamifikasi & 4 Mood Maskot Mini Fox:**
  - `+10 pts` per Todo selesai (dengan proteksi anti-farming `PointsAwarded`).
  - `+15 pts` per Habit check-in harian.
  - Kurva level bertahap: `MaxPoints(L) = 25 * L * (L + 3)`.
  - Maskot 3D interaktif (`minifox_idle.glb` yang bisa diputar 360°) serta reaksi animasi **Excited** (`fox_excited.png`), **Level Up** (`fox_levelup.png`), dan **Sleepy** (`fox_sleepy.png`) saat streak terhenti atau malam larut.
- **Delta Sync Engine (`/api/sync`):** Push perubahan offline dan pull data terbaru dari server berbasis timestamp (`Last-Write-Wins`).
- **Interactive Monthly Calendar:** Kalender bulanan dengan tanda titik untuk habit selesai & deadline tugas, highlight *Hari Produktif*, serta daftar aktivitas interaktif per tanggal.
- **Stats & Growth Screen:** Grafik aktivitas 7 hari terakhir (*stacked bar* Tasks + Habits), Level Progress Bar, Completion Rate, Longest Streak, Active Streaks, dan status sinkronisasi cloud.
- **Local Notifications & Reminders:** Pengingat otomatis 30 menit sebelum deadline tugas serta pengingat harian check-in Mini Fox yang dapat diatur jamnya di tab **Profile**.
- **Profil Custom:** Ubah nama panggilan dan upload foto profil custom (auto-crop & compress 240×240 PNG) atau pilih 4 gaya preset Mini Fox.

---

## Design System — *"Cozy Fox Paper"*

Panduan visual lengkap ada di [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md):
- **Canvas:** Warm Paper Cream (`#FAF7F2`)
- **Primary / Mini Fox:** Muted Fox Terracotta (`#E07A5F`) & Blush Peach (`#FBECE7`)
- **Growth / Success:** Muted Sage Green (`#81B29A`) & Mint Whisper (`#EAF4EE`)
- **Streak / Points:** Warm Honey (`#E9B872`) & Butter Cream (`#FDF5E6`)
- **Typography:** Bundled offline `Inter` font weights (Regular–ExtraBold)

---

## Tech Stack

| Layer | Teknologi |
|---|---|
| **Mobile & Web** | Flutter 3.50+ (`material_ui`), Dart 3.14, Riverpod 3.5, `go_router`, `dio`, `hive_flutter`, `flutter_secure_storage`, `model_viewer_plus`, `image_picker`, `flutter_local_notifications` |
| **Backend API** | ASP.NET Core 8 Web API (C#), Entity Framework Core 8, SQL Server Express, JWT Bearer + BCrypt, Swagger UI |
| **3D Assets** | Blender 5.3 (`.blend` master + Cycles 1024×1024 PNGs + animated `minifox_idle.glb`) |

---

## Struktur Monorepo

```text
Foxio/
├── start-foxio.bat                 # Launcher 1-klik (Backend API + HP USB / Chrome Preview)
├── docs/DESIGN_SYSTEM.md           # Dokumentasi palet & tipografi Cozy Fox Paper
├── assets/3d_models/               # Scene master Blender Mini Fox
├── backend/
│   ├── Foxio.sln
│   └── src/Foxio.API/              # ASP.NET Core 8 API, EF Core Entities, Controllers, Services
└── mobile/
    ├── assets/                     # Bundled Inter fonts, maskot PNG, icon, dan model .glb
    ├── android/                    # Konfigurasi build Android & notification receivers
    ├── lib/                        # Clean Architecture: core, domain, data, presentation
    ├── test/                       # Flutter widget tests
    └── web/                        # Web entry & model-viewer script
```

---

## Cara Menjalankan

### 1. Cara Cepat (1 Klik di Windows)
Jalankan `start-foxio.bat` dari root folder (atau klik 2× di Explorer):
- Otomatis menyalakan **Foxio Backend API** di `http://localhost:5188` (`dotnet watch run`).
- Jika **HP Android tersambung via USB** (USB Debugging aktif), otomatis mengaktifkan `adb reverse tcp:5188 tcp:5188` dan menjalankan `flutter run` ke HP.
- Jika **tidak ada HP USB**, otomatis membuka preview ringan ukuran mobile (`430×900`) di **Chrome**.

### 2. Menjalankan Manual
- **Backend API:**
  ```bat
  cd backend\src\Foxio.API
  dotnet run
  ```
  Swagger UI tersedia di `http://localhost:5188/swagger`.
- **Flutter Test & Analyze:**
  ```bat
  cd mobile
  flutter pub get
  flutter analyze
  flutter test
  ```
- **Build Release APK (Android):**
  ```bat
  cd mobile
  flutter build apk --release
  ```

---

## Ringkasan API Endpoints (`/api`)

| Group | Method & Path | Keterangan |
|---|---|---|
| **Auth** | `POST /api/auth/register` | Registrasi akun baru |
| | `POST /api/auth/login` | Login & ambil JWT token |
| | `GET /api/auth/me` | Ambil profil user aktif |
| | `PUT /api/auth/profile` | Update `DisplayName` / `AvatarData` custom |
| **Todos** | `GET /api/todos` | Daftar task aktif |
| | `POST /api/todos` | Buat task baru (mendukung client UUID) |
| | `PUT /api/todos/{id}` | Edit judul, catatan, deadline task |
| | `PATCH /api/todos/{id}/complete` | Toggle selesai & hitung `+10 pts` / level |
| | `DELETE /api/todos/{id}` | Soft delete task |
| **Habits** | `GET /api/habits` | Daftar habit beserta status hari ini |
| | `POST /api/habits` | Buat habit (`Daily` / `Weekly`) |
| | `PUT /api/habits/{id}` | Edit habit |
| | `POST /api/habits/{id}/log` | Check-in habit hari ini, update streak & `+15 pts` |
| | `DELETE /api/habits/{id}` | Soft delete habit |
| **Sync & Stats** | `POST /api/sync` | Batch push/pull delta Todos, Habits, & HabitLogs |
| | `GET /api/stats/overview` | Ringkasan KPI produktivitas & level user |
| | `GET /api/stats/weekly` | Rekap aktivitas 7 hari terakhir |
