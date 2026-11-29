import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../domain/models/job.dart';

class TechEarningsPage extends StatelessWidget {
  const TechEarningsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ValueListenableBuilder<List<TechJob>>(
        valueListenable: TechJobStore.jobs,
        builder: (context, jobs, _) {
          final doneJobs = jobs.where((j) => j.status == JobStatus.done).toList();
          final total = doneJobs.fold<int>(0, (sum, j) => sum + j.fee);

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              Text('Pendapatan', style: AppText.display(28, height: 1.1, spacing: -0.6)),
              const SizedBox(height: 20),
              AppCard(
                color: AppColors.tealDark,
                borderColor: AppColors.tealDark,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Saldo tersedia', style: AppText.body(12, color: AppColors.onDarkMute)),
                    const SizedBox(height: 6),
                    Text(rupiah(total), style: AppText.display(26, color: Colors.white)),
                    const SizedBox(height: 14),
                    PrimaryButton(
                      label: 'Tarik dana',
                      height: 42,
                      background: AppColors.orange,
                      foreground: AppColors.ink,
                      onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Penarikan dana belum dihubungkan')),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('Riwayat pekerjaan selesai', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
              const SizedBox(height: 12),
              if (doneJobs.isEmpty)
                Text('Belum ada pekerjaan selesai.', style: AppText.body(13, color: AppColors.mute))
              else
                for (final j in doneJobs) ...[
                  AppCard(
                    padding: const EdgeInsets.all(12),
                    child: SummaryRow(
                      label: '${j.serviceName} · ${j.customerName}',
                      value: rupiah(j.fee),
                      bold: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          );
        },
      ),
    );
  }
}
