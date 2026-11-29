import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_widgets.dart';

class TechAccountPage extends StatelessWidget {
  const TechAccountPage({super.key, required this.onLogout});

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        children: [
          Text('Akun Teknisi', style: AppText.display(28, height: 1.1, spacing: -0.6)),
          const SizedBox(height: 20),
          Row(
            children: [
              const ImageSlot(width: 64, height: 64),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Budi S.', style: AppText.display(20, weight: FontWeight.w700, spacing: -0.2)),
                    const SizedBox(height: 2),
                    Text('Spesialis Servis AC · Rating 4.9', style: AppText.body(12, color: AppColors.mute)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Area & layanan', style: AppText.body(14, weight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text('Surabaya Selatan · Tarif mulai Rp 65.000', style: AppText.body(13, color: AppColors.mute)),
              ],
            ),
          ),
          const SizedBox(height: 28),
          OutlineAppButton(
            label: 'Keluar',
            foreground: AppColors.danger,
            onPressed: onLogout,
          ),
        ],
      ),
    );
  }
}
