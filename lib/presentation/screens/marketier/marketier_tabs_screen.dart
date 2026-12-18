// ignore_for_file: avoid_print
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/data_sources/leads_api_service.dart';
import 'package:homewalkers_app/data/data_sources/login_api_service.dart';
import 'package:homewalkers_app/presentation/screens/marketier/leads_marketier_screen.dart';
import 'package:homewalkers_app/presentation/screens/marketier/marketer_dashboard_screen.dart';
import 'package:homewalkers_app/presentation/screens/marketier/marketer_profile_screen.dart';
import 'package:homewalkers_app/presentation/screens/marketier/marketier_menu_screen.dart';
import 'package:homewalkers_app/presentation/screens/sales/create_leads.dart';
import 'package:homewalkers_app/presentation/viewModels/Marketer/leads/cubit/get_leads_marketer_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/auth/auth_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/notifications/notifications_cubit.dart';

class MarketierTabsScreen extends StatefulWidget {
  final String? name;

  const MarketierTabsScreen({super.key, this.name});

  @override
  State<MarketierTabsScreen> createState() => _MarketierTabsScreenState();
}

class _MarketierTabsScreenState extends State<MarketierTabsScreen> {
  int _currentIndex = 0;

  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();

    context.read<NotificationCubit>().initNotifications();
  }

  @override
  void dispose() {
    _pageController.dispose();

    super.dispose();
  }

  void _onTap(int index) {
    setState(() {
      _currentIndex = index;
    });

    _pageController.jumpToPage(index);
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    // ✅ shortestSide ثابت في portrait/landscape → التابلت = 600 فأكتر
    final bool tablet = MediaQuery.of(context).size.shortestSide >= 600;
    final double barHeight = tablet ? 74 : 66;
    final double iconSize = tablet ? 30 : 24;
    final double fontSize = tablet ? 12 : 10;

    return Scaffold(
      backgroundColor:
          isDarkMode
              ? Constants.backgroundDarkmode
              : Constants.backgroundlightmode,

      body: WillPopScope(
        onWillPop: () async => false,
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: PageView(
                    physics: const NeverScrollableScrollPhysics(),
                    controller: _pageController,
                    onPageChanged: (index) {
                      setState(() {
                        _currentIndex = index;
                      });
                    },
                    children: [
                      /// DASHBOARD
                      MarketerDashboardScreen(),

                      /// LEADS
                      BlocProvider(
                        create: (_) => GetLeadsMarketerCubit(GetLeadsService()),
                        child: LeadsMarketierScreen(
                          showDuplicatesOnly: true,
                          data: false,
                          transferefromdata: true,
                        ),
                      ),

                      /// PROFILE
                      MarketerProfileScreen(),

                      /// MENU
                      BlocProvider(
                        create: (context) => AuthCubit(LoginApiService()),
                        child: MarketierMenuScreen(),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            /// ================= FAB =================
            Positioned(
              bottom: 12,
              right: 16,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF003178), Color(0xFF0D47A1)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Constants.maincolor.withOpacity(0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: FloatingActionButton(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CreateLeadScreen(),
                      ),
                    );
                  },
                  child: const Icon(Icons.add, size: 28, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),

      /// ================= BOTTOM NAVIGATION =================
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDarkMode ? Colors.black : Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Container(
            height: barHeight,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            // ✅ الأيقونات متتمطّطش على عرض 1280 في landscape
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(
                      index: 0,
                      icon: Icons.dashboard_outlined,
                      activeIcon: Icons.dashboard,
                      label: 'DASHBOARD',
                      iconSize: iconSize,
                      fontSize: fontSize,
                    ),
                    _buildNavItem(
                      index: 1,
                      icon: Icons.people_outline,
                      activeIcon: Icons.people,
                      label: 'LEADS',
                      iconSize: iconSize,
                      fontSize: fontSize,
                    ),
                    _buildNavItem(
                      index: 2,
                      icon: Icons.person_outline,
                      activeIcon: Icons.person,
                      label: 'PROFILE',
                      iconSize: iconSize,
                      fontSize: fontSize,
                    ),
                    _buildNavItem(
                      index: 3,
                      icon: Icons.menu_outlined,
                      activeIcon: Icons.menu,
                      label: 'MENU',
                      iconSize: iconSize,
                      fontSize: fontSize,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// ================= NAV ITEM =================
  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required double iconSize,
    required double fontSize,
  }) {
    final bool isActive = _currentIndex == index;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final Color color =
        isActive
            ? Constants.mainlightmodecolor
            : (isDarkMode ? Colors.grey[400]! : Colors.grey[600]!);

    return GestureDetector(
      onTap: () => _onTap(index),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(isActive ? activeIcon : icon, color: color, size: iconSize),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: fontSize,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
