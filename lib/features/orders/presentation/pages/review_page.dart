import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';
import '../../domain/models/order.dart';

class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, required this.orderId});

  final String orderId;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  static const _tags = ['Tepat waktu', 'Rapi', 'Ramah', 'Harga sesuai', 'Penjelasan jelas'];
  static const _tips = ['Rp 5rb', 'Rp 10rb', 'Rp 20rb'];

  final _text = TextEditingController();
  final _selectedTags = <String>{};
  List<XFile> _photos = [];
  int _rating = 0;
  bool _anonymous = false;
  int? _tip;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit(OrderRecord order) {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Beri rating bintang dulu')));
      return;
    }
    order.reviewed = true;
    OrderStore.changed();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Terima kasih atas ulasan anda')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final order = OrderStore.find(widget.orderId);
    if (order == null) return const Scaffold(body: SizedBox.shrink());
    return Scaffold(
      bottomNavigationBar: FixedBottomBar(child: PrimaryButton(label: 'Kirim ulasan', onPressed: () => _submit(order))),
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
                  const ImageSlot(width: 48, height: 48),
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
            Text('Foto hasil pekerjaan', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            PhotoPicker(photos: _photos, onChanged: (l) => setState(() => _photos = l)),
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
            const SizedBox(height: 16),
            Text('Beri tip untuk teknisi (opsional)', style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _tips.length; i++)
                  ChoiceChip(
                    label: Text(_tips[i]),
                    selected: _tip == i,
                    showCheckmark: false,
                    onSelected: (on) => setState(() => _tip = on ? i : null),
                    selectedColor: AppColors.teal,
                    backgroundColor: Colors.white,
                    side: BorderSide(color: _tip == i ? AppColors.teal : AppColors.lineStrong),
                    shape: const StadiumBorder(),
                    labelStyle: AppText.body(
                      12,
                      weight: FontWeight.w600,
                      color: _tip == i ? Colors.white : AppColors.ink,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
