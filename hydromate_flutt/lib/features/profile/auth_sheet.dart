import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../core/app_state.dart';
import '../../core/sync_service.dart';

// Bottom sheet Masuk / Daftar akun untuk sinkronisasi cloud
Future<bool> showAuthSheet(BuildContext context, {bool awalDaftar = false}) async {
  final hasil = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _AuthSheet(awalDaftar: awalDaftar),
  );
  return hasil == true;
}

class _AuthSheet extends StatefulWidget {
  final bool awalDaftar;

  const _AuthSheet({required this.awalDaftar});

  @override
  State<_AuthSheet> createState() => _AuthSheetState();
}

class _AuthSheetState extends State<_AuthSheet> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  late bool _daftar;
  bool _proses = false;
  bool _sembunyi = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _daftar = widget.awalDaftar;
  }

  @override
  void dispose() {
    _email.dispose();
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _proses = true;
      _galat = null;
    });
    final state = context.read<AppState>();
    final err = _daftar
        ? await SyncService.daftar(_email.text, _sandi.text, state)
        : await SyncService.masuk(_email.text, _sandi.text, state);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _proses = false;
        _galat = err;
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + inset),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _daftar ? 'Buat akun HydroMate' : 'Masuk ke HydroMate',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              _daftar
                  ? 'Cadangkan progres, jadwal, dan streak agar tidak hilang '
                        'saat ganti HP.'
                  : 'Pulihkan profil, jadwal kuliah, dan riwayat minummu.',
              style: const TextStyle(color: AppColors.teksRedup),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (v) {
                final t = (v ?? '').trim();
                if (t.isEmpty || !t.contains('@')) {
                  return 'Masukkan alamat email yang valid';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _sandi,
              obscureText: _sembunyi,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _proses ? null : _kirim(),
              decoration: InputDecoration(
                labelText: 'Kata sandi',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _sembunyi = !_sembunyi),
                  icon: Icon(
                    _sembunyi ? Icons.visibility_off : Icons.visibility,
                  ),
                ),
              ),
              validator: (v) {
                if ((v ?? '').length < 6) {
                  return 'Kata sandi minimal 6 karakter';
                }
                return null;
              },
            ),
            if (_galat != null) ...[
              const SizedBox(height: 12),
              Text(
                _galat!,
                style: const TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _proses ? null : _kirim,
              child: _proses
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Text(_daftar ? 'Daftar & cadangkan' : 'Masuk'),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _daftar ? 'Sudah punya akun? ' : 'Belum punya akun? ',
                  style: const TextStyle(color: AppColors.teksRedup),
                ),
                TautanTeks(
                  _daftar ? 'Masuk' : 'Daftar',
                  onTap: _proses
                      ? () {}
                      : () => setState(() {
                          _daftar = !_daftar;
                          _galat = null;
                        }),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
