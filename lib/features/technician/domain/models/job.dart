import 'package:flutter/foundation.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../core/utils/geo.dart';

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

class TechJob {
  TechJob({
    required this.id,
    required this.customerName,
    required this.serviceName,
    required this.packageLabel,
    required this.scheduleLabel,
    required this.address,
    required this.distance,
    required this.fee,
    required this.status,
    this.notes = '',
    this.photosCount = 0,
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
      customerName: j['customer_name'] as String,
      serviceName: service['name'] as String,
      packageLabel: j['package'] as String,
      scheduleLabel: j['schedule_label'] as String,
      address: landmark.isEmpty ? addr['text'] as String : '${addr['text']} ($landmark)',
      distance: formatDistance((((j['distance_km'] as num?) ?? 0) * 1000).round()),
      fee: j['fee'] as int,
      status: status,
      notes: j['notes'] as String? ?? '',
      photosCount: j['photos_count'] as int? ?? 0,
    );
  }

  final String id;
  final String customerName;
  final String serviceName;
  final String packageLabel;
  final String scheduleLabel;
  final String address;
  final String distance;
  final int fee;
  JobStatus status;
  final String notes;
  final int photosCount;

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

class TechJobStore {
  static final ValueNotifier<List<TechJob>> jobs = ValueNotifier<List<TechJob>>([]);

  static TechJob? byId(String id) {
    for (final j in jobs.value) {
      if (j.id == id) return j;
    }
    return null;
  }

  static void clear() {
    jobs.value = [];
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
    try {
      final results = await Future.wait([
        ApiClient.get('/jobs', query: {'scope': 'incoming'}),
        ApiClient.get('/jobs', query: {'scope': 'active'}),
        ApiClient.get('/jobs', query: {'scope': 'history'}),
      ]);
      jobs.value = [
        for (final r in results) ..._parse(r),
      ];
    } on ApiException {
      // diabaikan; dicoba lagi pada putaran berikutnya
    }
  }

  /// Terima job (incoming -> accepted) atau maju ke status berikutnya.
  static Future<void> setStatus(String id, JobStatus next) async {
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
      await refresh();
      return data['online'] as bool? ?? online;
    } on ApiException catch (e) {
      showToast(e.message);
      return current;
    }
  }
}
