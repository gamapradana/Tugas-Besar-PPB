import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/api_exception.dart';
import '../../data/app_state.dart';
import '../../data/auth_controller.dart';
import '../../models/cyclefy_item.dart';
import '../../models/user_model.dart';
import '../app_theme.dart';
import '../shared/app_button.dart';
import '../shared/app_snackbar.dart';
import '../shared/responsive_container.dart';
import '../shared/status_badge.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(authControllerProvider.notifier).refreshProfile();
    } on ApiException catch (e) {
      if (context.mounted) {
        showAppSnackBar(context, e.message, type: AppSnackType.error);
      }
    }
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu bisa masuk kembali sebagai akun ini atau berpindah ke akun user lain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final UserModel? user = ref.watch(authControllerProvider).user;
    final itemsState = ref.watch(itemsProvider);
    final reviews = ref.watch(reviewsProvider);
    final notifications = ref.watch(notificationsProvider);
    final unreadCount = notifications.where((n) => !n.isRead).length;
    final TextTheme t = Theme.of(context).textTheme;

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final profile = user.profile;
    final addressParts = <String?>[
      profile?.address,
      profile?.city,
      profile?.state,
      profile?.country,
      profile?.zipcode,
    ].where((p) => p != null && p.trim().isNotEmpty).join(', ');

    final margin = AppSizes.sideMargin(MediaQuery.sizeOf(context).width);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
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
      body: RefreshIndicator(
        onRefresh: () => _refresh(context, ref),
        child: ResponsiveContainer(
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: margin,
              vertical: AppSpacing.lg,
            ),
            children: [
              Center(child: _Avatar(user: user)),
              const SizedBox(height: AppSpacing.lg),
              Text(
                user.displayName,
                textAlign: TextAlign.center,
                style: t.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '@${user.username}',
                textAlign: TextAlign.center,
                style: t.bodyMedium?.copyWith(color: AppColors.gray600),
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: AppStatusBadge(
                  label: user.isEmailVerified
                      ? 'Email terverifikasi'
                      : 'Email belum terverifikasi',
                  tone: user.isEmailVerified
                      ? AppBadgeTone.approved
                      : AppBadgeTone.pending,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Ringkasan Aktivitas User
              Text('Ringkasan Aktivitas', style: t.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Wrap(
                    spacing: AppSpacing.lg,
                    runSpacing: AppSpacing.md,
                    alignment: WrapAlignment.spaceAround,
                    children: [
                      _ProfileStat(
                        label: 'Barang Saya',
                        value: '${itemsState.myItemsFor(user.id).length}',
                      ),
                      _ProfileStat(
                        label: 'Terdonasi',
                        value:
                            '${itemsState.countByStatusFor(user.id, ItemStatus.donated)}',
                      ),
                      _ProfileStat(
                        label: 'Terjual',
                        value:
                            '${itemsState.countByStatusFor(user.id, ItemStatus.sold)}',
                      ),
                      _ProfileStat(
                        label: 'Tertukar',
                        value:
                            '${itemsState.countByStatusFor(user.id, ItemStatus.bartered)}',
                      ),
                      _ProfileStat(
                        label: 'Dipinjam',
                        value:
                            '${itemsState.countByStatusFor(user.id, ItemStatus.borrowed)}',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Informasi Akun
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      _InfoRow(
                        icon: LucideIcons.mail,
                        label: 'Email',
                        value: user.email,
                      ),
                      const Divider(height: AppSpacing.xl),
                      _InfoRow(
                        icon: LucideIcons.phone,
                        label: 'Nomor Telepon',
                        value: profile?.phoneNumber,
                      ),
                      const Divider(height: AppSpacing.xl),
                      _InfoRow(
                        icon: LucideIcons.mapPin,
                        label: 'Alamat',
                        value: addressParts.isEmpty ? null : addressParts,
                      ),
                    ],
                  ),
                ),
              ),

              // Ulasan Sesama Pengguna
              if (reviews.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xl),
                Text('Ulasan & Reputasi', style: t.titleLarge),
                const SizedBox(height: AppSpacing.sm),
                for (final rev in reviews.take(3))
                  Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${rev.reviewerName} → ${rev.targetName}',
                                  style: t.titleSmall,
                                ),
                              ),
                              const Icon(
                                LucideIcons.star,
                                size: 16,
                                color: AppColors.warning,
                              ),
                              const SizedBox(width: 4),
                              Text('${rev.rating}/5', style: t.labelSmall),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            rev.comment,
                            style: t.bodySmall?.copyWith(
                              color: AppColors.gray600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],

              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Edit Profil',
                icon: LucideIcons.pencil,
                onPressed: () => context.push('/edit-profile'),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Keluar / Ganti Akun',
                icon: LucideIcons.logOut,
                variant: AppButtonVariant.secondary,
                onPressed: () => _confirmLogout(context, ref),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: t.titleLarge?.copyWith(color: AppColors.green700),
        ),
        Text(
          label,
          style: t.labelSmall?.copyWith(color: AppColors.gray600),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final picture = user.profilePicture;
    final hasImage = picture != null && picture.startsWith('http');

    return CircleAvatar(
      radius: 48,
      backgroundColor: AppColors.green100,
      foregroundImage: hasImage ? NetworkImage(picture) : null,
      child: Text(
        user.displayName.characters.first.toUpperCase(),
        style: Theme.of(context)
            .textTheme
            .headlineLarge
            ?.copyWith(color: AppColors.green700),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    final bool empty = value == null || value!.trim().isEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: AppSizes.iconSize, color: AppColors.green700),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: t.labelSmall?.copyWith(color: AppColors.gray600)),
              const SizedBox(height: AppSpacing.xs),
              Text(
                empty ? 'Belum diisi' : value!,
                style: t.bodyMedium?.copyWith(
                  color: empty ? AppColors.gray600 : AppColors.gray900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
