import 'dart:async';

import '../../features/chat/domain/models/chat.dart';
import '../../features/home/data/catalog_store.dart';
import '../../features/home/data/notification_store.dart';
import '../../features/orders/domain/models/order.dart';
import '../../features/technician/domain/models/job.dart';

/// Menyegarkan data dari server secara berkala selama pengguna login, supaya pelanggan melihat
/// teknisi menerima/berangkat dan teknisi melihat order baru tanpa membuka ulang halaman.
class LiveSync {
  static Timer? _timer;
  static bool _busy = false;
  static bool _technician = false;

  static void start({required bool technician}) {
    stop();
    _technician = technician;
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _tick());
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
  }

  static Future<void> _tick() async {
    if (_busy) return;
    _busy = true;
    try {
      await Future.wait([
        _technician ? TechJobStore.refresh() : OrderStore.refresh(),
        ChatStore.refresh(),
        NotificationStore.refresh(),
        // Beranda kosong karena server tadi tidak terjangkau: isi lagi begitu tersambung.
        if (!_technician && CatalogStore.isEmpty) CatalogStore.loadAll(quiet: true),
      ]);
    } finally {
      _busy = false;
    }
  }
}
