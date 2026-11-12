<?php

namespace Database\Seeders;

use App\Models\Berita;
use Illuminate\Database\Seeder;

class BeritaSeeder extends Seeder
{
    public function run(): void
    {
        Berita::whereIn('slug', [
            'rumah-bahasa-surabaya-resmi-dibuka',
            'kelas-bahasa-inggris-gratis-dibuka',
            'lomba-bercerita-bahasa-daerah-2025',
        ])->delete();

        $berita = [
            [
                'judul' => 'Sejarah dan Peran Rumah Bahasa Surabaya',
                'slug' => 'sejarah-dan-peran-rumah-bahasa-surabaya',
                'ringkasan' => 'Rumah Bahasa Surabaya hadir sebagai upaya pemerintah kota meningkatkan kompetensi bahasa masyarakat.',
                'isi' => 'Rumah Bahasa Surabaya diresmikan pada 4 Februari 2014 sebagai bentuk pelayanan publik Pemerintah Kota Surabaya. Kehadirannya bertujuan mempersiapkan masyarakat menghadapi persaingan global, termasuk melalui pembelajaran bahasa dan literasi. Hingga kini, Rumah Bahasa terus menjadi ruang belajar yang inklusif bagi warga.',
                'gambar' => 'rumbas-depan.jpg',
                'gambar_data' => null,
                'penulis' => 'Admin',
                'tanggal' => '2026-09-19',
                'is_active' => true,
            ],
            [
                'judul' => 'Program Bahasa Gratis untuk Warga Surabaya',
                'slug' => 'program-bahasa-gratis-untuk-warga-surabaya',
                'ringkasan' => 'Rumah Bahasa membuka program bahasa gratis bagi warga Surabaya dan sekitarnya.',
                'isi' => 'Rumah Bahasa Surabaya menawarkan program pembelajaran bahasa secara gratis, mulai dari bahasa Jepang, Korea, Arab, Mandarin, Inggris, hingga bahasa daerah. Program ini terbuka bagi pelajar, mahasiswa, pekerja, dan masyarakat umum. Peserta cukup mendaftar melalui website dan mengikuti jadwal kelas yang tersedia.',
                'gambar' => 'rumbas-kegiatan.jpg',
                'gambar_data' => null,
                'penulis' => 'Admin',
                'tanggal' => '2026-09-26',
                'is_active' => true,
            ],
            [
                'judul' => 'Fasilitas dan Layanan Rumah Bahasa',
                'slug' => 'fasilitas-dan-layanan-rumah-bahasa',
                'ringkasan' => 'Rumah Bahasa Surabaya menyediakan fasilitas belajar dan layanan informasi program bahasa.',
                'isi' => 'Rumah Bahasa Surabaya menyediakan ruang kelas, pojok baca, serta layanan informasi program bahasa. Pengunjung dapat berkonsultasi mengenai kelas yang tersedia dan proses pendaftaran. Fasilitas ini diharapkan membuat warga Surabaya lebih mudah mengakses kegiatan literasi dan pembelajaran bahasa.',
                'gambar' => 'rumbas-fasilitas.jpg',
                'gambar_data' => null,
                'penulis' => 'Admin',
                'tanggal' => '2026-10-03',
                'is_active' => true,
            ],
            [
                'judul' => 'Kegiatan Belajar Bahasa di Rumah Bahasa Surabaya',
                'slug' => 'kegiatan-belajar-bahasa-rumah-bahasa-surabaya',
                'ringkasan' => 'Berbagai kelas bahasa dan kegiatan literasi rutin digelar di Rumah Bahasa Surabaya.',
                'isi' => 'Rumah Bahasa Surabaya menyelenggarakan kelas bahasa untuk berbagai kalangan, mulai dari pelajar hingga masyarakat umum. Kegiatan belajar diarahkan agar peserta dapat berlatih percakapan dan memahami budaya dari bahasa yang dipelajari. Informasi jadwal dan pendaftaran dapat dilihat melalui website resmi Rumah Bahasa Surabaya.',
                'gambar' => 'rumbas-kegiatan.jpg',
                'gambar_data' => null,
                'penulis' => 'Admin',
                'tanggal' => '2026-10-10',
                'is_active' => true,
            ],
            [
                'judul' => 'Ruang Belajar dan Pojok Baca di Rumah Bahasa',
                'slug' => 'ruang-belajar-dan-pojok-baca-rumah-bahasa',
                'ringkasan' => 'Rumah Bahasa menyediakan ruang belajar dan pojok baca yang nyaman untuk menunjang kegiatan literasi.',
                'isi' => 'Selain kelas bahasa, Rumah Bahasa Surabaya memiliki ruang belajar dan pojok baca yang dapat digunakan pengunjung. Koleksi buku serta suasana yang tenang membuat tempat ini cocok untuk belajar mandiri, berdiskusi, maupun mengerjakan tugas. Fasilitas ini mendukung program literasi bagi masyarakat Surabaya.',
                'gambar' => 'rumbas-ruang.jpg',
                'gambar_data' => null,
                'penulis' => 'Admin',
                'tanggal' => '2026-10-16',
                'is_active' => true,
            ],
            [
                'judul' => 'Mengenal Rumah Bahasa Surabaya',
                'slug' => 'mengenal-rumah-bahasa-surabaya',
                'ringkasan' => 'Rumah Bahasa Surabaya menjadi ruang belajar bahasa dan literasi bagi warga Kota Surabaya.',
                'isi' => 'Rumah Bahasa Surabaya merupakan layanan publik di bawah Dinas Perpustakaan dan Kearsipan Kota Surabaya. Sejak diresmikan pada 4 Februari 2014, Rumah Bahasa menjadi tempat warga belajar berbagai bahasa, memanfaatkan pojok baca, dan mengikuti kegiatan literasi. Program ini terbuka bagi pelajar, mahasiswa, pekerja, serta masyarakat umum yang ingin meningkatkan kemampuan berbahasa.',
                'gambar' => 'rumbas-depan.jpg',
                'gambar_data' => null,
                'penulis' => 'Admin',
                'tanggal' => '2026-10-22',
                'is_active' => true,
            ],
        ];

        foreach ($berita as $item) {
            Berita::updateOrCreate(['slug' => $item['slug']], $item);
        }
    }
}
