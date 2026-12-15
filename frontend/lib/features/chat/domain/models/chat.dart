import 'package:flutter/foundation.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/ui/messenger.dart';

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.text,
    required this.fromMe,
    required this.time,
    this.pending = false,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as int,
        text: j['body'] as String,
        fromMe: j['mine'] as bool,
        time: DateTime.parse(j['created_at'] as String).toLocal(),
      );

  final int id;
  final String text;
  final bool fromMe;
  final DateTime time;

  /// Sudah tampil di layar tapi belum dikonfirmasi server.
  final bool pending;
}

/// Satu percakapan = satu pasangan pelanggan-teknisi (semua pesanan di antara mereka). [id] adalah id pengguna lawan bicara.
class ChatThread {
  ChatThread({
    required this.id,
    required this.name,
    required this.subtitle,
    this.photoUrl,
    this.unread = 0,
    this.open = true,
    this.hidden = false,
    this.lastText,
    this.lastTime,
    List<ChatMessage>? messages,
  }) : messages = messages ?? [];

  final String id;
  final String name;
  final String subtitle;
  final String? photoUrl;
  int unread;

  /// False bila pesanan dibatalkan: pesan lama masih bisa dibaca, tapi tidak bisa mengirim.
  final bool open;

  /// Percakapan sudah dihapus pengguna dan belum ada pesan baru: tidak ditampilkan di daftar.
  bool hidden;
  String? lastText;
  DateTime? lastTime;
  final List<ChatMessage> messages;
}

/// Daftar percakapan dan isi pesan dari server. Diperbarui berkala oleh LiveSync dan oleh
/// halaman ruang chat yang sedang terbuka.
class ChatStore {
  static final ValueNotifier<List<ChatThread>> threads = ValueNotifier<List<ChatThread>>([]);

  /// Jumlah pesan belum dibaca di semua percakapan (untuk lencana).
  static int get totalUnread => threads.value.fold(0, (sum, t) => sum + t.unread);

  static ChatThread? byId(String id) {
    for (final t in threads.value) {
      if (t.id == id) return t;
    }
    return null;
  }

  static void clear() {
    threads.value = [];
  }

  /// Muat daftar percakapan. Gagal jaringan diabaikan (data lama tetap tampil).
  static Future<void> refresh() async {
    try {
      final data = await ApiClient.get('/chats');
      final previous = {for (final t in threads.value) t.id: t};
      threads.value = [
        for (final raw in data['chats'] as List) _thread(raw as Map<String, dynamic>, previous),
      ];
    } on ApiException {
      // dicoba lagi pada putaran berikutnya
    }
  }

  static ChatThread _thread(Map<String, dynamic> j, Map<String, ChatThread> previous) {
    final id = '${j['id']}';
    final last = j['last_message'] as Map<String, dynamic>?;
    final old = previous[id];
    return ChatThread(
      id: id,
      name: j['name'] as String,
      subtitle: '#${j['order_code']} · ${j['service']}',
      photoUrl: j['photo_url'] as String?,
      unread: j['unread'] as int,
      open: j['open'] as bool? ?? true,
      hidden: j['hidden'] as bool? ?? false,
      lastText: last?['body'] as String?,
      lastTime: last == null ? null : DateTime.parse(last['created_at'] as String).toLocal(),
      messages: old?.messages,
    );
  }

  /// Ambil pesan baru untuk satu percakapan (yang sudah dimuat tidak diambil lagi) dan tandai terbaca.
  static Future<void> loadMessages(String id) async {
    final thread = byId(id);
    if (thread == null) return;
    try {
      final confirmed = thread.messages.where((m) => !m.pending);
      final after = confirmed.isEmpty ? null : confirmed.last.id;
      final data = await ApiClient.get(
        '/chats/$id/messages',
        query: after == null ? null : {'after': '$after'},
      );
      final fresh = [for (final m in data['messages'] as List) ChatMessage.fromJson(m as Map<String, dynamic>)];
      final changed = _append(thread, fresh) || thread.unread != 0;
      thread.unread = 0;
      if (changed) threads.value = [...threads.value];
    } on ApiException {
      // dicoba lagi pada putaran berikutnya
    }
  }

  /// Hapus seluruh percakapan (hanya untuk pengguna ini). Langsung hilang dari daftar.
  static Future<void> delete(String id) async {
    final thread = byId(id);
    if (thread == null) return;
    thread
      ..hidden = true
      ..unread = 0
      ..lastText = null
      ..lastTime = null
      ..messages.clear();
    threads.value = [...threads.value];
    try {
      await ApiClient.delete('/chats/$id');
    } on ApiException catch (e) {
      showToast(e.message);
      await refresh();
    }
  }

  static int _tempId = 1 << 40; // lebih besar dari id server supaya pesan sementara tetap di paling bawah

  /// Kirim pesan. Pesan langsung tampil, lalu diganti versi server. Mengembalikan true bila berhasil.
  static Future<bool> send(String id, String text) async {
    final thread = byId(id);
    final body = text.trim();
    if (thread == null || body.isEmpty) return false;
    final temp = ChatMessage(id: ++_tempId, text: body, fromMe: true, time: DateTime.now(), pending: true);
    _append(thread, [temp]);
    threads.value = [...threads.value];
    try {
      final data = await ApiClient.post('/chats/$id/messages', body: {'body': body});
      thread.messages.remove(temp);
      _append(thread, [ChatMessage.fromJson(data)]);
      threads.value = [...threads.value];
      return true;
    } on ApiException catch (e) {
      thread.messages.remove(temp);
      if (thread.messages.isNotEmpty) {
        thread.lastText = thread.messages.last.text;
        thread.lastTime = thread.messages.last.time;
      }
      threads.value = [...threads.value];
      showToast(e.message);
      return false;
    }
  }

  /// Tambahkan pesan yang belum ada (poll dan kirim bisa membawa pesan yang sama). True bila ada yang baru.
  static bool _append(ChatThread thread, List<ChatMessage> incoming) {
    var added = false;
    for (final m in incoming) {
      if (thread.messages.any((x) => x.id == m.id)) continue;
      thread.messages.add(m);
      added = true;
    }
    if (added) {
      thread.messages.sort((a, b) => a.id.compareTo(b.id));
      thread.lastText = thread.messages.last.text;
      thread.lastTime = thread.messages.last.time;
    }
    return added;
  }
}
