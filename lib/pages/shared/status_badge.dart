import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../app_theme.dart';

/// Varian badge status sesuai Cyclefy Design System v1.0 bagian 2 & 7.4.
/// Warna semantik selalu disertai ikon + teks (tidak mengandalkan warna saja).
enum AppBadgeTone { available, pending, approved, rejected, completed, unavailable, brand }

class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  final String label;
  final AppBadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData defaultIcon) = switch (tone) {
      AppBadgeTone.available => (
          AppColors.green100,
          AppColors.success,
          LucideIcons.circleCheck,
        ),
      AppBadgeTone.approved => (
          AppColors.green100,
          AppColors.success,
          LucideIcons.circleCheck,
        ),
      AppBadgeTone.pending => (
          AppColors.warning.withValues(alpha: 0.16),
          AppColors.warning,
          LucideIcons.clock,
        ),
      AppBadgeTone.rejected => (
          AppColors.error.withValues(alpha: 0.14),
          AppColors.error,
          LucideIcons.circleX,
        ),
      AppBadgeTone.completed => (
          AppColors.info.withValues(alpha: 0.14),
          AppColors.info,
          LucideIcons.checkCheck,
        ),
      AppBadgeTone.unavailable => (
          AppColors.gray100,
          AppColors.gray600,
          LucideIcons.circleAlert,
        ),
      AppBadgeTone.brand => (
          AppColors.green100,
          AppColors.green700,
          LucideIcons.recycle,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon ?? defaultIcon, size: 14, color: fg),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
