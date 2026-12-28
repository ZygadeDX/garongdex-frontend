# 🐾 GarongDex

**Aplikasi Pendataan, Pemetaan, dan Pelaporan Penampakan Satwa Lingkungan Berbasis Flutter dan REST API.**

GarongDex merupakan aplikasi mobile yang dikembangkan untuk mendata, memantau, dan memetakan keberadaan satwa di lingkungan sekitar. Aplikasi ini memungkinkan pengguna untuk mencatat penampakan berbagai jenis satwa, melihat informasi detail, mengunggah foto, serta mengetahui persebaran satwa melalui peta interaktif.

Project ini dikembangkan sebagai bagian dari Tugas Besar mata kuliah **Pemrograman IV (Pemrograman Mobile)**.

---

## 📌 Tentang Project

GarongDex terinspirasi dari konsep Pokédex, tetapi digunakan untuk mendata satwa yang ditemukan di lingkungan sehari-hari.

Jenis satwa yang dapat didata meliputi:
- 🐱 Kucing
- 🐶 Anjing
- 🐦 Burung
- 🐔 Ayam
- 🦎 Biawak
- 🐿️ Tupai
- 🐾 Jenis satwa lainnya

Aplikasi dirancang agar pengguna dapat berkontribusi dalam pendataan satwa lingkungan secara mudah dan interaktif.

## ✨ Fitur Utama

Fitur yang direncanakan dalam pengembangan GarongDex:

1. **Pendataan Satwa**  
   Menambahkan, melihat, mengubah, dan menghapus data satwa sesuai hak akses pengguna.

2. **Upload Foto Satwa**  
   Mengambil foto melalui kamera atau galeri perangkat.

3. **KTP Garong**  
   Menampilkan informasi detail satwa dalam kartu identitas interaktif dengan animasi 3D Flip Card.

4. **Tangkap Penampakan**  
   Mencatat setiap penampakan satwa dan memperbarui jumlah serta waktu terakhir terlihat.

5. **Peta Lapak Interaktif**  
   Menampilkan persebaran lokasi satwa menggunakan OpenStreetMap.

6. **Authentication & Role Management**  
   Sistem login dengan autentikasi JWT dan pembagian hak akses Admin serta Warga.

7. **Search & Filter**  
   Memudahkan pengguna mencari satwa berdasarkan nama, jenis, dan sifat.

8. **Dark Mode**  
   Menyediakan pilihan tampilan terang dan gelap.

## 🛠️ Teknologi yang Digunakan

| Teknologi | Kegunaan |
|---|---|
| Flutter | Framework pengembangan aplikasi mobile |
| Dart | Bahasa pemrograman |
| Dio | HTTP client untuk komunikasi API |
| Provider | State management |
| Shared Preferences | Penyimpanan sesi lokal |
| Image Picker | Mengambil foto dari kamera dan galeri |
| Geolocator | Mengakses lokasi GPS |
| Flutter Map | Menampilkan peta interaktif |
| OpenStreetMap | Penyedia peta |
| Supabase | Database PostgreSQL dan penyimpanan foto melalui backend |

## 🏗️ Arsitektur Sistem

GarongDex menggunakan arsitektur **Frontend dan Backend terpisah**.

```text
          GARONGDEX SYSTEM

       Flutter Mobile Application
                  |
                  | REST API (Dio)
                  |
             Backend Go
              (JWT Auth)
                  |
          +-------+-------+
          |               |
     PostgreSQL      Supabase
      Database        Storage
                      (Photos)
```

**Repository Project:**

- Frontend: [garongdex-frontend](https://github.com/ZygadeDX/garongdex-frontend)
- Backend: [garongdex-api](https://github.com/saripudin14/garongdex-api)

## 📂 Struktur Project

```text
garongdex-frontend/
│
├── android/
├── ios/
├── lib/
│   └── main.dart
│
├── test/
├── web/
├── windows/
│
├── pubspec.yaml
├── pubspec.lock
├── analysis_options.yaml
├── README.md
└── .gitignore
```

Struktur folder di dalam `lib/` akan dikembangkan mengikuti kebutuhan fitur dan arsitektur aplikasi.

## ⚙️ Instalasi dan Menjalankan Project

### 1. Persyaratan

Pastikan perangkat sudah memiliki:
- Flutter SDK
- Dart SDK
- Android Studio atau VS Code
- Git

### 2. Clone Repository

```bash
git clone https://github.com/ZygadeDX/garongdex-frontend.git
```

### 3. Masuk ke Folder Project

```bash
cd garongdex-frontend
```

### 4. Install Dependencies

```bash
flutter pub get
```

### 5. Jalankan Aplikasi

```bash
flutter run
```

Pastikan emulator atau perangkat Android sudah terhubung.

## 👥 Tim Pengembang

Project ini dikembangkan oleh:

| Nama | NIM |
|---|---|
| Muhammad Arif Rivaldi | 714240008 |
| Muhammad Rashid Al Savero | 714240006 |

**Program Studi:** D4 Teknik Informatika  
**Institusi:** Universitas Logistik dan Bisnis Internasional (ULBI)  
**Mata Kuliah:** Pemrograman IV (Pemrograman Mobile)  
**Dosen Pengampu:** Indra Riksa Herlambang, M.Kom., SFPC.

---

## 📌 Status Pengembangan

**Status:** In Development 🚧

GarongDex masih dalam tahap pengembangan. Fitur, tampilan, dan integrasi dengan backend akan terus disempurnakan secara bertahap.

---

*GarongDex — Kenali, Catat, dan Pantau Satwa di Sekitarmu!* 🐾