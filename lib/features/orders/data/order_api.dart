import 'package:image_picker/image_picker.dart';

import '../../../core/utils/schedule.dart';
import '../../../core/api/api_client.dart';
import '../../booking/domain/models/booking_draft.dart';
import '../domain/models/order.dart';

/// Panggilan API untuk pesanan milik pelanggan.
class OrderApi {
  /// Buat pesanan dari draf pemesanan, lalu unggah foto (kalau ada). Mengembalikan kode pesanan.
  /// Kegagalan unggah foto tidak membatalkan pesanan; pesanan sudah tercatat di server.
  static Future<String> create(BookingDraft d) async {
    final data = await ApiClient.post('/orders', body: {
      'service': d.service.slug,
      'package': d.package.label,
      'units': d.units,
      if (d.chosenTech != null) 'technician_id': int.tryParse(d.chosenTech!.id),
      'address': d.address.address,
      'landmark': d.landmark,
      'latitude': d.address.position.latitude,
      'longitude': d.address.position.longitude,
      'asap': d.asap,
      if (!d.asap) 'scheduled_at': d.scheduledAt,
      'notes': d.problemSummary,
      'payment': d.payment,
      if (d.voucherCode != null) 'voucher': d.voucherCode,
    });
    final code = data['code'] as String;

    if (d.photos.isNotEmpty) {
      try {
        await ApiClient.postPhotos('/orders/$code/photos', d.photos);
      } on ApiException {
        // pesanan tetap berjalan tanpa foto
      }
    }
    await OrderStore.refresh();
    return code;
  }

  static Future<OrderStatus?> statusOf(String code) async {
    try {
      final data = await ApiClient.get('/orders/$code');
      return orderStatusFromApi(data['status'] as String);
    } on ApiException {
      return null;
    }
  }

  /// Bayar pesanan non-tunai (simulasi: server hanya menandai lunas).
  static Future<void> pay(String code) async {
    await ApiClient.post('/orders/$code/pay');
    await OrderStore.refresh();
  }

  static Future<void> cancel(String code, {String? reason}) async {
    await ApiClient.post('/orders/$code/cancel', body: {if (reason != null && reason.isNotEmpty) 'reason': reason});
    await OrderStore.refresh();
  }

  /// Ajukan klaim garansi, lalu unggah foto bukti (kegagalan unggah foto tidak membatalkan klaim).
  static Future<void> claimWarranty(
    String code, {
    required String reason,
    required String description,
    required DateTime visitAt,
    List<XFile> photos = const [],
  }) async {
    await ApiClient.post('/orders/$code/warranty', body: {
      'reason': reason,
      'description': description,
      'visit_at': scheduleParam(visitAt),
    });
    if (photos.isNotEmpty) {
      try {
        await ApiClient.postPhotos('/orders/$code/photos', photos);
      } on ApiException {
        // klaim tetap tercatat tanpa foto
      }
    }
    await OrderStore.refresh();
  }

  static Future<void> reschedule(String code, DateTime when) async {
    await ApiClient.post('/orders/$code/reschedule', body: {'scheduled_at': scheduleParam(when)});
    await OrderStore.refresh();
  }
}
