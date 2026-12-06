import 'package:flutter/material.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../shared/widgets/order_widgets.dart';

/// Ulasan yang diterima teknisi, dari `GET /reviews/mine`.
class TechReviewsPage extends StatefulWidget {
  const TechReviewsPage({super.key});

  @override
  State<TechReviewsPage> createState() => _TechReviewsPageState();
}

class _TechReviewsPageState extends State<TechReviewsPage> {
  Map<String, dynamic>? _data;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final data = await ApiClient.get('/reviews/mine');
      if (mounted) setState(() => _data = data);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final reviews = (data?['reviews'] as List?) ?? const [];
    final rating = (data?['rating'] as num?)?.toDouble();
    final count = (data?['reviews_count'] as num?)?.toInt() ?? 0;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              const SubPageBar(title: 'Ulasan saya'),
              const SizedBox(height: 16),
              if (_error != null)
                AppCard(
                  child: Row(
                    children: [
                      Expanded(child: Text(_error!, style: AppText.body(12, color: AppColors.danger))),
                      TextButton(onPressed: _load, child: const Text('Coba lagi')),
                    ],
                  ),
                )
              else if (data == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                AppCard(
                  child: Row(
                    children: [
                      const Icon(Icons.star_rounded, color: AppColors.orange, size: 32),
                      const SizedBox(width: 10),
                      Text(
                        rating == null ? '-' : rating.toStringAsFixed(1),
                        style: AppText.display(28, weight: FontWeight.w700),
                      ),
                      const SizedBox(width: 12),
                      Text('$count ulasan', style: AppText.body(13, color: AppColors.mute)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (reviews.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text('Belum ada ulasan.', style: AppText.body(13, color: AppColors.mute)),
                    ),
                  )
                else
                  for (final r in reviews) ...[
                    ReviewTile(
                      name: '${r['name']} · ${r['service']}',
                      rating: (r['rating'] as num).toStringAsFixed(1),
                      text: (r['comment'] as String).isEmpty ? '(tanpa komentar)' : r['comment'] as String,
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
