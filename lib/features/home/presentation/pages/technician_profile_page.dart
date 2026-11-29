import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../booking/presentation/pages/booking_flow.dart';
import '../../../chat/presentation/pages/chat_room_page.dart';
import '../../data/mock_data.dart';
import '../../data/subpage_data.dart';

class TechnicianProfilePage extends StatefulWidget {
  const TechnicianProfilePage({super.key, required this.tech});

  final Technician tech;

  @override
  State<TechnicianProfilePage> createState() => _TechnicianProfilePageState();
}

class _TechnicianProfilePageState extends State<TechnicianProfilePage> {
  static const _days = ['Hari ini', 'Besok', 'Lusa'];
  int _day = 1;

  @override
  Widget build(BuildContext context) {
    final t = widget.tech;
    final skills = [t.skill, 'Instalasi', 'Perbaikan'];
    final services = <(String, int)>[
      ('Pengecekan ${t.skill}', 50000),
      ('Perbaikan ${t.skill}', 90000),
      ('Pemasangan ${t.skill}', 120000),
    ];

    return Scaffold(
      bottomNavigationBar: FixedBottomBar(
        child: Row(
          children: [
            Expanded(child: OutlineAppButton(label: 'Chat', onPressed: () => openChat(context, t))),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: PrimaryButton(
                label: 'Pesan teknisi ini',
                onPressed: () {
                  final list = servicesFor(t.skill);
                  startBooking(context, list.first, tech: t);
                },
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const SubPageBar(title: 'Profil teknisi'),
            const SizedBox(height: 20),
            Row(
              children: [
                const ImageSlot(width: 80, height: 80, radius: 40),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.name, style: AppText.display(20, spacing: -0.3)),
                      Text('Teknisi ${t.skill}', style: AppText.body(13, color: AppColors.mute)),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified_rounded, size: 16, color: AppColors.teal),
                          const SizedBox(width: 4),
                          Text(
                            'Terverifikasi',
                            style: AppText.body(12, weight: FontWeight.w700, color: AppColors.tealDark),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    _Stat(value: t.rating, label: 'Rating', star: true),
                    const VerticalDivider(width: 1, color: AppColors.line),
                    const _Stat(value: '240', label: 'Pekerjaan'),
                    const VerticalDivider(width: 1, color: AppColors.line),
                    const _Stat(value: '4 th', label: 'Pengalaman'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('Keahlian', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in skills)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.tealSoft,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      s,
                      style: AppText.body(12, weight: FontWeight.w700, color: AppColors.tealDark),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Layanan & harga', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 4),
            for (final s in services)
              Container(
                constraints: const BoxConstraints(minHeight: 48),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
                child: Row(
                  children: [
                    Expanded(child: Text(s.$1, style: AppText.body(14))),
                    const SizedBox(width: 8),
                    Text(rupiah(s.$2), style: AppText.body(13, weight: FontWeight.w700)),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            Text('Jadwal tersedia', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _days.length; i++)
                  ChoiceChip(
                    label: Text(_days[i]),
                    selected: _day == i,
                    onSelected: (_) => setState(() => _day = i),
                    showCheckmark: false,
                    selectedColor: AppColors.teal,
                    backgroundColor: Colors.white,
                    side: BorderSide(color: _day == i ? AppColors.teal : AppColors.lineStrong),
                    shape: const StadiumBorder(),
                    labelStyle: AppText.body(
                      13,
                      weight: FontWeight.w600,
                      color: _day == i ? Colors.white : AppColors.ink,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            SectionHeader(title: 'Ulasan', action: 'Lihat semua', onAction: () {}),
            const SizedBox(height: 8),
            for (final r in sampleReviews) ...[
              ReviewTile(name: r.name, rating: r.rating, text: r.text),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.star = false});

  final String value;
  final String label;
  final bool star;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (star) ...[const Icon(Icons.star_rounded, size: 18), const SizedBox(width: 2)],
              Text(value, style: AppText.display(18, weight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 2),
          Text(label, style: AppText.body(12, color: AppColors.mute)),
        ],
      ),
    );
  }
}
