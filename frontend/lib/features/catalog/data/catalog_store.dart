import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/api/api_client.dart';
import '../../../core/state/user_location.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/geo.dart';
import '../../../core/ui/messenger.dart';
import '../domain/models/catalog_models.dart';
import 'catalog_queries.dart';

/// Katalog layanan dan teknisi terdekat yang diambil dari backend.
class CatalogStore {
  static final ValueNotifier<List<ServiceEntry>> services = ValueNotifier<List<ServiceEntry>>([]);
  /// Layanan teknisi yang paling banyak dipesan (beranda).
  static final ValueNotifier<List<ServiceEntry>> popular = ValueNotifier<List<ServiceEntry>>([]);
  static final ValueNotifier<List<NearbyTechnician>> nearby = ValueNotifier<List<NearbyTechnician>>([]);
  static final ValueNotifier<List<CategoryGroup>> categoryGroups = ValueNotifier<List<CategoryGroup>>([]);
  static final ValueNotifier<List<PromoEntry>> promos = ValueNotifier<List<PromoEntry>>([]);

  /// Semua kategori dari server, urut sesuai grup.
  static List<CategoryItem> get categories => [for (final g in categoryGroups.value) ...g.items];

  /// True bila beranda belum punya data dari server (belum terhubung atau gagal dimuat).
  static bool get isEmpty => services.value.isEmpty && categoryGroups.value.isEmpty;

  static void clear() {
    services.value = [];
    popular.value = [];
    nearby.value = [];
    categoryGroups.value = [];
    promos.value = [];
  }

  static Future<void> loadAll({bool quiet = false}) async {
    await Future.wait([
      loadServices(quiet: quiet),
      loadPopular(quiet: quiet),
      loadNearby(quiet: quiet),
      loadCategories(quiet: quiet),
      loadPromos(quiet: quiet),
    ]);
  }

  static Future<void> loadCategories({bool quiet = false}) async {
    try {
      final data = await ApiClient.get('/categories');
      categoryGroups.value = [
        for (final g in data['groups'] as List)
          CategoryGroup(
            g['title'] as String,
            [
              for (final c in g['items'] as List)
                CategoryItem(c['name'] as String, iconForKey(c['icon'] as String)),
            ],
          ),
      ];
    } on ApiException catch (e) {
      if (!quiet) showToast(e.message);
    }
  }

  static Future<void> loadPromos({bool quiet = false}) async {
    try {
      final data = await ApiClient.get('/promos');
      promos.value = [
        for (final p in data['promos'] as List) PromoEntry.fromJson(p as Map<String, dynamic>),
      ];
    } on ApiException catch (e) {
      if (!quiet) showToast(e.message);
    }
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

  /// Layanan milik teknisi di [category] (null = semua kategori), untuk halaman daftar layanan.
  /// Melempar [ApiException] bila server tidak terjangkau.
  static Future<List<ServiceEntry>> serviceOffers(String? category) async {
    final data = await ApiClient.get('/services/offers', query: {if (category != null) 'category': category});
    return [for (final s in data['services'] as List) ServiceEntry.fromJson(s as Map<String, dynamic>)];
  }

  static Future<void> loadPopular({bool quiet = false}) async {
    try {
      final data = await ApiClient.get('/services/popular');
      popular.value = [
        for (final s in data['services'] as List) ServiceEntry.fromJson(s as Map<String, dynamic>),
      ];
    } on ApiException catch (e) {
      if (!quiet) showToast(e.message);
    }
  }

  /// Teknisi dari JSON server (bentuk sama dengan daftar terdekat), jarak dihitung dari lokasi pelanggan.
  static Technician technicianFromJson(Map<String, dynamic> j) => _nearbyFromJson(j, userLocation.value.position).tech;

  /// Teknisi yang sudah ada di daftar terdekat (tanpa jaringan), atau null bila belum termuat.
  static Technician? cachedTechnician(String id) {
    for (final n in nearby.value) {
      if (n.tech.id == id) return n.tech;
    }
    return null;
  }

  /// Satu teknisi berdasarkan id, untuk membuka profilnya dari layanan populer.
  static Future<Technician> fetchTechnician(String id) async {
    final center = userLocation.value.position;
    final data = await ApiClient.get('/technicians/$id', query: {'lat': '${center.latitude}', 'lng': '${center.longitude}'});
    return _nearbyFromJson(data, center).tech;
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
        businessName: j['business_name'] as String?,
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

  /// Layanan dan harga yang dibuat teknisi itu sendiri.
  static Future<List<ServiceEntry>> technicianServices(String id) async {
    if (id.isEmpty) return const [];
    try {
      final data = await ApiClient.get('/technicians/$id/services');
      return [for (final s in data['services'] as List) ServiceEntry.fromJson(s as Map<String, dynamic>)];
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
