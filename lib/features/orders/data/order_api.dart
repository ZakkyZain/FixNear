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
      if (d.voucherApplied) 'voucher': BookingDraft.voucherCode,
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

  static Future<void> reschedule(String code, DateTime when) async {
    await ApiClient.post('/orders/$code/reschedule', body: {'scheduled_at': scheduleParam(when)});
    await OrderStore.refresh();
  }
}

/// Format yang diminta server: "2026-12-01 15:00".
String scheduleParam(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
}
