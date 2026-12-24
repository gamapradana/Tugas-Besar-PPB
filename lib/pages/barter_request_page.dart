import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/auth_controller.dart';
import '../models/request_record.dart';
import 'app_theme.dart';
import 'shared/app_button.dart';
import 'shared/app_text_field.dart';
import 'shared/responsive_container.dart';

/// Pengajuan Barter antar-user.
class BarterRequestPage extends ConsumerStatefulWidget {
  const BarterRequestPage({super.key});

  @override
  ConsumerState<BarterRequestPage> createState() => _BarterRequestPageState();
}

class _BarterRequestPageState extends ConsumerState<BarterRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController itemController = TextEditingController();
  final TextEditingController messageController = TextEditingController();

  void sendRequest(Map<String, String> item) {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(authControllerProvider).user;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Permintaan Berhasil'),
          content: Text(
            'Permintaan barter untuk ${item['name']} telah dikirim ke ${item['owner']}.',
          ),
          actions: [
            FilledButton(
              onPressed: () {
                final record = RequestRecord(
                  id: 'tx-bar-${DateTime.now().millisecondsSinceEpoch}',
                  itemId: int.tryParse(item['itemId'] ?? ''),
                  type: RequestType.barter,
                  itemName: item['name']!,
                  itemEmoji: item['emoji'] ?? '🔄',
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
                  offeredItem: itemController.text.trim(),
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
    itemController.dispose();
    messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);
    final item =
        ModalRoute.of(context)!.settings.arguments as Map<String, String>;

    return Scaffold(
      appBar: AppBar(title: const Text('Permintaan Barter')),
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
                  Text('Ajukan Permintaan Barter',
                      style: textTheme.headlineMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Lengkapi informasi barang yang ingin kamu tukarkan.',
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
                          item['emoji'] ?? '🔄',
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
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppTextField(
                    label: 'Barang yang Kamu Tawarkan',
                    hint: 'Contoh: Tas Ransel',
                    isRequired: true,
                    controller: itemController,
                    prefixIcon: LucideIcons.package,
                    textInputAction: TextInputAction.next,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Barang yang ditawarkan wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Pesan untuk Pemilik Barang',
                    hint: 'Tuliskan pesan atau penawaranmu...',
                    controller: messageController,
                    minLines: 3,
                    maxLines: 4,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: 'Kirim Permintaan Barter',
                    icon: LucideIcons.repeat,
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
