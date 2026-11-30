# Foxio — *Grow your day, one task at a time*

**Foxio** adalah aplikasi produktivitas open-source (*Offline-First Todo, Habit Tracker & Focus Timer*) yang dirancang dengan pendekatan hangat, tenang, dan *low-stress* (**Cozy Fox Paper**), ditemani karakter maskot 3D interaktif **Mini Fox**.

Foxio dapat dipakai **100% langsung di HP Android tanpa akun atau server** (*Mode Offline Lokal*), ataupun terhubung ke backend *self-hosted* kamu sendiri (dengan dukungan **SQLite** ringan maupun **SQL Server Express**).

<p align="center">
  <img src="docs/screenshots/hero_showcase.png" alt="Foxio App Showcase" width="100%" />
</p>

---

## Tampilan Aplikasi

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/screenshots/01_home.png" alt="Home & Mini Fox" width="220" /><br />
      <strong>Home &amp; Mini Fox</strong><br />
      <sub>Tasks, Habits &amp; Maskot 3D/2D</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/02_focus.png" alt="Focus Timer Pomodoro" width="220" /><br />
      <strong>Focus Timer</strong><br />
      <sub>Pomodoro 15/25/45 mnt + Chime</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/03_stats.png" alt="Stats & Growth" width="220" /><br />
      <strong>Stats &amp; Growth</strong><br />
      <sub>Level, Streak &amp; Grafik 7 Hari</sub>
    </td>
  </tr>
  <tr>
    <td align="center" colspan="3">
      <table>
        <tr>
          <td align="center" width="260">
            <img src="docs/screenshots/04_shop.png" alt="Toko Aksesoris Mini Fox" width="220" /><br />
            <strong>Toko Aksesoris &amp; Badges</strong><br />
            <sub>4 Aksesoris 3D &amp; 7 Badges</sub>
          </td>
          <td align="center" width="260">
            <img src="docs/screenshots/05_onboarding.png" alt="Onboarding 3 Slide" width="220" /><br />
            <strong>Onboarding 3 Slide</strong><br />
            <sub>Perkenalan Cozy Fox Paper</sub>
          </td>
        </tr>
      </table>
    </td>
  </tr>
</table>

---

## Fitur Utama

- **Mode Offline Lokal (Tanpa Akun) & Custom Server URL:**
  - Ketuk **"Lanjut Tanpa Akun (Mode Offline)"** di layar login untuk langsung memakai semua fitur produktivitas secara lokal tanpa perlu menyalakan server.
  - Ketuk **"Atur URL Server"** bila ingin mengarahkan aplikasi ke backend *self-hosted* milikmu sendiri.
- **Onboarding 3 Slide:** Layar perkenalan singkat saat aplikasi pertama kali dibuka.
- **Offline-First Todo Manager:** Buat, ubah, cari (*Search*), filter (*Semua / Belum Selesai / Selesai*), kelompokkan berdasarkan **Kategori** (`Kuliah`, `Organisasi`, `Pribadi`, `Umum`) dan **Prioritas** (`Tinggi`, `Sedang`, `Rendah`), pecah tugas besar menjadi **Sub-tasks (Checklist)**, serta atur deadline dengan cache lokal Hive (`foxio_todos`).
- **Daily & Weekly Habit Tracker + Streak Counter:** Catat kebiasaan harian atau mingguan dengan penghitung streak aktif, rekor terpanjang (`LongestStreak`), dan indikator hari produktif.
- **Focus Timer (Pomodoro):** Preset **25 / 50 / 15 menit**, fase istirahat otomatis, tautan opsional ke task aktif, pengingat chime lembut (`audioplayers`), notifikasi selesai, dan hadiah **+15 pts** per sesi fokus.
- **Gamifikasi, Achievement Badges & Toko Aksesoris Mini Fox:**
  - `+10 pts` per Todo selesai, `+15 pts` per Habit check-in / sesi Focus Timer, dengan kurva level bertahap `MaxPoints(L) = 25 * L * (L + 3)`.
  - Maskot 3D interaktif (`minifox_idle.glb` yang bisa diputar 360°) serta animasi **Excited**, **Level Up**, dan **Sleepy** saat streak terhenti atau malam larut.
  - **7 Achievement Badges** dengan progres *real-time* dan **Toko Aksesoris Mini Fox** (4 varian 3D render Blender: *Kacamata Belajar*, *Syal Hangat*, *Topi Wisuda*, *Headphone Fokus*) tanpa mengurangi XP/Level utama.
- **Delta Sync Engine (`/api/sync`):** Push perubahan offline dan pull data terbaru dari server berbasis timestamp (`Last-Write-Wins`).
- **Interactive Monthly Calendar & Stats:** Kalender bulanan interaktif + grafik aktivitas 7 hari terakhir (*stacked bar* Tasks + Habits).
- **Keamanan Akun & Export/Backup Data:**
  - **Ganti Password** dengan verifikasi BCrypt & pembaruan token JWT.
  - **Export & Backup Data** ke format **JSON** terstruktur atau **Rekap Aktivitas** teks bahasa Indonesia (unduh file langsung di Android/Web atau salin ke clipboard).
- **Local Notifications & Profil Custom:** Pengingat otomatis 30 menit sebelum deadline tugas, pengingat harian Mini Fox, serta ubah nama & foto profil custom/preset.

---

## Cara Install untuk Pengguna Android (Dari GitHub Releases)

Tidak perlu lewat Google Play Store — kamu dapat menginstall langsung APK resmi yang di-build otomatis oleh GitHub Actions:

1. Buka halaman [**GitHub Releases**](https://github.com/JoiceNapitupulu/Foxio/releases).
2. Unduh `foxio-vX.Y.Z.apk` (dan `SHA256SUMS.txt` bila ingin memverifikasi integritas file; lihat [SECURITY.md](SECURITY.md)).
3. Buka file `.apk` di perangkat Android dan izinkan **Install from Unknown Sources** bila diminta.
4. Setelah terbuka:
   - Ketuk **"Lanjut Tanpa Akun (Mode Offline)"** untuk langsung memakai Foxio secara privat di perangkatmu.
   - Atau ketuk **"Atur URL Server"** jika kamu menjalankan backend Foxio *self-hosted* dan ingin sinkronisasi lintas perangkat.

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
| **Mobile & Web** | Flutter 3.50+ (`material_ui`), Dart 3.14, Riverpod 3.5, `go_router`, `dio`, `hive_flutter`, `flutter_secure_storage`, `model_viewer_plus`, `image_picker`, `audioplayers`, `flutter_local_notifications`, `web` |
| **Backend API** | ASP.NET Core 8 Web API (C#), Entity Framework Core 8 (**SQL Server** / **SQLite**), JWT Bearer + BCrypt, Rate Limiting, Swagger UI |
| **3D Assets** | Blender 5.3 (`.blend` master + aksesoris, Cycles PNGs, & animated `minifox_idle.glb`) |
| **CI/CD** | GitHub Actions ([ci.yml](.github/workflows/ci.yml) & [release-apk.yml](.github/workflows/release-apk.yml)) |

---

## Struktur Monorepo

```text
Foxio/
├── .github/workflows/              # GitHub Actions CI & auto-build APK GitHub Releases
├── start-foxio.bat                 # Launcher 1-klik (Backend API + HP USB / Chrome Preview)
├── SECURITY.md                     # Kebijakan keamanan, checklist self-hosting & verifikasi APK
├── LICENSE                         # Lisensi open-source MIT
├── docs/DESIGN_SYSTEM.md           # Dokumentasi palet & tipografi Cozy Fox Paper
├── assets/3d_models/               # Scene master & aksesoris Blender Mini Fox
├── backend/
│   ├── Foxio.sln
│   └── src/Foxio.API/              # ASP.NET Core 8 API, Entities, Controllers, Services, appsettings.example.json
└── mobile/
    ├── assets/                     # Bundled Inter fonts, audio chime, maskot PNG, aksesoris, icon, & .glb
    ├── android/                    # Konfigurasi build Android, release signing opsional & receivers
    ├── lib/                        # Clean Architecture: core, domain, data, presentation
    ├── test/                       # Flutter unit & widget tests
    └── web/                        # Web entry & model-viewer script
```

---

## Cara Menjalankan (Developer / Self-Hosting)

### 1. Cara Cepat Lokal di Windows (`start-foxio.bat`)
Jalankan `start-foxio.bat` dari root folder (atau klik 2× di Explorer):
- Otomatis menyalakan **Foxio Backend API** di `http://localhost:5188` (`dotnet watch run`, memakai SQL Server Express lokal).
- Jika **HP Android tersambung via USB** (USB Debugging aktif), otomatis mengaktifkan `adb reverse tcp:5188 tcp:5188` dan menjalankan `flutter run` ke HP.
- Jika **tidak ada HP USB**, otomatis membuka preview ringan ukuran mobile (`430×900`) di **Chrome**.

### 2. Backend Self-Hosted Cepat (SQLite — Tanpa Install SQL Server)
Cocok untuk kontributor atau server Linux/Windows yang ingin menjalankan backend ringan dengan satu file SQLite (`foxio.db`):

```bash
cd backend/src/Foxio.API
cp appsettings.example.json appsettings.Development.json
dotnet user-secrets set "Jwt:Key" "GANTI_DENGAN_KUNCI_ACAK_MINIMAL_32_KARAKTER"
dotnet run
```

Untuk environment **Production**, wajib set environment variable berikut (jangan simpan key di Git):
- `Jwt__Key`: string acak minimal 32 karakter.
- `Database__Provider`: `Sqlite` atau `SqlServer`.
- `ConnectionStrings__SqliteConnection` (atau `ConnectionStrings__DefaultConnection`).
- `Cors__AllowedOrigins__0`: origin frontend yang diizinkan (opsional untuk klien web).

Swagger UI tersedia saat mode `Development` di `http://localhost:5188/swagger`.

### 3. Build & Test Flutter Secara Manual
```bash
cd mobile
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

---

## Merilis APK Otomatis via GitHub Actions

Workflow [.github/workflows/release-apk.yml](.github/workflows/release-apk.yml) akan memverifikasi `flutter analyze` & `flutter test`, mem-build APK rilis, menghasilkan `SHA256SUMS.txt`, dan mempublikasikan halaman **GitHub Release** secara otomatis setiap kali tag `v*.*.*` di-push:

```bash
git tag v1.0.0
git push origin v1.0.0
```

*(Opsional)* Untuk menandatangani APK memakai release keystore Android milikmu sendiri di GitHub Actions, tambahkan 4 Repository Secrets di GitHub (**Settings → Secrets and variables → Actions**):
- `KEYSTORE_BASE64`: isi file `.jks` yang di-encode Base64 (`[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks"))`)
- `KEYSTORE_PASSWORD`
- `KEY_ALIAS`
- `KEY_PASSWORD`

Jika ke-4 secret belum diatur, workflow tetap dapat berjalan memakai debug signing fallback untuk pengujian rilis awal.

---

## Ringkasan API Endpoints (`/api`)

| Group | Method & Path | Keterangan |
|---|---|---|
| **Auth & Security** | `POST /api/auth/register` | Registrasi akun baru *(rate limit: 10/menit)* |
| | `POST /api/auth/login` | Login & ambil JWT token *(rate limit: 10/menit)* |
| | `GET /api/auth/me` | Ambil profil user aktif |
| | `PUT /api/auth/profile` | Update `DisplayName` / `AvatarData` custom |
| | `PUT /api/auth/password` | Ganti password dengan verifikasi BCrypt *(rate limit: 10/menit)* |
| | `GET /api/auth/export` | Ekspor JSON seluruh data akun, tugas, habit & logs |
| **Todos** | `GET /api/todos` | Daftar task aktif |
| | `POST /api/todos` | Buat task baru (kategori, prioritas, sub-tasks, client UUID) |
| | `PUT /api/todos/{id}` | Edit judul, catatan, kategori, prioritas, sub-tasks, deadline |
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

---

## Keamanan & Lisensi

- Baca panduan keamanan & pelaporan kerentanan di [SECURITY.md](SECURITY.md).
- Foxio dilisensikan di bawah [MIT License](LICENSE).
