import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../../chat/presentation/pages/chat_room_page.dart';
import '../../domain/models/job.dart';
import 'tech_route_page.dart';

class TechJobDetailPage extends StatelessWidget {
  const TechJobDetailPage({super.key, required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<TechJob>>(
      valueListenable: TechJobStore.jobs,
      builder: (context, _, __) {
        final j = TechJobStore.byId(jobId);
        if (j == null) return const Scaffold(body: SizedBox.shrink());

        Widget? bottom;
        switch (j.status) {
          case JobStatus.incoming:
            bottom = FixedBottomBar(
              child: Row(
                children: [
                  Expanded(
                    child: OutlineAppButton(
                      label: 'Tolak',
                      foreground: AppColors.danger,
                      onPressed: () {
                        TechJobStore.decline(j.id);
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Terima order',
                      onPressed: () => TechJobStore.setStatus(j.id, JobStatus.accepted),
                    ),
                  ),
                ],
              ),
            );
          case JobStatus.accepted:
            bottom = FixedBottomBar(
              child: PrimaryButton(
                label: 'Mulai menuju lokasi',
                onPressed: () => TechJobStore.setStatus(j.id, JobStatus.onTheWay),
              ),
            );
          case JobStatus.onTheWay:
            bottom = FixedBottomBar(
              child: PrimaryButton(
                label: 'Mulai pengerjaan',
                onPressed: () => TechJobStore.setStatus(j.id, JobStatus.working),
              ),
            );
          case JobStatus.working:
            bottom = FixedBottomBar(
              child: PrimaryButton(
                label: 'Selesaikan pekerjaan',
                onPressed: () => TechJobStore.setStatus(j.id, JobStatus.done),
              ),
            );
          case JobStatus.done:
            bottom = null;
        }

        return Scaffold(
          bottomNavigationBar: bottom,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                SubPageBar(
                  title: 'Detail order',
                  trailing: StatusLabel(
                    text: j.statusLabel,
                    color: j.status == JobStatus.incoming ? AppColors.orange : AppColors.teal,
                  ),
                ),
                const SizedBox(height: 8),
                Text('#${j.id} · ${j.scheduleLabel}', style: AppText.body(12, color: AppColors.mute)),
                const SizedBox(height: 16),
                ServiceMiniCard(
                  title: j.serviceName,
                  subtitle: '${j.packageLabel} · Pelanggan: ${j.customerName}',
                ),
                const SizedBox(height: 16),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Lokasi & catatan', style: AppText.body(13, weight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text('${j.address} (${j.distance})', style: AppText.body(13, height: 1.4)),
                      const SizedBox(height: 8),
                      Text(
                        j.notes.isEmpty ? 'Tidak ada catatan.' : j.notes,
                        style: AppText.body(12, color: AppColors.mute, height: 1.4),
                      ),
                    ],
                  ),
                ),
                if (j.warranty != null) ...[
                  const SizedBox(height: 16),
                  _WarrantyCard(job: j, warranty: j.warranty!),
                ],
                if (j.status != JobStatus.incoming && j.status != JobStatus.done) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlineAppButton(
                          label: 'Peta & rute',
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => TechRoutePage(jobId: j.id)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlineAppButton(
                          label: 'Chat pelanggan',
                          onPressed: () => openChatWithUser(context, j.customerId),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                AppCard(
                  child: SummaryRow(label: 'Estimasi upah', value: rupiah(j.fee), bold: true),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _WarrantyCard extends StatelessWidget {
  const _WarrantyCard({required this.job, required this.warranty});

  final TechJob job;
  final WarrantyInfo warranty;

  @override
  Widget build(BuildContext context) {
    final next = switch (warranty.status) {
      'diajukan' => ('Setujui klaim', 'disetujui'),
      'disetujui' => ('Tandai klaim selesai', 'selesai'),
      _ => null,
    };
    final statusText = switch (warranty.status) {
      'diajukan' => 'Menunggu persetujuan',
      'disetujui' => 'Disetujui, kunjungan ulang dijadwalkan',
      _ => 'Selesai',
    };
    return AppCard(
      color: AppColors.tealSoft,
      borderColor: AppColors.tealSoftLine,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Klaim garansi', style: AppText.body(13, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(warranty.reason, style: AppText.body(13, weight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(warranty.description, style: AppText.body(12, color: AppColors.mute, height: 1.4)),
          const SizedBox(height: 8),
          Text('Kunjungan ulang: ${warranty.visitLabel}', style: AppText.body(12, weight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('Status: $statusText', style: AppText.body(12, color: AppColors.tealDark, weight: FontWeight.w700)),
          if (next != null) ...[
            const SizedBox(height: 12),
            PrimaryButton(label: next.$1, onPressed: () => TechJobStore.setWarranty(job.id, next.$2)),
          ],
        ],
      ),
    );
  }
}
