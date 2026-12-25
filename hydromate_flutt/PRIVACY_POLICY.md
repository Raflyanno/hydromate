# Kebijakan Privasi HydroMate (Privacy Policy)

*Terakhir diperbarui: 25 Desember 2026*

HydroMate ("kami") menghargai privasi Anda. Dokumen ini menjelaskan data apa saja yang dikumpulkan, bagaimana data digunakan, dan bagaimana Anda dapat mengendalikan atau menghapus data Anda.

## 1. Data yang Dikumpulkan dan Disimpan

- **Data Lokal di Perangkat**: Profil hidrasi (nama panggilan, berat badan, usia, tingkat aktivitas, jam bangun/tidur), target air harian, riwayat minum, dan jadwal kuliah disimpan secara lokal di perangkat Anda (`SharedPreferences`).
- **Akun & Sinkronisasi Cloud (Opsional — HydroMate Pro)**: Jika Anda mendaftar atau masuk dengan email dan kata sandi, profil, jadwal, dan riwayat minum Anda dicadangkan secara terenkripsi ke layanan backend kami (**Supabase**) agar dapat dipulihkan saat berganti perangkat.
- **Leaderboard / Tantangan Sosial (Opsional)**: Jika Anda bergabung atau membuat grup tantangan, hanya **nama panggilan, streak harian, persentase target hari ini, dan total mingguan** yang dikirim ke tabel leaderboard di Supabase.
- **Lokasi Saat Digunakan (Opsional)**: Jika Anda mengizinkan akses lokasi (`ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION`), koordinat GPS hanya digunakan saat aplikasi dibuka untuk memusatkan peta titik isi ulang, mengurutkan lokasi terdekat, dan mengambil suhu udara lokal dari **Open-Meteo**. Kami tidak melacak lokasi di latar belakang.
- **Pembelian Dalam Aplikasi**: Transaksi HydroMate Pro diproses langsung oleh **Google Play Billing**. Kami tidak menyimpan nomor kartu atau detail pembayaran Anda.

## 2. Layanan Pihak Ketiga

Aplikasi ini dapat berkomunikasi dengan layanan berikut sesuai fitur yang Anda gunakan:
- **Supabase** (autentikasi akun, leaderboard, dan cadangan cloud opsional).
- **Open-Meteo** (`api.open-meteo.com`, untuk mengambil suhu udara lokal).
- **Penyedia Peta** (OpenStreetMap atau penyedia tile peta yang dikonfigurasi) untuk menampilkan peta titik isi ulang.
- **Google Play Billing** untuk memproses pembelian HydroMate Pro.
- **Google AdMob** untuk menampilkan iklan ringan bagi pengguna versi gratis (nonaktif otomatis untuk pengguna HydroMate Pro).

## 3. Hak & Penghapusan Data

Anda dapat menghapus seluruh data lokal maupun data akun/leaderboard Anda di Supabase kapan saja melalui menu:
**Profil & pengaturan › Privasi & data pribadi › Hapus semua data**.

## 4. Kontak

Jika Anda memiliki pertanyaan terkait privasi atau permintaan penghapusan data, hubungi pengembang melalui email: `support@hydromate.app` *(ganti dengan email aktif Anda sebelum dipublikasikan)*.

---

## Panduan Pengisian *Data Safety* di Google Play Console

Gunakan ringkasan berikut saat mengisi formulir **Data Safety** di Play Console:

| Kategori Data | Dikumpulkan? | Dibagikan ke Pihak Ketiga? | Tujuan Penggunaan | Opsional? |
| :--- | :--- | :--- | :--- | :--- |
| **Informasi Pribadi** (Nama panggilan, email jika login) | Ya | Tidak | Fungsionalitas aplikasi, Manajemen akun, Leaderboard | Opsional (email hanya jika login Pro) |
| **Kesehatan & Kebugaran** (Berat badan, usia, catatan minum) | Ya (lokal; cloud jika login Pro) | Tidak | Fungsionalitas aplikasi & personalisasi target hidrasi | Ya (input pengguna) |
| **Perkiraan / Lokasi Akurat** | Ya (hanya saat digunakan) | Dikirim ke Open-Meteo untuk suhu | Peta titik isi ulang & cuaca lokal | Opsional (izin lokasi) |
| **Info Pembelian** | Ya (via Google Play) | Tidak | Verifikasi status HydroMate Pro | Opsional |

- **Apakah data dienkripsi saat transit?** Ya (HTTPS/TLS untuk Supabase, Open-Meteo, dan tile peta).
- **Apakah pengguna dapat meminta penghapusan data?** Ya (tersedia langsung di dalam aplikasi pada menu *Hapus semua data*).
