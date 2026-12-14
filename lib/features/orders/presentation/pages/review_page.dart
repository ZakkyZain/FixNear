import 'package:flutter/material.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/messenger.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../catalog/data/catalog_store.dart';
import '../../domain/models/order.dart';
import '../../../../shared/widgets/user_avatar.dart';

class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, required this.orderId});

  final String orderId;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  static const _tags = ['Tepat waktu', 'Rapi', 'Ramah', 'Harga sesuai', 'Penjelasan jelas'];

  final _text = TextEditingController();
  final _selectedTags = <String>{};
  int _rating = 0;
  bool _anonymous = false;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit(OrderRecord order) async {
    if (_sending) return;
    if (_rating == 0) {
      showToast('Beri rating bintang dulu');
      return;
    }
    setState(() => _sending = true);
    try {
      await ApiClient.post('/orders/${order.id}/review', body: {
        'rating': _rating,
        'comment': _text.text.trim(),
        'anonymous': _anonymous,
        'tags': _selectedTags.toList(),
      });
      order.reviewed = true;
      OrderStore.changed();
      // Rating teknisi berubah: muat ulang daftar teknisi dan pesanan.
      CatalogStore.loadNearby(quiet: true);
      OrderStore.refresh();
      showToast('Terima kasih atas ulasan anda');
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      showToast(e.message);
      if (e.message.contains('sudah diulas')) {
        order.reviewed = true;
        OrderStore.changed();
        if (mounted) Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = OrderStore.find(widget.orderId);
    if (order == null) return const Scaffold(body: SizedBox.shrink());
    return Scaffold(
      bottomNavigationBar: FixedBottomBar(child: PrimaryButton(label: _sending ? 'Mengirim…' : 'Kirim ulasan', onPressed: _sending ? null : () => _submit(order))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const SubPageBar(title: 'Beri ulasan'),
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  UserAvatar(size: 48, url: order.technician.photoUrl, technician: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(order.technician.name, style: AppText.body(14, weight: FontWeight.w700)),
                        Text(order.serviceName, style: AppText.body(12, color: AppColors.mute)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Center(child: Text('Bagaimana pengerjaannya?', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2))),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    tooltip: '$i bintang',
                    iconSize: 38,
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    onPressed: () => setState(() => _rating = i),
                    icon: Icon(
                      i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: i <= _rating ? AppColors.orange : AppColors.lineStrong,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Apa yang menonjol?', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in _tags)
                  FilterChip(
                    label: Text(t),
                    selected: _selectedTags.contains(t),
                    showCheckmark: false,
                    onSelected: (on) => setState(() {
                      if (on) {
                        _selectedTags.add(t);
                      } else {
                        _selectedTags.remove(t);
                      }
                    }),
                    selectedColor: AppColors.teal,
                    backgroundColor: Colors.white,
                    side: BorderSide(color: _selectedTags.contains(t) ? AppColors.teal : AppColors.lineStrong),
                    shape: const StadiumBorder(),
                    labelStyle: AppText.body(
                      12,
                      weight: FontWeight.w600,
                      color: _selectedTags.contains(t) ? Colors.white : AppColors.ink,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            AppField(
              label: 'Ceritakan pengalaman anda',
              hint: 'Tulis ulasan (opsional)',
              controller: _text,
              lines: 4,
              maxLength: 500,
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () => setState(() => _anonymous = !_anonymous),
              child: Row(
                children: [
                  Checkbox(
                    value: _anonymous,
                    activeColor: AppColors.teal,
                    onChanged: (v) => setState(() => _anonymous = v ?? false),
                  ),
                  Expanded(child: Text('Tampilkan sebagai anonim', style: AppText.body(13))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
