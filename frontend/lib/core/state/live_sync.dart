import 'dart:async';

import '../api/api_client.dart';
import '../../features/address/data/address_store.dart';
import '../../features/chat/domain/models/chat.dart';
import '../../features/favorite/data/favorite_store.dart';
import '../../features/catalog/data/catalog_store.dart';
import '../../features/notifications/data/notification_store.dart';
import '../../features/orders/domain/models/order.dart';
import '../../features/technician/domain/models/job.dart';
import '../../features/voucher/data/voucher_store.dart';

/// Menyegarkan data dari server secara berkala selama pengguna login, supaya pelanggan melihat
/// teknisi menerima/berangkat dan teknisi melihat order baru tanpa membuka ulang halaman.
class LiveSync {
  static Timer? _timer;
  static bool _busy = false;
  static bool _technician = false;
  static String? _digest;
  static int _idle = 0;

  static void start({required bool technician}) {
    stop();
    _technician = technician;
    _digest = null;
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _tick());
  }

  /// Berhenti dan kosongkan data sesi (dipanggil saat keluar atau berganti akun).
  static void stop() {
    _timer?.cancel();
    _timer = null;
    _busy = false;
    OrderStore.clear();
    TechJobStore.clear();
    CatalogStore.clear();
    ChatStore.clear();
    NotificationStore.clear();
    AddressStore.clear();
    VoucherStore.clear();
    FavoriteStore.clear();
  }

  static Future<void> _tick() async {
    if (_busy) return;
    _busy = true;
    try {
      // Satu request ringan: data lengkap baru diambil bila sidik jari di server berubah
      // (atau tiap ~20 detik sebagai pengaman, dan selama beranda masih kosong).
      String? digest;
      try {
        digest = (await ApiClient.get('/sync'))['v'] as String?;
      } on ApiException {
        digest = null;
      }
      final needsCatalog = !_technician && CatalogStore.isEmpty;
      if (digest != null && digest == _digest && !needsCatalog && ++_idle < 10) return;
      _idle = 0;
      await Future.wait([
        _technician ? TechJobStore.refresh() : OrderStore.refresh(),
        ChatStore.refresh(),
        NotificationStore.refresh(),
        // Beranda kosong karena server tadi tidak terjangkau: isi lagi begitu tersambung.
        if (!_technician && CatalogStore.isEmpty) CatalogStore.loadAll(quiet: true),
      ]);
      _digest = digest;
    } finally {
      _busy = false;
    }
  }
}
