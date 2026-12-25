# 💧 HydroMate

**Pengingat minum air cerdas yang menyesuaikan jadwal kuliah, aktivitas fisik, dan cuaca lokal.**

HydroMate adalah aplikasi Android berbasis Flutter yang membantu membangun kebiasaan minum teratur. Pengingat minum otomatis menghindari jam kuliah/rapat, menghitung hidrasi efektif dari berbagai jenis minuman, menyesuaikan target dengan cuaca & aktivitas harian, serta memudahkan mencari titik isi ulang, depot air, dan toko terdekat.

---

## 👤 Pengembang

Dikembangkan oleh **Raflyanno Kautsar Wibowo**  
Repository: [github.com/Raflyanno/hydromate](https://github.com/Raflyanno/hydromate)

---

## ✨ Fitur Utama

| Fitur | Deskripsi |
| :--- | :--- |
| 🗓️ **Smart Schedule & Google Calendar** | Jadwal kuliah/rapat bisa diisi manual atau diimpor dari **Google Calendar**. Pengingat otomatis digeser keluar jam kelas, dengan pengingat 10 menit sebelum kelas dimulai serta penyesuaian adaptif. |
| ⏰ **Notifikasi Tepat Waktu** | Penjadwalan notifikasi lokal Android (`exactAllowWhileIdle`) dengan deteksi zona waktu perangkat otomatis dan mode senyap saat sesi fokus berjalan. |
| 🥤 **Beverage Balancer** | Menghitung **air efektif** berdasarkan koefisien hidrasi: Air putih `1.0`, Teh `0.9`, Kopi `0.8`, Boba `0.7`, Energi `0.6`. |
| 🎯 **Target Personal Dinamis** | Dihitung dari berat badan, usia, tingkat aktivitas, suhu lokal real-time (**Open-Meteo** sesuai GPS), serta jumlah langkah harian (**Health Connect**). |
| ⏱️ **Focus Session (Pomodoro)** | Timer 25 menit fokus / 5 menit istirahat yang mengajak berdiri, peregangan, dan mencatat minum saat jeda. |
| 📍 **Peta Isi Ulang & Toko Sekitar** | Menampilkan titik dispenser/refill dari Supabase, **warung/toko/Alfamart/Indomaret & depot air sekitar** via **OpenStreetMap Overpass API**, rute jalan kaki, serta fitur **ajukan titik isi ulang komunitas**. |
| 📱 **Home Screen Widget (+250 ml)** | Widget layar utama Android untuk memantau progres harian dan mencatat `+250 ml` air putih langsung tanpa membuka aplikasi. |
| 🔥 **Streak, Lencana & Leaderboard** | Streak harian, lencana pencapaian, tantangan 7 hari, dan papan peringkat grup/kampus realtime via **Supabase**. |
| 💎 **Freemium (HydroMate Pro)** | Seluruh fitur inti gratis (didukung iklan ringan **AdMob**). Upgrade ke **HydroMate Pro** via Google Play Billing untuk bebas iklan, statistik 30 hari, cadangan & sinkronisasi cloud, serta ekspor data JSON. |

---

## 🛠️ Teknologi yang Digunakan

- **Framework & Bahasa**: Flutter (Material 3), Dart 3, Kotlin (Android Widget)
- **State & Penyimpanan Lokal**: `provider`, `shared_preferences`
- **Notifikasi & Widget**: `flutter_local_notifications`, `flutter_timezone`, `timezone`, `home_widget`
- **Lokasi, Peta & Cuaca**: `geolocator`, `flutter_map`, `latlong2`, `url_launcher`, OpenStreetMap Overpass API, Open-Meteo API
- **Integrasi & Backend**: `supabase_flutter` (Auth, Leaderboard, Cloud Sync, Titik Refill), `google_sign_in` (Google Calendar API), `health` (Health Connect)
- **Monetisasi**: `in_app_purchase` (Google Play Billing), `google_mobile_ads` (AdMob)

---

## 📁 Struktur Proyek

```text
hydromate/
├── README.md
└── hydromate_flutt/
    ├── android/                      # Konfigurasi Android, Widget native, & signing
    ├── assets/                       # Font Nunito & ikon aplikasi
    ├── lib/
    │   ├── main.dart                 # Titik masuk & inisialisasi layanan
    │   ├── app/                      # Tema, HomeShell, komponen UI bersama
    │   ├── core/                     # AppState, models, Supabase, Sync, Ad, Purchase, Health, Location, Widget
    │   └── features/
    │       ├── focus/                # Timer Pomodoro & break sheet
    │       ├── map/                  # Peta isi ulang, Overpass API, ajukan titik
    │       ├── profile/              # Onboarding, pengaturan, auth, paywall Pro
    │       ├── reminder/             # Jadwal, planner adaptif, notifikasi, Google Calendar
    │       ├── social/               # Leaderboard & lencana
    │       └── tracker/              # Beranda, catat minum, statistik, cuaca
    ├── supabase/schema.sql           # Skema tabel & RLS Supabase
    ├── PRIVACY_POLICY.md             # Draf Kebijakan Privasi & panduan Data Safety Play Console
    └── test/                         # Unit & widget test
```

---

## 🚀 Cara Menjalankan & Build

### Prasyarat
- **Flutter SDK** (Dart ≥ 3.13)
- **Android Studio** / Android SDK
- Perangkat Android atau emulator

### 1. Clone & Install Dependensi
```bash
git clone https://github.com/Raflyanno/hydromate.git
cd hydromate/hydromate_flutt
flutter pub get
```

### 2. Jalankan Aplikasi (Mode Lokal / Offline)
```bash
flutter run
```
> Tanpa konfigurasi Supabase, aplikasi tetap berjalan normal secara lokal dengan data contoh pada leaderboard dan peta bawaan.

### 3. Jalankan / Build Rilis dengan Konfigurasi Penuh
1. Jalankan [hydromate_flutt/supabase/schema.sql](hydromate_flutt/supabase/schema.sql) di SQL Editor Supabase.
2. Siapkan keystore & salin `android/key.properties.example` menjadi `android/key.properties`.
3. Bangun App Bundle (`.aab`):
   ```bash
   flutter build appbundle --release \
     --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
     --dart-define=SUPABASE_KEY=<publishable_or_anon_key> \
     --dart-define=ADMOB_INTERSTITIAL_ID=ca-app-pub-xxxx/yyyy \
     --dart-define=MAP_TILE_URL=https://tile-provider-anda/{z}/{x}/{y}.png
   ```

### 4. Pengujian
```bash
flutter analyze
flutter test
```
