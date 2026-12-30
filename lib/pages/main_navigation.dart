import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/app_state.dart';
import '../data/auth_controller.dart';
import '../models/cyclefy_item.dart';
import 'app_theme.dart';
import 'dashboard_screen.dart';
import 'donation_screen.dart';
import 'item_detail_screen.dart';
import 'item_form_screen.dart';
import 'item_screen.dart';
import 'shared/app_snackbar.dart';
import 'shared/cyclefy_logo.dart';

class MainNavigation extends ConsumerStatefulWidget {
  const MainNavigation({super.key});

  @override
  ConsumerState<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends ConsumerState<MainNavigation> {
  int _selectedIndex = 0;
  String _searchText = '';
  String _selectedCategory = 'Semua';

  void _openForm({ItemType initialType = ItemType.donation, CyclefyItem? item}) {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ItemFormScreen(
          initialType: item?.type ?? initialType,
          existingItem: item,
          onSave: (data) async {
            ref.read(itemsProvider.notifier).saveItem(
                  data,
                  id: item?.id,
                  ownerId: user.id,
                  ownerName: user.displayName,
                  ownerContact: user.profile?.phoneNumber ?? '081234567890',
                );
            if (!mounted) return;
            showAppSnackBar(
              context,
              item != null
                  ? 'Barang berhasil diperbarui'
                  : 'Barang (${data.type.label}) berhasil dipublikasikan',
              type: AppSnackType.success,
            );
          },
        ),
      ),
    );
  }

  void _openDetail(CyclefyItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ItemDetailScreen(
          item: item,
          onEdit: () {
            Navigator.pop(context);
            _openForm(initialType: item.type, item: item);
          },
          onDelete: () {
            ref.read(itemsProvider.notifier).deleteItem(item.id);
            Navigator.pop(context);
            showAppSnackBar(
              context,
              'Barang berhasil dihapus.',
              type: AppSnackType.success,
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(itemsProvider).items;
    final donations = items.where((i) => i.type == ItemType.donation).toList();

    final pages = [
      DashboardScreen(
        items: items,
        onOpenItems: () => setState(() => _selectedIndex = 1),
        onOpenDetail: _openDetail,
      ),
      ItemsScreen(
        items: items,
        searchText: _searchText,
        selectedCategory: _selectedCategory,
        onSearchChanged: (value) => setState(() => _searchText = value),
        onCategoryChanged: (value) => setState(() => _selectedCategory = value),
        onOpenDetail: _openDetail,
      ),
      DonationsScreen(
        donations: donations,
        onOpenDetail: _openDetail,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            CyclefyLogo(size: 32, onDark: true),
            SizedBox(width: AppSpacing.md),
            Text('Barang & Donasi'),
          ],
        ),
      ),
      body: pages[_selectedIndex],
      floatingActionButton: _selectedIndex == 1 || _selectedIndex == 2
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(
                initialType: _selectedIndex == 2
                    ? ItemType.donation
                    : ItemType.barter,
              ),
              icon: const Icon(LucideIcons.plus, size: AppSizes.iconSize),
              label:
                  Text(_selectedIndex == 2 ? 'Tambah Donasi' : 'Tambah Barang'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(LucideIcons.layoutDashboard),
            selectedIcon: Icon(
              LucideIcons.layoutDashboard,
              color: AppColors.green700,
            ),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.package),
            selectedIcon: Icon(
              LucideIcons.package,
              color: AppColors.green700,
            ),
            label: 'Barang',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.handHeart),
            selectedIcon: Icon(
              LucideIcons.handHeart,
              color: AppColors.green700,
            ),
            label: 'Donasi',
          ),
        ],
      ),
    );
  }
}
