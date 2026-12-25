import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';

import 'app_state.dart';
import 'models.dart';

// Callback background saat tombol "+250 ml" di Home Screen Widget ditekan.
@pragma('vm:entry-point')
Future<void> widgetBackgroundCallback(Uri? uri) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (uri?.host != 'tambah') return;
  final ml = int.tryParse(uri?.queryParameters['ml'] ?? '250') ?? 250;

  final state = AppState();
  await state.load();
  state.addLog(DrinkLog(jenis: 'Air putih', ml: ml, waktu: DateTime.now()));
  await state.save();
  await WidgetService.perbarui(state);
}

// Sinkronisasi progres hidrasi ke Android Home Screen Widget.
class WidgetService {
  WidgetService._();

  static const _androidProvider = 'HydroMateWidgetProvider';

  static bool get _didukung =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> pantau(AppState state) async {
    if (!_didukung) return;
    try {
      await HomeWidget.registerInteractivityCallback(widgetBackgroundCallback);
      state.addListener(() => perbarui(state));
      await perbarui(state);
    } catch (e) {
      debugPrint('Gagal menyiapkan home widget: $e');
    }
  }

  static Future<void> perbarui(AppState state) async {
    if (!_didukung) return;
    try {
      await HomeWidget.saveWidgetData<int>(
        'efektif_ml',
        state.airEfektifHariIni.round(),
      );
      await HomeWidget.saveWidgetData<int>('target_ml', state.targetMl);
      await HomeWidget.updateWidget(androidName: _androidProvider);
    } catch (e) {
      debugPrint('Gagal memperbarui home widget: $e');
    }
  }
}
