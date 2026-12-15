import 'package:flutter/material.dart';

/// Foto profil bulat-bersudut; memakai gambar siluet bawaan kalau belum ada foto atau gagal dimuat.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.size, this.url, this.radius = 10, this.technician = false});

  final double size;
  final String? url;
  final double radius;

  /// Teknisi memakai siluet berhelm sebagai gambar bawaan.
  final bool technician;

  @override
  Widget build(BuildContext context) {
    final placeholder = Image.asset(technician ? 'assets/images/default_avatar_technician.png' : 'assets/images/default_avatar.png', width: size, height: size, fit: BoxFit.cover);
    final photo = url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: photo == null
          ? placeholder
          : Image.network(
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
