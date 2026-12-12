import 'package:flutter/material.dart' show TimeOfDay;
import 'package:image_picker/image_picker.dart';

import '../../../../core/state/user_location.dart';
import '../../../../core/utils/schedule.dart';
import '../../../auth/data/auth_service.dart';
import '../../../catalog/domain/models/catalog_models.dart';
import '../../../catalog/data/catalog_queries.dart';
import '../../../tracking/domain/models/place.dart';
import 'payment_methods.dart';

class BookingDraft {
  BookingDraft({
    required this.service,
    this.packageIndex = 0,
    this.chosenTech,
  });

  final ServiceEntry service;
  int packageIndex;
  Technician? chosenTech;
  PickedPlace address = userLocation.value;
  String landmark = '';
  bool asap = true;
  int dayIndex = 0;
  /// Jam kedatangan pilihan pelanggan (null = belum dipilih).
  TimeOfDay? time;
  String problem = '';
  final Set<String> quickProblems = <String>{};
  List<XFile> photos = <XFile>[];
  int units = 1;
  /// Metode bayar bawaan dari menu Akun, atau QRIS bila belum dipilih.
  String payment = AuthSession.user?.defaultPayment ?? PaymentMethod.qris.label;

  /// Voucher yang sudah diperiksa server (kode dan potongannya); null bila belum dipakai.
  String? voucherCode;
  int voucherDiscount = 0;
  bool get voucherApplied => voucherCode != null;

  ServicePackage get package {
    final list = packagesFor(service);
    return list[packageIndex.clamp(0, list.length - 1)];
  }

  int get unitPrice => service.price + package.addOn;
  int get subtotal => unitPrice * units;
  int get travelFee => 10000;
  int get appFee => 5000;
  int get discount => voucherApplied ? voucherDiscount : 0;
  int get total => (subtotal + travelFee + appFee - discount).clamp(0, 1 << 30);

  String get scheduleLabel =>
      asap ? 'Hari ini, secepatnya' : scheduleText(dayIndex, time ?? const TimeOfDay(hour: 9, minute: 0));

  String get problemSummary {
    final parts = <String>[
      if (problem.trim().isNotEmpty) problem.trim(),
      ...quickProblems,
    ];
    return parts.join(' · ');
  }

  /// Waktu jadwal yang dipilih, dalam format yang diminta server (null kalau "secepatnya").
  String? get scheduledAt {
    if (asap) return null;
    return scheduleParam(timeOn(dayIndex, time ?? const TimeOfDay(hour: 9, minute: 0)));
  }
}
