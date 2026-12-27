import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/app_state.dart';
import '../data/auth_controller.dart';
import '../models/cyclefy_item.dart';
import '../models/request_record.dart';
import 'app_theme.dart';
import 'borrowing_request_page.dart';
import 'components/item_image.dart';
import 'request_detail_page.dart';
import 'shared/app_button.dart';
import 'shared/app_snackbar.dart';
import 'shared/cyclefy_logo.dart';
import 'shared/responsive_container.dart';
import 'shared/status_badge.dart';

/// Penawaran Peminjaman langsung membaca dari itemsProvider (User-to-User).
class BorrowingOffersPage extends ConsumerWidget {
  const BorrowingOffersPage({super.key});

  Future<void> _openRequestForm(
    BuildContext context,
    WidgetRef ref,
    CyclefyItem item,
  ) async {
    final user = ref.read(authControllerProvider).user;
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        settings: RouteSettings(
          arguments: {
            'itemId': item.id.toString(),
            'name': item.name,
            'ownerId': item.ownerId.toString(),
            'owner': item.ownerName,
            'ownerContact': item.ownerContact,
            'requesterId': (user?.id ?? 1).toString(),
            'requesterName': user?.displayName ?? 'Pengguna',
            'requesterContact': user?.profile?.phoneNumber ?? '081234567890',
            'condition': item.condition,
            'duration': '${item.maxDurationDays ?? 3} Hari',
            'terms': item.borrowTerms ?? 'Digunakan dengan bijak',
            'emoji': '📦',
          },
        ),
        builder: (_) => const BorrowingRequestPage(),
      ),
    );

    if (!context.mounted) return;

    if (result is RequestRecord) {
      ref.read(transactionsProvider.notifier).addRequest(result);
      showAppSnackBar(
        context,
        'Permintaan peminjaman terkirim ke ${item.ownerName}!',
        type: AppSnackType.success,
        actionLabel: 'Lihat',
        onAction: () => Navigator.push(
          context,
          MaterialPageRoute(
            settings: RouteSettings(arguments: result),
            builder: (_) => const RequestDetailPage(),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);
    final currentUserId = ref.watch(authControllerProvider).user?.id;
    final borrowingItems = ref
        .watch(itemsProvider)
        .availableItems
        .where((i) => i.type == ItemType.borrow)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            CyclefyLogo(size: 32, onDark: true),
            SizedBox(width: AppSpacing.md),
            Text('Peminjaman'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifikasi',
            onPressed: () => context.push('/notifications'),
            icon: const Icon(LucideIcons.bell, size: AppSizes.iconSize),
          ),
        ],
      ),
      body: ResponsiveContainer(
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: margin,
            vertical: AppSpacing.lg,
          ),
          children: [
            Container(
              width: double.infinity,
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
                    'Peminjaman Antar-User',
                    style: textTheme.headlineMedium?.copyWith(
                      color: AppColors.green900,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Pinjam barang yang kamu butuhkan dari sesama pengguna dan kembalikan tepat waktu!',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.gray600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Penawaran Peminjaman', style: textTheme.titleLarge),
                Text(
                  '${borrowingItems.length} Barang',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.gray600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            for (final item in borrowingItems)
              Card(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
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
                            size: 84,
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.name, style: textTheme.titleMedium),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  item.isOwnedBy(currentUserId)
                                      ? 'Pemilik: ${item.ownerName} (Milikmu)'
                                      : 'Pemilik: ${item.ownerName}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.gray600,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  'Kondisi: ${item.condition}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.gray600,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                AppStatusBadge(
                                  label:
                                      'Durasi: ${item.maxDurationDays ?? 3} Hari',
                                  tone: AppBadgeTone.brand,
                                  icon: LucideIcons.calendarClock,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.gray50,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: AppColors.gray300),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              LucideIcons.info,
                              size: AppSizes.iconSize,
                              color: AppColors.green700,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'Ketentuan: ${item.borrowTerms ?? "Digunakan dengan bijak"}',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.gray900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: item.isOwnedBy(currentUserId)
                            ? 'Barang Milikmu'
                            : 'Ajukan Peminjaman',
                        icon: LucideIcons.calendarClock,
                        onPressed: item.isOwnedBy(currentUserId)
                            ? null
                            : () => _openRequestForm(context, ref, item),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
