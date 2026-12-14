import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../domain/models/booking_draft.dart';
import 'booking_summary_page.dart';

class BookingProblemPage extends StatefulWidget {
  const BookingProblemPage({super.key, required this.draft});

  final BookingDraft draft;

  @override
  State<BookingProblemPage> createState() => _BookingProblemPageState();
}

class _BookingProblemPageState extends State<BookingProblemPage> {
  static const _quick = ['Tidak berfungsi', 'Bocor', 'Berisik', 'Mati total', 'Bau tidak sedap'];

  late final _problem = TextEditingController(text: widget.draft.problem);

  BookingDraft get d => widget.draft;

  @override
  void dispose() {
    _problem.dispose();
    super.dispose();
  }

  void _next() {
    d.problem = _problem.text;
    if (d.problemSummary.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ceritakan kerusakannya atau pilih masalah umum')),
      );
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookingSummaryPage(draft: d)));
  }

  @override
  Widget build(BuildContext context) {
    final tech = d.chosenTech;
    return Scaffold(
      bottomNavigationBar: FixedBottomBar(
        child: Row(
          children: [
            Expanded(child: OutlineAppButton(label: 'Kembali', onPressed: () => Navigator.of(context).pop())),
            const SizedBox(width: 10),
            Expanded(child: PrimaryButton(label: 'Lanjut', onPressed: _next)),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const SubPageBar(title: 'Pesan layanan'),
            const SizedBox(height: 16),
            const StepBar(step: 2, total: 3, name: 'Detail masalah'),
            const SizedBox(height: 20),
            if (tech != null) ...[
              AppCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    UserAvatar(size: 44, url: tech.photoUrl, technician: true),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tech.name, style: AppText.body(14, weight: FontWeight.w700)),
                          Text(
                            '${tech.skill} · pesanan dikirim ke teknisi ini',
                            style: AppText.body(12, color: AppColors.mute),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
            AppField(
              label: 'Ceritakan kerusakannya',
              hint: 'Contoh: AC menyala tapi tidak dingin dan menetes air',
              controller: _problem,
              lines: 4,
              maxLength: 300,
            ),
            const SizedBox(height: 16),
            Text('Masalah umum', style: AppText.body(12, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final q in _quick)
                  FilterChip(
                    label: Text(q),
                    selected: d.quickProblems.contains(q),
                    showCheckmark: false,
                    onSelected: (on) => setState(() {
                      if (on) {
                        d.quickProblems.add(q);
                      } else {
                        d.quickProblems.remove(q);
                      }
                    }),
                    selectedColor: AppColors.teal,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: d.quickProblems.contains(q) ? AppColors.teal : AppColors.lineStrong,
                    ),
                    shape: const StadiumBorder(),
                    labelStyle: AppText.body(
                      12,
                      weight: FontWeight.w600,
                      color: d.quickProblems.contains(q) ? Colors.white : AppColors.ink,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Foto kerusakan (opsional)', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            PhotoPicker(photos: d.photos, onChanged: (list) => setState(() => d.photos = list)),
            const SizedBox(height: 24),
            AppCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Jumlah unit', style: AppText.body(14, weight: FontWeight.w700)),
                        Text('Harga menyesuaikan jumlah unit', style: AppText.body(12, color: AppColors.mute)),
                      ],
                    ),
                  ),
                  SquareIconButton(
                    icon: Icons.remove_rounded,
                    tooltip: 'Kurangi',
                    onPressed: () => setState(() {
                      if (d.units > 1) d.units--;
                    }),
                  ),
                  SizedBox(
                    width: 36,
                    child: Text('${d.units}', textAlign: TextAlign.center, style: AppText.display(16, weight: FontWeight.w700)),
                  ),
                  SquareIconButton(
                    icon: Icons.add_rounded,
                    tooltip: 'Tambah',
                    onPressed: () => setState(() {
                      if (d.units < 5) d.units++;
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
