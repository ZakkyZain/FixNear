import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/schedule.dart';

class StatusLabel extends StatelessWidget {
  const StatusLabel({super.key, required this.text, this.color = AppColors.teal});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.body(12, weight: FontWeight.w700, color: color),
    );
  }
}

class StepBar extends StatelessWidget {
  const StepBar({
    super.key,
    required this.step,
    required this.total,
    required this.name,
  });

  final int step;
  final int total;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 1; i <= total; i++) ...[
              if (i > 1) const SizedBox(width: 6),
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: i <= step ? AppColors.teal : AppColors.line,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Langkah $step dari $total · $name',
          style: AppText.body(12, weight: FontWeight.w600, color: AppColors.mute),
        ),
      ],
    );
  }
}

class ServiceMiniCard extends StatelessWidget {
  const ServiceMiniCard({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.body(14, weight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(subtitle, style: AppText.body(12, color: AppColors.mute)),
        ],
      ),
    );
  }
}

class SummaryRow extends StatelessWidget {
  const SummaryRow({
    super.key,
    required this.label,
    required this.value,
    this.bold = false,
    this.color,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    // Label panjang (mis. "Isi Freon & Cek Kebocoran AC · Nama") turun baris dan dibatasi 60% lebar,
    // supaya nilai di kanan (mis. "Rp 250.000") selalu punya ruang dan tidak terpotong atau overflow.
    return LayoutBuilder(
      builder: (context, c) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: c.maxWidth * 0.6),
            child: Text(
              label,
              style: AppText.body(
                bold ? 14 : 13,
                weight: bold ? FontWeight.w700 : FontWeight.w500,
                color: bold ? AppColors.ink : AppColors.mute,
              ),
            ),
          ),
          // Nilai panjang (mis. alamat) turun baris dan rata kanan, tidak melebihi lebar kartu.
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppText.body(
                bold ? 15 : 13,
                weight: bold ? FontWeight.w800 : FontWeight.w700,
                color: color ?? AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.note,
  });

  final String label;
  final String? note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.tealSoft : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: selected ? AppColors.teal : AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                color: selected ? AppColors.teal : AppColors.lineStrong,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppText.body(14, weight: FontWeight.w700)),
                    if (note != null)
                      Text(note!, style: AppText.body(12, color: AppColors.mute)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MetaLine extends StatelessWidget {
  const MetaLine({super.key, required this.rating, required this.rest});

  final String rating;
  final String rest;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.star_rounded, size: 15, color: AppColors.orange),
        const SizedBox(width: 3),
        Text(rating, style: AppText.body(12, weight: FontWeight.w700)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            '· $rest',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body(12, color: AppColors.mute),
          ),
        ),
      ],
    );
  }
}

class ReviewTile extends StatelessWidget {
  const ReviewTile({
    super.key,
    required this.name,
    required this.rating,
    required this.text,
  });

  final String name;
  final String rating;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(name, style: AppText.body(14, weight: FontWeight.w700))),
            const Icon(Icons.star_rounded, size: 15, color: AppColors.orange),
            const SizedBox(width: 3),
            Text(rating, style: AppText.body(12, weight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 4),
        Text(text, style: AppText.body(13, color: AppColors.mute, height: 1.45)),
      ],
    );
  }
}

class SchedulePicker extends StatelessWidget {
  const SchedulePicker({
    super.key,
    required this.dayIndex,
    required this.slotIndex,
    required this.onDay,
    required this.onSlot,
  });

  final int dayIndex;
  final int? slotIndex;
  final ValueChanged<int> onDay;
  final ValueChanged<int> onSlot;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < scheduleDays.length; i++)
              ChoiceChip(
                label: Text(scheduleDays[i]),
                selected: dayIndex == i,
                onSelected: (_) => onDay(i),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < scheduleSlots.length; i++)
              ChoiceChip(
                label: Text(scheduleSlots[i]),
                selected: slotIndex == i,
                onSelected: slotDisabled(dayIndex, i) ? null : (_) => onSlot(i),
              ),
          ],
        ),
      ],
    );
  }
}

class PhotoPicker extends StatelessWidget {
  const PhotoPicker({super.key, required this.photos, required this.onChanged});

  final List<XFile> photos;
  final ValueChanged<List<XFile>> onChanged;

  Future<void> _pick(BuildContext context) async {
    try {
      final picked = await ImagePicker().pickMultiImage(maxWidth: 1600, imageQuality: 80);
      if (picked.isEmpty) return;
      onChanged([...photos, ...picked]);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Galeri tidak bisa dibuka')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < photos.length; i++)
          Stack(
            children: [
              _Thumb(file: photos[i]),
              Positioned(
                top: 2,
                right: 2,
                child: GestureDetector(
                  onTap: () {
                    final next = [...photos]..removeAt(i);
                    onChanged(next);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                    child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        InkWell(
          onTap: () => _pick(context),
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.lineStrong),
            ),
            child: const Icon(Icons.add_a_photo_outlined, color: AppColors.teal),
          ),
        ),
      ],
    );
  }
}

class _Thumb extends StatefulWidget {
  const _Thumb({required this.file});

  final XFile file;

  @override
  State<_Thumb> createState() => _ThumbState();
}

class _ThumbState extends State<_Thumb> {
  late final Future<Uint8List> _bytes = widget.file.readAsBytes();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 72,
        height: 72,
        child: FutureBuilder<Uint8List>(
          future: _bytes,
          builder: (context, snap) => snap.hasData
              ? Image.memory(snap.data!, fit: BoxFit.cover)
              : Container(color: AppColors.slot),
        ),
      ),
    );
  }
}
