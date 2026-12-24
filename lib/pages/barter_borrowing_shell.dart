import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'app_theme.dart';
import 'barter_offers_page.dart';
import 'borrowing_offers_page.dart';
import 'history_page.dart';

/// Kerangka navigasi modul Barter & Peminjaman (NavigationBar konsisten
/// dengan MainShell dan MainNavigation).
class BarterBorrowingShell extends StatefulWidget {
  const BarterBorrowingShell({super.key});

  @override
  State<BarterBorrowingShell> createState() => _BarterBorrowingShellState();
}

class _BarterBorrowingShellState extends State<BarterBorrowingShell> {
  int currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const BarterOffersPage(),
      const BorrowingOffersPage(),
      const HistoryPage(),
    ];

    return Scaffold(
      body: pages[currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) => setState(() => currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(LucideIcons.repeat),
            selectedIcon: Icon(LucideIcons.repeat, color: AppColors.green700),
            label: 'Barter',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.calendarClock),
            selectedIcon:
                Icon(LucideIcons.calendarClock, color: AppColors.green700),
            label: 'Pinjam',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.history),
            selectedIcon: Icon(LucideIcons.history, color: AppColors.green700),
            label: 'Riwayat',
          ),
        ],
      ),
    );
  }
}
