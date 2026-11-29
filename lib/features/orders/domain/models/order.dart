import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../../home/data/mock_data.dart';
import '../../../tracking/domain/models/place.dart';
// Sesuaikan path berikut dengan lokasi file latlng_coords.dart di proyekmu:
import 'latlng_coords.dart';

enum OrderStatus { searching, scheduled, onTheWay, working, done, cancelled }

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
    this.units = 1,
    this.etaMinutes,
    this.notes = '',
    this.photos = const [],
    this.samplePhotoSlots = 0,
    this.payment = 'Bayar tunai ke teknisi',
    this.asap = false,
    this.warrantyUntil,
    this.warrantyClaimed = false,
    this.reviewed = false,
  });

  final String id;
  final String serviceName;
  final String packageLabel;
  final Technician technician;
  final PickedPlace address;
  String scheduleLabel;
  final int price;
  OrderStatus status;
  final int units;
  int? etaMinutes;
  final String notes;
  final List<XFile> photos;
  final int samplePhotoSlots;
  final String payment;
  final bool asap;
  String? warrantyUntil;
  bool warrantyClaimed;
  bool reviewed;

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
  static int _seq = 103;

  static final ValueNotifier<List<OrderRecord>> orders =
      ValueNotifier<List<OrderRecord>>([
    OrderRecord(
      id: 'FN-0102',
      serviceName: 'Cuci AC Split',
      packageLabel: 'Standar',
      technician: technicians[0],
      address: const PickedPlace(
        position: LatLngCoords.surabaya,
        address: 'Jl. Diponegoro No. 45, Wonokromo, Surabaya',
      ),
      scheduleLabel: 'Hari ini, secepatnya',
      price: 80000,
      status: OrderStatus.onTheWay,
      etaMinutes: 12,
      notes: 'AC ruang tamu kurang dingin',
      samplePhotoSlots: 1,
      payment: 'E-wallet',
      asap: true,
    ),
    OrderRecord(
      id: 'FN-0098',
      serviceName: 'Perbaikan Kran & Bocor Pipa',
      packageLabel: 'Standar',
      technician: technicians[2],
      address: const PickedPlace(
        position: LatLngCoords.surabaya,
        address: 'Jl. Diponegoro No. 45, Wonokromo, Surabaya',
      ),
      scheduleLabel: 'Kemarin, 15.00',
      price: 75000,
      status: OrderStatus.done,
      warrantyUntil: '14 hari setelah selesai',
    ),
  ]);

  static String nextId() => 'FN-${(++_seq).toString().padLeft(4, '0')}';

  static OrderRecord? find(String id) {
    for (final o in orders.value) {
      if (o.id == id) return o;
    }
    return null;
  }

  static void add(OrderRecord record) {
    orders.value = [record, ...orders.value];
  }

  static void changed() {
    orders.value = [...orders.value];
  }
}