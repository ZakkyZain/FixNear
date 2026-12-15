import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../core/utils/geo.dart';
import '../../data/location_publisher.dart';
import 'wallet.dart';

enum JobStatus { incoming, accepted, onTheWay, working, done }

JobStatus? _jobStatusFromApi(String s) {
  switch (s) {
    case 'searching':
      return JobStatus.incoming;
    case 'scheduled':
      return JobStatus.accepted;
    case 'on_the_way':
      return JobStatus.onTheWay;
    case 'working':
      return JobStatus.working;
    case 'done':
      return JobStatus.done;
    default:
      return null; // dibatalkan
  }
}

/// Klaim garansi dari pelanggan; status: diajukan -> disetujui -> selesai.
class WarrantyInfo {
  const WarrantyInfo({required this.status, required this.reason, required this.description, required this.visitLabel});

  factory WarrantyInfo.fromJson(Map<String, dynamic> j) => WarrantyInfo(
        status: j['status'] as String,
        reason: j['reason'] as String,
        description: j['description'] as String,
        visitLabel: j['visit_label'] as String,
      );

  final String status;
  final String reason;
  final String description;
  final String visitLabel;
}

class TechJob {
  TechJob({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.serviceName,
    required this.packageLabel,
    required this.scheduleLabel,
    required this.address,
    required this.distance,
    required this.fee,
    required this.status,
    required this.destination,
    this.notes = '',
    this.photosCount = 0,
    this.warranty,
  });

  /// Dari JSON backend (`/jobs`). Pesanan berstatus dibatalkan menghasilkan null.
  static TechJob? fromJson(Map<String, dynamic> j) {
    final status = _jobStatusFromApi(j['status'] as String);
    if (status == null) return null;
    final service = j['service'] as Map<String, dynamic>;
    final addr = j['address'] as Map<String, dynamic>;
    final landmark = (addr['landmark'] as String?) ?? '';
    return TechJob(
      id: j['code'] as String,
      customerId: j['customer_id'] == null ? '' : '${j['customer_id']}',
      customerName: j['customer_name'] as String,
      serviceName: service['name'] as String,
      packageLabel: j['package'] as String,
      scheduleLabel: j['schedule_label'] as String,
      address: landmark.isEmpty ? addr['text'] as String : '${addr['text']} ($landmark)',
      distance: formatDistance((((j['distance_km'] as num?) ?? 0) * 1000).round()),
      fee: j['fee'] as int,
      status: status,
      destination: LatLng((addr['latitude'] as num).toDouble(), (addr['longitude'] as num).toDouble()),
      notes: j['notes'] as String? ?? '',
      photosCount: j['photos_count'] as int? ?? 0,
      warranty: j['warranty'] == null ? null : WarrantyInfo.fromJson(j['warranty'] as Map<String, dynamic>),
    );
  }

  final String id;

  /// Id pengguna pelanggan (kosong bila belum boleh ditampilkan); dipakai membuka chat.
  final String customerId;
  final String customerName;
  final String serviceName;
  final String packageLabel;
  final String scheduleLabel;
  final String address;
  final String distance;
  final int fee;
  JobStatus status;

  /// Koordinat alamat pelanggan (tujuan teknisi).
  final LatLng destination;
  final String notes;
  final int photosCount;
  final WarrantyInfo? warranty;

  String get statusLabel {
    switch (status) {
      case JobStatus.incoming:
        return 'Masuk';
      case JobStatus.accepted:
        return 'Diterima';
      case JobStatus.onTheWay:
        return 'Menuju lokasi';
      case JobStatus.working:
        return 'Dikerjakan';
      case JobStatus.done:
        return 'Selesai';
    }
  }
}

/// Ringkasan pendapatan dan rating teknisi dari server (`GET /jobs/earnings`).
class TechStats {
  const TechStats({
    required this.balance,
    required this.doneCount,
    required this.todayCount,
    required this.today,
    required this.week,
    required this.month,
    required this.reviewsCount,
    this.rating,
  });

  factory TechStats.fromJson(Map<String, dynamic> j) => TechStats(
        balance: (j['balance'] as num).toInt(),
        doneCount: (j['done_count'] as num).toInt(),
        todayCount: (j['today_count'] as num).toInt(),
        today: (j['today'] as num).toInt(),
        week: (j['week'] as num).toInt(),
        month: (j['month'] as num).toInt(),
        reviewsCount: (j['reviews_count'] as num).toInt(),
        rating: (j['rating'] as num?)?.toDouble(),
      );

  final int balance;
  final int doneCount;
  final int todayCount;
  final int today;
  final int week;
  final int month;
  final int reviewsCount;
  final double? rating;
}

class TechJobStore {
  static final ValueNotifier<List<TechJob>> jobs = ValueNotifier<List<TechJob>>([]);

  /// Null selama belum berhasil dimuat dari server (halaman menampilkan "-", bukan angka karangan).
  static final ValueNotifier<TechStats?> stats = ValueNotifier<TechStats?>(null);

  static TechJob? byId(String id) {
    for (final j in jobs.value) {
      if (j.id == id) return j;
    }
    return null;
  }

  static void clear() {
    TechLocationPublisher.stop();
    jobs.value = [];
    stats.value = null;
    WalletStore.clear();
  }

  static List<TechJob> _parse(Map<String, dynamic> data) {
    final out = <TechJob>[];
    for (final j in data['jobs'] as List) {
      final job = TechJob.fromJson(j as Map<String, dynamic>);
      if (job != null) out.add(job);
    }
    return out;
  }

  /// Muat ulang job masuk, job berjalan, dan riwayat dari server.
  static Future<void> refresh() async {
    // Statistik diambil bersamaan dengan daftar job, bukan menunggu sesudahnya.
    final statsFuture = _loadStats();
    try {
      final results = await Future.wait([
        ApiClient.get('/jobs', query: {'scope': 'incoming'}),
        ApiClient.get('/jobs', query: {'scope': 'active'}),
        ApiClient.get('/jobs', query: {'scope': 'history'}),
      ]);
      jobs.value = [
        for (final r in results) ..._parse(r),
      ];
      TechLocationPublisher.sync(jobs.value);
    } on ApiException {
      // diabaikan; dicoba lagi pada putaran berikutnya
    }
    await statsFuture;
  }

  static Future<void> _loadStats() async {
    try {
      stats.value = TechStats.fromJson(await ApiClient.get('/jobs/earnings'));
    } on ApiException {
      // angka lama tetap tampil
    }
  }

  /// Terima job (incoming -> accepted) atau maju ke status berikutnya.
  static Future<void> setStatus(String id, JobStatus next) async {
    if (next == JobStatus.incoming) return;
    // Tampilkan status baru langsung; server mengoreksi lewat refresh() bila ditolak.
    final job = byId(id);
    if (job != null) {
      job.status = next;
      jobs.value = [...jobs.value];
    }
    try {
      switch (next) {
        case JobStatus.accepted:
          await ApiClient.post('/jobs/$id/accept');
        case JobStatus.onTheWay:
          await ApiClient.post('/jobs/$id/status', body: {'status': 'on_the_way'});
        case JobStatus.working:
          await ApiClient.post('/jobs/$id/status', body: {'status': 'working'});
        case JobStatus.done:
          await ApiClient.post('/jobs/$id/status', body: {'status': 'done'});
        case JobStatus.incoming:
          return;
      }
    } on ApiException catch (e) {
      showToast(e.message);
    }
    await refresh();
  }

  /// Proses klaim garansi: status 'disetujui' lalu 'selesai'.
  static Future<void> setWarranty(String id, String status) async {
    try {
      await ApiClient.post('/jobs/$id/warranty', body: {'status': status});
    } on ApiException catch (e) {
      showToast(e.message);
    }
    await refresh();
  }

  static Future<void> decline(String id) async {
    try {
      await ApiClient.post('/jobs/$id/decline');
    } on ApiException catch (e) {
      showToast(e.message);
    }
    await refresh();
  }

  /// Atur status online/offline. Mengembalikan nilai yang berlaku setelahnya.
  static Future<bool> setOnline(bool online, {required bool current}) async {
    try {
      final data = await ApiClient.put('/me/online', body: {'online': online});
      refresh(); // tanpa await: tidak perlu menahan tombol
      return data['online'] as bool? ?? online;
    } on ApiException catch (e) {
      showToast(e.message);
      return current;
    }
  }
}
