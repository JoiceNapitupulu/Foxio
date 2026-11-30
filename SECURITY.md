# Kebijakan Keamanan (Security Policy) — Foxio

Dokumen ini menjelaskan arsitektur keamanan Foxio, panduan self-hosting yang aman, cara verifikasi APK rilis resmi, serta prosedur pelaporan kerentanan.

---

## 1. Ringkasan Arsitektur Keamanan

- **Hashing Password:** Backend `Foxio.API` menyimpan password menggunakan **BCrypt** (`BCrypt.Net-Next`) dengan salt unik per pengguna, bukan teks biasa.
- **Autentikasi JWT Bearer:** Endpoint data (`/api/todos`, `/api/habits`, `/api/sync`, `/api/stats/*`, `/api/auth/me`, `/api/auth/profile`, `/api/auth/password`, `/api/auth/export`) dilindungi `[Authorize]` dan mengambil identitas pemilik data dari klaim `NameIdentifier` pada token JWT.
- **Tidak Ada Hardcoded JWT Key:** Backend menolak startup di mode `Production` apabila `Jwt:Key` kosong, terlalu pendek (`< 32` karakter), atau masih berupa nilai placeholder.
- **Rate Limiting Auth:** Endpoint `POST /api/auth/register`, `POST /api/auth/login`, dan `PUT /api/auth/password` dibatasi **maksimal 10 permintaan per menit per IP** (mengembalikan `HTTP 429`).
- **Security Headers:** Setiap response backend menambahkan `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, dan `Referrer-Policy: no-referrer`.
- **Penyimpanan Kredensial Klien:** Token sesi di aplikasi mobile disimpan lewat `flutter_secure_storage` (menggunakan Android Keystore di perangkat Android).
- **Mode Offline Lokal (Tanpa Akun):** Pengguna dapat memakai aplikasi sepenuhnya tanpa server dan tanpa mengirimkan data pribadi ke mana pun.

---

## 2. Checklist Wajib untuk Self-Hosting Backend

Jika kamu menjalankan `Foxio.API` agar bisa diakses lintas perangkat atau jaringan publik:

1. **Gunakan `Jwt:Key` Acak yang Kuat (minimal 32 karakter):**
   ```powershell
   dotnet user-secrets set "Jwt:Key" "<kunci-acak-minimal-32-karakter>"
   ```
   Atau via environment variable `Jwt__Key` saat deploy. Jangan pernah menuliskan key asli di `appsettings.json` yang di-commit ke Git.
2. **Wajib HTTPS untuk Akses Non-Localhost:**
   Jangan jalankan token JWT di atas `http://` biasa melalui Wi-Fi publik atau internet. Pasang reverse proxy dengan TLS/HTTPS (mis. Caddy, Nginx + Certbot, atau Cloudflare Tunnel), lalu atur URL HTTPS tersebut di menu **Atur URL Server** pada aplikasi Foxio.
3. **Batasi CORS (`Cors:AllowedOrigins`):**
   Di environment Production, isi `Cors__AllowedOrigins__0=https://domain-web-kamu.com` daripada membuka akses ke semua origin.
4. **Lindungi File Rahasia:**
   Pastikan `.foxio-dev-jwt.key`, `*.db`, `.env*`, `*.jks`, `*.keystore`, dan `mobile/android/key.properties` tidak ikut ter-commit (sudah terdaftar di `.gitignore`).

---

## 3. Verifikasi Integritas APK dari GitHub Releases

Setiap rilis APK resmi dibangun secara transparan lewat GitHub Actions ([release-apk.yml](.github/workflows/release-apk.yml)) dan disertai file `SHA256SUMS.txt`. Sebelum menginstall, kamu bisa mengecek checksum file APK:

- **Windows PowerShell:**
  ```powershell
  Get-FileHash .\foxio-v1.0.0.apk -Algorithm SHA256
  ```
- **Linux / macOS:**
  ```bash
  sha256sum -c SHA256SUMS.txt
  ```

Pastikan hash hasil perhitungan sama persis dengan isi `SHA256SUMS.txt` di halaman rilis.

---

## 4. Melaporkan Celah Keamanan

Jangan membuka Issue publik untuk laporan kerentanan keamanan aktif. Laporkan secara privat melalui fitur **GitHub Security Advisories**:

- https://github.com/JoiceNapitupulu/Foxio/security/advisories/new

Sertakan langkah reproduksi, versi/commit terkait, dan perkiraan dampaknya agar dapat segera ditindaklanjuti.
