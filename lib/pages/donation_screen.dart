import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/cyclefy_item.dart';
import 'app_theme.dart';
import 'components/item_card.dart';
import 'shared/responsive_container.dart';

class DonationsScreen extends StatelessWidget {
  const DonationsScreen({
    super.key,
    required this.donations,
    required this.onOpenDetail,
  });

  final List<CyclefyItem> donations;
  final ValueChanged<CyclefyItem> onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);

    if (donations.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                LucideIcons.handHeart,
                size: 48,
                color: AppColors.gray600,
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Belum ada barang donasi', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Tambahkan barang yang masih layak pakai untuk didonasikan.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(color: AppColors.gray600),
              ),
            ],
          ),
        ),
      );
    }

    return ResponsiveContainer(
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(
          margin,
          AppSpacing.lg,
          margin,
          AppSpacing.xl4 + AppSpacing.xl,
        ),
        itemCount: donations.length,
        itemBuilder: (_, index) {
          final item = donations[index];
          return ItemCard(item: item, onTap: () => onOpenDetail(item));
        },
      ),
    );
  }
}
