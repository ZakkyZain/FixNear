import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../domain/models/chat.dart';
import 'chat_room_page.dart';
import 'help_center_page.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key, this.showHelp = true});

  /// Tombol "Pusat bantuan" hanya untuk pelanggan.
  final bool showHelp;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ValueListenableBuilder<List<ChatThread>>(
        valueListenable: ChatStore.threads,
        builder: (context, all, _) {
          final threads = all.where((t) => !t.hidden).toList();
          final filtered = _query.isEmpty
              ? threads
              : threads
                  .where((t) =>
                      t.name.toLowerCase().contains(_query) ||
                      (t.lastText ?? '').toLowerCase().contains(_query))
                  .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              Row(
                children: [
                  Expanded(child: Text('Chat', style: AppText.display(28, height: 1.1, spacing: -0.6))),
                  if (widget.showHelp)
                    TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const HelpCenterPage()),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.tealDark,
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      textStyle: AppText.body(13, weight: FontWeight.w700),
                    ),
                    child: const Text('Pusat bantuan'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                style: AppText.body(14),
                decoration: InputDecoration(
                  hintText: widget.showHelp ? 'Cari pesan atau teknisi' : 'Cari pesan atau pelanggan',
                  hintStyle: AppText.body(14, color: AppColors.mute),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.mute),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.lineStrong),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.teal, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text(
                      threads.isEmpty
                          ? 'Belum ada percakapan. Chat dibuka setelah teknisi menerima pesanan.'
                          : 'Percakapan tidak ditemukan.',
                      textAlign: TextAlign.center,
                      style: AppText.body(13, color: AppColors.mute),
                    ),
                  ),
                )
              else
                for (var i = 0; i < filtered.length; i++)
                  Dismissible(
                    key: ValueKey(filtered[i].id),
                    direction: DismissDirection.endToStart,
                    confirmDismiss: (_) => _confirmDelete(context, filtered[i]),
                    onDismissed: (_) => ChatStore.delete(filtered[i].id),
                    background: Container(
                      color: AppColors.danger,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                    ),
                    child: _ThreadRow(
                      thread: filtered[i],
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => ChatRoomPage(threadId: filtered[i].id)),
                      ),
                      onLongPress: () async {
                        if (await _confirmDelete(context, filtered[i])) ChatStore.delete(filtered[i].id);
                      },
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

Future<bool> _confirmDelete(BuildContext context, ChatThread t) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus percakapan?'),
      content: Text('Seluruh percakapan dengan ${t.name} dihapus dari akun Anda. ${t.name} tetap memiliki riwayatnya.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return ok ?? false;
}

class _ThreadRow extends StatelessWidget {
  const _ThreadRow({required this.thread, required this.onTap, required this.onLongPress});

  final ChatThread thread;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final lastTime = thread.lastTime;
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.line))),
        child: Row(
          children: [
            UserAvatar(size: 48, radius: 24, url: thread.photoUrl),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          thread.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(14, weight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        lastTime == null ? '' : listTime(lastTime),
                        style: AppText.body(
                          11,
                          weight: thread.unread > 0 ? FontWeight.w700 : FontWeight.w500,
                          color: thread.unread > 0 ? AppColors.tealDark : AppColors.mute,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          thread.lastText ?? thread.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            12,
                            weight: thread.unread > 0 ? FontWeight.w600 : FontWeight.w500,
                            color: thread.unread > 0 ? AppColors.ink : AppColors.mute,
                          ),
                        ),
                      ),
                      if (thread.unread > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: const BoxDecoration(
                            color: AppColors.orange,
                            borderRadius: BorderRadius.all(Radius.circular(10)),
                          ),
                          child: Text(
                            '${thread.unread}',
                            style: AppText.body(11, weight: FontWeight.w800, color: AppColors.ink),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
