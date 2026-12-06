import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:latlong2/latlong.dart';

import '../../../core/api/api_client.dart';
import '../../../core/utils/geo.dart';
import 'directions_service.dart';
import 'tracking_service.dart';

/// Posisi teknisi sungguhan dari server (`GET /orders/{code}/tracking`), diambil berkala.
/// Rute ke alamat pelanggan dihitung ulang (OSRM) kalau teknisi menyimpang dari rute.
class LiveTrackingService implements TrackingService {
  const LiveTrackingService({this.interval = const Duration(seconds: 4)});

  final Duration interval;

  /// Teknisi dianggap tiba bila sudah sedekat ini dari tujuan (meter).
  static const arriveMeters = 40;

  /// Hitung ulang rute bila teknisi sudah sejauh ini dari titik awal rute terakhir (meter).
  static const rerouteMeters = 150;

  @override
  Stream<TrackingUpdate> track({
    required String orderId,
    required RouteInfo route,
  }) async* {
    var current = route;
    LatLng? routeFrom = route.points.isEmpty ? null : route.points.first;

    while (true) {
      Map<String, dynamic>? data;
      try {
        data = await ApiClient.get('/orders/$orderId/tracking');
      } on ApiException catch (e) {
        debugPrint('Ambil lokasi teknisi gagal: ${e.message}');
        data = null; // jaringan putus sebentar; coba lagi pada putaran berikutnya
      }

      if (data != null) {
        final tech = data['technician'];
        final dest = data['destination'] as Map<String, dynamic>;
        final status = data['status'] as String;
        final destination = LatLng(
          (dest['latitude'] as num).toDouble(),
          (dest['longitude'] as num).toDouble(),
        );

        if (tech is Map<String, dynamic>) {
          final pos = LatLng(
            (tech['latitude'] as num).toDouble(),
            (tech['longitude'] as num).toDouble(),
          );

          RouteInfo? changed;
          final moved = routeFrom == null ? double.infinity : distanceBetween(routeFrom, pos);
          if (moved > rerouteMeters) {
            current = await DirectionsService.route(pos, destination);
            routeFrom = pos;
            changed = current;
          }

          final remaining = _remainingMeters(current, pos);
          final ratio = current.distanceMeters <= 0 ? 0.0 : remaining / current.distanceMeters;
          final seconds = (current.durationSeconds * ratio).round();
          final arrived = status == 'working' || status == 'done' || remaining <= arriveMeters;

          yield TrackingUpdate(
            position: pos,
            remainingMeters: arrived ? 0 : remaining.round(),
            remainingSeconds: arrived ? 0 : seconds,
            progress: arrived ? 1.0 : (1 - ratio).clamp(0.0, 1.0).toDouble(),
            arrived: arrived,
            route: changed,
            live: tech['live'] == true,
          );

          if (arrived || status == 'cancelled') return;
        }
      }
      await Future<void>.delayed(interval);
    }
  }

  /// Sisa jarak lewat rute: dari titik rute terdekat ke teknisi sampai ujung rute.
  double _remainingMeters(RouteInfo route, LatLng pos) {
    final pts = route.points;
    if (pts.length < 2) return distanceBetween(pos, pts.isEmpty ? pos : pts.last);
    final cum = cumulativeDistances(pts);
    var best = 0;
    var bestDist = double.infinity;
    for (var i = 0; i < pts.length; i++) {
      final d = distanceBetween(pos, pts[i]);
      if (d < bestDist) {
        bestDist = d;
        best = i;
      }
    }
    return math.max(cum.last - cum[best], 0.0) + bestDist;
  }
}
