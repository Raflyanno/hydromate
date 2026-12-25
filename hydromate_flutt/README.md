# HydroMate

Aplikasi pelacak hidrasi harian untuk mahasiswa, dilengkapi jadwal kuliah (pengingat otomatis bergeser ke luar jam kelas), timer fokus Pomodoro, statistik hidrasi efektif, leaderboard grup/kampus, dan peta titik isi ulang.

## Persiapan Backend (Supabase)

1. Buat project baru di Supabase.
2. Jalankan SQL pada [supabase/schema.sql](supabase/schema.sql) di **SQL Editor**.
3. Aktifkan **Authentication -> Sign In / Providers -> Allow anonymous sign-ins**.
4. Jalankan aplikasi dengan `--dart-define`:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_KEY=<publishable_or_anon_key>
```

> Tanpa `--dart-define`, aplikasi tetap berjalan dalam mode lokal/offline dengan data contoh.

## Persiapan Rilis Play Store (Android)

1. Pastikan `applicationId` di `android/app/build.gradle.kts` (`com.hydromate.app`) sesuai dengan ID aplikasi Anda di Play Console.
2. Buat upload keystore:

```bash
keytool -genkey -v -keystore upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

3. Salin `android/key.properties.example` menjadi `android/key.properties` dan isi kredensial keystore Anda.
4. Bangun App Bundle (`.aab`) rilis:

```bash
flutter build appbundle --release \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_KEY=<publishable_or_anon_key> \
  --dart-define=MAP_TILE_URL=https://tile-provider-anda/{z}/{x}/{y}.png \
  --dart-define=ADMOB_INTERSTITIAL_ID=ca-app-pub-xxxx/yyyy
```

> Catatan: `--dart-define=MAP_TILE_URL=...` dan `--dart-define=ADMOB_INTERSTITIAL_ID=...` bersifat opsional (default ke `tile.openstreetmap.org` dan unit tes resmi AdMob). Jangan lupa ganti juga `com.google.android.gms.ads.APPLICATION_ID` di `android/app/src/main/AndroidManifest.xml` dengan AdMob App ID asli Anda sebelum rilis.

## Daftar Periksa Akhir Play Console

- [x] Ganti ikon launcher default di `android/app/src/main/res/mipmap-*` dengan ikon kustom HydroMate.
- [ ] Buat `upload-keystore.jks` dan `android/key.properties`.
- [ ] Host [PRIVACY_POLICY.md](PRIVACY_POLICY.md) ke URL publik (misal GitHub Pages) dan masukkan URL-nya di Play Console.
- [ ] Buat produk IAP `hydromate_pro_monthly` dan `hydromate_pro_lifetime` di **Play Console -> Monetize -> Products**.
- [ ] Daftarkan SHA-1 keystore rilis di Google Cloud Console (OAuth Android) agar impor **Google Calendar** berfungsi di build rilis.
