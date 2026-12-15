import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/api/api_client.dart';
import '../../../catalog/domain/models/catalog_models.dart';
import '../../../catalog/data/catalog_queries.dart';
import '../../../tracking/domain/models/place.dart';

enum OrderStatus { searching, scheduled, onTheWay, working, done, cancelled }

OrderStatus orderStatusFromApi(String s) {
  switch (s) {
    case 'scheduled':
      return OrderStatus.scheduled;
    case 'on_the_way':
      return OrderStatus.onTheWay;
    case 'working':
      return OrderStatus.working;
    case 'done':
      return OrderStatus.done;
    case 'cancelled':
      return OrderStatus.cancelled;
    default:
      return OrderStatus.searching;
  }
}

class OrderRecord {
  OrderRecord({
    required this.id,
    required this.serviceName,
    required this.packageLabel,
    required this.technician,
    required this.address,
    required this.scheduleLabel,
    required this.price,
    required this.status,
    this.technicianStart,
    this.units = 1,
    this.etaMinutes,
    this.notes = '',
    this.photos = const [],
    this.photoUrls = const [],
    this.samplePhotoSlots = 0,
    this.payment = 'Bayar tunai ke teknisi',
    this.asap = false,
    this.warrantyUntil,
    this.warrantyClaimed = false,
    this.warrantyActive = false,
    this.warrantyStatus,
    this.reviewed = false,
    this.paid = false,
  });

  /// Dari JSON backend. [previous] dipakai untuk mempertahankan data yang hanya ada di perangkat
  /// (foto asli yang baru dipilih, status ulasan/garansi yang belum disimpan di server).
  factory OrderRecord.fromJson(Map<String, dynamic> j, {OrderRecord? previous}) {
    final service = j['service'] as Map<String, dynamic>;
    final addr = j['address'] as Map<String, dynamic>;
    final pricing = j['pricing'] as Map<String, dynamic>;
    final status = orderStatusFromApi(j['status'] as String);

    // Selama belum diterima, teknisi belum pasti: tampilkan "Menunggu teknisi".
    Technician tech = Technician.waiting;
    final t = j['technician'];
    if (t is Map<String, dynamic> && status != OrderStatus.searching) {
      final rating = t['rating'] as num?;
      tech = Technician(
        id: '${t['id']}',
        name: shortName(t['name'] as String),
        skill: (t['category'] as String?) ?? (service['category'] as String? ?? ''),
        rating: rating == null ? 'Baru' : rating.toStringAsFixed(1),
        distance: '',
        price: '',
        photoUrl: t['photo_url'] as String?,
        businessName: t['business_name'] as String?,
      );
    } else if (service['category'] is String) {
      tech = Technician(
        id: '',
        name: Technician.waiting.name,
        skill: service['category'] as String,
        rating: '–',
        distance: '',
        price: '',
      );
    }

    final techStart = status == OrderStatus.searching
        ? null
        : (_parseLatLngFromMap(t is Map<String, dynamic> ? t : null) ??
            _parseLatLngFromMap(
              j['technician_location'] is Map<String, dynamic>
                  ? j['technician_location'] as Map<String, dynamic>
                  : null,
            ) ??
            _parseLatLngFromMap(
              j['technician_status'] is Map<String, dynamic>
                  ? j['technician_status'] as Map<String, dynamic>
                  : null,
            ) ??
            _parseLatLngFromMap(j));

    return OrderRecord(
      id: j['code'] as String,
      serviceName: service['name'] as String,
      packageLabel: j['package'] as String,
      technician: tech,
      technicianStart: techStart ?? previous?.technicianStart,
      address: PickedPlace(
        position: LatLng((addr['latitude'] as num).toDouble(), (addr['longitude'] as num).toDouble()),
        address: addr['text'] as String,
      ),
      scheduleLabel: j['schedule_label'] as String,
      price: pricing['total'] as int,
      status: status,
      units: j['units'] as int,
      etaMinutes: j['eta_minutes'] as int?,
      notes: j['notes'] as String? ?? '',
      photos: previous?.photos ?? const [],
      photoUrls: [for (final u in (j['photos'] as List? ?? const [])) '$u'],
      payment: j['payment'] as String,
      asap: j['asap'] as bool? ?? false,
      warrantyUntil: _formatDate(j['warranty_until'] as String?),
      warrantyClaimed: (j['warranty_claimed'] as bool? ?? false) || (previous?.warrantyClaimed ?? false),
      warrantyActive: _warrantyActive(j['warranty_until'] as String?),
      warrantyStatus: j['warranty_status'] as String?,
      reviewed: (j['reviewed'] as bool? ?? false) || (previous?.reviewed ?? false),
      paid: j['paid'] as bool? ?? false,
    );
  }

  static LatLng? _parseLatLngFromMap(Map<String, dynamic>? m) {
    if (m == null) return null;
    for (final nestedKey in const ['location', 'coordinates', 'coords', 'position']) {
      final nested = m[nestedKey];
      if (nested is Map<String, dynamic>) {
        final parsed = _parseLatLngFromMap(nested);
        if (parsed != null) return parsed;
      }
    }
    final rawLat = m['current_latitude'] ??
        m['technician_latitude'] ??
        m['tech_latitude'] ??
        m['lat'] ??
        m['latitude'];
    final rawLng = m['current_longitude'] ??
        m['technician_longitude'] ??
        m['tech_longitude'] ??
        m['lng'] ??
        m['lon'] ??
        m['longitude'];
    final lat = rawLat is num ? rawLat.toDouble() : double.tryParse('${rawLat ?? ''}');
    final lng = rawLng is num ? rawLng.toDouble() : double.tryParse('${rawLng ?? ''}');
    if (lat == null || lng == null || lat.isNaN || lng.isNaN) return null;
    if (lat == 0 && lng == 0) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    return LatLng(lat, lng);
  }

  /// "2026-12-14" -> "14/12/2026"
  /// Masa garansi berlaku sampai akhir hari tanggal garansi.
  static bool _warrantyActive(String? iso) {
    final until = DateTime.tryParse(iso ?? '');
    return until != null && DateTime.now().isBefore(DateTime(until.year, until.month, until.day + 1));
  }

  static String? _formatDate(String? iso) {
    if (iso == null || iso.length < 10) return null;
    final p = iso.substring(0, 10).split('-');
    if (p.length != 3) return iso;
    return '${p[2]}/${p[1]}/${p[0]}';
  }

  final String id;
  final String serviceName;
  final String packageLabel;
  final Technician technician;
  final LatLng? technicianStart;
  final PickedPlace address;
  String scheduleLabel;
  final int price;
  OrderStatus status;
  final int units;
  int? etaMinutes;
  final String notes;

  /// Foto yang baru dipilih di perangkat ini (hanya ada di sesi pemesanan).
  final List<XFile> photos;

  /// Foto yang tersimpan di server.
  final List<String> photoUrls;
  final int samplePhotoSlots;
  final String payment;
  final bool asap;
  String? warrantyUntil;
  bool warrantyClaimed;
  final bool warrantyActive;
  final String? warrantyStatus; // diajukan | disetujui | selesai

  /// Keterangan klaim garansi untuk pelanggan.
  String get warrantyClaimLabel => switch (warrantyStatus) {
        'disetujui' => 'Klaim disetujui teknisi',
        'selesai' => 'Klaim selesai',
        _ => 'Klaim diajukan',
      };
  bool reviewed;

  /// Sudah dibayar lewat aplikasi (atau tunai yang sudah diterima teknisi).
  final bool paid;

  bool get isActive =>
      status == OrderStatus.searching ||
      status == OrderStatus.scheduled ||
      status == OrderStatus.onTheWay ||
      status == OrderStatus.working;

  String get statusLabel {
    switch (status) {
      case OrderStatus.searching:
        return 'Mencari teknisi';
      case OrderStatus.scheduled:
        return 'Terjadwal';
      case OrderStatus.onTheWay:
        return 'Menuju lokasi';
      case OrderStatus.working:
        return 'Dikerjakan';
      case OrderStatus.done:
        return 'Selesai';
      case OrderStatus.cancelled:
        return 'Dibatalkan';
    }
  }
}

class OrderStore {
  static final ValueNotifier<List<OrderRecord>> orders = ValueNotifier<List<OrderRecord>>([]);

  static OrderRecord? find(String id) {
    for (final o in orders.value) {
      if (o.id == id) return o;
    }
    return null;
  }

  static void add(OrderRecord record) {
    orders.value = [record, ...orders.value.where((o) => o.id != record.id)];
  }

  static void changed() {
    orders.value = [...orders.value];
  }

  static void clear() {
    orders.value = [];
  }

  /// Ambil pesanan terbaru dari server. Gagal jaringan diabaikan (data lama tetap tampil).
  static Future<void> refresh() async {
    try {
      final data = await ApiClient.get('/orders');
      final previous = {for (final o in orders.value) o.id: o};
      orders.value = [
        for (final j in data['orders'] as List)
          OrderRecord.fromJson(j as Map<String, dynamic>, previous: previous[(j)['code']]),
      ];
    } on ApiException {
      // diabaikan; dicoba lagi pada putaran berikutnya
    }
  }
}