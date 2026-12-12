#!/bin/sh
set -e

# =============================================================
# Kompatibilitas Railway / Render: samakan nama variabel Postgres
# Railway meng-inject DATABASE_URL + PG* (bukan DB_*). Petakan ke
# variabel yang dibaca Laravel supaya cukup "attach" database-nya.
# =============================================================
if [ -z "${DB_URL:-}" ] && [ -n "${DATABASE_URL:-}" ]; then
  export DB_URL="$DATABASE_URL"
fi
if [ -z "${DB_CONNECTION:-}" ]; then export DB_CONNECTION="pgsql"; fi
if [ -z "${DB_HOST:-}" ] && [ -n "${PGHOST:-}" ]; then export DB_HOST="$PGHOST"; fi
if [ -z "${DB_PORT:-}" ] && [ -n "${PGPORT:-}" ]; then export DB_PORT="$PGPORT"; fi
if [ -z "${DB_DATABASE:-}" ] && [ -n "${PGDATABASE:-}" ]; then export DB_DATABASE="$PGDATABASE"; fi
if [ -z "${DB_USERNAME:-}" ] && [ -n "${PGUSER:-}" ]; then export DB_USERNAME="$PGUSER"; fi
if [ -z "${DB_PASSWORD:-}" ] && [ -n "${PGPASSWORD:-}" ]; then export DB_PASSWORD="$PGPASSWORD"; fi

if [ -z "${APP_ENV:-}" ]; then export APP_ENV="production"; fi
if [ -z "${APP_DEBUG:-}" ]; then export APP_DEBUG="false"; fi
# Railway menyediakan domain publik via RAILWAY_PUBLIC_DOMAIN.
if [ -z "${APP_URL:-}" ] && [ -n "${RAILWAY_PUBLIC_DOMAIN:-}" ]; then
  export APP_URL="https://${RAILWAY_PUBLIC_DOMAIN}"
fi

# APP_KEY wajib ada. Railway tidak menyetelnya otomatis; kalau kosong
# buat sementara untuk boot ini (lebih baik set permanen di Railway).
if [ -z "${APP_KEY:-}" ]; then
  echo ">>> WARNING: APP_KEY kosong. Membuat APP_KEY sementara untuk boot ini."
  export APP_KEY="base64:$(php -r 'echo base64_encode(random_bytes(32));')"
fi

echo ">>> DB target: ${DB_CONNECTION}://${DB_USERNAME:-?}@${DB_HOST:-?}:${DB_PORT:-?}/${DB_DATABASE:-?}"

echo ">>> Clearing Laravel caches..."
rm -rf storage/framework/views/*.php 2>/dev/null || true
php artisan optimize:clear || true

# Migrasi TIDAK boleh mematikan container. Kalau DB belum siap/kredensial
# salah, app tetap start supaya Railway tidak menampilkan "failed to respond".
echo ">>> Running database migrations..."
if ! php artisan migrate --force --no-interaction; then
  echo ">>> WARNING: migrate gagal. Cek DB_URL/DATABASE_URL atau DB_* di Railway. Container tetap dijalankan."
fi

echo ">>> Cek isi database (diagnostik)..." 
php artisan tinker --execute="
echo 'users: ' . \App\Models\User::count() . PHP_EOL;
echo 'jadwal_kelas: ' . \App\Models\JadwalKelas::count() . PHP_EOL;
echo 'pendaftaran: ' . \App\Models\Pendaftaran::count() . PHP_EOL;
echo 'layanan: ' . \App\Models\Layanan::count() . PHP_EOL;
" || true

echo ">>> Backfill umur & rentang_usia dari tanggal_lahir (jika kosong)..." 
php artisan tinker --execute="
\$updated = 0;
foreach (\App\Models\User::whereNotNull('tanggal_lahir')->get() as \$u) {
    \$umur = \Carbon\Carbon::parse(\$u->tanggal_lahir)->age;
    \$kategori = \App\Models\User::kategoriUsia(\$u->tanggal_lahir);
    if (\$u->umur !== \$umur || \$u->rentang_usia !== \$kategori) {
        \$u->update(['umur' => \$umur, 'rentang_usia' => \$kategori]);
        \$updated++;
    }
}
echo 'Backfill umur/rentang_usia: ' . \$updated . ' member.' . PHP_EOL;
" || true

echo ">>> Membersihkan data duplikat dari seed sebelumnya..."
php artisan tinker --execute="
\$dup = \App\Models\Profil::select('judul')->groupBy('judul')->havingRaw('COUNT(*) > 1')->pluck('judul');
foreach (\$dup as \$judul) {
    \$ids = \App\Models\Profil::where('judul', \$judul)->orderBy('id')->pluck('id');
    \App\Models\Profil::whereIn('id', \$ids->slice(1))->delete();
}
echo 'Duplikat profil dibersihkan: ' . \$dup->count() . ' judul.' . PHP_EOL;
" || true

echo ">>> Seeding initial data (hanya jika tabel layanan kosong)..."
php artisan tinker --execute="
if (\App\Models\Layanan::count() === 0) {
    \Illuminate\Support\Facades\Artisan::call('db:seed', ['--force' => true, '--no-interaction' => true]);
    echo 'Seed selesai.' . PHP_EOL;
} else {
    echo 'Data sudah ada, seed dilewati.' . PHP_EOL;
}
" || true

echo ">>> Menghapus ikon program kelas (tampilan bersih tanpa ikon)..."
php artisan tinker --execute="
\$n = \App\Models\Layanan::whereNotNull('ikon')->update(['ikon' => null]);
echo 'Ikon dihapus: ' . \$n . ' program.' . PHP_EOL;
" || true

echo ">>> Starting PHP-FPM..."
php-fpm -D

echo ">>> Konfigurasi port nginx (PORT=${PORT:-8080})..."
export NGINX_PORT="${PORT:-8080}"
envsubst '${NGINX_PORT}' < /etc/nginx/conf.d/default.conf > /tmp/nginx-default.conf
cp /tmp/nginx-default.conf /etc/nginx/conf.d/default.conf

echo ">>> Starting nginx on port ${NGINX_PORT}..."
nginx -g 'daemon off;'
