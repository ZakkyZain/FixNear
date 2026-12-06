import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:geolocator/geolocator.dart';

import '../../../core/api/api_client.dart';
import '../../../core/ui/messenger.dart';
import '../../tracking/data/location_service.dart';
import '../domain/models/job.dart';

/// Mengirim posisi GPS teknisi ke server selama ada pekerjaan berstatus "menuju lokasi",
/// supaya pelanggan bisa melacaknya di peta. Dipanggil dari [TechJobStore.refresh].
class TechLocationPublisher {
  static String? _code;
  static String? _blockedCode;
  static StreamSubscription<Position>? _sub;
  static Timer? _keepAlive;
  static Position? _last;
  static DateTime _lastSent = DateTime.fromMillisecondsSinceEpoch(0);

  /// Mulai/hentikan pengiriman sesuai daftar job terbaru.
  static void sync(Iterable<TechJob> jobs) {
    String? code;
    for (final j in jobs) {
      if (j.status == JobStatus.onTheWay) {
        code = j.id;
        break;
      }
    }
    if (code == _code) return;
    stop();
    if (code != null && code != _blockedCode) _start(code);
  }

  static void stop() {
    _sub?.cancel();
    _sub = null;
    _keepAlive?.cancel();
    _keepAlive = null;
    _code = null;
    _last = null;
  }

  static Future<void> _start(String code) async {
    _code = code;
    final first = await LocationService.current();
    if (_code != code) return; // dihentikan selagi menunggu izin
    if (!first.ok) {
      _blockedCode = code;
      _code = null;
      showToast('${first.message} Pelanggan belum bisa melacak posisimu.');
      return;
    }
    _blockedCode = null;

    await _send(code, first.position!.latitude, first.position!.longitude);
    if (_code != code) return;

    _sub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10),
    ).listen(
      (p) {
        _last = p;
        if (DateTime.now().difference(_lastSent) >= const Duration(seconds: 4)) {
          _send(code, p.latitude, p.longitude);
        }
      },
      onError: (Object e) => debugPrint('GPS error: $e'),
    );

    // Kalau teknisi diam (macet/menunggu), tetap kirim berkala supaya posisi tidak dianggap usang.
    _keepAlive = Timer.periodic(const Duration(seconds: 15), (_) {
      final p = _last;
      if (p != null && DateTime.now().difference(_lastSent) >= const Duration(seconds: 12)) {
        _send(code, p.latitude, p.longitude);
      }
    });
  }

  static Future<void> _send(String code, double lat, double lng) async {
    _lastSent = DateTime.now();
    try {
      await ApiClient.post('/jobs/$code/location', body: {'latitude': lat, 'longitude': lng});
    } on ApiException catch (e) {
      debugPrint('Kirim lokasi gagal: ${e.message}');
    }
  }
}
