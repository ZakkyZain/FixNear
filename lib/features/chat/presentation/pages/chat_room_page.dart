import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../home/data/mock_data.dart';
import '../../domain/models/chat.dart';
import 'photo_view_page.dart';

void openChat(BuildContext context, Technician tech, {String? orderId}) {
  final thread = ChatStore.openTechnicianThread(
    technicianId: tech.id,
    name: tech.name,
    skill: tech.skill,
    orderId: orderId,
  );
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => ChatRoomPage(threadId: thread.id)),
  );
}

class ChatRoomPage extends StatefulWidget {
  const ChatRoomPage({super.key, required this.threadId});

  final String threadId;

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  static const _quickReplies = [
    'Saya di rumah',
    'Bisa kira-kira jam berapa?',
    'Pagar tidak dikunci',
    'Terima kasih',
  ];

  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    ChatStore.markRead(widget.threadId);
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send(String text, {bool isPhoto = false}) {
    if (text.trim().isEmpty) return;
    ChatStore.send(widget.threadId, text, isPhoto: isPhoto);
    if (!isPhoto) _input.clear();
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

  Future<void> _pickPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 80);
      if (picked != null && mounted) {
        _send('Foto: ${picked.name}', isPhoto: true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Galeri tidak bisa dibuka')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<ChatThread>>(
      valueListenable: ChatStore.threads,
      builder: (context, _, __) {
        final thread = ChatStore.byId(widget.threadId);
        if (thread == null) return const Scaffold(body: SizedBox.shrink());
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
            actions: [
              if (!thread.isSupport)
                IconButton(
                  tooltip: 'Telepon',
                  icon: const Icon(Icons.call_outlined, color: AppColors.tealDark),
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Telepon teknisi belum dihubungkan')),
                  ),
                ),
            ],
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(height: 1, color: AppColors.line),
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  itemCount: thread.messages.length,
                  itemBuilder: (context, index) {
                    final m = thread.messages[index];
                    return _Bubble(
                      message: m,
                      onOpenPhoto: m.isPhoto
                          ? () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => PhotoViewPage(
                                    title: thread.name,
                                    caption: m.text,
                                  ),
                                ),
                              )
                          : null,
                    );
                  },
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: [
                    for (final q in _quickReplies) ...[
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
                      SquareIconButton(
                        icon: Icons.photo_outlined,
                        tooltip: 'Kirim foto',
                        onPressed: _pickPhoto,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _input,
                          textInputAction: TextInputAction.send,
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
          ),
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, this.onOpenPhoto});

  final ChatMessage message;
  final VoidCallback? onOpenPhoto;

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
            if (message.isPhoto)
              GestureDetector(
                onTap: onOpenPhoto,
                child: const Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: ImageSlot(width: 180, height: 110, radius: 8),
                ),
              ),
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
