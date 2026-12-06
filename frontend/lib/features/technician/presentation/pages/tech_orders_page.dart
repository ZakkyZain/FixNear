import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../domain/models/job.dart';
import '../widgets/job_card.dart';
import 'tech_job_detail_page.dart';

class TechOrdersPage extends StatefulWidget {
  const TechOrdersPage({super.key});

  @override
  State<TechOrdersPage> createState() => _TechOrdersPageState();
}

class _TechOrdersPageState extends State<TechOrdersPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ValueListenableBuilder<List<TechJob>>(
        valueListenable: TechJobStore.jobs,
        builder: (context, jobs, _) {
          final active = jobs.where((j) => j.status != JobStatus.done).toList();
          final done = jobs.where((j) => j.status == JobStatus.done).toList();
          final list = _tab == 0 ? active : done;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              Text('Orderan', style: AppText.display(28, height: 1.1, spacing: -0.6)),
              const SizedBox(height: 20),
              UnderlineTabs(
                labels: ['Aktif (${active.length})', 'Selesai (${done.length})'],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
              const SizedBox(height: 16),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text('Belum ada orderan.', style: AppText.body(13, color: AppColors.mute)),
                  ),
                )
              else
                for (final j in list) ...[
                  JobCard(
                    job: j,
                    onOpen: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => TechJobDetailPage(jobId: j.id)),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          );
        },
      ),
    );
  }
}
