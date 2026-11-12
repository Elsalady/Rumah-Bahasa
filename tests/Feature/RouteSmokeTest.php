<?php

namespace Tests\Feature;

use App\Models\Berita;
use App\Models\JadwalKelas;
use App\Models\Kontak;
use App\Models\Layanan;
use App\Models\Notifikasi;
use App\Models\Pendaftaran;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Tests\TestCase;

class RouteSmokeTest extends TestCase
{
    use RefreshDatabase;

    private function admin(): User
    {
        return User::create([
            'name' => 'Admin',
            'email' => 'admin@test.local',
            'password' => 'secret123',
            'role' => 'admin',
            'status' => 'approved',
        ]);
    }

    private function member(): User
    {
        return User::create([
            'name' => 'Member',
            'email' => 'member@test.local',
            'password' => 'secret123',
            'role' => 'member',
            'status' => 'approved',
            'nik' => '3578000000000001',
        ]);
    }

    private function seedKonten(): void
    {
        Layanan::create([
            'nama' => 'Kelas Bahasa Jepang',
            'deskripsi' => 'Tes',
            'urutan' => 1,
            'is_active' => true,
        ]);

        JadwalKelas::create([
            'nama_kelas' => 'Kelas Bahasa Jepang',
            'hari' => 'Senin',
            'tanggal' => now()->addDay()->toDateString(),
            'jam_mulai' => '08:00',
            'jam_selesai' => '10:00',
            'jenis' => 'tematik',
            'mode' => 'offline',
            'kuota' => 10,
            'is_active' => true,
        ]);

        Berita::create([
            'judul' => 'Berita Tes',
            'slug' => 'berita-tes',
            'ringkasan' => 'Ringkasan',
            'isi' => 'Isi berita',
            'tanggal' => now()->toDateString(),
            'is_active' => true,
        ]);

        Kontak::create([
            'nama' => 'Pengunjung',
            'email' => 'pengunjung@test.local',
            'subjek' => 'Tanya',
            'pesan' => 'Pesan percobaan',
        ]);
    }

    private function daftarkan(User $member): Pendaftaran
    {
        Notifikasi::create([
            'user_id' => $member->id,
            'judul' => 'Notifikasi Tes',
            'pesan' => 'Pesan notifikasi',
        ]);

        return Pendaftaran::create([
            'user_id' => $member->id,
            'program' => 'Kelas Bahasa Jepang',
            'jenis' => 'tematik',
            'mode' => 'offline',
            'jadwal_id' => JadwalKelas::first()->id,
            'status' => 'confirmed',
        ]);
    }

    public function test_public_routes_render(): void
    {
        $this->seedKonten();

        foreach (['/', '/profil', '/berita', '/berita/berita-tes', '/layanan', '/layanan/Kelas Bahasa Jepang', '/jadwal', '/kontak', '/tata-cara', '/tata-cara/ktp-surabaya', '/login', '/register', '/sitemap.xml', '/contoh-surat-domisili'] as $uri) {
            $this->get($uri)->assertStatus(200);
        }
    }

    public function test_member_routes_render(): void
    {
        $this->seedKonten();
        $member = $this->member();
        $pendaftaran = $this->daftarkan($member);

        foreach (['/member/dashboard', '/member/program', '/member/program/Kelas Bahasa Jepang', '/member/jadwal', '/member/notifikasi', '/member/edit'] as $uri) {
            $this->actingAs($member)->get($uri)->assertStatus(200);
        }

        $notif = Notifikasi::first();
        $this->actingAs($member)->get('/member/notifikasi/'.$notif->id)->assertRedirect();
        $this->assertTrue((bool) $notif->fresh()->is_read);

        $this->actingAs($member)->get('/member/notifikasi/baca-semua')->assertRedirect(route('member.notifikasi'));
        $this->actingAs($member)->get('/pendaftaran')->assertRedirect(route('member.program'));
        $this->actingAs($member)->delete('/member/pendaftaran/'.$pendaftaran->id.'/batal')
            ->assertRedirect(route('member.dashboard'));
        $this->assertDatabaseMissing('pendaftaran', ['id' => $pendaftaran->id]);
    }

    public function test_member_can_register_for_class(): void
    {
        $this->seedKonten();
        $member = $this->member();
        $jadwal = JadwalKelas::first();

        $this->actingAs($member)->post('/pendaftaran', [
            'program' => 'Kelas Bahasa Jepang',
            'jenis' => 'tematik',
            'jadwal_id' => $jadwal->id,
        ])->assertRedirect(route('member.program.detail', 'Kelas Bahasa Jepang'));

        $this->assertDatabaseHas('pendaftaran', [
            'user_id' => $member->id,
            'jadwal_id' => $jadwal->id,
            'status' => 'confirmed',
        ]);
    }

    public function test_admin_routes_render(): void
    {
        $this->seedKonten();
        $admin = $this->admin();
        $member = $this->member();
        $this->daftarkan($member);

        foreach (['/admin', '/admin/konten', '/admin/program', '/admin/program-jadwal', '/admin/kontak', '/admin/pendaftaran', '/admin/laporan', '/admin/member/kelola', '/admin/member/export', '/admin/pendaftaran/export', '/admin/laporan/export'] as $uri) {
            $this->actingAs($admin)->get($uri)->assertStatus(200);
        }
    }

    public function test_admin_member_detail_renders(): void
    {
        $admin = $this->admin();
        $member = $this->member();

        $this->actingAs($admin)->get('/admin/member/'.$member->id)->assertStatus(200);
    }

    public function test_register_optional_document_without_file_does_not_error(): void
    {
        $response = $this->post('/register', [
            'name' => 'Calon Member',
            'email' => 'calon@test.local',
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
            'nik' => '3578000000000002',
            'tempat_lahir' => 'Surabaya',
            'tanggal_lahir' => '2000-01-01',
            'jenis_pekerjaan' => 'Pelajar',
            'foto_profile' => UploadedFile::fake()->image('foto.jpg'),
            'ktp' => UploadedFile::fake()->image('ktp.jpg'),
            'jenis_dokumen' => 'ktm',
        ]);

        $response->assertSessionHasErrors('dokumen');
        $this->assertDatabaseMissing('users', ['email' => 'calon@test.local']);
    }
}
