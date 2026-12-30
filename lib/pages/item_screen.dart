import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/cyclefy_item.dart';
import 'app_theme.dart';
import 'components/item_card.dart';
import 'shared/responsive_container.dart';

class ItemsScreen extends StatefulWidget {
  const ItemsScreen({
    super.key,
    required this.items,
    required this.searchText,
    required this.selectedCategory,
    required this.onSearchChanged,
    required this.onCategoryChanged,
    required this.onOpenDetail,
  });

  final List<CyclefyItem> items;
  final String searchText;
  final String selectedCategory;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<CyclefyItem> onOpenDetail;

  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  static const _categories = [
    'Semua',
    'Buku',
    'Elektronik',
    'Pakaian',
    'Aksesoris',
    'Rumah Tangga',
    'Lainnya',
  ];

  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.searchText);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);
    final query = widget.searchText.trim().toLowerCase();

    final filtered = widget.items.where((item) {
      final matchCategory =
          widget.selectedCategory == 'Semua' ||
          item.category == widget.selectedCategory;
      final matchSearch =
          query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          item.description.toLowerCase().contains(query);
      return matchCategory && matchSearch;
    }).toList();

    return ResponsiveContainer(
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              margin,
              AppSpacing.lg,
              margin,
              AppSpacing.sm,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: widget.onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Cari barang...',
                prefixIcon: const Icon(
                  LucideIcons.search,
                  size: AppSizes.iconSize,
                  color: AppColors.green700,
                ),
                suffixIcon: widget.searchText.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(
                          LucideIcons.x,
                          size: AppSizes.iconSize,
                          color: AppColors.gray600,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          widget.onSearchChanged('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: margin),
              itemCount: _categories.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(width: AppSpacing.sm),
              itemBuilder: (_, index) {
                final category = _categories[index];
                final isSelected = widget.selectedCategory == category;
                return ChoiceChip(
                  label: Text(category),
                  selected: isSelected,
                  showCheckmark: false,
                  side: BorderSide(
                    color: isSelected ? AppColors.green700 : AppColors.gray300,
                  ),
                  onSelected: (_) => widget.onCategoryChanged(category),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            LucideIcons.searchX,
                            size: 48,
                            color: AppColors.gray600,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Barang tidak ditemukan',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Coba gunakan kata kunci atau kategori lain.',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.gray600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                      margin,
                      AppSpacing.sm,
                      margin,
                      AppSpacing.xl4 + AppSpacing.xl,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (_, index) {
                      final item = filtered[index];
                      return ItemCard(
                        item: item,
                        onTap: () => widget.onOpenDetail(item),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
