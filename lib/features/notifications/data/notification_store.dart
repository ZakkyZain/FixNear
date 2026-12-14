import 'package:flutter/material.dart';

import '../../../core/api/api_client.dart';
import '../../../core/ui/local_notifier.dart';

class NotificationItem {
  NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.icon,
    required this.createdAt,
    this.orderCode,
    this.unread = false,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> j) => NotificationItem(
        id: j['id'] as int,
        title: j['title'] as String,
        body: j['body'] as String,
        type: j['type'] as String,
        icon: _icon(j['icon'] as String),
        createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
        orderCode: j['order_code'] as String?,
        unread: j['unread'] as bool,
      );

  final int id;
  final String title;
  final String body;

  /// Pesanan | Promo | Sistem
  final String type;
  final IconData icon;
  final DateTime createdAt;
  final String? orderCode;
  bool unread;

  /// Kunci ikon dari server (`app_notifications.icon`) -> ikon Material.
  static IconData _icon(String key) {
    switch (key) {
      case 'assignment':
        return Icons.assignment_outlined;
      case 'person_check':
        return Icons.how_to_reg_outlined;
      case 'two_wheeler':
        return Icons.two_wheeler_rounded;
      case 'build':
        return Icons.build_outlined;
      case 'check_circle':
        return Icons.check_circle_outline_rounded;
      case 'cancel':
        return Icons.cancel_outlined;
      case 'event':
        return Icons.event_outlined;
      case 'star':
        return Icons.star_outline_rounded;
      case 'local_offer':
        return Icons.local_offer_outlined;
      default:
        return Icons.notifications_none_rounded;
    }
  }
}

/// Notifikasi milik user yang login, dari server. Diperbarui berkala oleh LiveSync.
class NotificationStore {
  static final ValueNotifier<List<NotificationItem>> items = ValueNotifier<List<NotificationItem>>([]);

  static int get unreadCount => items.value.where((n) => n.unread).length;

  /// Id terbesar yang sudah pernah dilihat; null = belum ada muatan pertama sesi ini.
  static int? _lastId;

  static void clear() {
    items.value = [];
    _lastId = null;
  }

  /// Muat notifikasi. Gagal jaringan diabaikan (data lama tetap tampil).
  static Future<void> refresh() async {
    try {
      final data = await ApiClient.get('/notifications');
      final list = [
        for (final n in data['notifications'] as List) NotificationItem.fromJson(n as Map<String, dynamic>),
      ];
      // Muatan pertama hanya jadi dasar (tidak membanjiri notifikasi lama); setelah itu yang baru dimunculkan.
      final last = _lastId;
      if (last != null) {
        for (final n in list.where((n) => n.id > last && n.unread).toList().reversed) {
          LocalNotifier.show(n.id, n.title, n.body, payload: '${n.id}');
        }
      }
      if (list.isNotEmpty) {
        final top = list.map((n) => n.id).reduce((a, b) => a > b ? a : b);
        if (last == null || top > last) _lastId = top;
      }
      _lastId ??= 0;
      items.value = list;
    } on ApiException {
      // dicoba lagi pada putaran berikutnya
    }
  }

  static Future<void> markRead(NotificationItem n) async {
    if (!n.unread) return;
    n.unread = false;
    items.value = [...items.value];
    try {
      await ApiClient.post('/notifications/${n.id}/read');
    } on ApiException {
      // putaran refresh berikutnya mengembalikan status dari server
    }
  }

  static Future<void> markAllRead() async {
    for (final n in items.value) {
      n.unread = false;
    }
    items.value = [...items.value];
    try {
      await ApiClient.post('/notifications/read');
    } on ApiException {
      // putaran refresh berikutnya mengembalikan status dari server
    }
  }
}
