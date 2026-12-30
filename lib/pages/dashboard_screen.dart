import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/cyclefy_item.dart';
import 'app_theme.dart';
import 'components/item_card.dart';
import 'shared/responsive_container.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.items,
    required this.onOpenItems,
    required this.onOpenDetail,
  });

  final List<CyclefyItem> items;
  final VoidCallback onOpenItems;
  final ValueChanged<CyclefyItem> onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);
    final donationCount =
        items.where((item) => item.type == ItemType.donation).length;

    return ResponsiveContainer(
      child: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: margin,
          vertical: AppSpacing.lg,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: AppColors.green100,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.gray300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reuse More. Waste Less.',
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.green900,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Kelola barang dan bagikan barang yang masih layak pakai melalui Cyclefy.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.gray600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'Total Barang',
                  value: '${items.length}',
                  icon: LucideIcons.package,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _StatCard(
                  title: 'Barang Donasi',
                  value: '$donationCount',
                  icon: LucideIcons.handHeart,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Barang Terbaru', style: textTheme.titleLarge),
              TextButton(
                onPressed: onOpenItems,
                child: const Text('Lihat semua'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (items.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  children: [
                    const Icon(
                      LucideIcons.package,
                      size: 40,
                      color: AppColors.gray600,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Belum ada barang.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.gray600,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...items.take(3).map(
                  (item) => ItemCard(
                    item: item,
                    onTap: () => onOpenDetail(item),
                  ),
                ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.green100,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(
                icon,
                color: AppColors.green700,
                size: AppSizes.iconSize,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(value, style: textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              title,
              style: textTheme.bodySmall?.copyWith(color: AppColors.gray600),
            ),
          ],
        ),
      ),
    );
  }
}
