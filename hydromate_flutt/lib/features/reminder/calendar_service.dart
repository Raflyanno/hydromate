import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../../core/app_state.dart';
import '../../core/models.dart';

// Hasil impor jadwal dari Google Calendar.
typedef HasilImporKalender = ({bool sukses, int jumlahBaru, String pesan});

// Mengimpor acara minggu ini dari Google Calendar ke jadwal HydroMate.
// Membutuhkan Google OAuth Client ID (SHA-1 di Google Cloud Console) pada
// build Android agar sign-in berjalan.
class CalendarService {
  CalendarService._();

  static const _scopeKalender =
      'https://www.googleapis.com/auth/calendar.readonly';

  static final _googleSignIn = GoogleSignIn(scopes: const [_scopeKalender]);

  static Future<bool> sudahTerhubung() async {
    try {
      return await _googleSignIn.isSignedIn();
    } catch (_) {
      return false;
    }
  }

  static Future<HasilImporKalender> imporMingguIni(AppState state) async {
    try {
      final akun =
          await _googleSignIn.signInSilently() ?? await _googleSignIn.signIn();
      if (akun == null) {
        return (
          sukses: false,
          jumlahBaru: 0,
          pesan: 'Login Google dibatalkan.',
        );
      }

      final headers = await akun.authHeaders;
      final now = DateTime.now();
      final awalMinggu = DateTime(
        now.year,
        now.month,
        now.day - (now.weekday - 1),
      );
      final akhirMinggu = awalMinggu.add(const Duration(days: 7));

      final uri = Uri.https(
        'www.googleapis.com',
        '/calendar/v3/calendars/primary/events',
        {
          'timeMin': awalMinggu.toUtc().toIso8601String(),
          'timeMax': akhirMinggu.toUtc().toIso8601String(),
          'singleEvents': 'true',
          'orderBy': 'startTime',
        },
      );

      final res = await http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) {
        return (
          sukses: false,
          jumlahBaru: 0,
          pesan: 'Gagal membaca Google Calendar (kode ${res.statusCode}).',
        );
      }

      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final items = (body['items'] as List? ?? []).cast<Map<String, dynamic>>();
      final jadwalBaru = parseAcaraKalender(items);

      var tambah = 0;
      for (final j in jadwalBaru) {
        final duplikat = state.schedules.any(
          (e) =>
              e.hari == j.hari &&
              e.jamMulai == j.jamMulai &&
              e.jamSelesai == j.jamSelesai,
        );
        if (!duplikat) {
          state.addSchedule(j);
          tambah++;
        }
      }

      return (
        sukses: true,
        jumlahBaru: tambah,
        pesan: tambah == 0
            ? 'Tidak ada jadwal baru minggu ini di Google Calendar.'
            : '$tambah jadwal diimpor dari Google Calendar.',
      );
    } catch (e) {
      debugPrint('Gagal impor Google Calendar: $e');
      return (
        sukses: false,
        jumlahBaru: 0,
        pesan: 'Tidak dapat terhubung ke Google Calendar. Pastikan Google Play '
            'Services & OAuth sudah dikonfigurasi.',
      );
    }
  }

  // Konversi event JSON Google Calendar menjadi ClassSchedule (lewatkan acara seharian)
  static List<ClassSchedule> parseAcaraKalender(
    List<Map<String, dynamic>> items,
  ) {
    final hasil = <ClassSchedule>[];
    for (final item in items) {
      final startMap = item['start'] as Map<String, dynamic>?;
      final endMap = item['end'] as Map<String, dynamic>?;
      final startStr = startMap?['dateTime'] as String?;
      final endStr = endMap?['dateTime'] as String?;
      if (startStr == null || endStr == null) continue;

      final start = DateTime.tryParse(startStr)?.toLocal();
      final end = DateTime.tryParse(endStr)?.toLocal();
      if (start == null || end == null) continue;

      final mulai = start.hour * 60 + start.minute;
      final selesai = end.hour * 60 + end.minute;
      if (selesai <= mulai) continue;

      hasil.add(
        ClassSchedule(
          hari: start.weekday,
          jamMulai: mulai,
          jamSelesai: selesai,
          nama: (item['summary'] as String? ?? '').trim(),
        ),
      );
    }
    return hasil;
  }
}
