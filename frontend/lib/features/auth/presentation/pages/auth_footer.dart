import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

class LoginFooter extends StatelessWidget {
  const LoginFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Sudah daftar?', style: AppText.body(13, color: AppColors.mute)),
            TextButton(
              onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.tealDark,
                minimumSize: const Size(44, 44),
                textStyle: AppText.body(13, weight: FontWeight.w700),
              ),
              child: const Text('Login'),
            ),
          ],
        ),
      ),
    );
  }
}
