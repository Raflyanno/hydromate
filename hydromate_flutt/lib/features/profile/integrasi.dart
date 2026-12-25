import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../core/app_state.dart';
import '../../core/health_service.dart';
import '../../core/location_service.dart';
import '../reminder/calendar_service.dart';
import '../reminder/reminder_service.dart';

// Daftar izin & integrasi aktif (notifikasi, lokasi, Google Calendar, Health Connect).
class DaftarIntegrasi extends StatefulWidget {
  const DaftarIntegrasi({super.key});

  @override
  State<DaftarIntegrasi> createState() => _DaftarIntegrasiState();
}

class _DaftarIntegrasiState extends State<DaftarIntegrasi> {
  bool? _notifikasi; // null = belum diminta
  bool? _lokasi;
  bool? _kalender;
  bool? _kesehatan;

  @override
  void initState() {
    super.initState();
    LocationService.sudahDiizinkan().then((ok) {
      if (mounted && ok) setState(() => _lokasi = true);
    });
    CalendarService.sudahTerhubung().then((ok) {
      if (mounted && ok) setState(() => _kalender = true);
    });
    HealthService.sudahDiizinkan().then((ok) {
      if (mounted && ok) setState(() => _kesehatan = true);
    });
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _imporKalender() async {
    final hasil = await CalendarService.imporMingguIni(
      context.read<AppState>(),
    );
    if (!mounted) return;
    setState(() => _kalender = hasil.sukses);
    _pesan(hasil.pesan);
  }

  Future<void> _hubungkanKesehatan() async {
    final hasil = await HealthService.sinkron(context.read<AppState>());
    if (!mounted) return;
    setState(() => _kesehatan = hasil.sukses);
    _pesan(hasil.pesan);
  }

  Future<void> _izinkanNotifikasi() async {
    final ok = await ReminderService.mintaIzin();
    if (!mounted) return;
    setState(() => _notifikasi = ok);
    if (!ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Notifikasi belum diizinkan. Bisa diaktifkan lewat '
              'Pengaturan HP › Aplikasi › HydroMate.',
            ),
          ),
        );
    }
  }

  Future<void> _izinkanLokasi() async {
    final ok = await LocationService.mintaIzin();
    if (!mounted) return;
    setState(() => _lokasi = ok);
    if (!ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Lokasi belum diizinkan atau GPS nonaktif. Cek Pengaturan HP › '
              'Aplikasi › HydroMate.',
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _KartuIntegrasi(
          ikon: Icons.notifications_active_outlined,
          judul: 'Notifikasi pengingat',
          sumber: 'Pengingat lokal di HP',
          isi:
              'Pengingat minum yang digeser keluar jam kuliah dan senyap '
              'saat sesi fokus.',
          badge: 'Disarankan',
          status: switch (_notifikasi) {
            null => 'Belum diminta',
            true => 'Diizinkan',
            false => 'Ditolak',
          },
          aksi: _notifikasi == true ? null : 'Izinkan notifikasi ›',
          onAksi: _izinkanNotifikasi,
          aktif: _notifikasi == true,
        ),
        const SizedBox(height: 14),
        _KartuIntegrasi(
          ikon: Icons.location_on_outlined,
          judul: 'Lokasi saat digunakan',
          sumber: 'Peta isi ulang & cuaca lokal',
          isi:
              'Cari titik isi ulang terdekat dan konteks cuaca lokal. Tanpa '
              'pelacakan terus-menerus.',
          status: switch (_lokasi) {
            null => 'Belum diminta',
            true => 'Diizinkan',
            false => 'Ditolak',
          },
          aksi: _lokasi == true ? null : 'Izinkan lokasi ›',
          onAksi: _izinkanLokasi,
          aktif: _lokasi == true,
        ),
        const SizedBox(height: 14),
        _KartuIntegrasi(
          ikon: Icons.calendar_month_outlined,
          judul: 'Kalender kuliah',
          sumber: 'Google Calendar',
          isi: 'Impor jadwal kuliah atau rapat agar pengingat tidak mengganggu.',
          status: switch (_kalender) {
            null => 'Belum terhubung',
            true => 'Terhubung',
            false => 'Belum berhasil',
          },
          aksi: _kalender == true ? 'Impor ulang ›' : 'Hubungkan ›',
          onAksi: _imporKalender,
          aktif: _kalender == true,
        ),
        const SizedBox(height: 14),
        _KartuIntegrasi(
          ikon: Icons.monitor_heart_outlined,
          judul: 'Kesehatan & aktivitas',
          sumber: 'Health Connect',
          isi:
              'Sesuaikan target dari jumlah langkah dan catat air minum ke '
              'Health Connect.',
          status: switch (_kesehatan) {
            null => 'Belum terhubung',
            true => 'Terhubung',
            false => 'Ditolak / belum siap',
          },
          aksi: _kesehatan == true ? 'Sinkronkan ›' : 'Hubungkan ›',
          onAksi: _hubungkanKesehatan,
          aktif: _kesehatan == true,
        ),
        const SizedBox(height: 16),
        const CatatanKecil(
          'Izin dipilih lewat layanan terkait. Akses bisa dicabut kapan saja '
          'di Pengaturan HP.',
          ikon: Icons.verified_user_outlined,
        ),
      ],
    );
  }
}

class _KartuIntegrasi extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String sumber;
  final String isi;
  final String badge;
  final String status;
  final String? aksi;
  final VoidCallback onAksi;
  final bool aktif;

  const _KartuIntegrasi({
    required this.ikon,
    required this.judul,
    required this.sumber,
    required this.isi,
    this.badge = 'Opsional',
    this.status = 'Belum terhubung',
    required this.aksi,
    required this.onAksi,
    this.aktif = false,
  });

  @override
  Widget build(BuildContext context) {
    final segeraHadir = aksi == 'Segera hadir';
    return KartuPutih(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IkonKotak(ikon, ukuran: 50),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      sumber,
                      style: const TextStyle(color: AppColors.teksRedup),
                    ),
                  ],
                ),
              ),
              PilLabel(badge, kapital: false),
            ],
          ),
          const SizedBox(height: 12),
          Text(isi, style: const TextStyle(fontSize: 15)),
          const SizedBox(height: 12),
          Row(
            children: [
              if (aktif)
                const Icon(
                  Icons.check_circle,
                  size: 18,
                  color: AppColors.sukses,
                ),
              if (aktif) const SizedBox(width: 6),
              Expanded(
                child: Text(
                  status,
                  style: TextStyle(
                    color: aktif ? AppColors.sukses : AppColors.teksRedup,
                    fontWeight: aktif ? FontWeight.w700 : null,
                  ),
                ),
              ),
              if (aksi != null)
                TautanTeks(
                  aksi!,
                  onTap: onAksi,
                  warna: segeraHadir ? AppColors.teksRedup : AppColors.primary,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
