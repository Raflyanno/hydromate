import 'dart:convert';

import 'package:http/http.dart' as http;

// Suhu saat ini (°C) dari Open-Meteo berdasarkan koordinat pengguna
// (default area Unsoed Purwokerto bila lokasi tidak tersedia).
// Mengembalikan null bila gagal (offline, timeout, format berubah).
Future<double?> ambilSuhuSekarang({double? lat, double? lng}) async {
  final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': (lat ?? -7.43).toStringAsFixed(4),
    'longitude': (lng ?? 109.25).toStringAsFixed(4),
    'current': 'temperature_2m',
  });
  try {
    final res = await http.get(uri).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return null;
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final current = data['current'] as Map<String, dynamic>?;
    return (current?['temperature_2m'] as num?)?.toDouble();
  } catch (_) {
    return null;
  }
}
