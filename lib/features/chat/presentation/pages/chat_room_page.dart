import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../auth/data/auth_service.dart';
import '../../../catalog/domain/models/catalog_models.dart';
import '../../domain/models/chat.dart';

/// Buka percakapan dengan teknisi. Chat hanya ada setelah teknisi menerima pesanan, dan
/// satu teknisi = satu percakapan (semua pesanan menyatu).
void openChat(BuildContext context, Technician tech, {String? orderId}) {
  if (orderId == null || tech.isWaiting) {
    showToast('Chat tersedia setelah teknisi menerima pesananmu.');
    return;
  }
  openChatWithUser(context, tech.id);
}

/// Buka percakapan dengan pengguna lain (id pengguna di backend).
void openChatWithUser(BuildContext context, String userId) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => ChatRoomPage(threadId: userId)),
  );
}

class ChatRoomPage extends StatefulWidget {
  const ChatRoomPage({super.key, required this.threadId});

  /// Id pengguna lawan bicara.
  final String threadId;

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  static const _customerReplies = [
    'Saya di rumah',
    'Bisa kira-kira jam berapa?',
    'Pagar tidak dikunci',
    'Terima kasih',
  ];
  static const _technicianReplies = [
    'Saya sudah dekat',
    'Mohon share lokasi detail',
    'Saya sudah tiba',
    'Terima kasih',
  ];

  final _input = TextEditingController();
  final _scroll = ScrollController();
  Timer? _poll;
  int _shownCount = 0;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 3), (_) => ChatStore.loadMessages(widget.threadId));
  }

  @override
  void dispose() {
    _poll?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    // Percakapan bisa dibuka sebelum daftar chat sempat dimuat (mis. langsung dari halaman pesanan).
    if (ChatStore.byId(widget.threadId) == null) await ChatStore.refresh();
    await ChatStore.loadMessages(widget.threadId);
    if (mounted) setState(() => _loaded = true);
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty) return;
    _input.clear();
    final ok = await ChatStore.send(widget.threadId, text);
    if (!ok && mounted && _input.text.isEmpty) _input.text = text; // gagal: kembalikan teksnya
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isTech = AuthSession.user?.isTechnician ?? false;
    final quickReplies = isTech ? _technicianReplies : _customerReplies;

    return ValueListenableBuilder<List<ChatThread>>(
      valueListenable: ChatStore.threads,
      builder: (context, _, __) {
        final thread = ChatStore.byId(widget.threadId);
        if (thread == null) {
          return Scaffold(
            appBar: AppBar(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              elevation: 0,
              leadingWidth: 60,
              leading: const Padding(
                padding: EdgeInsets.only(left: 16, top: 6, bottom: 6),
                child: AppBackButton(),
              ),
            ),
            body: Center(
              child: _loaded
                  ? Text('Percakapan belum tersedia.', style: AppText.body(13, color: AppColors.mute))
                  : const CircularProgressIndicator(),
            ),
          );
        }

        // Gulir ke pesan terbaru hanya bila ada pesan baru, supaya tidak mengganggu saat membaca ke atas.
        if (thread.messages.length != _shownCount) {
          _shownCount = thread.messages.length;
          _scrollToEnd();
        }

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: 0,
            leadingWidth: 60,
            leading: const Padding(
              padding: EdgeInsets.only(left: 16, top: 6, bottom: 6),
              child: AppBackButton(),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(thread.name, style: AppText.display(16, weight: FontWeight.w700)),
                Text(thread.subtitle, style: AppText.body(12, color: AppColors.mute)),
              ],
            ),
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(height: 1, color: AppColors.line),
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: thread.messages.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            'Belum ada pesan. Sapa ${thread.name} untuk memulai.',
                            textAlign: TextAlign.center,
                            style: AppText.body(13, color: AppColors.mute),
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                        itemCount: thread.messages.length,
                        itemBuilder: (context, index) {
                          final m = thread.messages[index];
                          final day = dayLabel(m.time);
                          final newDay = index == 0 || day != dayLabel(thread.messages[index - 1].time);
                          if (!newDay) return _Bubble(message: m);
                          return Column(children: [_DayChip(label: day), _Bubble(message: m)]);
                        },
                      ),
              ),
              if (!thread.open)
                Container(
                  width: double.infinity,
                  color: AppColors.bg,
                  padding: const EdgeInsets.all(14),
                  child: SafeArea(
                    top: false,
                    child: Text(
                      'Pesanan dibatalkan. Percakapan ditutup.',
                      textAlign: TextAlign.center,
                      style: AppText.body(12, color: AppColors.mute),
                    ),
                  ),
                )
              else ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Row(
                    children: [
                      for (final q in quickReplies) ...[
                        ActionChip(
                          label: Text(q),
                          onPressed: () => _send(q),
                          backgroundColor: AppColors.bg,
                          side: const BorderSide(color: AppColors.line),
                          shape: const StadiumBorder(),
                          labelStyle: AppText.body(12, weight: FontWeight.w600),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _input,
                            textInputAction: TextInputAction.send,
                            maxLength: 1000,
                            buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                            onSubmitted: _send,
                            style: AppText.body(14),
                            decoration: InputDecoration(
                              hintText: 'Tulis pesan…',
                              hintStyle: AppText.body(14, color: AppColors.mute),
                              filled: true,
                              fillColor: AppColors.bg,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SquareIconButton(
                          icon: Icons.send_rounded,
                          tooltip: 'Kirim',
                          onPressed: () => _send(_input.text),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(12)),
        child: Text(label, style: AppText.body(11, weight: FontWeight.w600, color: AppColors.mute)),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final me = message.fromMe;
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.76),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: me ? AppColors.teal : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: me ? null : Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: me ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: AppText.body(13, color: me ? Colors.white : AppColors.ink, height: 1.4),
            ),
            const SizedBox(height: 4),
            Text(
              clock(message.time),
              style: AppText.body(10, color: me ? AppColors.onDarkMute : AppColors.mute),
            ),
          ],
        ),
      ),
    );
  }
}
