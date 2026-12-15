import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_widgets.dart';
import 'chat_room_page.dart';

class HelpCenterPage extends StatelessWidget {
  const HelpCenterPage({super.key});

  static const _faqs = [
    ('Bagaimana cara klaim garansi?', 'Buka menu Pesanan, pilih pesanan yang sudah selesai, lalu tekan Klaim garansi.'),
    ('Apakah bisa mengubah jadwal kedatangan?', 'Bisa, selama pesanan masih berstatus Terjadwal sebelum teknisi berangkat.'),
    ('Bagaimana jika teknisi belum tiba?', 'Anda bisa memantau posisi teknisi di halaman Lacak atau menghubungi lewat Chat.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: FixedBottomBar(
        child: PrimaryButton(
          label: 'Chat dukungan FixNear',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ChatRoomPage(threadId: 'bantuan')),
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const SubPageBar(title: 'Pusat bantuan'),
            const SizedBox(height: 20),
            Text('Pertanyaan umum', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            for (final item in _faqs) ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.$1, style: AppText.body(14, weight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(item.$2, style: AppText.body(13, color: AppColors.mute, height: 1.45)),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}
