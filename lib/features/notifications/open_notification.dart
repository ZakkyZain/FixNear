import 'package:flutter/material.dart';

import '../../core/ui/messenger.dart';
import '../auth/data/auth_service.dart';
import '../orders/presentation/pages/order_detail_page.dart';
import '../technician/presentation/pages/tech_job_detail_page.dart';
import 'data/notification_store.dart';

/// Tandai terbaca lalu buka halaman yang dimaksud notifikasi (detail pesanan untuk pelanggan, detail job untuk teknisi).
void openNotification(NotificationItem n) {
  NotificationStore.markRead(n);
  final code = n.orderCode;
  final nav = rootNavigatorKey.currentState;
  if (code == null || nav == null) return;
  final technician = AuthSession.user?.isTechnician ?? false;
  nav.push(MaterialPageRoute(
    builder: (_) => technician ? TechJobDetailPage(jobId: code) : OrderDetailPage(orderId: code),
  ));
}

/// Dipanggil saat notifikasi sistem Android diketuk; payload = id notifikasi.
void openNotificationFromPayload(String? payload) {
  final id = int.tryParse(payload ?? '');
  for (final n in NotificationStore.items.value) {
    if (n.id == id) return openNotification(n);
  }
}
