import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../core/app_state.dart';
import '../../core/purchase_service.dart';

// Bottom sheet penawaran HydroMate Pro (Freemium: fungsi dasar tetap gratis).
Future<bool> showProSheet(BuildContext context) async {
  final hasil = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _ProSheet(),
  );
  return hasil == true;
}

class _ProSheet extends StatefulWidget {
  const _ProSheet();

  @override
  State<_ProSheet> createState() => _ProSheetState();
}

class _ProSheetState extends State<_ProSheet> {
  bool _proses = false;
  String? _pesan;

  Future<void> _beli(String id) async {
    final cocok = PurchaseService.produk.where((p) => p.id == id).firstOrNull;
    if (cocok == null) {
      setState(
        () => _pesan =
            'Paket belum tersedia di Play Store saat ini. Pastikan ID produk '
            'sudah aktif di Play Console.',
      );
      return;
    }
    setState(() {
      _proses = true;
      _pesan = null;
    });
    final err = await PurchaseService.beli(cocok);
    if (!mounted) return;
    setState(() {
      _proses = false;
      _pesan = err;
    });
  }

  Future<void> _pulihkan() async {
    setState(() {
      _proses = true;
      _pesan = null;
    });
    final err = await PurchaseService.pulihkan();
    if (!mounted) return;
    final pro = context.read<AppState>().isPro;
    setState(() {
      _proses = false;
      _pesan = err ?? (pro ? null : 'Tidak ada pembelian Pro yang ditemukan.');
    });
    if (pro) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isPro = context.watch<AppState>().isPro;
    if (isPro) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.canPop(context)) Navigator.pop(context, true);
      });
    }

    final bulanan = PurchaseService.produk
        .where((p) => p.id == idProBulanan)
        .firstOrNull;
    final seumurHidup = PurchaseService.produk
        .where((p) => p.id == idProSeumurHidup)
        .firstOrNull;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              IkonKotak(
                Icons.workspace_premium_rounded,
                ukuran: 48,
                warna: Color(0xFFD9822B),
                latar: AppColors.hangat,
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HydroMate Pro',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Fitur dasar tetap gratis selamanya.',
                      style: TextStyle(color: AppColors.teksRedup),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const _KeunggulanPro(
            ikon: Icons.block_outlined,
            judul: 'Bebas iklan sepenuhnya',
            isi: 'Catat minuman lebih cepat tanpa gangguan iklan jeda.',
          ),
          const SizedBox(height: 10),
          const _KeunggulanPro(
            ikon: Icons.bar_chart_rounded,
            judul: 'Statistik 30 hari (bulanan)',
            isi: 'Pantau tren hidrasi dan konsistensi target sebulan penuh.',
          ),
          const SizedBox(height: 10),
          const _KeunggulanPro(
            ikon: Icons.cloud_sync_outlined,
            judul: 'Cadangan & sinkronisasi cloud',
            isi: 'Simpan profil, jadwal, dan riwayat ke akunmu saat ganti HP.',
          ),
          const SizedBox(height: 10),
          const _KeunggulanPro(
            ikon: Icons.file_download_outlined,
            judul: 'Ekspor data JSON',
            isi: 'Salin dan arsipkan seluruh catatan minummu kapan saja.',
          ),
          if (_pesan != null) ...[
            const SizedBox(height: 12),
            Text(
              _pesan!,
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _proses ? null : () => _beli(idProSeumurHidup),
            child: Text(
              seumurHidup != null
                  ? 'Sekali bayar · ${seumurHidup.price}'
                  : 'Pro Seumur Hidup',
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.tint,
              foregroundColor: AppColors.primary,
            ),
            onPressed: _proses ? null : () => _beli(idProBulanan),
            child: Text(
              bulanan != null
                  ? 'Langganan bulanan · ${bulanan.price}'
                  : 'Pro Bulanan',
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _proses ? null : _pulihkan,
            child: const Text('Pulihkan pembelian'),
          ),
          if (kDebugMode)
            TextButton(
              onPressed: () {
                context.read<AppState>().setPro(true);
                Navigator.pop(context, true);
              },
              child: const Text('Aktifkan Pro (Mode Debug)'),
            ),
        ],
      ),
    );
  }
}

class _KeunggulanPro extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String isi;

  const _KeunggulanPro({
    required this.ikon,
    required this.judul,
    required this.isi,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(ikon, color: AppColors.primary, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(isi, style: const TextStyle(color: AppColors.teksRedup)),
            ],
          ),
        ),
      ],
    );
  }
}
