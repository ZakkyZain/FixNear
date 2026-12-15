import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../../core/config/app_config.dart';
import '../../../core/utils/geo.dart';

class RouteInfo {
  const RouteInfo({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
    this.estimated = true,
  });

  final List<LatLng> points;
  final int distanceMeters;
  final int durationSeconds;

  /// True kalau rute hanya garis lurus perkiraan (OSRM gagal dijangkau).
  final bool estimated;
}

class DirectionsService {
  /// Rute mengikuti jalan dari OSRM; kalau gagal, garis lurus perkiraan.
  static Future<RouteInfo> route(LatLng start, LatLng end) async {
    final r = await _osrm(start, end);
    if (r == null) debugPrint('Rute memakai garis lurus (OSRM tidak terjangkau)');
    return r ?? _straightLine(start, end);
  }

  static Future<RouteInfo?> _osrm(LatLng a, LatLng b) async {
    try {
      final uri = Uri.https(
        AppConfig.osrmHost,
        '/route/v1/driving/${a.longitude},${a.latitude};${b.longitude},${b.latitude}',
        {'overview': 'full', 'geometries': 'polyline'},
      );
      // Browser melarang header User-Agent kustom, jadi hanya dikirim di Android/iOS.
      final res = await http
          .get(uri, headers: kIsWeb ? const {} : AppConfig.headers)
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) {
        debugPrint('OSRM gagal: HTTP ${res.statusCode} ${res.body}');
        return null;
      }
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['code'] != 'Ok') {
        debugPrint('OSRM gagal: code=${data['code']}');
        return null;
      }
      final r = (data['routes'] as List).first as Map<String, dynamic>;
      final points = decodePolyline(r['geometry'] as String);
      if (points.length < 2) return null;
      return RouteInfo(
        points: points,
        distanceMeters: (r['distance'] as num).round(),
        durationSeconds: (r['duration'] as num).round(),
        estimated: false,
      );
    } catch (e) {
      debugPrint('OSRM error: $e');
      return null;
    }
  }

  static RouteInfo _straightLine(LatLng a, LatLng b) {
    final dist = distanceBetween(a, b).round();
    final seconds = ((dist / 1000.0) / 25.0 * 3600).round();
    return RouteInfo(points: [a, b], distanceMeters: dist, durationSeconds: seconds);
  }
}

/// Dekoder encoded polyline Google (presisi 5 digit, format OSRM `polyline`).
List<LatLng> decodePolyline(String encoded) {
  final points = <LatLng>[];
  var index = 0, lat = 0, lng = 0;
  while (index < encoded.length) {
    var shift = 0, result = 0, b = 0;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    lat += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
    shift = 0;
    result = 0;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    lng += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
    points.add(LatLng(lat / 1e5, lng / 1e5));
  }
  return points;
}
