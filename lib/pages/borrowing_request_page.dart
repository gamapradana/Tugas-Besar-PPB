import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/auth_controller.dart';
import '../models/request_record.dart';
import 'app_theme.dart';
import 'shared/app_button.dart';
import 'shared/app_text_field.dart';
import 'shared/responsive_container.dart';

/// Pengajuan Peminjaman antar-user dengan tanggal mulai, durasi, dan alasan.
class BorrowingRequestPage extends ConsumerStatefulWidget {
  const BorrowingRequestPage({super.key});

  @override
  ConsumerState<BorrowingRequestPage> createState() =>
      _BorrowingRequestPageState();
}

class _BorrowingRequestPageState extends ConsumerState<BorrowingRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController durationController =
      TextEditingController(text: '2');
  final TextEditingController purposeController = TextEditingController();
  final TextEditingController messageController = TextEditingController();

  DateTime _startDate = DateTime.now();

  DateTime get _endDate {
    final days = int.tryParse(durationController.text.trim()) ?? 1;
    return _startDate.add(Duration(days: days < 1 ? 1 : days));
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 60)),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  void sendRequest(Map<String, String> item) {
    if (!_formKey.currentState!.validate()) return;
    final days = int.parse(durationController.text.trim());
    final endDate = _startDate.add(Duration(days: days));
    final user = ref.read(authControllerProvider).user;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Permintaan Berhasil'),
          content: Text(
            'Permintaan peminjaman ${item['name']} '
            '(${formatDate(_startDate)} - ${formatDate(endDate)}) telah dikirim ke ${item['owner']}.',
          ),
          actions: [
            FilledButton(
              onPressed: () {
                final record = RequestRecord(
                  id: 'tx-bor-${DateTime.now().millisecondsSinceEpoch}',
                  itemId: int.tryParse(item['itemId'] ?? ''),
                  type: RequestType.borrowing,
                  itemName: item['name']!,
                  itemEmoji: item['emoji'] ?? '📦',
                  ownerId: int.tryParse(item['ownerId'] ?? '') ?? 2,
                  owner: item['owner']!,
                  ownerContact: item['ownerContact'] ?? '081234567890',
                  requesterId: int.tryParse(item['requesterId'] ?? '') ??
                      user?.id ??
                      1,
                  requesterName: item['requesterName'] ??
                      user?.displayName ??
                      'Pengguna',
                  requesterContact: item['requesterContact'] ??
                      user?.profile?.phoneNumber ??
                      '081234567890',
                  durationDays: days,
                  startDate: _startDate,
                  endDate: endDate,
                  purpose: purposeController.text.trim(),
                  message: messageController.text.trim(),
                );

                Navigator.pop(dialogContext);
                Navigator.pop(context, record);
              },
              child: const Text('Selesai'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    durationController.dispose();
    purposeController.dispose();
    messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);
    final item =
        ModalRoute.of(context)!.settings.arguments as Map<String, String>;
    final maxDays = int.tryParse(item['duration']!.split(' ').first) ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Permintaan Peminjaman')),
      body: SafeArea(
        child: ResponsiveContainer(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: margin,
              vertical: AppSpacing.lg,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ajukan Peminjaman Barang',
                      style: textTheme.headlineMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Lengkapi tanggal mulai, durasi, dan tujuan peminjaman.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.gray600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text('Barang yang Dipilih', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.green100,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: AppColors.gray300),
                    ),
                    child: Row(
                      children: [
                        Text(
                          item['emoji'] ?? '📦',
                          style: const TextStyle(fontSize: 36),
                        ),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item['name']!, style: textTheme.titleMedium),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Pemilik: ${item['owner']}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.gray600,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Durasi tersedia: ${item['duration']}',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.green700,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Text('Tanggal Mulai Pinjam',
                          style: textTheme.labelMedium),
                      Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.xs),
                        child: Text(
                          '*',
                          style: textTheme.labelMedium?.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  InkWell(
                    onTap: _pickStartDate,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.gray100,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: AppColors.gray300),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            LucideIcons.calendar,
                            size: AppSizes.iconSize,
                            color: AppColors.green700,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              'Mulai: ${formatDate(_startDate)}  •  Kembali: ${formatDate(_endDate)}',
                              style: textTheme.bodySmall,
                            ),
                          ),
                          Text(
                            'Ubah',
                            style: textTheme.labelMedium?.copyWith(
                              color: AppColors.green700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Durasi Peminjaman',
                    hint: 'Contoh: 2',
                    isRequired: true,
                    controller: durationController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    prefixIcon: LucideIcons.calendarClock,
                    suffixText: 'hari',
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    validator: (value) {
                      final days = int.tryParse((value ?? '').trim());
                      if (days == null || days <= 0) {
                        return 'Durasi peminjaman wajib diisi (minimal 1 hari)';
                      }
                      if (maxDays > 0 && days > maxDays) {
                        return 'Durasi maksimum untuk barang ini $maxDays hari';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Tujuan Peminjaman',
                    hint: 'Jelaskan tujuan peminjaman barang...',
                    isRequired: true,
                    controller: purposeController,
                    minLines: 2,
                    maxLines: 3,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Tujuan peminjaman wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Pesan untuk Pemilik Barang',
                    hint: 'Tuliskan pesan tambahan...',
                    controller: messageController,
                    minLines: 3,
                    maxLines: 4,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: 'Kirim Permintaan Peminjaman',
                    icon: LucideIcons.calendarClock,
                    onPressed: () => sendRequest(item),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
