import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../data/notification_store.dart';
import '../../open_notification.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  static const _tabs = ['Semua', 'Pesanan', 'Promo'];

  int _tab = 0;

  @override
  void initState() {
    super.initState();
    NotificationStore.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<NotificationItem>>(
      valueListenable: NotificationStore.items,
      builder: (context, items, _) {
        final visible = items.where((n) => _tab == 0 || n.type == _tabs[_tab]).toList();

        // Kelompokkan per hari, urutan mengikuti data (terbaru di atas).
        final children = <Widget>[];
        String? lastGroup;
        for (final n in visible) {
          final group = dayLabel(n.createdAt);
          if (group != lastGroup) {
            lastGroup = group;
            children.add(Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Text(group, style: AppText.body(12, weight: FontWeight.w700, color: AppColors.mute)),
            ));
          }
          children.add(_Row(item: n, onTap: () => openNotification(n)));
        }

        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                SubPageBar(
                  title: 'Notifikasi',
                  trailing: TextButton(
                    onPressed: NotificationStore.unreadCount > 0 ? NotificationStore.markAllRead : null,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.tealDark,
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      textStyle: AppText.body(12, weight: FontWeight.w700),
                    ),
                    child: const Text('Tandai dibaca'),
                  ),
                ),
                const SizedBox(height: 16),
                UnderlineTabs(labels: _tabs, index: _tab, onChanged: (i) => setState(() => _tab = i)),
                if (children.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text('Belum ada notifikasi.', style: AppText.body(13, color: AppColors.mute)),
                    ),
                  )
                else
                  ...children,
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.item, required this.onTap});

  final NotificationItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.tealSoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(item.icon, size: 22, color: AppColors.tealDark),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: AppText.body(13, weight: item.unread ? FontWeight.w800 : FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(item.body, style: AppText.body(12, color: AppColors.mute, height: 1.4)),
                  const SizedBox(height: 2),
                  Text(clock(item.createdAt), style: AppText.body(11, color: AppColors.mute)),
                ],
              ),
            ),
            if (item.unread) ...[
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Semantics(
                  label: 'Belum dibaca',
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
