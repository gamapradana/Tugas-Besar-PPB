import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/app_state.dart';
import '../data/auth_controller.dart';
import '../models/cyclefy_item.dart';
import '../models/prd_models.dart';
import '../models/request_record.dart';
import 'app_theme.dart';
import 'components/item_card.dart';
import 'history_page.dart';
import 'item_detail_screen.dart';
import 'item_form_screen.dart';
import 'request_detail_page.dart';
import 'shared/app_button.dart';
import 'shared/app_snackbar.dart';
import 'shared/app_text_field.dart';
import 'shared/cyclefy_logo.dart';
import 'shared/responsive_container.dart';
import 'shared/status_badge.dart';

/// Katalog & Transaksi User-to-User:
/// Tab 1: Katalog Barang antar-user (Donasi/Barter/Pinjam/Jual)
/// Tab 2: Wishlist / Permintaan Barang antar-user
/// Tab 3: Transaksi (Permintaan Masuk untuk barangmu & Permintaan Keluar yang kamu ajukan)
class CatalogPage extends ConsumerStatefulWidget {
  const CatalogPage({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  ConsumerState<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends ConsumerState<CatalogPage>
    with SingleTickerProviderStateMixin {
  static const _categories = [
    'Semua',
    'Buku',
    'Elektronik',
    'Pakaian',
    'Aksesoris',
    'Rumah Tangga',
    'Lainnya',
  ];

  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  String _searchText = '';
  String _selectedCategory = 'Semua';
  ItemType? _selectedOfferType;
  bool _onlyAvailable = true;
  bool _onlyOtherUsers = false;
  bool _showIncomingTx = true; // true = Masuk, false = Keluar

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab,
    );
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _openItemForm({CyclefyItem? item}) {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ItemFormScreen(
          initialType: item?.type ?? _selectedOfferType ?? ItemType.donation,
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
                  : 'Barang (${data.type.label}) dipublikasikan untuk semua user!',
              type: AppSnackType.success,
            );
          },
        ),
      ),
    );
  }

  void _openItemDetail(CyclefyItem item) {
    final currentUserId = ref.read(authControllerProvider).user?.id;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ItemDetailScreen(
          item: item,
          onEdit: item.isOwnedBy(currentUserId)
              ? () {
                  Navigator.pop(context);
                  _openItemForm(item: item);
                }
              : null,
        ),
      ),
    );
  }

  Future<void> _showCreateWishlistSheet() async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String category = 'Buku';
    ItemType reqType = ItemType.borrow;
    int deadlineDays = 7;

    final userName =
        ref.read(authControllerProvider).user?.displayName ?? 'Pengguna';

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.lg,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Buat Permintaan Barang (Wishlist)',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Posting barang yang kamu butuhkan agar sesama user bisa menawarkan.',
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                          color: AppColors.gray600,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Barang yang Dibutuhkan',
                    hint: 'Contoh: Cari pinjaman kalkulator teknik',
                    isRequired: true,
                    controller: titleCtrl,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Judul kebutuhan wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text('Jenis Kebutuhan',
                      style: Theme.of(ctx).textTheme.labelMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: ItemType.values.map((t) {
                      final sel = reqType == t;
                      return ChoiceChip(
                        label: Text(t.label),
                        selected: sel,
                        showCheckmark: false,
                        side: BorderSide(
                          color: sel ? AppColors.green700 : AppColors.gray300,
                        ),
                        onSelected: (_) => setModalState(() => reqType = t),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: _categories
                        .where((c) => c != 'Semua')
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setModalState(() => category = v!),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<int>(
                    initialValue: deadlineDays,
                    decoration:
                        const InputDecoration(labelText: 'Tenggat Waktu'),
                    items: const [
                      DropdownMenuItem(value: 3, child: Text('3 Hari ke depan')),
                      DropdownMenuItem(value: 7, child: Text('7 Hari ke depan')),
                      DropdownMenuItem(
                        value: 14,
                        child: Text('14 Hari ke depan'),
                      ),
                    ],
                    onChanged: (v) => setModalState(() => deadlineDays = v!),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Keterangan Tambahan',
                    hint: 'Jelaskan spesifikasi atau kebutuhanmu...',
                    isRequired: true,
                    controller: descCtrl,
                    minLines: 2,
                    maxLines: 3,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Keterangan wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: 'Publikasikan Wishlist',
                    icon: LucideIcons.plus,
                    onPressed: () {
                      if (formKey.currentState!.validate()) {
                        Navigator.pop(ctx, true);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (ok == true && mounted) {
      ref.read(wishlistProvider.notifier).addWishlist(
            WishlistRequest(
              id: 'wish-${DateTime.now().millisecondsSinceEpoch}',
              requesterName: userName,
              title: titleCtrl.text.trim(),
              category: category,
              requestType: reqType,
              description: descCtrl.text.trim(),
              deadline: DateTime.now().add(Duration(days: deadlineDays)),
              createdAt: DateTime.now(),
            ),
          );
      showAppSnackBar(
        context,
        'Permintaan barang (Wishlist) berhasil dipublikasikan!',
        type: AppSnackType.success,
      );
    }
    titleCtrl.dispose();
    descCtrl.dispose();
  }

  Future<void> _offerOnWishlist(WishlistRequest req) async {
    final ctrl = TextEditingController();
    final userName =
        ref.read(authControllerProvider).user?.displayName ?? 'Pengguna';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tawarkan Barang'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tawarkan barang untuk: "${req.title}"'),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Detail Tawaranmu',
              hint: 'Contoh: Saya punya Tripod 150cm, siap pinjamkan!',
              controller: ctrl,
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
            child: const Text('Kirim Tawaran'),
          ),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty && mounted) {
      ref
          .read(wishlistProvider.notifier)
          .addOffer(req.id, '$userName: ${ctrl.text.trim()}');
      showAppSnackBar(
        context,
        'Tawaranmu berhasil dikirim ke ${req.requesterName}!',
        type: AppSnackType.success,
      );
    }
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(authControllerProvider).user?.id;
    final allTx = ref.watch(transactionsProvider);
    final incomingPendingCount = allTx
        .where(
          (r) =>
              r.isIncomingFor(userId) &&
              r.effectiveStatus == RequestStatus.menunggu,
        )
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            CyclefyLogo(size: 32, onDark: true),
            SizedBox(width: AppSpacing.md),
            Text('Katalog & Transaksi'),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            const Tab(
              icon: Icon(LucideIcons.package, size: AppSizes.iconSize),
              text: 'Katalog',
            ),
            const Tab(
              icon: Icon(LucideIcons.sparkles, size: AppSizes.iconSize),
              text: 'Wishlist',
            ),
            Tab(
              icon: Badge(
                isLabelVisible: incomingPendingCount > 0,
                label: Text('$incomingPendingCount'),
                backgroundColor: AppColors.error,
                child: const Icon(LucideIcons.repeat, size: AppSizes.iconSize),
              ),
              text: 'Transaksi',
            ),
          ],
        ),
      ),
      body: ResponsiveContainer(
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildCatalogTab(userId),
            _buildWishlistTab(),
            _buildTransactionsTab(userId),
          ],
        ),
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
              onPressed: () => _openItemForm(),
              icon: const Icon(LucideIcons.plus, size: AppSizes.iconSize),
              label: const Text('Post Barang'),
            )
          : _tabController.index == 1
              ? FloatingActionButton.extended(
                  onPressed: _showCreateWishlistSheet,
                  icon: const Icon(LucideIcons.plus, size: AppSizes.iconSize),
                  label: const Text('Buat Wishlist'),
                )
              : null,
    );
  }

  Widget _buildCatalogTab(int? currentUserId) {
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);
    final items = ref.watch(itemsProvider).items;
    final query = _searchText.trim().toLowerCase();

    final filtered = items.where((item) {
      final matchCat =
          _selectedCategory == 'Semua' || item.category == _selectedCategory;
      final matchType =
          _selectedOfferType == null || item.type == _selectedOfferType;
      final matchStatus =
          !_onlyAvailable || item.status == ItemStatus.available;
      final matchOwner = !_onlyOtherUsers || !item.isOwnedBy(currentUserId);
      final matchQuery = query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          item.description.toLowerCase().contains(query) ||
          item.ownerName.toLowerCase().contains(query);
      return matchCat && matchType && matchStatus && matchOwner && matchQuery;
    }).toList();

    return Column(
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
            onChanged: (v) => setState(() => _searchText = v),
            decoration: InputDecoration(
              hintText: 'Cari barang, pemilik, atau deskripsi...',
              prefixIcon: const Icon(
                LucideIcons.search,
                size: AppSizes.iconSize,
                color: AppColors.green700,
              ),
              suffixIcon: _searchText.isNotEmpty
                  ? IconButton(
                      icon: const Icon(LucideIcons.x, size: AppSizes.iconSize),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchText = '');
                      },
                    )
                  : null,
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: margin),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: ChoiceChip(
                  label: const Text('Semua Jenis'),
                  selected: _selectedOfferType == null,
                  showCheckmark: false,
                  side: BorderSide(
                    color: _selectedOfferType == null
                        ? AppColors.green700
                        : AppColors.gray300,
                  ),
                  onSelected: (_) => setState(() => _selectedOfferType = null),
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
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: FilterChip(
                  label: const Text('User Lain Saja'),
                  selected: _onlyOtherUsers,
                  side: BorderSide(
                    color:
                        _onlyOtherUsers ? AppColors.green700 : AppColors.gray300,
                  ),
                  onSelected: (v) => setState(() => _onlyOtherUsers = v),
                ),
              ),
              FilterChip(
                label: const Text('Hanya Tersedia'),
                selected: _onlyAvailable,
                side: BorderSide(
                  color:
                      _onlyAvailable ? AppColors.green700 : AppColors.gray300,
                ),
                onSelected: (v) => setState(() => _onlyAvailable = v),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: margin),
            itemCount: _categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (_, index) {
              final cat = _categories[index];
              final sel = _selectedCategory == cat;
              return ChoiceChip(
                label: Text(cat),
                selected: sel,
                showCheckmark: false,
                side: BorderSide(
                  color: sel ? AppColors.green700 : AppColors.gray300,
                ),
                onSelected: (_) => setState(() => _selectedCategory = cat),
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
                        Text('Barang tidak ditemukan',
                            style: textTheme.titleMedium),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Coba ubah filter kategori, jenis penawaran, atau kata kunci.',
                          textAlign: TextAlign.center,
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
                    AppSpacing.xs,
                    margin,
                    AppSpacing.xl4 + AppSpacing.xl,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) => ItemCard(
                    item: filtered[i],
                    currentUserId: currentUserId,
                    onTap: () => _openItemDetail(filtered[i]),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildWishlistTab() {
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);
    final requests = ref.watch(wishlistProvider);

    if (requests.isEmpty) {
      return Center(
        child: Text(
          'Belum ada permintaan barang.',
          style: textTheme.bodySmall?.copyWith(color: AppColors.gray600),
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        margin,
        AppSpacing.lg,
        margin,
        AppSpacing.xl4 + AppSpacing.xl,
      ),
      itemCount: requests.length,
      itemBuilder: (_, index) {
        final req = requests[index];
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
                      child: Text(req.title, style: textTheme.titleMedium),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppStatusBadge(
                      label: req.requestType.label,
                      tone: AppBadgeTone.brand,
                      icon: itemTypeIcon(req.requestType),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${req.requesterName} • ${req.category} • Tenggat: ${formatDate(req.deadline)}',
                  style:
                      textTheme.labelSmall?.copyWith(color: AppColors.gray600),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  req.description,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.gray600),
                ),
                if (req.offers.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.green100,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${req.offers.length} Tawaran Masuk:',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.green900,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        for (final o in req.offers)
                          Text('• $o', style: textTheme.labelSmall),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: 'Tawarkan Barang',
                  icon: LucideIcons.handHeart,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => _offerOnWishlist(req),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Tab Transaksi User-to-User: memisahkan Permintaan Masuk (untuk barangmu)
  /// dan Permintaan Saya (yang kamu ajukan ke user lain).
  Widget _buildTransactionsTab(int? currentUserId) {
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);
    final allTx = ref.watch(transactionsProvider);

    final incoming =
        allTx.where((r) => r.isIncomingFor(currentUserId)).toList();
    final outgoing =
        allTx.where((r) => r.isOutgoingFor(currentUserId)).toList();
    final list = _showIncomingTx ? incoming : outgoing;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            margin,
            AppSpacing.lg,
            margin,
            AppSpacing.sm,
          ),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment<bool>(
                  value: true,
                  icon: const Icon(LucideIcons.inbox, size: 16),
                  label: Text('Masuk (${incoming.length})'),
                ),
                ButtonSegment<bool>(
                  value: false,
                  icon: const Icon(LucideIcons.send, size: 16),
                  label: Text('Saya Ajukan (${outgoing.length})'),
                ),
              ],
              selected: {_showIncomingTx},
              onSelectionChanged: (sel) =>
                  setState(() => _showIncomingTx = sel.first),
            ),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          LucideIcons.inbox,
                          size: 48,
                          color: AppColors.gray600,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          _showIncomingTx
                              ? 'Belum ada permintaan masuk untuk barangmu'
                              : 'Belum ada permintaan yang kamu ajukan',
                          textAlign: TextAlign.center,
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
                    AppSpacing.lg,
                  ),
                  itemCount: list.length,
                  itemBuilder: (_, index) {
                    final record = list[index];
                    final eff = record.effectiveStatus;
                    return Card(
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            settings: RouteSettings(arguments: record),
                            builder: (_) => const RequestDetailPage(),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: AppColors.green100,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                ),
                                child: Center(
                                  child: Text(
                                    record.itemEmoji,
                                    style: const TextStyle(fontSize: 26),
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            record.itemName,
                                            style: textTheme.titleMedium,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        StatusBadge(status: eff),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      _showIncomingTx
                                          ? '${record.type.label} • Dari: ${record.requesterName}'
                                          : '${record.type.label} • Pemilik: ${record.owner}',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.gray600,
                                      ),
                                    ),
                                    if (record.isBarter &&
                                        record.offeredItem.isNotEmpty)
                                      Text(
                                        'Ditukar dengan: ${record.offeredItem}',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: AppColors.green700,
                                        ),
                                      ),
                                    if (record.isBorrowing &&
                                        record.endDate != null) ...[
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        record.isOverdue
                                            ? 'Terlambat ${record.daysRemaining!.abs()} hari (Batas: ${formatDate(record.endDate!)})'
                                            : record.isDueSoon
                                                ? 'Pengingat H-1: Jatuh tempo ${formatDate(record.endDate!)}'
                                                : 'Batas kembali: ${formatDate(record.endDate!)}',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: record.isOverdue
                                              ? AppColors.error
                                              : record.isDueSoon
                                                  ? AppColors.warning
                                                  : AppColors.gray600,
                                          fontWeight: (record.isOverdue ||
                                                  record.isDueSoon)
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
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
