import 'package:flutter/material.dart';

import '../../../catalog/domain/models/catalog_models.dart';
import '../../../home/presentation/pages/nearby_technicians_page.dart';
import '../../domain/models/booking_draft.dart';
import 'booking_address_page.dart';

const bookingStartRoute = 'booking-1';

/// Mulai pemesanan. Pesanan selalu ditujukan ke satu teknisi pilihan pelanggan: bila belum ada
/// (mis. dari halaman layanan katalog), pelanggan memilih teknisi dulu. Tidak ada pencarian otomatis.
Future<void> startBooking(
  BuildContext context,
  ServiceEntry service, {
  int packageIndex = 0,
  Technician? tech,
}) async {
  var chosen = tech;
  if (chosen == null) {
    chosen = await Navigator.of(context).push<Technician>(
      MaterialPageRoute(builder: (_) => NearbyTechniciansPage(pickMode: true, serviceSlug: service.slug)),
    );
    if (chosen == null || !context.mounted) return;
  }
  final draft = BookingDraft(service: service, packageIndex: packageIndex, chosenTech: chosen);
  Navigator.of(context).push(
    MaterialPageRoute(
      settings: const RouteSettings(name: bookingStartRoute),
      builder: (_) => BookingAddressPage(draft: draft),
    ),
  );
}
