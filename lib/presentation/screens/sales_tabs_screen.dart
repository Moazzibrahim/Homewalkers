// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
// ignore_for_file: deprecated_member_use
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/data_sources/login_api_service.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_api.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_chats_screen.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_unread_cubit.dart';
import 'package:homewalkers_app/presentation/screens/sales/create_leads.dart';
import 'package:homewalkers_app/presentation/screens/sales/salesDashboard_screen.dart';
import 'package:homewalkers_app/presentation/screens/sales/sales_assign_leads_screen.dart';
import 'package:homewalkers_app/presentation/screens/sales/sales_leads_screen.dart';
import 'package:homewalkers_app/presentation/screens/sales/sales_profile_screen.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/auth/auth_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/notifications/notifications_cubit.dart';

// ─────────────────────────────────────────────
// SharedSalesNavBar
// ✅ بقى بيتكبّر على التابلت ومحدود العرض (مش بيتمطّط على كل الشاشة في landscape)
// ✅ فيه onTap اختياري: لو اتبعت بيتحرك جوه الـ PageView بدل pushReplacement
//    (SalesTabsScreen بقى بيستخدم نفس الـ widget، مفيش كود متكرر)
// ─────────────────────────────────────────────
class SharedSalesNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;
  const SharedSalesNavBar({super.key, required this.currentIndex, this.onTap});

  void _onTap(BuildContext context, int index) {
    // داخل الـ tabs: بس غيّر الصفحة
    if (onTap != null) {
      onTap!(index);
      return;
    }

    if (index == currentIndex) return;

    Widget page;
    switch (index) {
      case 0:
        page = const SalesdashboardScreen(showNavBar: true);
        break;
      case 1:
        page = const SalesLeadsScreen(
          data: false,
          transferfromdata: true,
          showNavBar: true,
        );
        break;
      case 2:
        page = const SalesAssignLeadsScreen(
          data: false,
          transferfromdata: true,
          showNavBar: true,
        );
        break;
      case 3:
        page = BlocProvider(
          create: (_) => AuthCubit(LoginApiService()),
          child: const SalesProfileScreen(showNavBar: true),
        );
        break;
      default:
        return;
    }

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => page,
        transitionDuration: Duration.zero,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // ✅ shortestSide ثابت في portrait/landscape → التابلت = 600 فأكتر
    final bool tablet = MediaQuery.of(context).size.shortestSide >= 600;
    final double barHeight = tablet ? 74 : 66;
    final double iconSize = tablet ? 30 : 24;
    final double fontSize = tablet ? 12 : 10;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.black : Colors.white,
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
                    context,
                    0,
                    Icons.dashboard_outlined,
                    Icons.dashboard,
                    'DASHBOARD',
                    isDark,
                    iconSize,
                    fontSize,
                  ),
                  _buildNavItem(
                    context,
                    1,
                    Icons.people_outline,
                    Icons.people,
                    'LEADS',
                    isDark,
                    iconSize,
                    fontSize,
                  ),
                  _buildNavItem(
                    context,
                    2,
                    Icons.assignment_outlined,
                    Icons.assignment,
                    'ASSIGN',
                    isDark,
                    iconSize,
                    fontSize,
                  ),
                  _buildNavItem(
                    context,
                    3,
                    Icons.person_outline,
                    Icons.person,
                    'PROFILE',
                    isDark,
                    iconSize,
                    fontSize,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context,
    int index,
    IconData icon,
    IconData activeIcon,
    String label,
    bool isDark,
    double iconSize,
    double fontSize,
  ) {
    final bool isActive = currentIndex == index;
    final Color color =
        isActive
            ? Constants.mainlightmodecolor
            : (isDark ? Colors.grey[400]! : Colors.grey[600]!);

    return GestureDetector(
      onTap: () => _onTap(context, index),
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

// ─────────────────────────────────────────────
// SalesTabsScreen
// ─────────────────────────────────────────────
class SalesTabsScreen extends StatefulWidget {
  final String? name;
  const SalesTabsScreen({super.key, this.name});

  @override
  State<SalesTabsScreen> createState() => _TabsScreenState();
}

class _TabsScreenState extends State<SalesTabsScreen> {
  int _currentIndex = 0;
  final PageController _pageController = PageController();
  late final WaUnreadCubit _waUnread;

  @override
  void initState() {
    super.initState();
    _waUnread = WaUnreadCubit(WaChatApi())..init();
    context.read<NotificationCubit>().initNotifications();
    print("init notifications called");
  }

  @override
  void dispose() {
    _pageController.dispose();
    _waUnread.close();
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

    return Scaffold(
      backgroundColor:
          isDarkMode
              ? Constants.backgroundDarkmode
              : Constants.backgroundlightmode,

      // ✅ FAB في الـ Scaffold بيتحسب أوتوماتيك فوق الـ bottomNavigationBar
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // ── WhatsApp (فوق) ──
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF25D366), Color(0xFF00A884)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF25D366).withOpacity(0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: FloatingActionButton(
                  heroTag: null, // بدل 'wa_chats_fab'
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const WhatsAppChatsScreen(),
                      ),
                    ).then((_) => _waUnread.refresh());
                  },
                  child: const Icon(
                    Icons.chat_bubble_outline,
                    size: 26,
                    color: Colors.white,
                  ),
                ),
              ),

              // 👈 الـ badge
              Positioned(
                top: -4,
                right: -4,
                child: BlocBuilder<WaUnreadCubit, int>(
                  bloc: _waUnread,
                  builder: (context, count) {
                    if (count <= 0) return const SizedBox.shrink();
                    return Container(
                      constraints: const BoxConstraints(
                        minWidth: 20,
                        minHeight: 20,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDarkMode ? Colors.black : Colors.white,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        count > 99 ? '99+' : '$count',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          height: 1.1,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // ── Add lead (تحت) ──
          Container(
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
              heroTag: 'add_lead_fab',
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
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,

      body: WillPopScope(
        onWillPop: () async => false,
        child: PageView(
          physics: const NeverScrollableScrollPhysics(),
          controller: _pageController,
          onPageChanged: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          children: [
            SalesdashboardScreen(showNavBar: false),
            SalesLeadsScreen(
              data: false,
              transferfromdata: true,
              showNavBar: false,
            ),
            SalesAssignLeadsScreen(
              data: false,
              transferfromdata: true,
              showNavBar: false,
            ),
            BlocProvider(
              create: (_) => AuthCubit(LoginApiService()),
              child: SalesProfileScreen(showNavBar: false),
            ),
          ],
        ),
      ),

      // ✅ نفس الـ nav bar المشترك (بدل النسخة المتكررة)
      bottomNavigationBar: SharedSalesNavBar(
        currentIndex: _currentIndex,
        onTap: _onTap,
      ),
    );
  }
}
