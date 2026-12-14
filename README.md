# NewsHub Project

Aplikasi portal berita lintas platform berbasis **Flutter**, **PHP REST API**, dan **MySQL** dengan penerapan **Role-Based Access Control (RBAC)** untuk 3 peran pengguna (**Admin**, **Member**, dan **Reader/Guest**). Proyek ini dikembangkan untuk memenuhi tugas praktikum mata kuliah **Pemrograman Mobile (Modul 01–06)**.

---

## Tim Pengembang & Pembagian Tugas

| No | Nama Anggota | Branch Git | Peran & Tanggung Jawab |
| :--- | :--- | :--- | :--- |
| 1 | **Rana Suryani Fadhilah** | `main` | Project Manager, GitHub Maintainer, Review & Integrasi Pull Request, Dokumentasi Repository |
| 2 | **Zidan** | `zidan` | Perancangan Database MySQL (`schema.sql`), Pengembangan PHP REST API, Implementasi Fitur Flutter (Modul 01–06) |
| 3 | **Wahyu** | `wahyu` | Inisialisasi Proyek Flutter, Pengujian Fungsional Aplikasi, Dokumentasi Screenshot Pengujian |

---

## Struktur Direktori Proyek

```text
newshub-project/
├── backend/
│   ├── newshub_api/          # Endpoint PHP REST API (PDO MySQL)
│   │   ├── admin.php         # Manajemen artikel, kategori, member, dan moderasi admin
│   │   ├── auth.php          # Registrasi, login, logout, dan validasi sesi token
│   │   ├── config.php        # Konfigurasi koneksi database MySQL
│   │   ├── helpers.php       # Utilitas respons JSON, autentikasi, dan validasi input
│   │   ├── index.php         # Front controller & routing API (termasuk health check)
│   │   ├── interaction.php   # Fitur like/dislike, komentar, dan bookmark member
│   │   └── news.php          # Daftar berita, pencarian, filter kategori, dan detail artikel
│   └── schema.sql            # Skrip SQL pembuatan database, tabel, user, dan data awal
├── docs/
│   └── screenshots/          # Dokumentasi 16 tangkapan layar hasil pengujian aplikasi
├── flutter/
│   └── lib/
│       ├── admin.dart        # Antarmuka dashboard dan ruang redaksi Admin
│       ├── api.dart          # HTTP client & konfigurasi endpoint API
│       ├── auth.dart         # Halaman login dan registrasi akun
│       ├── main.dart         # Entry point aplikasi dan manajemen navigasi
│       ├── member.dart       # Fitur interaksi dan bookmark khusus Member
│       ├── reader.dart       # Halaman beranda, eksplorasi, dan baca berita (Guest/Reader)
│       └── ui.dart           # Komponen antarmuka dan tema aplikasi
└── README.md
```

---

## Fitur Utama Berdasarkan Peran (RBAC)

1. **Reader / Guest (Tanpa Login)**
   * Melihat daftar berita terbaru pada tab **Beranda**.
   * Mencari berita dan menyaring artikel berdasarkan kategori pada tab **Eksplorasi**.
   * Membaca detail isi artikel beserta jumlah reaksi dan komentar.
2. **Member (Terautentikasi)**
   * Seluruh hak akses Reader.
   * Memberikan reaksi **Like / Dislike** pada artikel.
   * Menulis dan melihat **komentar** pada berita.
   * Menyimpan dan mengelola daftar bacaan pada tab **Tersimpan (Bookmark)**.
3. **Admin (Redaksi & Moderasi)**
   * Seluruh hak akses Member.
   * Menulis, mengedit, dan menghapus artikel berita melalui ruang redaksi.
   * Mengelola kategori berita, daftar akun member, serta memoderasi komentar pengguna.

---

## Panduan Instalasi & Menjalankan Aplikasi Lokal

### Prasyarat
* **Laragon** atau **XAMPP** (Apache & MySQL 8.x aktif pada port `3306`)
* **Flutter SDK** terpasang di perangkat (target **Windows Desktop** atau **Google Chrome**)

### 1. Setup Database MySQL
1. Aktifkan layanan **Apache** dan **MySQL** di Laragon/XAMPP.
2. Buka **phpMyAdmin** (`http://localhost/phpmyadmin`) atau MySQL Workbench.
3. Pilih menu **Import** dan jalankan file **`backend/schema.sql`**.
4. Skrip ini otomatis membuat database `newshub_rbac`, 7 tabel (`articles`, `bookmarks`, `categories`, `comments`, `reactions`, `sessions`, `users`), user lokal `newshub_app`, 5 kategori, 3 berita awal, serta akun demo.

### 2. Konfigurasi Backend PHP API
1. Salin folder **`backend/newshub_api`** ke direktori root web server lokal:
   * **Laragon:** `D:\laragon\www\newshub_api\` (atau `C:\laragon\www\newshub_api\`)
   * **XAMPP:** `C:\xampp\htdocs\newshub_api\`
2. Uji koneksi PHP dan MySQL melalui browser di alamat:
   ```text
   http://localhost/newshub_api/index.php?action=health
   ```
   Pastikan muncul respons JSON: `{"message": "PHP dan MySQL terhubung"}`.

### 3. Menjalankan Aplikasi Flutter
Masuk ke direktori `flutter` melalui terminal, unduh dependensi, lalu jalankan aplikasi dengan parameter `API_URL` mengarah ke server lokal:

```bash
cd flutter
flutter pub get

# Menjalankan di Windows Desktop
flutter run -d windows --dart-define=API_URL=http://localhost/newshub_api/index.php

# Atau menjalankan di Google Chrome
flutter run -d chrome --dart-define=API_URL=http://localhost/newshub_api/index.php
```

---

## Akun Demo Pengujian

| Peran | Email | Password |
| :--- | :--- | :--- |
| **Admin** | `admin@example.com` | `NewsDemo2026!` |
| **Member** | `member@example.com` | `NewsDemo2026!` |

---

## Dokumentasi Tangkapan Layar (`docs/screenshots/`)

Seluruh bukti pengujian database, API, dan antarmuka aplikasi berdasarkan peran tersimpan di direktori **`docs/screenshots/`**. Klik tautan di bawah untuk melihat masing-masing tangkapan layar:

| Kategori Pengujian | Bukti Tangkapan Layar |
| :--- | :--- |
| **Database & API** | [Daftar 7 Tabel Database](docs/screenshots/Daftar%207%20Tabel%20Database.png) • [Respon JSON API](docs/screenshots/Respon%20JSON%20API.png) |
| **Autentikasi & Guest** | [Tab Beranda (Guest)](docs/screenshots/Tab%20Beranda%20(Guest).png) • [Tab Explore](docs/screenshots/Tab%20Explore.png) • [Tab Daftar Akun](docs/screenshots/Tab%20Daftar%20Akun.png) • [Tab Login](docs/screenshots/Tab%20Login.png) |
| **Interaksi Member** | [Tab Berita (Like & Komentar)](docs/screenshots/Tab%20Berita%20(Like%20&%20Komentar).png) • [Tab Tersimpan](docs/screenshots/Tab%20Tersimpan.png) • [Profil Member](docs/screenshots/Profil%20Member.png) |
| **Dashboard & Moderasi Admin** | [Tab Dashboard](docs/screenshots/Tab%20Dashboard.png) • [Tab Isi Form Berita oleh Admin](docs/screenshots/Tab%20Isi%20Form%20Berita%20oleh%20Admin.png) • [Tab Kelola Berita](docs/screenshots/Tab%20Kelola%20Berita.png) • [Tab Kelola Kategori](docs/screenshots/Tab%20Kelola%20Kategori.png) • [Tab Kelola Komentar](docs/screenshots/Tab%20Kelola%20Komentar.png) • [Tab Kelola Member](docs/screenshots/Tab%20Kelola%20Member.png) • [Profil Admin](docs/screenshots/Profil%20Admin.png) |

### Pratinjau Antarmuka Utama

| Tampilan Beranda (Guest) | Tampilan Dashboard Admin |
| :---: | :---: |
| ![Tab Beranda](docs/screenshots/Tab%20Beranda%20(Guest).png) | ![Tab Dashboard](docs/screenshots/Tab%20Dashboard.png) |
