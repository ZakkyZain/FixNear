import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Keadaan "tidak terhubung": menu tetap tampil, isinya diganti pesan dan tombol coba lagi.
class RetryMessage extends StatelessWidget {
  const RetryMessage({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 12),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded, size: 40, color: AppColors.mute),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: AppText.body(13, color: AppColors.mute, height: 1.4)),
          const SizedBox(height: 8),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}
