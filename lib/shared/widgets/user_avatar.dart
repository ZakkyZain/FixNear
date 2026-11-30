import 'package:flutter/material.dart';

import 'app_widgets.dart';

/// Foto profil bulat-bersudut; memakai ImageSlot kalau belum ada foto atau gagal dimuat.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.size, this.url, this.radius = 10});

  final double size;
  final String? url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final placeholder = ImageSlot(width: size, height: size, radius: radius);
    final photo = url;
    if (photo == null) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(
        photo,
        key: ValueKey(photo),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      ),
    );
  }
}
