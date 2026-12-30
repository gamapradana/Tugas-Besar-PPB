import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/app_state.dart';
import '../data/auth_controller.dart';
import '../models/cyclefy_item.dart';
import '../models/request_record.dart';
import 'app_theme.dart';
import 'components/item_card.dart';
import 'item_detail_screen.dart';
import 'item_form_screen.dart';
import 'shared/app_snackbar.dart';
import 'shared/cyclefy_logo.dart';
import 'shared/responsive_container.dart';
import 'shared/status_badge.dart';

/// Manajemen Barang Pribadi & Riwayat Status milik user yang sedang login.
class MyItemsPage extends ConsumerStatefulWidget {
  const MyItemsPage({super.key});

  @override
  ConsumerState<MyItemsPage> createState() => _MyItemsPageState();
}

class _MyItemsPageState extends ConsumerState<MyItemsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  ItemStatus? _myItemFilter;
  ItemStatus? _historyFilter;

  static const _historyStatuses = [
    ItemStatus.sold,
    ItemStatus.donated,
    ItemStatus.bartered,
    ItemStatus.borrowed,
    ItemStatus.recycled,
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openForm({CyclefyItem? item}) {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ItemFormScreen(
          initialType: item?.type ?? ItemType.donation,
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
                  ? 'Barang berhasil diperbarui.'
                  : 'Barang berhasil ditambahkan dan tampil di Dashboard!',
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
            _openForm(item: item);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final itemsState = ref.watch(itemsProvider);
    final userId = ref.watch(authControllerProvider).user?.id;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            CyclefyLogo(size: 32, onDark: true),
            SizedBox(width: AppSpacing.md),
            Text('Manajemen Barang'),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(LucideIcons.package, size: AppSizes.iconSize),
              text: 'Barang Saya',
            ),
            Tab(
              icon: Icon(LucideIcons.history, size: AppSizes.iconSize),
              text: 'Riwayat Status',
            ),
          ],
        ),
      ),
      body: ResponsiveContainer(
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildMyItemsTab(itemsState, userId),
            _buildHistoryTab(itemsState, userId),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(LucideIcons.plus, size: AppSizes.iconSize),
        label: const Text('Tambah Barang'),
      ),
    );
  }

  Widget _buildMyItemsTab(ItemsState itemsState, int? userId) {
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);
    final allMine = itemsState.myItemsFor(userId);
    final myItems = allMine.where((i) {
      return _myItemFilter == null || i.status == _myItemFilter;
    }).toList();

    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(
              horizontal: margin,
              vertical: AppSpacing.sm,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: ChoiceChip(
                  label: Text('Semua (${allMine.length})'),
                  selected: _myItemFilter == null,
                  showCheckmark: false,
                  side: BorderSide(
                    color: _myItemFilter == null
                        ? AppColors.green700
                        : AppColors.gray300,
                  ),
                  onSelected: (_) => setState(() => _myItemFilter = null),
                ),
              ),
              for (final st in ItemStatus.values)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    label: Text(st.label),
                    selected: _myItemFilter == st,
                    showCheckmark: false,
                    side: BorderSide(
                      color: _myItemFilter == st
                          ? AppColors.green700
                          : AppColors.gray300,
                    ),
                    onSelected: (_) => setState(() => _myItemFilter = st),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: myItems.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          LucideIcons.package,
                          size: 48,
                          color: AppColors.gray600,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Belum ada barang pada status ini',
                          style: textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    margin,
                    AppSpacing.xs,
                    margin,
                    AppSpacing.xl4 + AppSpacing.xl,
                  ),
                  itemCount: myItems.length,
                  itemBuilder: (_, idx) {
                    final item = myItems[idx];
                    return ItemCard(
                      item: item,
                      currentUserId: userId,
                      onTap: () => _openDetail(item),
                      trailingAction: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _openForm(item: item),
                              icon: const Icon(LucideIcons.pencil, size: 16),
                              label: const Text('Edit'),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => _openDetail(item),
                              icon: const Icon(LucideIcons.refreshCw, size: 16),
                              label: const Text('Ubah Status'),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildHistoryTab(ItemsState itemsState, int? userId) {
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);
    final userHistory = itemsState.historyFor(userId);
    final entries = userHistory.where((e) {
      return _historyFilter == null || e.status == _historyFilter;
    }).toList();

    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(
              horizontal: margin,
              vertical: AppSpacing.sm,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: ChoiceChip(
                  label: Text('Semua (${userHistory.length})'),
                  selected: _historyFilter == null,
                  showCheckmark: false,
                  side: BorderSide(
                    color: _historyFilter == null
                        ? AppColors.green700
                        : AppColors.gray300,
                  ),
                  onSelected: (_) => setState(() => _historyFilter = null),
                ),
              ),
              for (final st in _historyStatuses)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    label: Text(st.label),
                    selected: _historyFilter == st,
                    showCheckmark: false,
                    side: BorderSide(
                      color: _historyFilter == st
                          ? AppColors.green700
                          : AppColors.gray300,
                    ),
                    onSelected: (_) => setState(() => _historyFilter = st),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: entries.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.history,
                        size: 48,
                        color: AppColors.gray600,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Belum ada riwayat pada filter ini',
                        style: textTheme.titleMedium,
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    margin,
                    AppSpacing.xs,
                    margin,
                    AppSpacing.xl4,
                  ),
                  itemCount: entries.length,
                  itemBuilder: (_, idx) {
                    final h = entries[idx];
                    return Card(
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    h.itemName,
                                    style: textTheme.titleMedium,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                AppStatusBadge(
                                  label: h.status.label,
                                  tone: itemStatusTone(h.status),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${h.transactionLabel} • ${h.category} • ${formatDate(h.date)}',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.gray600,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Row(
                              children: [
                                const Icon(
                                  LucideIcons.userRound,
                                  size: 14,
                                  color: AppColors.green700,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  'Pihak terkait: ${h.relatedParty}',
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                            if (h.note.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                h.note,
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.gray600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
