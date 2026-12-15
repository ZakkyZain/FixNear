import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../../../core/utils/geo.dart';
import 'directions_service.dart';

class TrackingUpdate {
  const TrackingUpdate({
    required this.position,
    required this.remainingMeters,
    required this.remainingSeconds,
    required this.progress,
    required this.arrived,
    this.route,
    this.live = true,
  });

  final LatLng position;
  final int remainingMeters;
  final int remainingSeconds;
  final double progress;
  final bool arrived;

  /// Rute terbaru kalau berubah sejak update sebelumnya (teknisi menyimpang atau baru mulai jalan).
  final RouteInfo? route;

  /// False bila teknisi belum membagikan GPS-nya (posisi hanya perkiraan dari profilnya).
  final bool live;
}

abstract class TrackingService {
  Stream<TrackingUpdate> track({required String orderId, required RouteInfo route});
}

class SimulatedTrackingService implements TrackingService {
  const SimulatedTrackingService({this.speedUp = 6});

  final double speedUp;

  @override
  Stream<TrackingUpdate> track({
    required String orderId,
    required RouteInfo route,
  }) async* {
    final pts = route.points;
    final cum = cumulativeDistances(pts);
    final total = cum.last;
    final avgSpeed = total / math.max(route.durationSeconds, 1);
    var traveled = 0.0;
    while (true) {
      final remaining = math.max(total - traveled, 0.0);
      yield TrackingUpdate(
        position: pointAtDistance(pts, cum, traveled),
        remainingMeters: remaining.round(),
        remainingSeconds: avgSpeed <= 0 ? 0 : (remaining / avgSpeed).round(),
        progress: total <= 0 ? 1.0 : (traveled / total).clamp(0.0, 1.0).toDouble(),
        arrived: remaining <= 0,
      );
      if (remaining <= 0) break;
      await Future<void>.delayed(const Duration(seconds: 1));
      traveled += avgSpeed * speedUp;
    }
  }
}
