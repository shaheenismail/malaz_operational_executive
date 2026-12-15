import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:property_operation_executive_app/screens/dasboard_screen.dart';
import 'package:property_operation_executive_app/screens/finanace/finance_screen.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../providers/building_provider.dart';
import '../providers/global_enquiry_provider.dart';
import '../providers/global_listing_provider.dart';
import '../services/global_service.dart';
import 'buildings_screen.dart';
import 'global_screen.dart';
import 'more_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  /// Tab icon with a small red count (used on More for pending enquiries).
  Widget _badged(IconData icon, int count) => Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(icon),
          if (count > 0)
            Positioned(
              right: -10,
              top: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 16),
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(count > 99 ? '99+' : '$count',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700)),
              ),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider(
              create: (c) => BuildingProvider(c.read())..init()),
          ChangeNotifierProvider(
              create: (c) => GlobalListingProvider(c.read<GlobalService>())),
          ChangeNotifierProvider(
              create: (c) =>
                  GlobalEnquiryProvider(c.read<GlobalService>())..loadSummary()),
        ],
        child: Scaffold(
          body: IndexedStack(index: _index, children: [
            DashboardScreen(onOpenBuildings: () => setState(() => _index = 1)),
            const BuildingsScreen(),
            const GlobalScreen(),
            const FinanceScreen(),
            const MoreScreen(),
          ]),
          bottomNavigationBar: Consumer<GlobalEnquiryProvider>(
            builder: (context, enquiries, _) => CupertinoTabBar(
              currentIndex: _index,
              onTap: (i) => setState(() => _index = i),
              backgroundColor: AppColors.card,
              activeColor: AppColors.goldDark,
              inactiveColor: AppColors.muted,
              items: [
                const BottomNavigationBarItem(
                    icon: Icon(EneftyIcons.category_outline),
                    activeIcon: Icon(EneftyIcons.category_bold),
                    label: 'Dashboard'),
                const BottomNavigationBarItem(
                    icon: Icon(EneftyIcons.buildings_outline),
                    activeIcon: Icon(EneftyIcons.buildings_bold),
                    label: 'Buildings'),
                const BottomNavigationBarItem(
                    icon: Icon(CupertinoIcons.globe),
                    activeIcon: Icon(CupertinoIcons.globe),
                    label: 'Global'),
                const BottomNavigationBarItem(
                    icon: Icon(CupertinoIcons.money_dollar_circle),
                    activeIcon: Icon(CupertinoIcons.money_dollar_circle_fill),
                    label: 'Finance'),
                BottomNavigationBarItem(
                    icon: _badged(Icons.more_horiz_rounded,
                        enquiries.pendingBadge),
                    activeIcon: _badged(Icons.more_horiz_rounded,
                        enquiries.pendingBadge),
                    label: 'More'),
              ],
            ),
          ),
        ),
      );
}