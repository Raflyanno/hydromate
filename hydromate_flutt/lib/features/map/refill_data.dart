import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../core/supabase_config.dart';

enum JenisRefill { dispenser, refill, galon, toko }

extension JenisRefillInfo on JenisRefill {
  String get label => switch (this) {
    JenisRefill.dispenser => 'Dispenser',
    JenisRefill.refill => 'Refill station',
    JenisRefill.galon => 'Isi ulang galon',
    JenisRefill.toko => 'Toko & minimarket',
  };

  IconData get ikon => switch (this) {
    JenisRefill.dispenser => Icons.water_drop,
    JenisRefill.refill => Icons.local_drink,
    JenisRefill.galon => Icons.propane_tank_outlined,
    JenisRefill.toko => Icons.storefront_outlined,
  };

  Color get warna => switch (this) {
    JenisRefill.dispenser => const Color(0xFF1E6FE0),
    JenisRefill.refill => const Color(0xFF35C9D6),
    JenisRefill.galon => const Color(0xFF7A5AF8),
    JenisRefill.toko => const Color(0xFF0E9F6E),
  };
}

// Satu titik isi ulang air minum
class TitikRefill {
  final String nama;
  final String keterangan;
  final JenisRefill jenis;
  final bool gratis;
  final String jamBuka;
  final LatLng posisi;

  const TitikRefill({
    required this.nama,
    required this.keterangan,
    required this.jenis,
    required this.gratis,
    required this.jamBuka,
    required this.posisi,
  });

  factory TitikRefill.dariBaris(Map<String, dynamic> r) => TitikRefill(
    nama: r['nama'] as String,
    keterangan: r['keterangan'] as String? ?? '',
    jenis: JenisRefill.values.byName(r['jenis'] as String),
    gratis: r['gratis'] as bool? ?? true,
    jamBuka: r['jam_buka'] as String? ?? '-',
    posisi: LatLng((r['lat'] as num).toDouble(), (r['lng'] as num).toDouble()),
  );
}

// Pusat kampus Unsoed Grendeng, Purwokerto
const pusatKampus = LatLng(-7.4296, 109.2538);

// Data bawaan (koordinat perkiraan; sama dengan seed di supabase/schema.sql)
const titikBawaan = [
  TitikRefill(
    nama: 'Perpustakaan Pusat',
    keterangan: 'Dispenser di lobi lantai 1',
    jenis: JenisRefill.dispenser,
    gratis: true,
    jamBuka: '07.30–20.00',
    posisi: LatLng(-7.4285, 109.2525),
  ),
  TitikRefill(
    nama: 'Gedung Rektorat',
    keterangan: 'Dispenser dekat ruang tunggu layanan',
    jenis: JenisRefill.dispenser,
    gratis: true,
    jamBuka: '07.30–16.00',
    posisi: LatLng(-7.4299, 109.2533),
  ),
  TitikRefill(
    nama: 'Masjid Fatimatuzzahra',
    keterangan: 'Kran air minum di area wudu utara',
    jenis: JenisRefill.refill,
    gratis: true,
    jamBuka: '04.00–21.00',
    posisi: LatLng(-7.4307, 109.2546),
  ),
  TitikRefill(
    nama: 'GOR Soesilo Soedarman',
    keterangan: 'Refill station di pintu masuk',
    jenis: JenisRefill.refill,
    gratis: true,
    jamBuka: '06.00–21.00',
    posisi: LatLng(-7.4318, 109.2522),
  ),
  TitikRefill(
    nama: 'Kantin Pusat',
    keterangan: 'Isi ulang galon, bayar per botol',
    jenis: JenisRefill.galon,
    gratis: false,
    jamBuka: '07.00–17.00',
    posisi: LatLng(-7.4292, 109.2556),
  ),
  TitikRefill(
    nama: 'Gedung PKM',
    keterangan: 'Dispenser sekretariat UKM',
    jenis: JenisRefill.dispenser,
    gratis: true,
    jamBuka: '08.00–21.00',
    posisi: LatLng(-7.4278, 109.2541),
  ),
];

// Ambil titik disetujui dari Supabase bila tersedia, selain itu pakai bawaan
Future<List<TitikRefill>> muatTitikRefill() async {
  if (!SupabaseConfig.aktif) return titikBawaan;
  try {
    final rows = await SupabaseConfig.client
        .from('titik_refill')
        .select()
        .eq('disetujui', true);
    final hasil = rows.map(TitikRefill.dariBaris).toList();
    return hasil.isEmpty ? titikBawaan : hasil;
  } catch (e) {
    debugPrint('Gagal memuat titik refill: $e');
    return titikBawaan;
  }
}

// Ajukan titik isi ulang baru oleh pengguna (menunggu moderasi admin)
Future<String?> ajukanTitikRefill(TitikRefill titik) async {
  if (!SupabaseConfig.aktif) {
    return 'Pengajuan titik memerlukan koneksi ke server (Supabase belum aktif).';
  }
  try {
    final id = await SupabaseConfig.pastikanMasuk();
    if (id == null) return 'Gagal masuk ke server.';
    await SupabaseConfig.client.from('titik_refill').insert({
      'nama': titik.nama,
      'keterangan': titik.keterangan,
      'jenis': titik.jenis.name,
      'gratis': titik.gratis,
      'jam_buka': titik.jamBuka,
      'lat': titik.posisi.latitude,
      'lng': titik.posisi.longitude,
      'disetujui': false,
    });
    return null;
  } catch (e) {
    debugPrint('Gagal mengajukan titik refill: $e');
    return 'Gagal mengirim usulan titik. Coba lagi nanti.';
  }
}

// Ambil warung, toko, minimarket (Alfamart/Indomaret), depot air, dan keran
// minum umum di sekitar [pusat] dari OpenStreetMap Overpass API (gratis).
Future<List<TitikRefill>> muatTempatSekitar(
  LatLng pusat, {
  int radiusMeter = 1200,
}) async {
  final lat = pusat.latitude.toStringAsFixed(5);
  final lng = pusat.longitude.toStringAsFixed(5);
  final query =
      '[out:json][timeout:8];('
      'node["amenity"="drinking_water"](around:$radiusMeter,$lat,$lng);'
      'node["shop"="convenience"](around:$radiusMeter,$lat,$lng);'
      'way["shop"="convenience"](around:$radiusMeter,$lat,$lng);'
      'node["shop"="water"](around:$radiusMeter,$lat,$lng);'
      'node["shop"="beverages"](around:$radiusMeter,$lat,$lng);'
      ');out center 35;';

  try {
    final res = await http
        .post(
          Uri.https('overpass-api.de', '/api/interpreter'),
          body: {'data': query},
        )
        .timeout(const Duration(seconds: 9));
    if (res.statusCode != 200) return const [];
    return parseOverpassJson(res.body);
  } catch (e) {
    debugPrint('Gagal memuat tempat sekitar Overpass: $e');
    return const [];
  }
}

// Parse respons JSON Overpass API menjadi daftar TitikRefill.
List<TitikRefill> parseOverpassJson(String raw) {
  final data = jsonDecode(raw) as Map<String, dynamic>;
  final elements = (data['elements'] as List? ?? []).cast<Map<String, dynamic>>();
  final hasil = <TitikRefill>[];
  final dilihat = <String>{};

  for (final el in elements) {
    final tags = el['tags'] as Map<String, dynamic>?;
    if (tags == null) continue;

    final center = el['center'] as Map<String, dynamic>?;
    final lat = (el['lat'] ?? center?['lat']) as num?;
    final lng = (el['lon'] ?? center?['lon']) as num?;
    if (lat == null || lng == null) continue;

    final amenity = tags['amenity'] as String?;
    final shop = tags['shop'] as String?;

    final JenisRefill jenis;
    final bool gratis;
    final String namaBawaan;
    final String ketBawaan;

    if (amenity == 'drinking_water') {
      jenis = JenisRefill.refill;
      gratis = true;
      namaBawaan = 'Keran air minum';
      ketBawaan = 'Sumber air minum umum (OpenStreetMap)';
    } else if (shop == 'water' || shop == 'beverages') {
      jenis = JenisRefill.galon;
      gratis = false;
      namaBawaan = 'Depot air minum';
      ketBawaan = 'Isi ulang air / minuman (OpenStreetMap)';
    } else {
      jenis = JenisRefill.toko;
      gratis = false;
      namaBawaan = 'Toko / warung';
      ketBawaan = 'Minimarket atau warung sekitar';
    }

    final nama = (tags['name'] as String?)?.trim();
    final namaFinal = (nama != null && nama.isNotEmpty) ? nama : namaBawaan;
    final jalan = (tags['addr:street'] as String?)?.trim();
    final ketFinal = (jalan != null && jalan.isNotEmpty)
        ? '$ketBawaan · $jalan'
        : ketBawaan;
    final jam = (tags['opening_hours'] as String?)?.trim();

    final kunci =
        '${namaFinal.toLowerCase()}_${lat.toStringAsFixed(4)}_${lng.toStringAsFixed(4)}';
    if (!dilihat.add(kunci)) continue;

    hasil.add(
      TitikRefill(
        nama: namaFinal,
        keterangan: ketFinal,
        jenis: jenis,
        gratis: gratis,
        jamBuka: (jam != null && jam.isNotEmpty) ? jam : 'Cek di lokasi',
        posisi: LatLng(lat.toDouble(), lng.toDouble()),
      ),
    );
  }
  return hasil;
}
