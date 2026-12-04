import 'package:flutter/material.dart';

import 'catalog_store.dart';
import 'mock_data.dart';

class CategoryGroup {
  const CategoryGroup(this.title, this.items);
  final String title;
  final List<CategoryItem> items;
}

const categoryGroups = <CategoryGroup>[
  CategoryGroup('Perawatan & Pendingin', [
    CategoryItem('Servis AC', Icons.ac_unit_rounded),
    CategoryItem('Elektronik', Icons.tv_rounded),
  ]),
  CategoryGroup('Utilitas & Bangunan', [
    CategoryItem('Listrik', Icons.bolt_rounded),
    CategoryItem('Saluran Air', Icons.plumbing_rounded),
    CategoryItem('Atap & Bangunan', Icons.roofing_rounded),
    CategoryItem('Cat & Tembok', Icons.format_paint_rounded),
    CategoryItem('Furnitur', Icons.chair_rounded),
  ]),
];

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
}

List<ServicePackage> packagesFor(ServiceEntry s) => s.packages.isNotEmpty
    ? s.packages
    : const [ServicePackage('Standar', 'Pengecekan dan pengerjaan dasar', 0)];

/// Layanan dari katalog server. [query] boleh nama kategori, jenis (tab), atau potongan nama.
List<ServiceEntry> servicesFor(String query) {
  final all = CatalogStore.services.value;
  final q = query.trim().toLowerCase();
  if (q.isEmpty || q == 'layanan populer' || q == 'lainnya') return all;
  return all
      .where((e) =>
          e.name.toLowerCase().contains(q) ||
          e.tab.toLowerCase().contains(q) ||
          e.category.toLowerCase() == q)
      .toList();
}

/// Layanan milik satu kategori persis (dipakai saat memesan teknisi tertentu).
List<ServiceEntry> servicesInCategory(String category) =>
    CatalogStore.services.value.where((e) => e.category == category).toList();

ServiceEntry serviceByName(String name) {
  for (final s in CatalogStore.services.value) {
    if (s.name.toLowerCase() == name.toLowerCase()) return s;
  }
  return ServiceEntry.placeholder(name);
}

ServiceEntry serviceForPopular(ServiceItem item) => serviceByName(item.name);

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

class NotificationItem {
  NotificationItem({
    required this.title,
    required this.body,
    required this.time,
    required this.group,
    required this.type,
    required this.icon,
    this.unread = false,
  });

  final String title;
  final String body;
  final String time;
  final String group;
  final String type;
  final IconData icon;
  bool unread;
}

List<NotificationItem> initialNotifications() => [
      NotificationItem(
        title: 'Diskon servis AC Rp 15.000',
        body: 'Gunakan kode FIXHEMAT sebelum akhir bulan.',
        time: '2 jam lalu',
        group: 'Hari ini',
        type: 'Promo',
        icon: Icons.local_offer_outlined,
        unread: true,
      ),
    ];
