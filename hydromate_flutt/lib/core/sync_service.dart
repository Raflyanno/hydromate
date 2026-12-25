import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_state.dart';
import 'supabase_config.dart';

// Sinkronisasi akun & backup cloud opsional (tabel data_pengguna di Supabase).
// Pengguna tetap bisa memakai aplikasi secara lokal/anonim tanpa login.
class SyncService {
  SyncService._();

  static const _tabel = 'data_pengguna';
  static Timer? _debounce;

  static bool get aktif => SupabaseConfig.aktif;

  static User? get _user =>
      aktif ? SupabaseConfig.client.auth.currentUser : null;

  // True bila pengguna sudah login dengan akun permanen (bukan anonim)
  static bool get sudahMasuk {
    final u = _user;
    return u != null && !u.isAnonymous;
  }

  static String? get email => sudahMasuk ? _user?.email : null;

  // Pantau perubahan AppState dan unggah otomatis bila sudah login
  static void pantau(AppState state) {
    state.addListener(() {
      if (!sudahMasuk || state.profile == null) return;
      _debounce?.cancel();
      _debounce = Timer(const Duration(seconds: 3), () => unggah(state));
    });
  }

  // Masuk dengan email & password, lalu pulihkan data cloud bila ada
  static Future<String?> masuk(
    String email,
    String password,
    AppState state,
  ) async {
    if (!aktif) {
      return 'Layanan akun belum aktif (konfigurasi Supabase belum dipasang).';
    }
    try {
      await SupabaseConfig.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      await unduh(state);
      return null;
    } on AuthException catch (e) {
      return _terjemahError(e.message);
    } catch (_) {
      return 'Gagal masuk. Periksa koneksi internetmu.';
    }
  }

  // Daftar akun baru; bila berhasil dan sudah ada data lokal, langsung unggah
  static Future<String?> daftar(
    String email,
    String password,
    AppState state,
  ) async {
    if (!aktif) {
      return 'Layanan akun belum aktif (konfigurasi Supabase belum dipasang).';
    }
    try {
      final res = await SupabaseConfig.client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      if (res.session == null) {
        return 'Cek emailmu untuk verifikasi akun, lalu masuk kembali.';
      }
      if (state.profile != null) await unggah(state);
      return null;
    } on AuthException catch (e) {
      return _terjemahError(e.message);
    } catch (_) {
      return 'Gagal mendaftar. Periksa koneksi internetmu.';
    }
  }

  static Future<void> keluar() async {
    if (!aktif) return;
    _debounce?.cancel();
    await SupabaseConfig.client.auth.signOut();
  }

  static Future<bool> unggah(AppState state) async {
    if (!sudahMasuk || state.profile == null) return false;
    try {
      final id = _user!.id;
      await SupabaseConfig.client.from(_tabel).upsert({
        'id': id,
        'data': state.toJson(),
        'diperbarui': DateTime.now().toUtc().toIso8601String(),
      });
      return true;
    } catch (e) {
      debugPrint('Gagal unggah data cloud: $e');
      return false;
    }
  }

  static Future<bool> unduh(AppState state) async {
    if (!sudahMasuk) return false;
    try {
      final id = _user!.id;
      final row = await SupabaseConfig.client
          .from(_tabel)
          .select('data')
          .eq('id', id)
          .maybeSingle();
      final data = row?['data'];
      if (data is Map<String, dynamic>) {
        state.muatDariJson(data);
        return true;
      }
      // Belum ada backup di cloud; unggah data lokal jika sudah ada
      if (state.profile != null) await unggah(state);
      return false;
    } catch (e) {
      debugPrint('Gagal unduh data cloud: $e');
      return false;
    }
  }

  static Future<void> hapusDataCloud() async {
    if (!sudahMasuk) return;
    try {
      final id = _user!.id;
      await SupabaseConfig.client.from(_tabel).delete().eq('id', id);
    } catch (e) {
      debugPrint('Gagal menghapus data cloud: $e');
    }
  }

  static String _terjemahError(String pesan) {
    final p = pesan.toLowerCase();
    if (p.contains('invalid login credentials')) {
      return 'Email atau kata sandi salah.';
    }
    if (p.contains('already registered')) {
      return 'Email ini sudah terdaftar. Silakan masuk.';
    }
    if (p.contains('password')) {
      return 'Kata sandi minimal 6 karakter.';
    }
    if (p.contains('email')) {
      return 'Format email tidak valid.';
    }
    return pesan;
  }
}
