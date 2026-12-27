import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'app_theme.dart';

/// Kerangka navigasi utama User-to-User Cyclefy:
/// Beranda | Katalog | Lokasi | Barang Saya | Profil.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
        destinations: const [
          NavigationDestination(
            icon: Icon(LucideIcons.house),
            selectedIcon: Icon(LucideIcons.house, color: AppColors.green700),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.compass),
            selectedIcon: Icon(LucideIcons.compass, color: AppColors.green700),
            label: 'Katalog',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.mapPin),
            selectedIcon: Icon(LucideIcons.mapPin, color: AppColors.green700),
            label: 'Lokasi',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.package),
            selectedIcon: Icon(LucideIcons.package, color: AppColors.green700),
            label: 'Barang',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.userRound),
            selectedIcon:
                Icon(LucideIcons.userRound, color: AppColors.green700),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
