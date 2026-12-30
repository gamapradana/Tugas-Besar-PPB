import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/app_state.dart';
import '../../data/auth_controller.dart';
import '../../models/cyclefy_item.dart';
import '../app_theme.dart';
import '../components/item_card.dart';
import '../item_detail_screen.dart';
import '../item_form_screen.dart';
import '../shared/app_button.dart';
import '../shared/app_snackbar.dart';
import '../shared/cyclefy_logo.dart';
import '../shared/responsive_container.dart';
import '../shared/status_badge.dart';

/// Dashboard User-to-User:
/// Menampilkan barang yang tersedia & sedang dipinjamkan antar-user beserta pemiliknya,
/// permintaan masuk dari user lain, pengingat jatuh tempo, dan tombol cepat post barang.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  String _searchQuery = '';
  ItemType? _selectedOfferType;
  bool _onlyOtherUsers = false;

  void _openQuickPost(ItemType initialType) {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ItemFormScreen(
          initialType: initialType,
          onSave: (data) async {
            ref.read(itemsProvider.notifier).saveItem(
                  data,
                  ownerId: user.id,
                  ownerName: user.displayName,
                  ownerContact: user.profile?.phoneNumber ?? '081234567890',
                );
            if (!mounted) return;
            showAppSnackBar(
              context,
              '"${data.name}" (${data.type.label}) langsung tampil di Dashboard untuk semua user!',
              type: AppSnackType.success,
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final itemsState = ref.watch(itemsProvider);
    final notifications = ref.watch(notificationsProvider);
    final unreadCount = notifications.where((n) => !n.isRead).length;
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);

    // Barang tersedia dari sesama user
    final query = _searchQuery.trim().toLowerCase();
    final availableItems = itemsState.availableItems.where((item) {
      final matchType =
          _selectedOfferType == null || item.type == _selectedOfferType;
      final matchOwner = !_onlyOtherUsers || !item.isOwnedBy(user?.id);
      final matchQ = query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          item.ownerName.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query);
      return matchType && matchOwner && matchQ;
    }).toList();

    // Barang yang sedang dipinjamkan antar-user
    final activeBorrowed = itemsState.activeBorrowedItems;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            CyclefyLogo(size: 32, onDark: true),
            SizedBox(width: AppSpacing.md),
            Text('Cyclefy'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifikasi',
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              backgroundColor: AppColors.error,
              child: const Icon(LucideIcons.bell, size: AppSizes.iconSize),
            ),
            onPressed: () => context.push('/notifications'),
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
            // Hero Banner + Tombol Cepat Bagikan/Barter/Pinjamkan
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
                    'Halo, ${user?.displayName ?? 'Pengguna'}!',
                    style: textTheme.headlineMedium?.copyWith(
                      color: AppColors.green900,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Reuse More. Waste Less.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.green700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Bagikan, barter, pinjamkan, atau temukan barang bekas langsung dari sesama pengguna.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.gray600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: 'Bagikan / Barter / Pinjamkan Barang',
                    icon: LucideIcons.plus,
                    onPressed: () => _openQuickPost(ItemType.barter),
                  ),
                ],
              ),
            ),

            // Ringkasan Cepat
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: _SummaryTile(
                    icon: LucideIcons.package,
                    value: '${itemsState.availableItems.length}',
                    label: 'Tersedia',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _SummaryTile(
                    icon: LucideIcons.calendarClock,
                    value: '${activeBorrowed.length}',
                    label: 'Dipinjamkan',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _SummaryTile(
                    icon: LucideIcons.repeat,
                    value:
                        '${itemsState.availableItems.where((i) => i.type == ItemType.barter).length}',
                    label: 'Siap Barter',
                  ),
                ),
              ],
            ),

            // Bagian: Barang yang Tersedia dari Sesama Pengguna
            const SizedBox(height: AppSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Barang Tersedia Antar-User', style: textTheme.titleLarge),
                TextButton(
                  onPressed: () => context.go('/catalog'),
                  child: const Text('Semua'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: const InputDecoration(
                hintText: 'Cari nama barang atau nama pemilik...',
                prefixIcon: Icon(
                  LucideIcons.search,
                  size: AppSizes.iconSize,
                  color: AppColors.green700,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: const Text('Semua'),
                      selected: _selectedOfferType == null,
                      showCheckmark: false,
                      side: BorderSide(
                        color: _selectedOfferType == null
                            ? AppColors.green700
                            : AppColors.gray300,
                      ),
                      onSelected: (_) =>
                          setState(() => _selectedOfferType = null),
                    ),
                  ),
                  for (final type in ItemType.values)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: ChoiceChip(
                        avatar: Icon(
                          itemTypeIcon(type),
                          size: 14,
                          color: _selectedOfferType == type
                              ? AppColors.green700
                              : AppColors.gray600,
                        ),
                        label: Text(type.label),
                        selected: _selectedOfferType == type,
                        showCheckmark: false,
                        side: BorderSide(
                          color: _selectedOfferType == type
                              ? AppColors.green700
                              : AppColors.gray300,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedOfferType = type),
                      ),
                    ),
                  FilterChip(
                    label: const Text('User Lain Saja'),
                    selected: _onlyOtherUsers,
                    side: BorderSide(
                      color: _onlyOtherUsers
                          ? AppColors.green700
                          : AppColors.gray300,
                    ),
                    onSelected: (v) => setState(() => _onlyOtherUsers = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (availableItems.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Center(
                    child: Text(
                      'Belum ada barang yang cocok dengan filter.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.gray600,
                      ),
                    ),
                  ),
                ),
              )
            else
              ...availableItems.map(
                (item) => ItemCard(
                  item: item,
                  currentUserId: user?.id,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ItemDetailScreen(item: item),
                    ),
                  ),
                ),
              ),

            // Bagian: Barang yang Sedang Dipinjamkan Antar-User
            if (activeBorrowed.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Sedang Dipinjamkan Antar-User',
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Daftar barang yang sedang dipinjam beserta pemilik dan peminjamnya.',
                style: textTheme.bodySmall?.copyWith(color: AppColors.gray600),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final bItem in activeBorrowed)
                Card(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: ListTile(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ItemDetailScreen(item: bItem),
                      ),
                    ),
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.green100,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: const Icon(
                        LucideIcons.calendarClock,
                        color: AppColors.green700,
                        size: AppSizes.iconSize,
                      ),
                    ),
                    title: Text(bItem.name, style: textTheme.titleSmall),
                    subtitle: Text(
                      'Pemilik: ${bItem.ownerName}\nDipinjam oleh: ${bItem.relatedParty ?? "-"}',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.gray600,
                      ),
                    ),
                    isThreeLine: true,
                    trailing: const AppStatusBadge(
                      label: 'Dipinjam',
                      tone: AppBadgeTone.completed,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: AppColors.green700),
            const SizedBox(height: AppSpacing.sm),
            Text(value, style: t.headlineSmall),
            Text(
              label,
              style: t.labelSmall?.copyWith(color: AppColors.gray600),
            ),
          ],
        ),
      ),
    );
  }
}
