import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/app_state.dart';
import '../data/auth_controller.dart';
import '../models/cyclefy_item.dart';
import '../models/request_record.dart';
import 'app_theme.dart';
import 'barter_request_page.dart';
import 'borrowing_request_page.dart';
import 'components/item_card.dart';
import 'components/item_image.dart';
import 'history_page.dart';
import 'item_form_screen.dart';
import 'request_detail_page.dart';
import 'shared/app_button.dart';
import 'shared/app_snackbar.dart';
import 'shared/app_text_field.dart';
import 'shared/responsive_container.dart';
import 'shared/status_badge.dart';

class ItemDetailScreen extends ConsumerWidget {
  const ItemDetailScreen({
    super.key,
    required this.item,
    this.onEdit,
    this.onDelete,
  });

  final CyclefyItem item;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus barang?'),
        content: Text('"${item.name}" akan dihapus secara permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      if (onDelete != null) {
        onDelete!();
      } else {
        ref.read(itemsProvider.notifier).deleteItem(item.id);
        if (context.mounted) {
          Navigator.pop(context);
          showAppSnackBar(
            context,
            'Barang berhasil dihapus.',
            type: AppSnackType.success,
          );
        }
      }
    }
  }

  void _openEditForm(
    BuildContext context,
    WidgetRef ref,
    CyclefyItem liveItem,
  ) {
    if (onEdit != null) {
      onEdit!();
      return;
    }
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ItemFormScreen(
          initialType: liveItem.type,
          existingItem: liveItem,
          onSave: (data) async {
            ref.read(itemsProvider.notifier).saveItem(
                  data,
                  id: liveItem.id,
                  ownerId: user.id,
                  ownerName: user.displayName,
                  ownerContact: user.profile?.phoneNumber ?? '081234567890',
                );
            if (!context.mounted) return;
            showAppSnackBar(
              context,
              'Barang berhasil diperbarui.',
              type: AppSnackType.success,
            );
          },
        ),
      ),
    );
  }

  Future<void> _showStatusSheet(
    BuildContext context,
    WidgetRef ref,
    CyclefyItem liveItem,
  ) async {
    ItemStatus selected = liveItem.status;
    final partyController = TextEditingController(
      text: liveItem.relatedParty ?? '',
    );
    final noteController = TextEditingController();

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            MediaQuery.viewInsetsOf(sheetCtx).bottom + AppSpacing.lg,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ubah Status Barang',
                  style: Theme.of(sheetCtx).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Status Terjual, Terdonasi, Tertukar, Sedang Dipinjam, atau Didaur Ulang otomatis tercatat di Riwayat.',
                  style: Theme.of(sheetCtx).textTheme.bodySmall?.copyWith(
                        color: AppColors.gray600,
                      ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: ItemStatus.values.map((st) {
                    final isSel = selected == st;
                    return ChoiceChip(
                      label: Text(st.label),
                      selected: isSel,
                      showCheckmark: false,
                      side: BorderSide(
                        color: isSel ? AppColors.green700 : AppColors.gray300,
                      ),
                      onSelected: (_) => setModalState(() => selected = st),
                    );
                  }).toList(),
                ),
                if (selected.isHistoryStatus) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Pihak Terkait (Sesama Pengguna)',
                    hint: 'Contoh: Yudha Harwanto (User B)',
                    controller: partyController,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Catatan Transaksi',
                    hint: 'Contoh: Serah terima di kampus',
                    controller: noteController,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: 'Simpan Status (${selected.label})',
                  icon: LucideIcons.circleCheck,
                  onPressed: () => Navigator.pop(sheetCtx, true),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed == true) {
      ref.read(itemsProvider.notifier).updateStatus(
            liveItem.id,
            selected,
            relatedParty: partyController.text.trim().isEmpty
                ? 'Sesama Pengguna'
                : partyController.text.trim(),
            note: noteController.text.trim(),
          );
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Status "${liveItem.name}" diperbarui ke ${selected.label}.',
          type: AppSnackType.success,
        );
      }
    }
    partyController.dispose();
    noteController.dispose();
  }

  Future<void> _handleTransactionAction(
    BuildContext context,
    WidgetRef ref,
    CyclefyItem liveItem,
  ) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;

    if (liveItem.type == ItemType.barter) {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          settings: RouteSettings(
            arguments: {
              'itemId': liveItem.id.toString(),
              'name': liveItem.name,
              'ownerId': liveItem.ownerId.toString(),
              'owner': liveItem.ownerName,
              'ownerContact': liveItem.ownerContact,
              'requesterId': user.id.toString(),
              'requesterName': user.displayName,
              'requesterContact': user.profile?.phoneNumber ?? '081234567890',
              'condition': liveItem.condition,
              'wanted': liveItem.wantedItem ?? '-',
              'emoji': '🔄',
            },
          ),
          builder: (_) => const BarterRequestPage(),
        ),
      );
      if (result is RequestRecord && context.mounted) {
        ref.read(transactionsProvider.notifier).addRequest(result);
        showAppSnackBar(
          context,
          'Permintaan barter dikirim ke ${liveItem.ownerName}!',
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
      return;
    }

    if (liveItem.type == ItemType.borrow) {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          settings: RouteSettings(
            arguments: {
              'itemId': liveItem.id.toString(),
              'name': liveItem.name,
              'ownerId': liveItem.ownerId.toString(),
              'owner': liveItem.ownerName,
              'ownerContact': liveItem.ownerContact,
              'requesterId': user.id.toString(),
              'requesterName': user.displayName,
              'requesterContact': user.profile?.phoneNumber ?? '081234567890',
              'condition': liveItem.condition,
              'duration': '${liveItem.maxDurationDays ?? 3} Hari',
              'terms': liveItem.borrowTerms ?? 'Digunakan dengan bijak',
              'emoji': '📦',
            },
          ),
          builder: (_) => const BorrowingRequestPage(),
        ),
      );
      if (result is RequestRecord && context.mounted) {
        ref.read(transactionsProvider.notifier).addRequest(result);
        showAppSnackBar(
          context,
          'Permintaan peminjaman dikirim ke ${liveItem.ownerName}!',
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
      return;
    }

    if (liveItem.type == ItemType.donation) {
      final noteCtrl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Ajukan Permintaan Donasi'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Ajukan pengambilan donasi "${liveItem.name}" kepada ${liveItem.ownerName}.',
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Pesan / Alasan Kebutuhan',
                hint: 'Contoh: Dibutuhkan untuk kegiatan kuliah',
                controller: noteCtrl,
                minLines: 2,
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Kirim Permintaan'),
            ),
          ],
        ),
      );
      if (ok == true && context.mounted) {
        final record = RequestRecord(
          id: 'tx-don-${DateTime.now().millisecondsSinceEpoch}',
          itemId: liveItem.id,
          type: RequestType.donation,
          itemName: liveItem.name,
          itemEmoji: '🎁',
          ownerId: liveItem.ownerId,
          owner: liveItem.ownerName,
          ownerContact: liveItem.ownerContact,
          requesterId: user.id,
          requesterName: user.displayName,
          requesterContact: user.profile?.phoneNumber ?? '081234567890',
          message: noteCtrl.text.trim(),
        );
        ref.read(transactionsProvider.notifier).addRequest(record);
        showAppSnackBar(
          context,
          'Permintaan donasi dikirim ke ${liveItem.ownerName}!',
          type: AppSnackType.success,
          actionLabel: 'Detail',
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(
              settings: RouteSettings(arguments: record),
              builder: (_) => const RequestDetailPage(),
            ),
          ),
        );
      }
      noteCtrl.dispose();
      return;
    }

    if (context.mounted) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Hubungi Penjual'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Barang: ${liveItem.name}'),
              if (liveItem.price != null)
                Text('Harga: ${formatRupiah(liveItem.price!)}'),
              const SizedBox(height: AppSpacing.sm),
              Text('Penjual: ${liveItem.ownerName}'),
              Text('WhatsApp / Telp: ${liveItem.ownerContact}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
            FilledButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: liveItem.ownerContact));
                Navigator.pop(ctx);
                showAppSnackBar(
                  context,
                  'Nomor kontak ${liveItem.ownerName} disalin!',
                  type: AppSnackType.success,
                );
              },
              icon: const Icon(LucideIcons.copy, size: 16),
              label: const Text('Salin Kontak'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);
    final currentUserId = ref.watch(authControllerProvider).user?.id;
    final itemsState = ref.watch(itemsProvider);
    final liveItem =
        itemsState.items.where((i) => i.id == item.id).firstOrNull ?? item;
    final isMine = liveItem.isOwnedBy(currentUserId);

    // Permintaan masuk khusus untuk barang ini (jika pemilik yang membuka)
    final itemRequests = isMine
        ? ref
            .watch(transactionsProvider)
            .where((t) => t.itemId == liveItem.id)
            .toList()
        : const <RequestRecord>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Barang')),
      body: ResponsiveContainer(
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: margin,
            vertical: AppSpacing.lg,
          ),
          children: [
            ItemImage(
              url: liveItem.imageUrl,
              bytes: liveItem.previewBytes,
              width: double.infinity,
              height: 220,
              borderRadius: AppRadius.lg,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(liveItem.name, style: textTheme.headlineMedium),
            if (liveItem.type == ItemType.sale && liveItem.price != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                formatRupiah(liveItem.price!),
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.green700,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                AppStatusBadge(
                  label: liveItem.type.label,
                  tone: AppBadgeTone.brand,
                  icon: itemTypeIcon(liveItem.type),
                ),
                AppStatusBadge(
                  label: liveItem.status.label,
                  tone: itemStatusTone(liveItem.status),
                ),
                Chip(label: Text(liveItem.category)),
                Chip(label: Text('Kondisi: ${liveItem.condition}')),
              ],
            ),
            if (liveItem.status == ItemStatus.borrowed &&
                (liveItem.relatedParty ?? '').isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.info),
                ),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.calendarClock,
                      size: AppSizes.iconSize,
                      color: AppColors.info,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Barang ini sedang dipinjam oleh ${liveItem.relatedParty}.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.gray900,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          LucideIcons.userRound,
                          size: AppSizes.iconSize,
                          color: AppColors.green700,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            isMine
                                ? 'Pemilik: ${liveItem.ownerName} (Milikmu)'
                                : 'Pemilik: ${liveItem.ownerName}',
                            style: textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: AppSpacing.xl),
                    Text('Deskripsi', style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      liveItem.description,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.gray600,
                      ),
                    ),
                    if (liveItem.type == ItemType.barter &&
                        (liveItem.wantedItem ?? '').isNotEmpty) ...[
                      const Divider(height: AppSpacing.xl),
                      Text(
                        'Ingin Ditukar Dengan',
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        liveItem.wantedItem!,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.green700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (liveItem.type == ItemType.borrow) ...[
                      const Divider(height: AppSpacing.xl),
                      Text(
                        'Ketentuan Peminjaman',
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Durasi maks: ${liveItem.maxDurationDays ?? 3} hari\n'
                        '${liveItem.borrowTerms ?? "Gunakan dengan bijak dan kembalikan tepat waktu."}',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.gray600,
                        ),
                      ),
                    ],
                    if ((liveItem.pickupLocation ?? '').isNotEmpty) ...[
                      const Divider(height: AppSpacing.xl),
                      Text('Lokasi Pengambilan', style: textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            LucideIcons.mapPin,
                            size: AppSizes.iconSize,
                            color: AppColors.green700,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              liveItem.pickupLocation!,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.gray600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Daftar Permintaan Masuk untuk barang milik user ini
            if (itemRequests.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xl),
              Text('Permintaan Masuk dari User Lain',
                  style: textTheme.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              for (final req in itemRequests)
                Card(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: ListTile(
                    title: Text(req.requesterName, style: textTheme.titleSmall),
                    subtitle: Text(
                      req.isBarter
                          ? 'Menawarkan: ${req.offeredItem}'
                          : req.isBorrowing
                              ? 'Durasi: ${req.durationDays} hari • ${req.purpose}'
                              : req.message,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.gray600,
                      ),
                    ),
                    trailing: StatusBadge(status: req.effectiveStatus),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        settings: RouteSettings(arguments: req),
                        builder: (_) => const RequestDetailPage(),
                      ),
                    ),
                  ),
                ),
            ],

            const SizedBox(height: AppSpacing.xl),
            if (isMine) ...[
              AppButton(
                label: 'Ubah Status Barang (${liveItem.status.label})',
                icon: LucideIcons.refreshCw,
                onPressed: () => _showStatusSheet(context, ref, liveItem),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Edit',
                      icon: LucideIcons.pencil,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => _openEditForm(context, ref, liveItem),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: AppColors.white,
                      ),
                      onPressed: () => _confirmDelete(context, ref),
                      icon: const Icon(
                        LucideIcons.trash2,
                        size: AppSizes.iconSize,
                      ),
                      label: const Text('Hapus'),
                    ),
                  ),
                ],
              ),
            ] else if (liveItem.status == ItemStatus.available) ...[
              AppButton(
                label: switch (liveItem.type) {
                  ItemType.donation => 'Ajukan Penerimaan Donasi',
                  ItemType.barter => 'Ajukan Barter dengan ${liveItem.ownerName}',
                  ItemType.borrow => 'Ajukan Peminjaman',
                  ItemType.sale => 'Hubungi Penjual',
                },
                icon: itemTypeIcon(liveItem.type),
                onPressed: () =>
                    _handleTransactionAction(context, ref, liveItem),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
