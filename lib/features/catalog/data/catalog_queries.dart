import 'package:flutter/material.dart';

import '../domain/models/catalog_models.dart';
import 'catalog_store.dart';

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

/// Teknisi terdekat dari server (semua kategori), untuk beranda.
List<Technician> get technicians => [for (final n in CatalogStore.nearby.value) n.tech];
