import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../models/cyclefy_item.dart';
import '../../models/request_record.dart';
import '../app_theme.dart';
import '../shared/status_badge.dart';
import 'item_image.dart';

IconData itemTypeIcon(ItemType type) => switch (type) {
      ItemType.donation => LucideIcons.handHeart,
      ItemType.barter => LucideIcons.repeat,
      ItemType.borrow => LucideIcons.calendarClock,
      ItemType.sale => LucideIcons.tag,
    };

AppBadgeTone itemStatusTone(ItemStatus status) => switch (status) {
      ItemStatus.available => AppBadgeTone.available,
      ItemStatus.pending => AppBadgeTone.pending,
      ItemStatus.borrowed => AppBadgeTone.completed,
      ItemStatus.bartered => AppBadgeTone.completed,
      ItemStatus.donated => AppBadgeTone.approved,
      ItemStatus.sold => AppBadgeTone.completed,
      ItemStatus.recycled => AppBadgeTone.brand,
      ItemStatus.archived => AppBadgeTone.unavailable,
    };

/// Card barang User-to-User: menampilkan pemilik, jenis penawaran,
/// status ketersediaan, serta peminjam jika sedang dipinjamkan.
class ItemCard extends StatelessWidget {
  const ItemCard({
    super.key,
    required this.item,
    required this.onTap,
    this.currentUserId,
    this.trailingAction,
  });

  final CyclefyItem item;
  final VoidCallback onTap;
  final int? currentUserId;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isMine = item.isOwnedBy(currentUserId);

    String? highlightInfo;
    if (item.type == ItemType.sale && item.price != null) {
      highlightInfo = formatRupiah(item.price!);
    } else if (item.type == ItemType.barter &&
        (item.wantedItem ?? '').isNotEmpty) {
      highlightInfo = 'Ingin tukar: ${item.wantedItem}';
    } else if (item.type == ItemType.borrow && item.maxDurationDays != null) {
      highlightInfo = 'Maks. ${item.maxDurationDays} hari';
    } else if ((item.pickupLocation ?? '').isNotEmpty) {
      highlightInfo = item.pickupLocation;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ItemImage(
                    url: item.imageUrl,
                    bytes: item.previewBytes,
                    size: 76,
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            const Icon(
                              LucideIcons.userRound,
                              size: 13,
                              color: AppColors.green700,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                isMine
                                    ? '${item.ownerName} (Milikmu)'
                                    : item.ownerName,
                                style: textTheme.labelSmall?.copyWith(
                                  color: isMine
                                      ? AppColors.green700
                                      : AppColors.gray600,
                                  fontWeight: isMine
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${item.category} • Kondisi: ${item.condition}',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.gray600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            AppStatusBadge(
                              label: item.type.label,
                              tone: AppBadgeTone.brand,
                              icon: itemTypeIcon(item.type),
                            ),
                            AppStatusBadge(
                              label: item.status.label,
                              tone: itemStatusTone(item.status),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    LucideIcons.chevronRight,
                    size: AppSizes.iconSize,
                    color: AppColors.gray600,
                  ),
                ],
              ),
              if (item.status == ItemStatus.borrowed &&
                  (item.relatedParty ?? '').isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.calendarClock,
                        size: 14,
                        color: AppColors.info,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'Sedang dipinjam oleh ${item.relatedParty}',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.info,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (highlightInfo != null ||
                  item.description.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    if (highlightInfo != null) ...[
                      Text(
                        highlightInfo,
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.green700,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Expanded(
                      child: Text(
                        item.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.gray600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (trailingAction != null) ...[
                const SizedBox(height: AppSpacing.md),
                trailingAction!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
