import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'app_state.dart';

// ID produk di Google Play Console (ganti sesuai SKU Anda saat rilis)
const idProBulanan = 'hydromate_pro_monthly';
const idProSeumurHidup = 'hydromate_pro_lifetime';
const _idProduk = {idProBulanan, idProSeumurHidup};

// Layanan Google Play Billing untuk HydroMate Pro.
// Aman dipanggil di web, test, atau perangkat tanpa Play Store.
class PurchaseService {
  PurchaseService._();

  static StreamSubscription<List<PurchaseDetails>>? _sub;
  static AppState? _state;
  static List<ProductDetails> _produk = [];
  static bool _tersedia = false;

  static bool get tersedia => _tersedia;
  static List<ProductDetails> get produk => _produk;

  static Future<void> init(AppState state) async {
    _state = state;
    if (kIsWeb) return;
    try {
      final iap = InAppPurchase.instance;
      _tersedia = await iap.isAvailable();
      if (!_tersedia) return;

      _sub?.cancel();
      _sub = iap.purchaseStream.listen(
        _tanganiPembelian,
        onError: (Object e) => debugPrint('Error stream pembelian: $e'),
      );

      final res = await iap.queryProductDetails(_idProduk);
      _produk = res.productDetails;
    } catch (e) {
      debugPrint('InAppPurchase tidak tersedia: $e');
      _tersedia = false;
    }
  }

  static Future<void> _tanganiPembelian(List<PurchaseDetails> daftar) async {
    for (final p in daftar) {
      if (p.status == PurchaseStatus.purchased ||
          p.status == PurchaseStatus.restored) {
        _state?.setPro(true);
      }
      if (p.pendingCompletePurchase) {
        try {
          await InAppPurchase.instance.completePurchase(p);
        } catch (e) {
          debugPrint('Gagal menyelesaikan pembelian: $e');
        }
      }
    }
  }

  static Future<String?> beli(ProductDetails item) async {
    if (!_tersedia) return 'Toko Play Store tidak tersedia di perangkat ini.';
    try {
      final param = PurchaseParam(productDetails: item);
      final ok = item.id == idProSeumurHidup
          ? await InAppPurchase.instance.buyNonConsumable(purchaseParam: param)
          : await InAppPurchase.instance.buyConsumable(
              purchaseParam: param,
              autoConsume: false,
            );
      return ok ? null : 'Pembelian dibatalkan.';
    } catch (e) {
      return 'Gagal memulai pembayaran: $e';
    }
  }

  static Future<String?> pulihkan() async {
    if (!_tersedia) return 'Toko Play Store tidak tersedia di perangkat ini.';
    try {
      await InAppPurchase.instance.restorePurchases();
      return null;
    } catch (e) {
      return 'Gagal memulihkan pembelian: $e';
    }
  }
}
