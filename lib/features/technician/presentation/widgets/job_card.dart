import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../domain/models/job.dart';

class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.job,
    required this.onOpen,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  final TechJob job;
  final VoidCallback onOpen;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  job.serviceName,
                  style: AppText.display(16, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              StatusLabel(
                text: job.statusLabel,
                color: job.status == JobStatus.incoming ? AppColors.orange : AppColors.teal,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '#${job.id} · ${job.customerName} · ${job.distance}',
            style: AppText.body(12, color: AppColors.mute),
          ),
          const SizedBox(height: 6),
          Text(
            '${job.scheduleLabel} · ${job.address}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.body(12, color: AppColors.mute, height: 1.4),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                rupiah(job.fee),
                style: AppText.body(14, weight: FontWeight.w800, color: AppColors.tealDark),
              ),
              const Spacer(),
              Text(
                'Detail →',
                style: AppText.body(12, weight: FontWeight.w700, color: AppColors.tealDark),
              ),
            ],
          ),
          if (primaryLabel != null && onPrimary != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (secondaryLabel != null && onSecondary != null) ...[
                  Expanded(
                    child: OutlineAppButton(
                      label: secondaryLabel!,
                      height: 42,
                      onPressed: onSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: PrimaryButton(
                    label: primaryLabel!,
                    height: 42,
                    onPressed: onPrimary,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
