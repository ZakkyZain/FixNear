import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../account/presentation/pages/edit_profile_page.dart';
import '../../../auth/data/auth_service.dart';
import '../../domain/models/job.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import 'tech_reviews_page.dart';
import 'tech_services_page.dart';
import 'tech_work_hours_page.dart';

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
          ValueListenableBuilder<AuthUser?>(
            valueListenable: AuthSession.userNotifier,
            builder: (context, user, _) => ValueListenableBuilder<TechnicianProfile?>(
              valueListenable: AuthSession.technicianNotifier,
              builder: (context, tech, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      UserAvatar(size: 64, url: user?.photoUrl, technician: true),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user?.name ?? 'Teknisi',
                                style: AppText.display(20, weight: FontWeight.w700, spacing: -0.2)),
                            const SizedBox(height: 2),
                            if (tech != null)
                              Text('${tech.businessName} · ${tech.category}',
                                  style: AppText.body(12, color: AppColors.mute)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const EditProfilePage()),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.tealDark,
                          minimumSize: const Size(44, 44),
                          textStyle: AppText.body(13, weight: FontWeight.w700),
                        ),
                        child: const Text('Ubah', style: TextStyle(decoration: TextDecoration.underline)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  ValueListenableBuilder<TechStats?>(
                    valueListenable: TechJobStore.stats,
                    builder: (context, stats, _) => AppCard(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const TechReviewsPage()),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.star_rounded, color: AppColors.orange),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Rating & ulasan', style: AppText.body(14, weight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(
                                  stats == null
                                      ? '-'
                                      : stats.rating == null
                                          ? 'Belum ada ulasan · ${stats.doneCount} pekerjaan selesai'
                                          : '${stats.rating!.toStringAsFixed(1)} · ${stats.reviewsCount} ulasan · ${stats.doneCount} pekerjaan selesai',
                                  style: AppText.body(13, color: AppColors.mute),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: AppColors.mute),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const NotificationsPage()),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.notifications_none_rounded, color: AppColors.teal),
                        const SizedBox(width: 10),
                        Expanded(child: Text('Notifikasi', style: AppText.body(14, weight: FontWeight.w700))),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.mute),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const TechServicesPage()),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Layanan & harga saya', style: AppText.body(14, weight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Text(
                                tech == null ? '-' : '${tech.area} · Tarif mulai ${rupiah(tech.rateFrom)}',
                                style: AppText.body(13, color: AppColors.mute),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.mute),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const TechWorkHoursPage()),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Jam kerja & hari libur', style: AppText.body(14, weight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Text(
                                'Atur jam buka tiap hari dan tanggal libur',
                                style: AppText.body(13, color: AppColors.mute),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.mute),
                      ],
                    ),
                  ),
                ],
              ),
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
