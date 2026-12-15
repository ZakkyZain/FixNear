import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_widgets.dart';

class PhotoViewPage extends StatelessWidget {
  const PhotoViewPage({super.key, required this.title, required this.caption});

  final String title;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SubPageBar(title: title),
              const Expanded(
                child: Center(
                  child: ImageSlot(height: 260, radius: 12),
                ),
              ),
              Text(caption, style: AppText.body(13, color: AppColors.mute), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
