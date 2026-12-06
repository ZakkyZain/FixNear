import 'package:flutter/material.dart';

import '../../../home/data/mock_data.dart';
import '../../../home/data/subpage_data.dart';
import '../../domain/models/booking_draft.dart';
import 'booking_address_page.dart';

const bookingStartRoute = 'booking-1';

void startBooking(
  BuildContext context,
  ServiceEntry service, {
  int packageIndex = 0,
  Technician? tech,
}) {
  final draft = BookingDraft(service: service, packageIndex: packageIndex, chosenTech: tech);
  Navigator.of(context).push(
    MaterialPageRoute(
      settings: const RouteSettings(name: bookingStartRoute),
      builder: (_) => BookingAddressPage(draft: draft),
    ),
  );
}
