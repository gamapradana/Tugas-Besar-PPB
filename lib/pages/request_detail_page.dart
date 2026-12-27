import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/app_state.dart';
import '../data/auth_controller.dart';
import '../models/request_record.dart';
import 'app_theme.dart';
import 'history_page.dart';
import 'shared/app_button.dart';
import 'shared/app_snackbar.dart';
import 'shared/app_text_field.dart';
import 'shared/responsive_container.dart';

/// Detail & status transaksi User-to-User:
/// - Pemilik barang (Permintaan Masuk) dapat langsung Menyetujui / Menolak.
/// - Kedua pihak dapat Konfirmasi Serah Terima (Kode/QR atau Foto), Chat & WhatsApp,
///   memantau jatuh tempo H-1/Overdue, dan memberi Rating & Ulasan.
class RequestDetailPage extends ConsumerStatefulWidget {
  const RequestDetailPage({super.key});

  @override
  ConsumerState<RequestDetailPage> createState() => _RequestDetailPageState();
}

class _RequestDetailPageState extends ConsumerState<RequestDetailPage> {
  final _chatController = TextEditingController();
  final _reviewController = TextEditingController();
  final _picker = ImagePicker();
  int _selectedStars = 5;

  @override
  void dispose() {
    _chatController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  void _setStatus(
    RequestRecord record,
    RequestStatus status,
    String message, {
    AppSnackType snackType = AppSnackType.info,
  }) {
    ref.read(transactionsProvider.notifier).updateStatus(record.id, status);
    showAppSnackBar(context, message, type: snackType);
  }

  Future<void> _confirmCancel(RequestRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan permintaan?'),
        content: Text('Permintaan untuk ${record.itemName} akan dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Tidak'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      _setStatus(
        record,
        RequestStatus.dibatalkan,
        'Permintaan dibatalkan.',
        snackType: AppSnackType.warning,
      );
    }
  }

  Future<void> _showHandoverSheet(RequestRecord record) async {
    final codeCtrl = TextEditingController(text: record.handoverCode);
    Uint8List? proofBytes;
    bool usePhoto = false;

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
                  'Konfirmasi Serah Terima',
                  style: Theme.of(sheetCtx).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Pilih metode konfirmasi menggunakan Kode Transaksi (QR) atau unggah Foto Bukti.',
                  style: Theme.of(sheetCtx).textTheme.bodySmall?.copyWith(
                        color: AppColors.gray600,
                      ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        avatar: const Icon(LucideIcons.qrCode, size: 16),
                        label: const Text('Kode / QR'),
                        selected: !usePhoto,
                        showCheckmark: false,
                        side: BorderSide(
                          color:
                              !usePhoto ? AppColors.green700 : AppColors.gray300,
                        ),
                        onSelected: (_) => setModalState(() => usePhoto = false),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: ChoiceChip(
                        avatar: const Icon(LucideIcons.camera, size: 16),
                        label: const Text('Foto Bukti'),
                        selected: usePhoto,
                        showCheckmark: false,
                        side: BorderSide(
                          color:
                              usePhoto ? AppColors.green700 : AppColors.gray300,
                        ),
                        onSelected: (_) => setModalState(() => usePhoto = true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                if (!usePhoto) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.green100,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: AppColors.gray300),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          LucideIcons.qrCode,
                          size: 64,
                          color: AppColors.green900,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          record.handoverCode,
                          style: Theme.of(sheetCtx)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                color: AppColors.green900,
                                letterSpacing: 2,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Tunjukkan atau verifikasi kode ini saat serah terima',
                          style: Theme.of(sheetCtx).textTheme.labelSmall?.copyWith(
                                color: AppColors.gray600,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Verifikasi Kode Transaksi',
                    hint: record.handoverCode,
                    isRequired: true,
                    controller: codeCtrl,
                  ),
                ] else ...[
                  InkWell(
                    onTap: () async {
                      try {
                        final img = await _picker.pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 80,
                          maxWidth: 1200,
                        );
                        if (img != null) {
                          final bytes = await img.readAsBytes();
                          setModalState(() => proofBytes = bytes);
                        }
                      } catch (_) {}
                    },
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    child: Container(
                      height: 160,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.green100,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        border: Border.all(color: AppColors.gray300),
                      ),
                      child: proofBytes != null
                          ? ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.lg),
                              child: Image.memory(
                                proofBytes!,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  LucideIcons.camera,
                                  size: 36,
                                  color: AppColors.green700,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  'Ketuk untuk unggah foto bukti serah terima',
                                  style: Theme.of(sheetCtx).textTheme.labelMedium,
                                ),
                                Text(
                                  'Format JPG/PNG, maks. 5 MB',
                                  style: Theme.of(sheetCtx)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(color: AppColors.gray600),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: 'Konfirmasi Serah Terima',
                  icon: LucideIcons.circleCheck,
                  onPressed: () {
                    if (!usePhoto &&
                        codeCtrl.text.trim().toUpperCase() !=
                            record.handoverCode.toUpperCase()) {
                      showAppSnackBar(
                        sheetCtx,
                        'Kode transaksi tidak cocok (${record.handoverCode}).',
                        type: AppSnackType.error,
                      );
                      return;
                    }
                    Navigator.pop(sheetCtx, true);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed == true && mounted) {
      ref.read(transactionsProvider.notifier).confirmHandover(
            record.id,
            method: usePhoto ? 'Foto Bukti' : 'Kode Transaksi / QR',
            proofPhotoBytes: proofBytes,
          );
      showAppSnackBar(
        context,
        record.isBorrowing
            ? 'Serah terima terkonfirmasi! Status kini Aktif Dipinjam.'
            : 'Serah terima terkonfirmasi! Transaksi selesai.',
        type: AppSnackType.success,
      );
    }
    codeCtrl.dispose();
  }

  void _sendChat(RequestRecord record) {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;
    ref.read(transactionsProvider.notifier).addChatMessage(
          record.id,
          text,
          senderId: user.id,
          senderName: user.displayName,
        );
    _chatController.clear();
  }

  void _submitReview(RequestRecord record) {
    final comment = _reviewController.text.trim();
    if (comment.isEmpty) {
      showAppSnackBar(
        context,
        'Tuliskan ulasan singkat terlebih dahulu.',
        type: AppSnackType.warning,
      );
      return;
    }
    final user = ref.read(authControllerProvider).user;
    final reviewer = user?.displayName ?? 'Pengguna';
    final target = record.counterpartNameFor(user?.id);
    ref.read(transactionsProvider.notifier).submitReview(
          record.id,
          rating: _selectedStars,
          comment: comment,
          reviewerName: reviewer,
          targetName: target,
        );
    _reviewController.clear();
    showAppSnackBar(
      context,
      'Terima kasih! Ulasan bintang $_selectedStars untuk $target berhasil dikirim.',
      type: AppSnackType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);
    final currentUserId = ref.watch(authControllerProvider).user?.id;
    final arg = ModalRoute.of(context)!.settings.arguments as RequestRecord;
    final all = ref.watch(transactionsProvider);
    final record = all.where((r) => r.id == arg.id).firstOrNull ?? arg;
    final effStatus = record.effectiveStatus;
    final isIncomingOwner = record.isIncomingFor(currentUserId);

    return Scaffold(
      appBar: AppBar(
        title: Text('Detail ${record.type.label}'),
        actions: [
          if (!isIncomingOwner && effStatus == RequestStatus.menunggu)
            PopupMenuButton<RequestStatus>(
              tooltip: 'Simulasi respon pemilik',
              icon: const Icon(
                LucideIcons.ellipsisVertical,
                size: AppSizes.iconSize,
              ),
              onSelected: (status) => _setStatus(
                record,
                status,
                'Simulasi: permintaan ${status.label.toLowerCase()}.',
                snackType: status == RequestStatus.disetujui
                    ? AppSnackType.success
                    : AppSnackType.error,
              ),
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: RequestStatus.disetujui,
                  child: Text('Simulasi: Setujui'),
                ),
                PopupMenuItem(
                  value: RequestStatus.ditolak,
                  child: Text('Simulasi: Tolak'),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveContainer(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: margin,
              vertical: AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildItemCard(record, textTheme, isIncomingOwner),
                if (record.isBorrowing && record.endDate != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  _buildDueDateBanner(record, textTheme),
                ],
                const SizedBox(height: AppSpacing.xl),
                Text('Status Transaksi', style: textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                _buildTimeline(record, textTheme),
                const SizedBox(height: AppSpacing.xl),
                Text('Informasi Permintaan', style: textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                _buildInfo(record, textTheme),
                if (record.handoverConfirmed) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _buildHandoverBadgeCard(record, textTheme),
                ],
                if (record.canCoordinate) ...[
                  const SizedBox(height: AppSpacing.xl),
                  Text('Koordinasi & Kontak', style: textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.md),
                  _buildCoordinationCard(record, textTheme, currentUserId),
                ],
                if (effStatus == RequestStatus.selesai) ...[
                  const SizedBox(height: AppSpacing.xl),
                  Text('Rating & Ulasan', style: textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.md),
                  _buildReviewSection(record, textTheme, currentUserId),
                ],
                const SizedBox(height: AppSpacing.xl),
                _buildActions(record, isIncomingOwner),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItemCard(
    RequestRecord record,
    TextTheme textTheme,
    bool isIncomingOwner,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.green100,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.gray300),
      ),
      child: Row(
        children: [
          Text(record.itemEmoji, style: const TextStyle(fontSize: 40)),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(record.itemName, style: textTheme.titleLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  isIncomingOwner
                      ? 'Pengaju: ${record.requesterName}'
                      : 'Pemilik: ${record.owner}',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.gray600,
                  ),
                ),
                Text(
                  'Kode: ${record.handoverCode}',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.green700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                StatusBadge(status: record.effectiveStatus),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDueDateBanner(RequestRecord record, TextTheme textTheme) {
    final rem = record.daysRemaining ?? 0;
    final bool overdue = record.isOverdue;
    final bool soon = record.isDueSoon;
    final Color color = overdue
        ? AppColors.error
        : soon
            ? AppColors.warning
            : AppColors.info;

    final String msg = overdue
        ? 'TERLAMBAT ${rem.abs()} hari! Batas kembali: ${formatDate(record.endDate!)}.'
        : soon
            ? 'Pengingat H-1: Barang jatuh tempo ${rem == 0 ? "hari ini" : "besok"} (${formatDate(record.endDate!)}).'
            : 'Sisa waktu peminjaman: $rem hari (Batas kembali: ${formatDate(record.endDate!)}).';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: color),
      ),
      child: Row(
        children: [
          Icon(
            overdue ? LucideIcons.circleAlert : LucideIcons.clock,
            color: color,
            size: AppSizes.iconSize,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              msg,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.gray900,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeline(RequestRecord record, TextTheme textTheme) {
    final status = record.effectiveStatus;
    final failed =
        status == RequestStatus.ditolak || status == RequestStatus.dibatalkan;

    final steps = <String>[
      'Diajukan',
      failed ? status.label : 'Disetujui',
      if (!failed && record.isBorrowing)
        status == RequestStatus.terlambat
            ? 'Aktif Dipinjam (Terlambat)'
            : 'Serah Terima / Aktif Dipinjam',
      if (!failed) 'Selesai',
    ];

    final int currentStep = switch (status) {
      RequestStatus.menunggu => 0,
      RequestStatus.disetujui => 1,
      RequestStatus.aktif || RequestStatus.terlambat => 2,
      RequestStatus.selesai => steps.length - 1,
      RequestStatus.ditolak || RequestStatus.dibatalkan => 1,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            for (int i = 0; i < steps.length; i++)
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == steps.length - 1 ? 0 : AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Icon(
                      i > currentStep
                          ? LucideIcons.circle
                          : (failed && i == 1) ||
                                  (status == RequestStatus.terlambat && i == 2)
                              ? LucideIcons.circleX
                              : LucideIcons.circleCheck,
                      size: AppSizes.iconSize,
                      color: i > currentStep
                          ? AppColors.gray300
                          : (failed && i == 1) ||
                                  (status == RequestStatus.terlambat && i == 2)
                              ? AppColors.error
                              : AppColors.green700,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      steps[i],
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: i == currentStep
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: i > currentStep
                            ? AppColors.gray600
                            : AppColors.gray900,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfo(RequestRecord record, TextTheme textTheme) {
    final rows = <MapEntry<String, String>>[
      MapEntry('Pemilik Barang', record.owner),
      MapEntry('Pengaju', record.requesterName),
      MapEntry('Tanggal diajukan', formatDate(record.createdAt)),
      MapEntry('Kode Transaksi', record.handoverCode),
      if (record.isBarter)
        MapEntry('Barang ditawarkan', record.offeredItem)
      else if (record.isBorrowing) ...[
        MapEntry('Durasi', '${record.durationDays} hari'),
        if (record.startDate != null && record.endDate != null)
          MapEntry(
            'Periode Pinjam',
            '${formatDate(record.startDate!)} - ${formatDate(record.endDate!)}',
          ),
        MapEntry('Tujuan', record.purpose),
      ],
      MapEntry('Pesan', record.message.isEmpty ? '-' : record.message),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            for (int i = 0; i < rows.length; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 140,
                    child: Text(
                      rows[i].key,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.gray600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(rows[i].value, style: textTheme.bodySmall),
                  ),
                ],
              ),
              if (i < rows.length - 1) const Divider(height: AppSpacing.lg),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHandoverBadgeCard(RequestRecord record, TextTheme textTheme) {
    return Card(
      color: AppColors.green100,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  LucideIcons.circleCheck,
                  color: AppColors.success,
                  size: AppSizes.iconSize,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Serah Terima Terkonfirmasi (${record.handoverMethod})',
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.green900,
                    ),
                  ),
                ),
              ],
            ),
            if (record.proofPhotoBytes != null) ...[
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Image.memory(
                  record.proofPhotoBytes!,
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCoordinationCard(
    RequestRecord record,
    TextTheme textTheme,
    int? currentUserId,
  ) {
    final counterpartName = record.counterpartNameFor(currentUserId);
    final counterpartPhone = record.counterpartContactFor(currentUserId);
    final waUrl = 'https://wa.me/${counterpartPhone.replaceFirst('0', '62')}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  LucideIcons.phone,
                  size: AppSizes.iconSize,
                  color: AppColors.green700,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(counterpartName, style: textTheme.titleSmall),
                      Text(
                        counterpartPhone,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.gray600,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: waUrl));
                    showAppSnackBar(
                      context,
                      'Link WhatsApp disalin: $waUrl',
                      type: AppSnackType.info,
                    );
                  },
                  icon: const Icon(LucideIcons.messageCircle, size: 16),
                  label: const Text('WhatsApp'),
                ),
              ],
            ),
            const Divider(height: AppSpacing.xl),
            Text('Pesan Koordinasi', style: textTheme.labelMedium),
            const SizedBox(height: AppSpacing.sm),
            if (record.messages.isEmpty)
              Text(
                'Belum ada pesan. Mulai koordinasi jadwal serah terima di sini.',
                style: textTheme.labelSmall?.copyWith(color: AppColors.gray600),
              )
            else
              for (final msg in record.messages)
                Align(
                  alignment: msg.isFrom(currentUserId)
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: msg.isFrom(currentUserId)
                          ? AppColors.green100
                          : AppColors.gray100,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          msg.senderName,
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.green900,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(msg.text, style: textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _chatController,
                    decoration: const InputDecoration(
                      hintText: 'Ketik pesan koordinasi...',
                    ),
                    onSubmitted: (_) => _sendChat(record),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.green700,
                    foregroundColor: AppColors.white,
                  ),
                  onPressed: () => _sendChat(record),
                  icon: const Icon(LucideIcons.send, size: 18),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewSection(
    RequestRecord record,
    TextTheme textTheme,
    int? currentUserId,
  ) {
    final targetName = record.counterpartNameFor(currentUserId);
    if (record.rating != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  for (int i = 1; i <= 5; i++)
                    Icon(
                      LucideIcons.star,
                      size: 20,
                      color: i <= record.rating!
                          ? AppColors.warning
                          : AppColors.gray300,
                    ),
                  const SizedBox(width: AppSpacing.sm),
                  Text('${record.rating}/5', style: textTheme.labelMedium),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                record.reviewComment ?? '',
                style: textTheme.bodySmall?.copyWith(color: AppColors.gray600),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Beri penilaian untuk $targetName', style: textTheme.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                for (int i = 1; i <= 5; i++)
                  IconButton(
                    onPressed: () => setState(() => _selectedStars = i),
                    icon: Icon(
                      LucideIcons.star,
                      color: i <= _selectedStars
                          ? AppColors.warning
                          : AppColors.gray300,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              label: 'Ulasan Singkat',
              hint: 'Ceritakan pengalaman transaksimu...',
              controller: _reviewController,
              minLines: 2,
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Kirim Ulasan',
              icon: LucideIcons.star,
              onPressed: () => _submitReview(record),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions(RequestRecord record, bool isIncomingOwner) {
    final eff = record.effectiveStatus;

    if (eff == RequestStatus.menunggu) {
      if (isIncomingOwner) {
        return Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _setStatus(
                  record,
                  RequestStatus.ditolak,
                  'Permintaan dari ${record.requesterName} ditolak.',
                  snackType: AppSnackType.warning,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                ),
                icon: const Icon(LucideIcons.circleX, size: AppSizes.iconSize),
                label: const Text('Tolak'),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: AppButton(
                label: 'Setujui',
                icon: LucideIcons.circleCheck,
                onPressed: () => _setStatus(
                  record,
                  RequestStatus.disetujui,
                  'Permintaan dari ${record.requesterName} disetujui! Silakan koordinasi serah terima.',
                  snackType: AppSnackType.success,
                ),
              ),
            ),
          ],
        );
      }
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () => _confirmCancel(record),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.error,
            side: const BorderSide(color: AppColors.error),
          ),
          icon: const Icon(LucideIcons.circleX, size: AppSizes.iconSize),
          label: const Text('Batalkan Permintaan'),
        ),
      );
    }

    if (eff == RequestStatus.disetujui && !record.handoverConfirmed) {
      return AppButton(
        label: 'Konfirmasi Serah Terima (QR / Foto)',
        icon: LucideIcons.qrCode,
        onPressed: () => _showHandoverSheet(record),
      );
    }

    if (eff == RequestStatus.aktif || eff == RequestStatus.terlambat) {
      return AppButton(
        label: 'Tandai Sudah Dikembalikan',
        icon: LucideIcons.circleCheck,
        onPressed: () => _setStatus(
          record,
          RequestStatus.selesai,
          'Peminjaman selesai! Barang kembali berstatus Tersedia.',
          snackType: AppSnackType.success,
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
