import 'package:flutter/material.dart';

import '../../../core/utils/format.dart';
import 'catalog_store.dart';

class CategoryItem {
  const CategoryItem(this.label, this.icon);
  final String label;
  final IconData icon;
}

class ServiceItem {
  const ServiceItem(this.name, this.meta, this.price);
  final String name;
  final String meta;
  final String price;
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

/// "Budi Santoso" -> "Budi S." (privasi: nama belakang tidak ditampilkan penuh).
String shortName(String full) {
  final parts = full.trim().split(RegExp(r'\s+'));
  if (parts.length < 2 || parts[1].isEmpty) return parts.first;
  return '${parts[0]} ${parts[1][0].toUpperCase()}.';
}

/// Kunci ikon dari server (`categories.icon`) -> ikon Material. Kunci tak dikenal memakai ikon umum.
IconData iconForKey(String key) {
  switch (key) {
    case 'ac_unit':
      return Icons.ac_unit_rounded;
    case 'tv':
      return Icons.tv_rounded;
    case 'bolt':
      return Icons.bolt_rounded;
    case 'plumbing':
      return Icons.plumbing_rounded;
    case 'roofing':
      return Icons.roofing_rounded;
    case 'format_paint':
      return Icons.format_paint_rounded;
    case 'chair':
      return Icons.chair_rounded;
    default:
      return Icons.grid_view_rounded;
  }
}

/// Tiga layanan terlaris dari katalog di server.
List<ServiceItem> get popularServices {
  final list = [...CatalogStore.services.value]..sort((a, b) => b.orders.compareTo(a.orders));
  return [
    for (final s in list.take(3))
      ServiceItem(s.name, '${s.minutes} menit · Garansi ${s.warrantyDays} hari', rupiah(s.price)),
  ];
}

/// Teknisi terdekat dari server (semua kategori), untuk beranda.
List<Technician> get technicians => [for (final n in CatalogStore.nearby.value) n.tech];
