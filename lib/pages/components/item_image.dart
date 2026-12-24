import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../app_theme.dart';

/// Menampilkan gambar barang dari memori (preview upload) atau URL server
/// (aman di Web & mobile) dengan placeholder konsisten sesuai Design System.
class ItemImage extends StatelessWidget {
  const ItemImage({
    super.key,
    this.url,
    this.bytes,
    this.size = 64,
    this.width,
    this.height,
    this.borderRadius = AppRadius.md,
  });

  final String? url;
  final Uint8List? bytes;
  final double size;
  final double? width;
  final double? height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final w = width ?? size;
    final h = height ?? size;

    Widget content;
    if (bytes != null) {
      content = Image.memory(bytes!, width: w, height: h, fit: BoxFit.cover);
    } else if (url != null && url!.isNotEmpty) {
      content = Image.network(
        url!,
        width: w,
        height: h,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => _placeholder(w, h),
      );
    } else {
      content = _placeholder(w, h);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: content,
    );
  }

  Widget _placeholder(double w, double h) => Container(
        width: w,
        height: h,
        color: AppColors.green100,
        child: const Center(
          child: Icon(
            LucideIcons.image,
            color: AppColors.green700,
            size: AppSizes.iconSizeLarge,
          ),
        ),
      );
}
