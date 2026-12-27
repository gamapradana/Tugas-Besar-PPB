import 'package:flutter/material.dart';

import '../app_theme.dart';

/// Membatasi lebar konten di layar lebar (desktop/web) sesuai Design System
/// bagian 4 (Desktop content max-width: 1200 px, margin 32/24/16 px).
class ResponsiveContainer extends StatelessWidget {
  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = AppSizes.maxContentWidth,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: padding != null ? Padding(padding: padding!, child: child) : child,
      ),
    );
  }
}
