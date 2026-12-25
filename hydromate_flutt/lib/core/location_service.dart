import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

// Layanan lokasi saat digunakan (aman dipanggil di mode web/test).
class LocationService {
  LocationService._();

  static const _timeout = Duration(seconds: 6);

  // Cek apakah izin lokasi sudah diberikan.
  static Future<bool> sudahDiizinkan() async {
    try {
      final izin = await Geolocator.checkPermission();
      return izin == LocationPermission.whileInUse ||
          izin == LocationPermission.always;
    } catch (_) {
      return false;
    }
  }

  // Minta izin lokasi dari pengguna; true bila diizinkan.
  static Future<bool> mintaIzin() async {
    try {
      final aktif = await Geolocator.isLocationServiceEnabled();
      if (!aktif) return false;
      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied) {
        izin = await Geolocator.requestPermission();
      }
      return izin == LocationPermission.whileInUse ||
          izin == LocationPermission.always;
    } catch (e) {
      debugPrint('Gagal meminta izin lokasi: $e');
      return false;
    }
  }

  // Ambil koordinat saat ini. Bila [mintaIzin] false, hanya ambil jika izin
  // sudah diberikan sebelumnya. Mengembalikan null bila gagal/ditolak.
  static Future<LatLng?> ambilPosisiSekarang({bool mintaIzin = false}) async {
    try {
      final aktif = await Geolocator.isLocationServiceEnabled();
      if (!aktif) return null;

      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied && mintaIzin) {
        izin = await Geolocator.requestPermission();
      }
      if (izin != LocationPermission.whileInUse &&
          izin != LocationPermission.always) {
        return null;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: _timeout,
        ),
      );
      return LatLng(pos.latitude, pos.longitude);
    } catch (e) {
      debugPrint('Gagal mengambil lokasi: $e');
      return null;
    }
  }
}
