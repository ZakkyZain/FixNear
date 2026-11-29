import 'package:flutter/foundation.dart';

class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.fromMe,
    required this.time,
    this.isPhoto = false,
  });

  final String text;
  final bool fromMe;
  final DateTime time;
  final bool isPhoto;
}

class ChatThread {
  ChatThread({
    required this.id,
    required this.name,
    required this.role,
    required this.subtitle,
    required this.messages,
    this.unread = 0,
    this.isSupport = false,
    this.technicianId,
  });

  final String id;
  final String name;
  final String role;
  final String subtitle;
  final List<ChatMessage> messages;
  int unread;
  final bool isSupport;
  final String? technicianId;

  ChatMessage get lastMessage => messages.last;
}

class ChatStore {
  static final ValueNotifier<List<ChatThread>> threads = ValueNotifier<List<ChatThread>>([
    ChatThread(
      id: 'bantuan',
      name: 'Bantuan FixNear',
      role: 'Dukungan pelanggan',
      subtitle: 'Pusat bantuan & klaim',
      isSupport: true,
      messages: [
        ChatMessage(
          text: 'Halo, ada kendala dengan pesanan atau garansi yang bisa kami bantu?',
          fromMe: false,
          time: DateTime.now().subtract(const Duration(minutes: 45)),
        ),
      ],
    ),
    ChatThread(
      id: 'tech-1',
      name: 'Budi S.',
      role: 'Teknisi Servis AC',
      subtitle: '#FN-0102 · Cuci AC Split',
      technicianId: 'tech-1',
      unread: 1,
      messages: [
        ChatMessage(
          text: 'Permisi kak, saya sudah jalan menuju lokasi di Jl. Diponegoro.',
          fromMe: false,
          time: DateTime.now().subtract(const Duration(minutes: 12)),
        ),
      ],
    ),
  ]);

  static ChatThread? byId(String id) {
    for (final t in threads.value) {
      if (t.id == id) return t;
    }
    return null;
  }

  static ChatThread openTechnicianThread({
    required String technicianId,
    required String name,
    required String skill,
    String? orderId,
  }) {
    final existing = byId(technicianId);
    if (existing != null) return existing;
    final created = ChatThread(
      id: technicianId,
      name: name,
      role: 'Teknisi $skill',
      subtitle: orderId == null ? skill : '#$orderId · $skill',
      technicianId: technicianId,
      messages: [
        ChatMessage(
          text: 'Halo, ada yang bisa saya bantu terkait pekerjaan?',
          fromMe: false,
          time: DateTime.now(),
        ),
      ],
    );
    threads.value = [...threads.value, created];
    return created;
  }

  static void send(String threadId, String text, {bool isPhoto = false}) {
    final thread = byId(threadId);
    if (thread == null || text.trim().isEmpty) return;
    thread.messages.add(
      ChatMessage(text: text.trim(), fromMe: true, time: DateTime.now(), isPhoto: isPhoto),
    );
    threads.value = [...threads.value];
  }

  static void markRead(String threadId) {
    final thread = byId(threadId);
    if (thread == null || thread.unread == 0) return;
    thread.unread = 0;
    threads.value = [...threads.value];
  }
}
