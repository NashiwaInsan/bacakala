<div align="center">

<img src="design/readme/icon.png" width="120" alt="Ikon Bacakala"/>

# Bacakala

**Pelacak kebiasaan membaca dan klub baca untuk Android**

*Baca + kala (waktu): sediakan waktu untuk membaca, pantau perkembangannya, jadikan kebiasaan.*

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Supabase](https://img.shields.io/badge/Supabase-3FCF8E?style=for-the-badge&logo=supabase&logoColor=white)](https://supabase.com)
[![Android](https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://developer.android.com)
[![License: MIT](https://img.shields.io/badge/License-MIT-2D6A4F?style=for-the-badge)](LICENSE)

[Tentang](#tentang) · [Fitur](#fitur) · [Arsitektur](#arsitektur) · [Memulai](#memulai) · [Kontribusi](#kontribusi) · [Tim](#tim-pengembang)

</div>

---

## Tentang

**Bacakala** adalah aplikasi Android untuk membangun kebiasaan membaca. Aplikasi ini menggabungkan catatan bacaan pribadi dengan pengalaman membaca bersama dalam satu tempat.

Banyak orang ingin membaca lebih rutin, tetapi kesulitan menjaga konsistensi, jarang mencatat progres, dan menyimpan kutipan di tempat yang terpisah-pisah. Bacakala menjawab masalah itu dengan rak buku pribadi, timer sesi membaca, catatan per buku, statistik kebiasaan, dan klub baca untuk membaca satu buku bersama teman.

Proyek ini mendukung **[SDG 4: Pendidikan Berkualitas](https://sdgs.un.org/goals/goal4)** melalui peningkatan budaya literasi.

> Dikembangkan sebagai proyek kelompok mata kuliah **Teknologi Berkembang**, Program Studi Sarjana Sistem Informasi, Institut Teknologi Sepuluh Nopember (ITS), 2026.

## Tampilan

<p align="center">
  <img src="design/readme/login.png" width="260" alt="Halaman Login"/>
  &nbsp;
  <img src="design/readme/beranda.png" width="260" alt="Halaman Beranda"/>
  &nbsp;
  <img src="design/readme/rak_buku.png" width="260" alt="Halaman Rak Buku"/>
</p>

## Fitur

- **Rak buku pribadi**: kelola buku dalam tiga status (*Ingin Dibaca*, *Sedang Dibaca*, *Selesai*), cari berdasarkan judul, serta tambah, ubah, atau hapus buku dengan sampul opsional.
- **Sesi membaca**: ukur waktu membaca dengan timer; progres halaman buku diperbarui otomatis setelah sesi disimpan.
- **Detail buku**: lihat progres, riwayat sesi, serta catatan dan kutipan untuk setiap buku.
- **Catatan & kutipan**: simpan kutipan favorit dan catatan pribadi lengkap dengan nomor halaman.
- **Beranda**: ringkasan buku yang sedang dibaca, total menit membaca minggu ini, hari beruntun, dan aktivitas tujuh hari terakhir.
- **Statistik**: total waktu membaca, grafik mingguan, dan waktu membaca favorit.
- **Klub baca**: buat atau gabung klub, baca satu buku bersama, pantau progres anggota, dan berdiskusi.
- **Profil & pengingat**: ubah nama dan foto, ganti kata sandi, serta atur pengingat membaca harian melalui notifikasi lokal.
- **Autentikasi aman**: pendaftaran dan login dengan Supabase Auth; setiap pengguna hanya dapat mengakses datanya sendiri melalui Row Level Security.

## Teknologi

| Lapisan | Teknologi |
|---|---|
| Antarmuka | [Flutter](https://flutter.dev) & Dart |
| Backend | [Supabase](https://supabase.com): PostgreSQL, Auth, Storage, Row Level Security |
| Package utama | `supabase_flutter`, `flutter_dotenv`, `google_fonts`, `image_picker`, `flutter_local_notifications`, `shared_preferences` |
| Desain | Figma (design system, user flow, wireframe) |

## Arsitektur

Kode dipisahkan per lapisan agar setiap bagian punya tanggung jawab yang jelas:

```
Screen  →  Service  →  Supabase
   ↑                      │
   └──────  Model  ←──────┘
```

- **Screen** hanya mengurus tampilan dan interaksi, tidak pernah memanggil Supabase secara langsung.
- **Service** berisi semua query, RPC, dan unggahan file ke Supabase.
- **Model** mengubah data mentah dari database menjadi objek Dart.

### Struktur folder

```
lib/
├── main.dart          # inisialisasi .env & Supabase, daftar route
├── theme/             # token warna, tipografi, dan gaya komponen
├── models/            # kelas data (Book, Note, Club, ReadingSession, ...)
├── services/          # akses data ke Supabase per domain
├── screens/           # halaman, dikelompokkan per fitur
│   ├── auth/          # login dan daftar
│   ├── home/          # beranda
│   ├── rak/           # rak buku dan tambah/ubah buku
│   ├── session/       # sesi membaca
│   ├── notes/         # form catatan
│   ├── stats/         # statistik
│   ├── clubs/         # klub baca
│   └── profile/       # profil, ubah profil, kata sandi, pengingat
├── widgets/           # komponen UI yang dipakai ulang
└── utils/             # helper tata letak, format teks, navigasi
supabase/              # skema database, fungsi, trigger, RLS, dan skrip uji
test/                  # widget test dan unit test
```

## Memulai

### Prasyarat

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (kanal *stable*)
- Android SDK beserta emulator atau perangkat Android
- Akun [Supabase](https://supabase.com)

Pastikan `flutter doctor` tidak menampilkan error.

### Instalasi

```bash
# 1. Clone repository
git clone https://github.com/NashiwaInsan/Bacakala.git
cd Bacakala

# 2. Siapkan variabel lingkungan
cp .env.example .env        # Windows: copy .env.example .env

# 3. Unduh dependensi
flutter pub get
```

### Konfigurasi Supabase

1. Buat project baru di Supabase, lalu jalankan skrip SQL di folder [`supabase/`](supabase/) secara berurutan. Panduan lengkapnya ada di [`supabase/README.md`](supabase/README.md).
2. Salin **Project URL** dan **anon / publishable key** dari *Project Settings → API Keys* ke file `.env`:

   ```env
   SUPABASE_URL=https://<project-id>.supabase.co
   SUPABASE_ANON_KEY=<anon-key>
   ```

> [!WARNING]
> Jangan pernah meng-commit file `.env` atau memakai `service_role` key di aplikasi.

### Menjalankan aplikasi

```bash
flutter run                 # emulator atau perangkat Android
flutter run -d edge         # browser, untuk pratinjau cepat
```

### Menjalankan test

```bash
flutter analyze
flutter test
```

## Kontribusi

1. Perbarui `main`: `git switch main && git pull`
2. Buat branch baru dengan awalan sesuai jenis perubahan, misalnya `feature/rak-buku`, `fix/ui-auth-splash`, atau `docs/readme`.
3. Tulis pesan commit mengikuti [Conventional Commits](https://www.conventionalcommits.org/):

   | Awalan | Kegunaan |
   |---|---|
   | `feat:` | fitur baru |
   | `fix:` | perbaikan bug |
   | `style:` | perubahan tampilan tanpa mengubah logika |
   | `refactor:` | perubahan struktur kode tanpa mengubah perilaku |
   | `test:` | menambah atau memperbaiki test |
   | `docs:` | dokumentasi |
   | `chore:` | konfigurasi project atau dependensi |

4. Pastikan `flutter analyze` bersih dan `flutter test` lulus.
5. Push branch, buka **Pull Request** ke `main`, dan minta review dari minimal satu anggota tim sebelum merge.

## Tim Pengembang

**Kelompok 4** · Teknologi Berkembang · Sistem Informasi ITS

| Nama | NRP |
|---|---|
| Bina Ilyas Santosa | 5026241074 |
| Devin Alif Fansyah Yahya | 5026241042 |
| Muhammad Ghazy | 5026241134 |
| Faiz Willy Abiyyu | 5026241166 |
| Axellino Berwin Parlindungan Sinaga | 5026241094 |
| Nashiwa Insan Muflih | 5026241143 |

## Lisensi

Didistribusikan di bawah [MIT License](LICENSE).
