import 'package:flutter/foundation.dart';

enum JobStatus { incoming, accepted, onTheWay, working, done }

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
  });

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
  static final ValueNotifier<List<TechJob>> jobs = ValueNotifier<List<TechJob>>([
    TechJob(
      id: 'FN-0201',
      customerName: 'Rina',
      serviceName: 'Cuci AC Split',
      packageLabel: 'Standar',
      scheduleLabel: 'Hari ini, secepatnya',
      address: 'Jl. Diponegoro No. 45, Wonokromo, Surabaya',
      distance: '1,2 km',
      fee: 65000,
      status: JobStatus.incoming,
      notes: 'AC ruang tamu kurang dingin',
    ),
    TechJob(
      id: 'FN-0197',
      customerName: 'Bagus',
      serviceName: 'Cek & Perbaikan Listrik Rumah',
      packageLabel: 'Menyeluruh',
      scheduleLabel: 'Hari ini, 14.00',
      address: 'Jl. Kayoon No. 18, Genteng, Surabaya',
      distance: '2,4 km',
      fee: 105000,
      status: JobStatus.accepted,
      notes: 'Stopkontak kamar belakang mati',
    ),
    TechJob(
      id: 'FN-0190',
      customerName: 'Siti',
      serviceName: 'Cuci AC Split',
      packageLabel: 'Standar',
      scheduleLabel: 'Kemarin, 10.00',
      address: 'Jl. Raya Darmo No. 72, Surabaya',
      distance: '1,9 km',
      fee: 65000,
      status: JobStatus.done,
    ),
  ]);

  static TechJob? byId(String id) {
    for (final j in jobs.value) {
      if (j.id == id) return j;
    }
    return null;
  }

  static void setStatus(String id, JobStatus next) {
    final j = byId(id);
    if (j == null) return;
    j.status = next;
    jobs.value = [...jobs.value];
  }

  static void decline(String id) {
    jobs.value = jobs.value.where((j) => j.id != id).toList();
  }
}
