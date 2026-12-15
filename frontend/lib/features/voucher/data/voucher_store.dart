import 'package:flutter/foundation.dart';

import '../../../core/api/api_client.dart';
import '../domain/models/voucher.dart';

class VoucherStore {
  /// Null selama belum berhasil dimuat dari server.
  static final ValueNotifier<List<Voucher>?> vouchers = ValueNotifier<List<Voucher>?>(null);

  static void clear() => vouchers.value = null;

  /// Muat daftar voucher. Melempar [ApiException] bila server tidak terjangkau.
  static Future<void> refresh() async {
    final data = await ApiClient.get('/vouchers');
    vouchers.value = [for (final v in data['vouchers'] as List) Voucher.fromJson(v as Map<String, dynamic>)];
  }

  /// Cek kode untuk biaya layanan [subtotal]. Melempar [ApiException] berisi alasan bila ditolak.
  static Future<VoucherCheck> check(String code, int subtotal) async {
    final d = await ApiClient.post('/vouchers/check', body: {'code': code, 'subtotal': subtotal});
    return VoucherCheck(d['code'] as String, (d['discount'] as num).toInt());
  }
}
