import 'package:flutter/material.dart';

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

class ServiceEntry {
  const ServiceEntry({
    required this.name,
    required this.tab,
    required this.price,
    required this.minutes,
    required this.rating,
    required this.orders,
    required this.description,
    required this.includes,
  });

  final String name;
  final String tab;
  final int price;
  final int minutes;
  final double rating;
  final int orders;
  final String description;
  final List<String> includes;
}

class ReviewEntry {
  const ReviewEntry(this.name, this.rating, this.text);
  final String name;
  final String rating;
  final String text;
}

const sampleReviews = <ReviewEntry>[
  ReviewEntry('Dewi', '5.0', 'Datang tepat waktu, kerja rapi, dan dijelaskan penyebab masalahnya.'),
  ReviewEntry('Hendra', '4.8', 'Hasil bagus dan harga transparan sesuai paket.'),
];

List<ServicePackage> packagesFor(ServiceEntry s) => const [
      ServicePackage('Standar', 'Pengecekan dan pengerjaan dasar', 0),
      ServicePackage('Menyeluruh', 'Pembersihan mendalam + pengecekan komponen', 30000),
    ];

List<ServiceEntry> servicesFor(String query) {
  const all = <ServiceEntry>[
    ServiceEntry(
      name: 'Cuci AC Split',
      tab: 'Perawatan',
      price: 65000,
      minutes: 50,
      rating: 4.9,
      orders: 420,
      description: 'Pembersihan filter, evaporator, dan outdoor unit agar AC kembali dingin optimal.',
      includes: ['Pembersihan unit indoor & outdoor', 'Cek tekanan freon dasar', 'Uji aliran udara'],
    ),
    ServiceEntry(
      name: 'Cek & Perbaikan Listrik Rumah',
      tab: 'Perbaikan',
      price: 75000,
      minutes: 60,
      rating: 4.8,
      orders: 310,
      description: 'Penanganan stopkontak bermasalah, MCB turun, atau titik lampu mati.',
      includes: ['Diagnosa jalur listrik', 'Perbaikan titik sambungan', 'Uji keamanan beban'],
    ),
    ServiceEntry(
      name: 'Perbaikan Pipa & Kran Bocor',
      tab: 'Perbaikan',
      price: 60000,
      minutes: 55,
      rating: 4.9,
      orders: 275,
      description: 'Perbaikan kebocoran kran, sambungan pipa, dan saluran air tersumbat ringan.',
      includes: ['Cek titik kebocoran', 'Perbaikan seal/sambungan', 'Tes aliran air'],
    ),
  ];
  final q = query.trim().toLowerCase();
  if (q.isEmpty || q == 'layanan populer' || q == 'lainnya') return all;
  final filtered = all
      .where((e) => e.name.toLowerCase().contains(q) || e.tab.toLowerCase().contains(q))
      .toList();
  return filtered.isEmpty ? all : filtered;
}

ServiceEntry serviceByName(String name) {
  final all = servicesFor('');
  return all.firstWhere(
    (s) => s.name.toLowerCase() == name.toLowerCase(),
    orElse: () => all.first,
  );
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

final nearbyTechnicians = <NearbyTechnician>[
  NearbyTechnician(
    tech: technicians[0],
    dLat: 0.006,
    dLng: 0.005,
    distanceKm: 1.2,
    etaMinutes: 10,
    availableNow: true,
  ),
  NearbyTechnician(
    tech: technicians[1],
    dLat: -0.007,
    dLng: 0.006,
    distanceKm: 1.8,
    etaMinutes: 14,
    availableNow: true,
  ),
  NearbyTechnician(
    tech: technicians[2],
    dLat: 0.005,
    dLng: -0.008,
    distanceKm: 2.1,
    etaMinutes: 16,
    availableNow: false,
  ),
];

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
        title: 'Teknisi menuju lokasi',
        body: 'Budi S. sedang dalam perjalanan untuk pesanan #FN-0102.',
        time: '10 menit lalu',
        group: 'Hari ini',
        type: 'Pesanan',
        icon: Icons.two_wheeler_rounded,
        unread: true,
      ),
      NotificationItem(
        title: 'Diskon servis AC Rp 15.000',
        body: 'Gunakan kode FIXHEMAT sebelum akhir bulan.',
        time: '2 jam lalu',
        group: 'Hari ini',
        type: 'Promo',
        icon: Icons.local_offer_outlined,
        unread: true,
      ),
      NotificationItem(
        title: 'Pesanan selesai',
        body: 'Pesanan #FN-0098 telah selesai. Beri ulasan untuk teknisi.',
        time: 'Kemarin, 16.30',
        group: 'Kemarin',
        type: 'Pesanan',
        icon: Icons.check_circle_outline_rounded,
      ),
    ];
