import 'package:flutter/material.dart';

class CategoryGroup {
  const CategoryGroup(this.title, this.items);
  final String title;
  final List<CategoryItem> items;
}

class CategoryItem {
  const CategoryItem(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Banner promo dari server (`GET /promos`).
class PromoEntry {
  const PromoEntry({required this.title, required this.cta, this.serviceSlug, this.technicianId, this.imageUrl});

  factory PromoEntry.fromJson(Map<String, dynamic> j) => PromoEntry(
        title: j['title'] as String,
        cta: j['cta_label'] as String,
        serviceSlug: j['service_slug'] as String?,
        technicianId: j['technician_id'] == null ? null : '${j['technician_id']}',
        imageUrl: j['image_url'] as String?,
      );

  final String title;
  final String cta;
  final String? serviceSlug;

  /// Terisi bila banner mengarah ke layanan milik teknisi (bukan katalog umum).
  final String? technicianId;
  final String? imageUrl;
}

class ServicePackage {
  const ServicePackage(this.label, this.note, this.addOn);
  final String label;
  final String note;
  final int addOn;
}

class ReviewEntry {
  const ReviewEntry(this.name, this.rating, this.text);
  final String name;
  final String rating;
  final String text;
}

class ServiceEntry {
  const ServiceEntry({
    required this.slug,
    required this.name,
    required this.category,
    required this.tab,
    required this.price,
    required this.minutes,
    required this.rating,
    required this.orders,
    required this.description,
    required this.includes,
    this.warrantyDays = 14,
    this.packages = const [],
    this.technicianId,
    this.technicianName,
    this.imageUrl,
    this.online = true,
  });

  factory ServiceEntry.fromJson(Map<String, dynamic> j) => ServiceEntry(
        slug: j['slug'] as String,
        name: j['name'] as String,
        category: j['category'] as String,
        tab: j['tab'] as String,
        price: j['price'] as int,
        minutes: j['minutes'] as int,
        rating: (j['rating'] as num).toDouble(),
        orders: j['orders'] as int,
        description: j['description'] as String,
        includes: [for (final i in (j['includes'] as List? ?? const [])) '$i'],
        warrantyDays: j['warranty_days'] as int? ?? 14,
        packages: [
          for (final p in (j['packages'] as List? ?? const []))
            ServicePackage(p['label'] as String, p['note'] as String, p['add_on'] as int),
        ],
        technicianId: j['technician'] == null ? null : '${j['technician']['id']}',
        technicianName: j['technician']?['name'] as String?,
        imageUrl: j['image_url'] as String?,
        online: j['online'] as bool? ?? true,
      );

  /// Pengganti sementara bila layanan tidak ada di katalog (mis. katalog belum termuat).
  factory ServiceEntry.placeholder(String name) => ServiceEntry(
        slug: '',
        name: name,
        category: '',
        tab: '',
        price: 0,
        minutes: 0,
        rating: 0,
        orders: 0,
        description: '',
        includes: const [],
      );

  final String slug;
  final String name;
  final String category;
  final String tab;
  final int price;
  final int minutes;
  final double rating;
  final int orders;
  final String description;
  final List<String> includes;
  final int warrantyDays;
  final List<ServicePackage> packages;

  /// Terisi untuk layanan yang dimiliki teknisi (mis. di daftar layanan populer).
  final String? technicianId;
  final String? technicianName;
  final String? imageUrl;

  /// Teknisi pemilik layanan sedang online (hanya terisi dari daftar layanan teknisi).
  final bool online;
}

class NearbyTechnician {
  const NearbyTechnician({
    required this.tech,
    required this.dLat,
    required this.dLng,
    required this.distanceKm,
    required this.etaMinutes,
    required this.availableNow,
  });

  final Technician tech;
  final double dLat;
  final double dLng;
  final double distanceKm;
  final int etaMinutes;
  final bool availableNow;
}

class Technician {
  const Technician({
    required this.id,
    required this.name,
    required this.skill,
    required this.rating,
    required this.distance,
    required this.price,
    this.photoUrl,
    this.reviewsCount = 0,
    this.rateFrom = 0,
    this.businessName,
  });

  /// id pengguna teknisi di backend (dalam bentuk teks).
  final String id;
  final String name;
  final String skill;
  final String rating;
  final String distance;
  final String price;
  final String? photoUrl;
  final int reviewsCount;
  final int rateFrom;
  final String? businessName;

  /// Dipakai sebagai pengganti teknisi pada pesanan yang belum diterima siapa pun.
  static const waiting = Technician(
    id: '',
    name: 'Menunggu teknisi',
    skill: 'terdekat',
    rating: '–',
    distance: '',
    price: '',
  );

  bool get isWaiting => id.isEmpty;
}
