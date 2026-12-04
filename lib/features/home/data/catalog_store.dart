import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/api/api_client.dart';
import '../../../core/state/user_location.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/geo.dart';
import '../../../core/ui/messenger.dart';
import 'mock_data.dart';
import 'subpage_data.dart';

/// Katalog layanan dan teknisi terdekat yang diambil dari backend.
class CatalogStore {
  static final ValueNotifier<List<ServiceEntry>> services = ValueNotifier<List<ServiceEntry>>([]);
  static final ValueNotifier<List<NearbyTechnician>> nearby = ValueNotifier<List<NearbyTechnician>>([]);

  static void clear() {
    services.value = [];
    nearby.value = [];
  }

  static Future<void> loadAll({bool quiet = false}) async {
    await Future.wait([loadServices(quiet: quiet), loadNearby(quiet: quiet)]);
  }

  static Future<void> loadServices({bool quiet = false}) async {
    try {
      final data = await ApiClient.get('/services', query: {'detail': '1'});
      services.value = [
        for (final s in data['services'] as List) ServiceEntry.fromJson(s as Map<String, dynamic>),
      ];
    } on ApiException catch (e) {
      if (!quiet) showToast(e.message);
    }
  }

  /// Teknisi terdekat dari lokasi pelanggan saat ini, semua kategori (untuk beranda).
  static Future<void> loadNearby({bool quiet = false}) async {
    try {
      nearby.value = await fetchNearby();
    } on ApiException catch (e) {
      if (!quiet) showToast(e.message);
    }
  }

  /// Daftar teknisi dari server. [serviceSlug] membatasi ke kategori layanan itu.
  static Future<List<NearbyTechnician>> fetchNearby({String? serviceSlug}) async {
    final center = userLocation.value.position;
    final data = await ApiClient.get('/technicians/nearby', query: {
      'lat': '${center.latitude}',
      'lng': '${center.longitude}',
      if (serviceSlug != null && serviceSlug.isNotEmpty) 'service': serviceSlug,
    });
    return [
      for (final t in data['technicians'] as List) _nearbyFromJson(t as Map<String, dynamic>, center),
    ];
  }

  static NearbyTechnician _nearbyFromJson(Map<String, dynamic> j, LatLng center) {
    final km = (j['distance_km'] as num?)?.toDouble() ?? 0;
    final rating = j['rating'] as num?;
    return NearbyTechnician(
      tech: Technician(
        id: '${j['id']}',
        name: shortName(j['name'] as String),
        skill: j['category'] as String,
        rating: rating == null ? 'Baru' : rating.toStringAsFixed(1),
        distance: formatDistance((km * 1000).round()),
        price: 'Mulai ${rupiah(j['rate_from'] as int)}',
        photoUrl: j['photo_url'] as String?,
        reviewsCount: j['reviews_count'] as int? ?? 0,
        rateFrom: j['rate_from'] as int,
      ),
      dLat: (j['latitude'] as num).toDouble() - center.latitude,
      dLng: (j['longitude'] as num).toDouble() - center.longitude,
      distanceKm: km,
      etaMinutes: j['eta_minutes'] as int? ?? 0,
      availableNow: j['available_now'] as bool? ?? true,
    );
  }

  static List<ReviewEntry> _reviews(dynamic raw) => [
        for (final r in (raw as List? ?? const []))
          ReviewEntry(
            r['name'] as String,
            ((r['rating'] as num).toDouble()).toStringAsFixed(1),
            r['comment'] as String,
          ),
      ];

  static Future<List<ReviewEntry>> serviceReviews(String slug) async {
    if (slug.isEmpty) return const [];
    try {
      return _reviews((await ApiClient.get('/services/$slug'))['reviews']);
    } on ApiException {
      return const [];
    }
  }

  static Future<List<ReviewEntry>> technicianReviews(String id) async {
    if (id.isEmpty) return const [];
    try {
      return _reviews((await ApiClient.get('/technicians/$id'))['reviews']);
    } on ApiException {
      return const [];
    }
  }
}
