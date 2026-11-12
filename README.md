# Rumah Bahasa Surabaya

Website profil & pendaftaran program **Rumah Bahasa Surabaya** — program literasi dan pembelajaran bahasa di bawah Dinas Perpustakaan dan Kearsipan Kota Surabaya.

## Teknologi

- **Laravel 12** (PHP 8.2+)
- **PostgreSQL** 15+ (wajib untuk production; SQLite hanya untuk test)
- **Tailwind CSS v4** — CSS prebuilt di `public/css/style.css` (Node/Vite tidak diperlukan saat deploy)

## Fitur

### Publik
- Beranda dengan hero slider, lingkup pelatihan, dan berita terkini
- Profil (sejarah, visi misi, tugas & fungsi, gambaran umum, sasaran)
- Daftar program & kelas bahasa, detail per program
- Jadwal kelas mingguan
- Berita & detail berita
- Form kontak (pesan masuk tersimpan + notifikasi email ke admin)
- Sitemap.xml & robots.txt untuk SEO

### Member
- Register dengan upload dokumen (KTP / Surat Domisili / KTM / KK)
- Persetujuan admin sebelum akun aktif
- Dashboard, edit profil, notifikasi
- Daftar program kelas (hanya bisa jika jadwal minggu ini tersedia)
- Jadwal kelas minggu ini

### Admin
- Dashboard statistik
- Kelola berita, profil, program, jadwal kelas (mingguan)
- Approve / reject member (dengan catatan)
- Lihat pendaftar program & export data member
- Kelola pesan kontak masuk

## Instalasi

```bash
composer install

# Setup environment
cp .env.example .env
php artisan key:generate
# Edit .env — isi kredensial PostgreSQL

# Migrate & seed
php artisan migrate
php artisan db:seed

# Storage link (untuk upload gambar & dokumen)
php artisan storage:link
```

## Akun Default (Seeder)

| Role | Email | Password |
|------|-------|----------|
| Admin | `admin@rumahbahasa.com` | `ADMIN_PASSWORD` (wajib di production) |
| Member | `member@example.com` | `member123` (hanya local/testing) |

> Di production, `ADMIN_PASSWORD` wajib diisi sebelum `db:seed`; jika kosong, seeder berhenti dengan error. Akun member demo tidak dibuat di production.
>
> **Wajib** ganti password admin di production:
> ```bash
> php artisan admin:reset-password admin@rumahbahasa.com password-baru
> ```

## Deployment Production (Kominfo)

Kebutuhan server: **PHP 8.2+** dengan ekstensi `pdo_pgsql`, `mbstring`, `openssl`, `fileinfo`, `xml`, `ctype`, `json`, `tokenizer`; **PostgreSQL 15+**; Composer; Nginx/Apache. Node.js **tidak diperlukan** karena CSS sudah prebuilt.

```bash
composer install --no-dev --optimize-autoloader
cp .env.example .env
# Edit .env:
#   APP_ENV=production
#   APP_DEBUG=false
#   APP_URL=https://rumahbahasa.surabaya.go.id
#   DB_* sesuai server
#   ADMIN_PASSWORD=password-kuat-unik
php artisan key:generate
php artisan migrate --force
php artisan db:seed --force
php artisan storage:link --force
php artisan config:cache
php artisan route:cache
php artisan view:cache
```

- Document root web server harus ke folder `public`.
- Pastikan `storage` dan `bootstrap/cache` writable oleh web server.
- Tambahkan cron: `* * * * * cd /path/to/project && php artisan schedule:run >> /dev/null 2>&1`.
- Jangan jalankan `setup.bat`, `migrate:fresh`, atau `db:wipe` di server production.
- Aplikasi saat ini membutuhkan **PostgreSQL**. Jika Kominfo hanya menyediakan MySQL, migration perlu disesuaikan sebelum deploy.
- `MAIL_MAILER=log` berarti email notifikasi tidak benar-benar terkirim; pesan tetap masuk ke panel admin. Set SMTP jika email diperlukan.

## Perintah Penting

```bash
# Dev server
php artisan serve

# Reset jadwal kelas mingguan (otomatis tiap Minggu 00:00 via scheduler)
php artisan jadwal:reset-mingguan

# Reset password admin
php artisan admin:reset-password [email] [password]

# Scheduler (production) — tambahkan ke crontab:
# * * * * * cd /path/to/project && php artisan schedule:run >> /dev/null 2>&1
```

## Panduan Lengkap

Lihat **[PANDUAN-DEVELOPMENT.md](PANDUAN-DEVELOPMENT.md)** untuk panduan pengembangan, struktur halaman, dan langkah deployment lengkap (Nginx, cron, keamanan).
