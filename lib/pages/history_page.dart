import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/app_state.dart';
import '../models/request_record.dart';
import 'app_theme.dart';
import 'request_detail_page.dart';
import 'shared/responsive_container.dart';
import 'shared/status_badge.dart';

/// Riwayat permintaan barter, peminjaman & donasi terhubung ke transactionsProvider.
class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  RequestStatus? selectedStatus;

  Future<void> _openDetail(RequestRecord record) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        settings: RouteSettings(arguments: record),
        builder: (_) => const RequestDetailPage(),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(transactionsProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Riwayat Permintaan'),
          bottom: const TabBar(
            tabs: [
              Tab(
                icon: Icon(LucideIcons.repeat, size: AppSizes.iconSize),
                text: 'Barter',
              ),
              Tab(
                icon: Icon(LucideIcons.calendarClock, size: AppSizes.iconSize),
                text: 'Peminjaman',
              ),
              Tab(
                icon: Icon(LucideIcons.handHeart, size: AppSizes.iconSize),
                text: 'Donasi',
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: ResponsiveContainer(
            child: Column(
              children: [
                _buildFilter(),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildList(all, RequestType.barter),
                      _buildList(all, RequestType.borrowing),
                      _buildList(all, RequestType.donation),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilter() {
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);

    return SizedBox(
      height: 56,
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
              label: const Text('Semua'),
              selected: selectedStatus == null,
              showCheckmark: false,
              side: BorderSide(
                color: selectedStatus == null
                    ? AppColors.green700
                    : AppColors.gray300,
              ),
              onSelected: (_) => setState(() => selectedStatus = null),
            ),
          ),
          for (final status in RequestStatus.values)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: ChoiceChip(
                label: Text(status.label),
                selected: selectedStatus == status,
                showCheckmark: false,
                side: BorderSide(
                  color: selectedStatus == status
                      ? AppColors.green700
                      : AppColors.gray300,
                ),
                onSelected: (_) => setState(() => selectedStatus = status),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildList(List<RequestRecord> all, RequestType type) {
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);
    final records = all
        .where(
          (r) =>
              r.type == type &&
              (selectedStatus == null || r.effectiveStatus == selectedStatus),
        )
        .toList();

    if (records.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                LucideIcons.inbox,
                size: 48,
                color: AppColors.gray600,
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Belum ada permintaan', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Ajukan barter, peminjaman, atau donasi dari katalog.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(color: AppColors.gray600),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(margin, AppSpacing.xs, margin, AppSpacing.lg),
      itemCount: records.length,
      itemBuilder: (context, index) {
        final record = records[index];

        return Card(
          margin: const EdgeInsets.only(bottom: AppSpacing.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            onTap: () => _openDetail(record),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.green100,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Center(
                      child: Text(
                        record.itemEmoji,
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                record.itemName,
                                style: textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            StatusBadge(status: record.effectiveStatus),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Pemilik: ${record.owner}',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.gray600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          record.isBarter
                              ? 'Ditukar dengan: ${record.offeredItem}'
                              : record.isBorrowing
                                  ? 'Durasi: ${record.durationDays} hari'
                                  : 'Permintaan Donasi',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.gray600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          formatDate(record.createdAt),
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.gray600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Label status berwarna + ikon sesuai Design System bagian 7.4 & PRD FR-24.
class StatusBadge extends StatelessWidget {
  final RequestStatus status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final AppBadgeTone tone = switch (status) {
      RequestStatus.menunggu => AppBadgeTone.pending,
      RequestStatus.disetujui => AppBadgeTone.approved,
      RequestStatus.aktif => AppBadgeTone.completed,
      RequestStatus.terlambat => AppBadgeTone.rejected,
      RequestStatus.ditolak => AppBadgeTone.rejected,
      RequestStatus.dibatalkan => AppBadgeTone.unavailable,
      RequestStatus.selesai => AppBadgeTone.completed,
    };

    return AppStatusBadge(label: status.label, tone: tone);
  }
}
