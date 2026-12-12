#!/bin/sh
set -e

# =============================================================
# Kompatibilitas Railway / Render: samakan nama variabel Postgres
# Railway meng-inject DATABASE_URL + PG* (bukan DB_*). Petakan ke
# variabel yang dibaca Laravel supaya cukup "attach" database-nya.
# =============================================================
# Hanya pakai DATABASE_URL kalau bentuknya URL Postgres yang valid.
# Nilai rusak (mis. cuma daftar nama variabel) diabaikan supaya tidak
# menimpa DB_HOST/DB_PORT/DB_DATABASE/DB_USERNAME yang sudah benar.
if [ -z "${DB_URL:-}" ]; then
  case "${DATABASE_URL:-}" in
    postgres://*|postgresql://*) export DB_URL="$DATABASE_URL" ;;
    *)
      if [ -n "${DATABASE_URL:-}" ]; then
        echo ">>> WARNING: DATABASE_URL diabaikan (bukan URL postgres yang valid)."
      fi
      ;;
  esac
fi
# DB_URL lama yang tidak valid juga dibuang.
if [ -n "${DB_URL:-}" ]; then
  case "$DB_URL" in
    postgres://*|postgresql://*) ;;
    *) echo ">>> WARNING: DB_URL tidak valid, diabaikan."; unset DB_URL ;;
  esac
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

# =============================================================
# Bangun config nginx. Dengarkan PORT Railway + 80 + 8080 sekaligus
# supaya target port domain Railway (80/8080/PORT) pasti cocok.
# =============================================================
LISTEN_PORTS=""
add_port() {
  case " $LISTEN_PORTS " in
    *" $1 "*) ;;
    *) LISTEN_PORTS="$LISTEN_PORTS $1" ;;
  esac
}
add_port "${PORT:-8080}"
add_port 80
add_port 8080
add_port 9000
add_port 3000
add_port 5000
add_port 8000
add_port 10000

LISTEN_LINES=""
for p in $LISTEN_PORTS; do
  LISTEN_LINES="${LISTEN_LINES}    listen ${p};
    listen [::]:${p};
"
done

cat > /etc/nginx/conf.d/default.conf <<EOF
server {
${LISTEN_LINES}
    server_name _;
    root /app/public;
    index index.php;

    client_max_body_size 10M;

    location / {
        try_files \$uri \$uri/ /index.php?\$query_string;
    }

    location ~ \.php\$ {
        include fastcgi_params;
        fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        fastcgi_param PATH_INFO \$fastcgi_path_info;
        fastcgi_pass 127.0.0.1:9001;
        fastcgi_read_timeout 300;
    }

    location ~ /\.(?!well-known).* {
        deny all;
    }

    location ~* \.(css|js|jpg|jpeg|png|gif|ico|svg|webp|woff2?)\$ {
        expires 7d;
        add_header Cache-Control "public";
    }
}
EOF

# =============================================================
# Siapkan database di background supaya port langsung terbuka.
# Kalau DB belum siap, server tetap jalan (halaman /up tetap 200)
# sehingga Railway tidak menampilkan "failed to respond".
# =============================================================
setup_database() {
  echo ">>> Running database migrations..."
  if ! php artisan migrate --force --no-interaction; then
    echo ">>> WARNING: migrate gagal. Cek DB_URL/DATABASE_URL atau DB_* di Railway."
    return 0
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

  # Reset password admin opsional lewat variabel Railway.
  # Set ADMIN_RESET_PASSWORD di Variables untuk mengganti password admin,
  # lalu hapus variabelnya setelah berhasil login.
  if [ -n "${ADMIN_RESET_PASSWORD:-}" ]; then
    echo ">>> Reset password admin (${ADMIN_EMAIL:-admin@rumahbahasa.com}) dari ADMIN_RESET_PASSWORD..."
    php artisan admin:reset-password "${ADMIN_EMAIL:-admin@rumahbahasa.com}" "$ADMIN_RESET_PASSWORD" || true
  fi
}

setup_database &

start_builtin_server() {
  echo ">>> FALLBACK: menjalankan php artisan serve di 0.0.0.0:${PORT:-8080}..."
  exec php artisan serve --host=0.0.0.0 --port="${PORT:-8080}"
}

echo ">>> Starting PHP-FPM (foreground di background)..."
php-fpm -F &
PHP_FPM_PID=$!
sleep 2

if ! kill -0 "$PHP_FPM_PID" 2>/dev/null; then
  echo ">>> WARNING: php-fpm gagal start."
  start_builtin_server
fi

echo ">>> Testing nginx config..."
if ! nginx -t; then
  echo ">>> WARNING: config nginx tidak valid, pakai fallback."
  start_builtin_server
fi

echo ">>> Starting nginx on ports:${LISTEN_PORTS}..."
nginx -g 'daemon off;' &
NGINX_PID=$!
sleep 3

if kill -0 "$NGINX_PID" 2>/dev/null; then
  echo ">>> nginx berjalan (pid $NGINX_PID)."
  wait "$NGINX_PID"
else
  echo ">>> WARNING: nginx gagal start, pakai fallback."
  start_builtin_server
fi
