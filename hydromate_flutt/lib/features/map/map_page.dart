import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../core/app_state.dart';
import '../../core/location_service.dart';
import '../profile/settings_page.dart';
import '../tracker/catat_page.dart';
import 'refill_data.dart';

// Tab Isi ulang: peta titik isi ulang air minum di kampus
class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  static const _jarak = Distance();
  // Server tile peta bisa diganti saat build rilis komersial, misalnya:
  //   --dart-define=MAP_TILE_URL=https://api.maptiler.com/maps/streets-v2/{z}/{x}/{y}.png?key=KEY
  static const _tileUrl = String.fromEnvironment(
    'MAP_TILE_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  final _peta = MapController();
  List<TitikRefill> _titikDasar = titikBawaan;
  List<TitikRefill> _tempatSekitar = const [];
  TitikRefill? _dipilih;
  JenisRefill? _filter;
  bool _hanyaGratis = false;
  bool _muatSekitar = false;
  LatLng? _lokasiSaya;

  @override
  void initState() {
    super.initState();
    muatTitikRefill().then((t) {
      if (mounted) setState(() => _titikDasar = t);
    });
    LocationService.ambilPosisiSekarang().then((pos) {
      if (!mounted) return;
      if (pos != null) {
        setState(() => _lokasiSaya = pos);
        _cariSekitar(pos);
      } else {
        _cariSekitar(pusatKampus);
      }
    });
  }

  Future<void> _cariSekitar(LatLng pusat) async {
    if (_muatSekitar) return;
    setState(() => _muatSekitar = true);
    final sekitar = await muatTempatSekitar(pusat);
    if (!mounted) return;
    setState(() {
      _tempatSekitar = sekitar;
      _muatSekitar = false;
    });
  }

  Future<void> _cariAreaPeta() async {
    LatLng pusat;
    try {
      pusat = _peta.camera.center;
    } catch (_) {
      pusat = _lokasiSaya ?? pusatKampus;
    }
    await _cariSekitar(pusat);
  }

  @override
  void dispose() {
    _peta.dispose();
    super.dispose();
  }

  List<TitikRefill> get _tampil {
    final daftar = [..._titikDasar, ..._tempatSekitar]
        .where((t) => _filter == null || t.jenis == _filter)
        .where((t) => !_hanyaGratis || t.gratis)
        .toList();
    final saya = _lokasiSaya;
    if (saya != null) {
      daftar.sort(
        (a, b) => _jarak
            .as(LengthUnit.Meter, saya, a.posisi)
            .compareTo(_jarak.as(LengthUnit.Meter, saya, b.posisi)),
      );
    }
    return daftar;
  }

  String? _labelJarak(TitikRefill t) {
    final saya = _lokasiSaya;
    if (saya == null) return null;
    final m = _jarak.as(LengthUnit.Meter, saya, t.posisi).round();
    if (m < 1000) return '$m m';
    return '${(m / 1000).toStringAsFixed(1)} km';
  }

  Future<void> _aktifkanLokasi() async {
    final pos = await LocationService.ambilPosisiSekarang(mintaIzin: true);
    if (!mounted) return;
    if (pos == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Izin lokasi belum aktif. Cek Pengaturan HP › Aplikasi › '
              'HydroMate.',
            ),
          ),
        );
      return;
    }
    setState(() => _lokasiSaya = pos);
    _peta.move(pos, 17);
    _cariSekitar(pos);
  }

  void _pilih(TitikRefill t) {
    HapticFeedback.selectionClick();
    setState(() => _dipilih = t);
    _peta.move(t.posisi, 18);
  }

  Future<void> _ajukanTitik() async {
    LatLng posisi;
    try {
      posisi = _lokasiSaya ?? _peta.camera.center;
    } catch (_) {
      posisi = _lokasiSaya ?? pusatKampus;
    }
    final dikirim = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AjukanTitikSheet(
        posisiAwal: posisi,
        pakaiGps: _lokasiSaya != null,
      ),
    );
    if (dikirim == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Usulan titik dikirim dan menunggu peninjauan.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final nama = context.select<AppState, String>((s) => s.profile?.nama ?? '');
    final tampil = _tampil;
    // Titik terpilih harus lolos filter; selain itu pakai titik pertama
    final dipilih = tampil.contains(_dipilih) ? _dipilih : tampil.firstOrNull;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        BarAtas(
          judul: 'Isi ulang di sekitarmu',
          kembali: false,
          logo: true,
          kanan: AvatarInisial(
            nama: nama,
            onTap: () => SettingsPage.buka(context),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(
              _lokasiSaya != null
                  ? Icons.my_location
                  : Icons.location_on_outlined,
              color: AppColors.primary,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _lokasiSaya != null
                        ? 'Lokasi aktif'
                        : 'Lokasi belum diaktifkan',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    _lokasiSaya != null
                        ? 'Diurutkan dari titik terdekat darimu.'
                        : 'Menampilkan titik isi ulang di sekitar kampus.',
                    style: const TextStyle(color: AppColors.teksRedup),
                  ),
                ],
              ),
            ),
            TautanTeks(
              _lokasiSaya != null ? 'Pusatkan ›' : 'Izinkan ›',
              onTap: _aktifkanLokasi,
            ),
          ],
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                label: const Text('Gratis'),
                avatar: const Icon(Icons.savings_outlined, size: 18),
                selected: _hanyaGratis,
                onSelected: (v) => setState(() => _hanyaGratis = v),
              ),
              for (final j in JenisRefill.values) ...[
                const SizedBox(width: 8),
                FilterChip(
                  label: Text(j.label),
                  avatar: Icon(j.ikon, size: 18, color: j.warna),
                  selected: _filter == j,
                  onSelected: (v) => setState(() => _filter = v ? j : null),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: SizedBox(
            height: 340,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _peta,
                  options: const MapOptions(
                    initialCenter: pusatKampus,
                    initialZoom: 16.5,
                    minZoom: 13,
                    maxZoom: 19,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: _tileUrl,
                      userAgentPackageName: 'com.hydromate.app',
                    ),
                    MarkerLayer(
                      markers: [
                        if (_lokasiSaya != null)
                          Marker(
                            point: _lokasiSaya!,
                            width: 24,
                            height: 24,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.4,
                                    ),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        for (final t in tampil)
                          Marker(
                            point: t.posisi,
                            width: 60,
                            height: 70,
                            alignment: Alignment.topCenter,
                            child: GestureDetector(
                              onTap: () => _pilih(t),
                              child: _Pin(
                                titik: t,
                                aktif: identical(t, dipilih),
                              ),
                            ),
                          ),
                      ],
                    ),
                    // Atribusi wajib OSM
                    const RichAttributionWidget(
                      alignment: AttributionAlignment.bottomLeft,
                      popupInitialDisplayDuration: Duration(seconds: 3),
                      attributions: [
                        TextSourceAttribution('OpenStreetMap contributors'),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  top: 14,
                  left: 14,
                  child: GestureDetector(
                    onTap: _muatSekitar ? null : _cariAreaPeta,
                    child: PilLabel(
                      _muatSekitar
                          ? 'Mencari toko & depot...'
                          : 'Cari toko di area ini',
                      ikon: _muatSekitar ? Icons.sync : Icons.search,
                      kapital: false,
                      latar: Colors.white,
                      warna: AppColors.primary,
                    ),
                  ),
                ),
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: TombolKotak(
                    ikon: Icons.gps_fixed,
                    tooltip: _lokasiSaya != null
                        ? 'Pusatkan ke lokasiku'
                        : 'Kembali ke kampus',
                    warnaIkon: AppColors.primary,
                    onTap: () => _peta.move(
                      _lokasiSaya ?? pusatKampus,
                      _lokasiSaya != null ? 17 : 16.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: dipilih == null
              ? const KartuPutih(
                  key: ValueKey('kosong'),
                  child: Text(
                    'Tidak ada titik untuk filter ini.',
                    textAlign: TextAlign.center,
                  ),
                )
              : _DetailTitik(
                  key: ValueKey(dipilih.nama),
                  titik: dipilih,
                  jarak: _labelJarak(dipilih),
                ),
        ),
        if (tampil.length > 1) ...[
          const JudulBagian('Titik lainnya'),
          for (final t in tampil.where((t) => !identical(t, dipilih)))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: KartuPutih(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                onTap: () => _pilih(t),
                child: Row(
                  children: [
                    IkonKotak(
                      t.jenis.ikon,
                      ukuran: 44,
                      warna: t.jenis.warna,
                      latar: t.jenis.warna.withValues(alpha: 0.12),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.nama,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${t.jenis.label} · ${t.jamBuka}'
                            '${_labelJarak(t) == null ? '' : ' · ${_labelJarak(t)}'}',
                            style: const TextStyle(color: AppColors.teksRedup),
                          ),
                        ],
                      ),
                    ),
                    _LabelHarga(gratis: t.gratis),
                  ],
                ),
              ),
            ),
        ],
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _ajukanTitik,
          icon: const Icon(Icons.add_location_alt_outlined),
          label: const Text('Ajukan titik isi ulang baru'),
        ),
      ],
    );
  }
}

// Pin peta: kotak membulat berisi tetes air, dengan tangkai kecil di bawah
class _Pin extends StatelessWidget {
  final TitikRefill titik;
  final bool aktif;

  const _Pin({required this.titik, required this.aktif});

  @override
  Widget build(BuildContext context) {
    final warna = aktif ? AppColors.primary : AppColors.aksen;
    return AnimatedScale(
      scale: aktif ? 1.2 : 0.95,
      alignment: Alignment.bottomCenter,
      duration: const Duration(milliseconds: 200),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: warna,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: warna.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(titik.jenis.ikon, color: Colors.white, size: 22),
          ),
          Container(width: 4, height: 12, color: warna),
        ],
      ),
    );
  }
}

class _LabelHarga extends StatelessWidget {
  final bool gratis;

  const _LabelHarga({required this.gratis});

  @override
  Widget build(BuildContext context) {
    return PilLabel(
      gratis ? 'Gratis' : 'Berbayar',
      kapital: false,
      warna: gratis ? AppColors.sukses : const Color(0xFFD9822B),
      latar: gratis ? const Color(0xFFE5F6EC) : AppColors.hangat,
    );
  }
}

class _DetailTitik extends StatelessWidget {
  final TitikRefill titik;
  final String? jarak;

  const _DetailTitik({super.key, required this.titik, this.jarak});

  Future<void> _bukaRute(BuildContext context) async {
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${titik.posisi.latitude},${titik.posisi.longitude}',
      'travelmode': 'walking',
    });
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka aplikasi peta.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return KartuPutih(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PilLabel(
                'Tersedia · ${titik.gratis ? 'gratis' : 'berbayar'}',
                ikon: Icons.check,
                kapital: false,
              ),
              const Spacer(),
              Text(
                titik.jamBuka,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            titik.nama,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            '${titik.jenis.label} · ${titik.keterangan}'
            '${jarak == null ? '' : ' · $jarak'}',
            style: const TextStyle(color: AppColors.teksRedup, fontSize: 15),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => bukaCatat(context, lokasi: titik.nama),
            icon: const Icon(Icons.local_drink_outlined),
            label: const Text('Catat isi ulang di sini'),
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: () => _bukaRute(context),
            icon: const Icon(Icons.near_me_outlined),
            label: const Text('Lihat rute jalan kaki'),
          ),
          const SizedBox(height: 4),
          const Text(
            'Koordinat perkiraan. Cek kondisi di lokasi sebelum mengisi.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.teksRedup, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

// Form pengajuan titik isi ulang baru oleh komunitas
class _AjukanTitikSheet extends StatefulWidget {
  final LatLng posisiAwal;
  final bool pakaiGps;

  const _AjukanTitikSheet({required this.posisiAwal, required this.pakaiGps});

  @override
  State<_AjukanTitikSheet> createState() => _AjukanTitikSheetState();
}

class _AjukanTitikSheetState extends State<_AjukanTitikSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _keterangan = TextEditingController();
  final _jamBuka = TextEditingController(text: '07.30–17.00');
  JenisRefill _jenis = JenisRefill.dispenser;
  bool _gratis = true;
  bool _kirim = false;
  String? _galat;

  @override
  void dispose() {
    _nama.dispose();
    _keterangan.dispose();
    _jamBuka.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _kirim = true;
      _galat = null;
    });
    final titik = TitikRefill(
      nama: _nama.text.trim(),
      keterangan: _keterangan.text.trim(),
      jenis: _jenis,
      gratis: _gratis,
      jamBuka: _jamBuka.text.trim().isEmpty ? '-' : _jamBuka.text.trim(),
      posisi: widget.posisiAwal,
    );
    final err = await ajukanTitikRefill(titik);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _kirim = false;
        _galat = err;
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + inset),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Ajukan titik isi ulang',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              widget.pakaiGps
                  ? 'Memakai koordinat GPS lokasimu saat ini.'
                  : 'Memakai koordinat pusat peta saat ini.',
              style: const TextStyle(color: AppColors.teksRedup),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nama,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama lokasi',
                hintText: 'Contoh: Gedung Teknik Sipil Lt. 1',
              ),
              validator: (v) => (v ?? '').trim().length < 3
                  ? 'Masukkan minimal 3 karakter'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _keterangan,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Keterangan (opsional)',
                hintText: 'Contoh: Dispenser dekat tangga timur',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _jamBuka,
              decoration: const InputDecoration(
                labelText: 'Jam buka',
                hintText: '07.30–17.00',
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final j in JenisRefill.values)
                  ChoiceChip(
                    label: Text(j.label),
                    selected: _jenis == j,
                    onSelected: (_) => setState(() => _jenis = j),
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Gratis untuk mahasiswa/umum',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              value: _gratis,
              onChanged: (v) => setState(() => _gratis = v),
            ),
            if (_galat != null) ...[
              const SizedBox(height: 8),
              Text(
                _galat!,
                style: const TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _kirim ? null : _simpan,
              child: _kirim
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Kirim usulan'),
            ),
          ],
        ),
      ),
    );
  }
}
