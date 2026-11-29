import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/utils/schedule.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/map_preview.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../tracking/domain/models/place.dart';
import '../../../tracking/presentation/pages/location_picker_page.dart';
import '../../domain/models/booking_draft.dart';
import 'booking_problem_page.dart';

class BookingAddressPage extends StatefulWidget {
  const BookingAddressPage({super.key, required this.draft});

  final BookingDraft draft;

  @override
  State<BookingAddressPage> createState() => _BookingAddressPageState();
}

class _BookingAddressPageState extends State<BookingAddressPage> {
  late final _landmark = TextEditingController(text: widget.draft.landmark);

  BookingDraft get d => widget.draft;

  @override
  void dispose() {
    _landmark.dispose();
    super.dispose();
  }

  Future<void> _pickAddress() async {
    final place = await Navigator.of(context).push<PickedPlace>(
      MaterialPageRoute(
        builder: (_) => LocationPickerPage(title: 'Teknisi datang ke', initial: d.address.position),
      ),
    );
    if (place != null && mounted) setState(() => d.address = place);
  }

  void _next() {
    if (!d.asap && d.slotIndex == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih jam kedatangan teknisi')),
      );
      return;
    }
    d.landmark = _landmark.text.trim();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookingProblemPage(draft: d)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: FixedBottomBar(child: PrimaryButton(label: 'Lanjut', onPressed: _next)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const SubPageBar(title: 'Pesan layanan'),
            const SizedBox(height: 16),
            const StepBar(step: 1, total: 3, name: 'Alamat & jadwal'),
            const SizedBox(height: 16),
            ServiceMiniCard(
              title: d.service.name,
              subtitle: '${d.package.label} · ${rupiah(d.unitPrice)}',
            ),
            const SizedBox(height: 24),
            Text('Alamat layanan', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
              child: Row(
                children: [
                  const Icon(Icons.location_on_outlined, color: AppColors.teal),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      d.address.address,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(13, weight: FontWeight.w600, height: 1.4),
                    ),
                  ),
                  TextButton(
                    onPressed: _pickAddress,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.tealDark,
                      minimumSize: const Size(44, 44),
                      textStyle: AppText.body(13, weight: FontWeight.w700),
                    ),
                    child: const Text('Ubah'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            MapPreview(position: d.address.position, height: 112, onTap: _pickAddress),
            const SizedBox(height: 16),
            AppField(
              label: 'Patokan atau catatan alamat',
              hint: 'Contoh: pagar hijau, lantai 2',
              icon: Icons.sticky_note_2_outlined,
              controller: _landmark,
            ),
            const SizedBox(height: 24),
            Text('Kapan teknisi datang?', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: d.asap
                      ? PrimaryButton(label: 'Secepatnya', height: 44, onPressed: () {})
                      : OutlineAppButton(
                          label: 'Secepatnya',
                          height: 44,
                          onPressed: () => setState(() => d.asap = true),
                        ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: !d.asap
                      ? PrimaryButton(label: 'Jadwalkan', height: 44, onPressed: () {})
                      : OutlineAppButton(
                          label: 'Jadwalkan',
                          height: 44,
                          onPressed: () => setState(() => d.asap = false),
                        ),
                ),
              ],
            ),
            if (!d.asap) ...[
              const SizedBox(height: 16),
              SchedulePicker(
                dayIndex: d.dayIndex,
                slotIndex: d.slotIndex,
                onDay: (i) => setState(() {
                  d.dayIndex = i;
                  final s = d.slotIndex;
                  if (s != null && slotDisabled(i, s)) d.slotIndex = null;
                }),
                onSlot: (i) => setState(() => d.slotIndex = i),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
