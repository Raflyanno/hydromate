import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;

import 'app_state.dart';

// Layanan iklan AdMob ringan untuk pengguna gratis.
// Pengguna HydroMate Pro (state.isPro == true) tidak akan melihat iklan.
// Ganti ID unit iklan saat rilis dengan:
//   --dart-define=ADMOB_INTERSTITIAL_ID=ca-app-pub-xxxx/yyyy
class AdService {
  AdService._();

  static const _unitId = String.fromEnvironment(
    'ADMOB_INTERSTITIAL_ID',
    defaultValue: 'ca-app-pub-3940256099942544/1033173712', // Test ID resmi
  );

  // Tampilkan iklan setiap N kali mencatat minuman agar tidak mengganggu
  static const int intervalCatat = 2;

  static InterstitialAd? _iklan;
  static bool _sedangMuat = false;
  static bool _siap = false;
  static int _hitunganCatat = 0;

  static bool get _didukung =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> init(AppState state) async {
    if (!_didukung) return;
    try {
      await MobileAds.instance.initialize();
      _siap = true;
      state.addListener(() {
        if (state.isPro) {
          _iklan?.dispose();
          _iklan = null;
        } else if (_iklan == null) {
          _muat();
        }
      });
      if (!state.isPro) _muat();
    } catch (e) {
      debugPrint('Gagal inisialisasi AdMob: $e');
    }
  }

  static void _muat() {
    if (!_didukung || !_siap || _sedangMuat || _iklan != null) return;
    _sedangMuat = true;
    InterstitialAd.load(
      adUnitId: _unitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _iklan = ad;
          _sedangMuat = false;
        },
        onAdFailedToLoad: (err) {
          _sedangMuat = false;
          debugPrint('Gagal memuat iklan: ${err.message}');
        },
      ),
    );
  }

  // Tampilkan iklan ringan setelah mencatat minum (khusus versi gratis)
  static void tampilkanJikaPerlu(AppState state) {
    if (!_didukung || state.isPro) return;
    _hitunganCatat++;
    if (_hitunganCatat % intervalCatat != 0) return;

    final iklan = _iklan;
    if (iklan == null) {
      _muat();
      return;
    }
    _iklan = null;
    iklan.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _muat();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _muat();
      },
    );
    iklan.show();
  }
}
