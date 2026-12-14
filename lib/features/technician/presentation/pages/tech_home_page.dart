import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../auth/data/auth_service.dart';
import '../../../notifications/data/notification_store.dart';
import '../../../notifications/presentation/pages/notifications_page.dart';
import '../../domain/models/job.dart';
import '../widgets/job_card.dart';
import 'tech_job_detail_page.dart';

class TechHomePage extends StatefulWidget {
  const TechHomePage({super.key, required this.onOpenOrders});

  final VoidCallback onOpenOrders;

  @override
  State<TechHomePage> createState() => _TechHomePageState();
}

class _TechHomePageState extends State<TechHomePage> {
  bool _online = AuthSession.technician?.online ?? true;

  Future<void> _toggleOnline(bool value) async {
    final previous = _online;
    setState(() => _online = value); // langsung berubah; dikembalikan bila server menolak
    final result = await TechJobStore.setOnline(value, current: previous);
    if (mounted) setState(() => _online = result);
  }

  void _openJob(String id) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TechJobDetailPage(jobId: id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ValueListenableBuilder<List<TechJob>>(
        valueListenable: TechJobStore.jobs,
        builder: (context, jobs, _) {
          final incoming = jobs.where((j) => j.status == JobStatus.incoming).toList();

          return ValueListenableBuilder<TechStats?>(
            valueListenable: TechJobStore.stats,
            builder: (context, stats, _) => _body(context, incoming, stats),
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, List<TechJob> incoming, TechStats? stats) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Mode Teknisi', style: AppText.body(12, color: AppColors.mute)),
                        ValueListenableBuilder<AuthUser?>(
                          valueListenable: AuthSession.userNotifier,
                          builder: (context, user, _) => Text(
                            user?.name ?? 'Teknisi',
                            style: AppText.display(24, height: 1.15, spacing: -0.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ValueListenableBuilder<List<NotificationItem>>(
                    valueListenable: NotificationStore.items,
                    builder: (context, _, __) => IconButton(
                      tooltip: 'Notifikasi',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const NotificationsPage()),
                      ),
                      icon: Badge(
                        isLabelVisible: NotificationStore.unreadCount > 0,
                        backgroundColor: AppColors.orange,
                        smallSize: 8,
                        child: const Icon(Icons.notifications_none_rounded),
                      ),
                    ),
                  ),
                  Switch(
                    value: _online,
                    activeThumbColor: AppColors.teal,
                    onChanged: _toggleOnline,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AppCard(
                color: _online ? AppColors.tealSoft : Colors.white,
                borderColor: _online ? AppColors.tealSoftLine : AppColors.line,
                child: Row(
                  children: [
                    Icon(
                      _online ? Icons.radio_button_checked_rounded : Icons.pause_circle_outline_rounded,
                      color: _online ? AppColors.tealDark : AppColors.mute,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _online
                            ? 'Online · Siap menerima pesanan di sekitar'
                            : 'Offline · Pesanan baru dijeda sementara',
                        style: AppText.body(13, weight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Selesai hari ini', style: AppText.body(12, color: AppColors.mute)),
                          const SizedBox(height: 4),
                          Text(stats == null ? '-' : '${stats.todayCount} job', style: AppText.display(20, weight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pendapatan hari ini', style: AppText.body(12, color: AppColors.mute)),
                          const SizedBox(height: 4),
                          Text(
                            stats == null ? '-' : rupiahShort(stats.today),
                            style: AppText.display(20, weight: FontWeight.w700, color: AppColors.tealDark),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SectionHeader(
                title: 'Permintaan masuk',
                action: 'Semua order',
                onAction: widget.onOpenOrders,
              ),
              const SizedBox(height: 8),
              if (incoming.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text('Belum ada permintaan baru.', style: AppText.body(13, color: AppColors.mute)),
                  ),
                )
              else
                for (final j in incoming) ...[
                  JobCard(
                    job: j,
                    onOpen: () => _openJob(j.id),
                    primaryLabel: 'Terima',
                    onPrimary: () => TechJobStore.setStatus(j.id, JobStatus.accepted),
                    secondaryLabel: 'Tolak',
                    onSecondary: () => TechJobStore.decline(j.id),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          );
  }
}
