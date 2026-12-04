import 'package:image_picker/image_picker.dart';

import '../../../../core/state/user_location.dart';
import '../../../../core/utils/schedule.dart';
import '../../../orders/data/order_api.dart' show scheduleParam;
import '../../../home/data/mock_data.dart';
import '../../../home/data/subpage_data.dart';
import '../../../tracking/domain/models/place.dart';

class BookingDraft {
  BookingDraft({
    required this.service,
    this.packageIndex = 0,
    this.chosenTech,
  });

  static const voucherCode = 'FIXHEMAT';
  static const payments = ['E-wallet', 'Transfer / Virtual Account', 'Bayar tunai ke teknisi'];

  final ServiceEntry service;
  int packageIndex;
  Technician? chosenTech;
  PickedPlace address = userLocation.value;
  String landmark = '';
  bool asap = true;
  int dayIndex = 0;
  int? slotIndex;
  String problem = '';
  final Set<String> quickProblems = <String>{};
  List<XFile> photos = <XFile>[];
  int units = 1;
  String payment = payments.first;
  bool voucherApplied = false;

  ServicePackage get package {
    final list = packagesFor(service);
    return list[packageIndex.clamp(0, list.length - 1)];
  }

  int get unitPrice => service.price + package.addOn;
  int get subtotal => unitPrice * units;
  int get travelFee => 10000;
  int get appFee => 5000;
  int get discount => voucherApplied ? 15000 : 0;
  int get total => (subtotal + travelFee + appFee - discount).clamp(0, 1 << 30);

  String get scheduleLabel =>
      asap ? 'Hari ini, secepatnya' : scheduleText(dayIndex, slotIndex ?? 2);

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
    final slot = scheduleSlots[(slotIndex ?? 2).clamp(0, scheduleSlots.length - 1)];
    final parts = slot.split('.');
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day).add(Duration(days: dayIndex));
    return scheduleParam(DateTime(day.year, day.month, day.day, int.parse(parts[0]), int.parse(parts[1])));
  }
}
