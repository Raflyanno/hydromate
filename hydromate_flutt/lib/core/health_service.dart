import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

import 'app_state.dart';

// Integrasi Health Connect (Android): baca langkah harian untuk penyesuaian
// target dan tulis catatan minum air ke Health Connect.
class HealthService {
  HealthService._();

  static final _health = Health();
  static bool _siap = false;

  static const _tipe = [
    HealthDataType.STEPS,
    HealthDataType.WATER,
  ];
  static const _izin = [
    HealthDataAccess.READ,
    HealthDataAccess.WRITE,
  ];

  static bool get _didukung =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> _pastikanSiap() async {
    if (!_didukung || _siap) return;
    await _health.configure();
    _siap = true;
  }

  static Future<bool> sudahDiizinkan() async {
    if (!_didukung) return false;
    try {
      await _pastikanSiap();
      return (await _health.hasPermissions(_tipe, permissions: _izin)) ?? false;
    } catch (_) {
      return false;
    }
  }

  // Minta izin Health Connect, baca langkah hari ini, lalu sesuaikan target
  static Future<({bool sukses, String pesan})> sinkron(AppState state) async {
    if (!_didukung) {
      return (
        sukses: false,
        pesan: 'Health Connect hanya tersedia di perangkat Android.',
      );
    }
    try {
      await _pastikanSiap();
      final ok = await _health.requestAuthorization(_tipe, permissions: _izin);
      if (!ok) {
        return (
          sukses: false,
          pesan: 'Izin Health Connect belum diberikan.',
        );
      }

      final now = DateTime.now();
      final awalHari = DateTime(now.year, now.month, now.day);
      final langkah =
          await _health.getTotalStepsInInterval(awalHari, now) ?? 0;

      // Tambah +250 ml bila aktivitas harian cukup padat (>= 8.000 langkah)
      final bonus = hitungBonusLangkah(langkah);
      state.setBonusAktivitas(bonus);

      return (
        sukses: true,
        pesan: bonus > 0
            ? '$langkah langkah hari ini · target +$bonus ml.'
            : '$langkah langkah hari ini · terhubung ke Health Connect.',
      );
    } catch (e) {
      debugPrint('Gagal sinkron Health Connect: $e');
      return (
        sukses: false,
        pesan: 'Pastikan aplikasi Health Connect terpasang di HP ini.',
      );
    }
  }

  // Catat minum air ke Health Connect jika izin sudah aktif
  static Future<void> catatAir(int ml, DateTime waktu) async {
    if (!_didukung || ml <= 0) return;
    try {
      await _pastikanSiap();
      final adaIzin =
          (await _health.hasPermissions(
            const [HealthDataType.WATER],
            permissions: const [HealthDataAccess.WRITE],
          )) ??
          false;
      if (!adaIzin) return;

      await _health.writeHealthData(
        value: ml / 1000.0, // liter
        type: HealthDataType.WATER,
        startTime: waktu,
        endTime: waktu.add(const Duration(minutes: 1)),
      );
    } catch (e) {
      debugPrint('Gagal menulis air ke Health Connect: $e');
    }
  }
}

// Tambahan target (ml) berdasarkan jumlah langkah hari ini.
int hitungBonusLangkah(int langkah) {
  if (langkah >= 12000) return 400;
  if (langkah >= 8000) return 250;
  return 0;
}
