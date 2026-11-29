import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../../core/config/app_config.dart';
import '../domain/models/place.dart';

enum LocationFailure { serviceOff, denied, deniedForever, unknown }

class LocationResult {
  const LocationResult.ok(LatLng this.position) : failure = null;
  const LocationResult.fail(LocationFailure this.failure) : position = null;

  final LatLng? position;
  final LocationFailure? failure;

  bool get ok => position != null;

  String get message {
    switch (failure) {
      case LocationFailure.serviceOff:
        return 'GPS belum aktif. Nyalakan layanan lokasi di perangkat.';
      case LocationFailure.denied:
        return 'Izin lokasi ditolak. Izinkan agar FixNear bisa menemukan posisimu.';
      case LocationFailure.deniedForever:
        return 'Izin lokasi diblokir. Aktifkan lewat Pengaturan aplikasi.';
      default:
        return 'Gagal mengambil lokasi. Coba lagi.';
    }
  }
}

class LocationService {
  static Future<LocationResult> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.fail(LocationFailure.serviceOff);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult.fail(LocationFailure.denied);
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.fail(LocationFailure.deniedForever);
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LocationResult.ok(LatLng(pos.latitude, pos.longitude));
    } catch (_) {
      return const LocationResult.fail(LocationFailure.unknown);
    }
  }

  static Future<PickedPlace> reverse(LatLng p) async {
    final place = await _reverse(p);
    return place ??
        PickedPlace(
          position: p,
          address: '${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}',
        );
  }

  static Future<LatLng?> search(String query) async {
    try {
      final uri = Uri.https(AppConfig.nominatimHost, '/search', {
        'format': 'jsonv2',
        'q': query,
        'limit': '1',
        'countrycodes': 'id',
        'accept-language': 'id',
      });
      final res = await http.get(uri, headers: AppConfig.headers).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final list = jsonDecode(res.body) as List<dynamic>;
      if (list.isEmpty) return null;
      final first = list.first as Map<String, dynamic>;
      final lat = double.tryParse('${first['lat']}');
      final lon = double.tryParse('${first['lon']}');
      if (lat == null || lon == null) return null;
      return LatLng(lat, lon);
    } catch (_) {
      return null;
    }
  }

  static Future<PickedPlace?> _reverse(LatLng p) async {
    try {
      final uri = Uri.https(AppConfig.nominatimHost, '/reverse', {
        'format': 'jsonv2',
        'lat': '${p.latitude}',
        'lon': '${p.longitude}',
        'zoom': '18',
        'addressdetails': '1',
        'accept-language': 'id',
      });
      final res = await http.get(uri, headers: AppConfig.headers).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final addr = (data['address'] as Map<String, dynamic>?) ?? const {};
      String? pick(List<String> keys) {
        for (final k in keys) {
          final v = addr[k];
          if (v is String && v.trim().isNotEmpty) return v;
        }
        return null;
      }

      final road = pick(['road', 'pedestrian', 'path']);
      final house = pick(['house_number']);
      final street = road == null ? null : (house == null ? road : '$road No. $house');
      final district = pick(['suburb', 'village', 'neighbourhood', 'city_district']);
      final city = pick(['city', 'town', 'municipality', 'county']);
      final parts = <String>[];
      for (final v in [street, district, city, pick(['state'])]) {
        final t = v?.trim() ?? '';
        if (t.isNotEmpty && !parts.contains(t)) parts.add(t);
      }
      final address = parts.isNotEmpty ? parts.join(', ') : (data['display_name'] as String?);
      if (address == null || address.isEmpty) return null;
      return PickedPlace(position: p, address: address, area: district ?? city);
    } catch (_) {
      return null;
    }
  }
}
