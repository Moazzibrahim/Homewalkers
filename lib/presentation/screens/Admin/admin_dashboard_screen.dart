// ignore_for_file: file_names, camel_case_types, deprecated_member_use, use_build_context_synchronously, unused_field, avoid_print, unused_element

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/core/constants/event_handler.dart';
import 'package:homewalkers_app/data/data_sources/Admin_with_pagination/fetch_data_with_pagination.dart';
import 'package:homewalkers_app/data/data_sources/get_all_users_api_service.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_api_service.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_model.dart';
import 'package:homewalkers_app/data/data_sources/meeting/get_meeting_comments.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_api.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_chats_screen.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_unread_cubit.dart';
import 'package:homewalkers_app/presentation/analytics_dashboard_screen.dart';
import 'package:homewalkers_app/presentation/screens/Admin/admin_data_dashboard_screen.dart';
import 'package:homewalkers_app/presentation/screens/Admin/admin_leads_screen.dart';
import 'package:homewalkers_app/presentation/screens/Admin/admin_sales_sceen.dart';
import 'package:homewalkers_app/presentation/screens/Admin/admin_tabs_screen.dart';
import 'package:homewalkers_app/presentation/screens/Admin/all_request_leads_screen.dart';
import 'package:homewalkers_app/presentation/screens/Admin/meetingCommentsScreen.dart';
import 'package:homewalkers_app/presentation/screens/sales/create_leads.dart';
import 'package:homewalkers_app/presentation/screens/sales/sales_notifications_screen.dart';
import 'package:homewalkers_app/presentation/viewModels/All_leads_with_pagination/cubit/all_leads_cubit_with_pagination_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/get_all_users/cubit/get_all_users_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/meeting/cubit/meetingcomments_cubit.dart'
    show MeetingCommentsCubit;
import 'package:homewalkers_app/presentation/viewModels/sales/notifications/notifications_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';

// ─────────────────────────────────────────────
//  ✅ Responsive helpers (من غير screenutil → ثابتة في portrait/landscape)
// ─────────────────────────────────────────────
// التابلت = أقصر ضلع 600 فأكتر (ثابت سواء الشاشة طولية أو عرضية)
bool _isTabletOf(BuildContext c) => MediaQuery.of(c).size.shortestSide >= 600;

// scale واحد للعرض والارتفاع والخط (بديل .w / .h / .sp / .r)
double _scaleOf(BuildContext c) {
  final shortest = MediaQuery.of(c).size.shortestSide;
  return shortest >= 600 ? 1.0 : (shortest / 375).clamp(0.85, 1.15);
}

// Grid كروت الإحصائيات: الأعمدة تلقائي من العرض + ارتفاع كارت ثابت
SliverGridDelegate _statsGridDelegate(BuildContext c) {
  final s = _scaleOf(c);
  return SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: _isTabletOf(c) ? 320 : 200, // تابلت: 3 طولي | 4 عرضي
    crossAxisSpacing: 8 * s,
    mainAxisSpacing: 8 * s,
    mainAxisExtent: 86 * s, // = المحتوى بالظبط (10 + 44 + 18 + 4 + 8)
  );
}

// ─────────────────────────────────────────────
//  Helper: icon bg / icon color / progress color
// ─────────────────────────────────────────────
Color _getIconBgColor(String title) {
  if (title.toLowerCase() == 'sales') return const Color(0xFFFFF8E6);
  return const Color(0xFFE8F0FE);
}

Color _getIconColor(String title) {
  switch (title.toLowerCase()) {
    case 'leads':
      return const Color(0xFF2563EB);
    case 'sales':
      return const Color(0xFFF59E0B);
    case 'delivered':
      return const Color(0xFF16A34A);
    default:
      return const Color(0xFF003178);
  }
}

Color _getProgressColor(String title) {
  switch (title.toLowerCase()) {
    case 'sales':
      return const Color(0xFFF59E0B);
    case 'not interested':
      return Colors.black;
    default:
      return const Color(0xFF003178);
  }
}

// ─────────────────────────────────────────────
//  Shimmer
// ─────────────────────────────────────────────
class AdminDashboardShimmer extends StatelessWidget {
  const AdminDashboardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final s = _scaleOf(context);
    final isTablet = _isTabletOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GridView.builder(
      padding: EdgeInsets.only(top: 8 * s),
      gridDelegate: _statsGridDelegate(context),
      itemCount: isTablet ? 12 : 6,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (_, __) {
        return Shimmer.fromColors(
          baseColor: isDark ? Colors.grey[800]! : Colors.grey[300]!,
          highlightColor: isDark ? Colors.grey[700]! : Colors.grey[100]!,
          child: Container(
            padding: EdgeInsets.all(14 * s),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16 * s),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      height: 44 * s,
                      width: 44 * s,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12 * s),
                      ),
                    ),
                    SizedBox(width: 10 * s),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 10 * s,
                            width: 60 * s,
                            color: Colors.white,
                          ),
                          SizedBox(height: 6 * s),
                          Container(
                            height: 22 * s,
                            width: 40 * s,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Container(
                  height: 5 * s,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6 * s),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
//  Main Screen
// ─────────────────────────────────────────────
class AdminDashboardScreen extends StatefulWidget {
  final bool showNavBar;

  const AdminDashboardScreen({super.key, this.showNavBar = true});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

// ─────────────────────────────────────────────
//  State
// ─────────────────────────────────────────────
class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with WidgetsBindingObserver {
  String _userName = 'User';
  Timer? _autoRefreshTimer;
  late final WaUnreadCubit _waUnread;

  // ✅ بيتحدّث في كل build حسب الشاشة الحالية
  bool _tablet = false;
  double _scale = 1.0;
  double _s(double v) => v * _scale;

  // ✅ القسم 3.6: أرقام كروت More deals و Referrals
  LinkedStats? _linkedStats;

  Future<void> _loadLinkedStats() async {
    try {
      final stats = await LinkedLeadsApiService().fetchStats();
      if (mounted) setState(() => _linkedStats = stats);
    } catch (e) {
      print('linked stats error: $e'); // الكروت بتفضل بآخر أرقام
    }
  }

  void _openLinkedLeads(String filter, int count) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => BlocProvider(
              create:
                  (_) =>
                      AllLeadsCubitWithPagination(LeadsApiServiceWithQuery()),
              child: AdminLeadsScreen(
                linkedFilter: filter,
                data: false,
                transferefromdata: true,
                leadsCount: count,
                showNavBar: true,
              ),
            ),
      ),
    ).then((_) => _loadLinkedStats());
  }

  void _onLeadCreated() {
    if (!mounted) return;
    print("lead created signal -> refreshing dashboard");
    context.read<GetAllUsersCubit>().fetchStagesStats();
    context.read<NotificationCubit>().fetchAllNotifications();
    _loadLinkedStats();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    LeadEvents.leadCreated.addListener(_onLeadCreated);
    context.read<GetAllUsersCubit>().fetchStagesStats();
    context.read<NotificationCubit>().fetchAllNotifications();
    _waUnread = WaUnreadCubit(WaChatApi())..init();
    _loadLinkedStats();

    _loadUserName();
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _userName = prefs.getString('name') ?? 'User';
    });
  }

  @override
  void dispose() {
    LeadEvents.leadCreated.removeListener(_onLeadCreated);
    WidgetsBinding.instance.removeObserver(this);
    _autoRefreshTimer?.cancel();
    _waUnread.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      print("App resumed — refreshing admin dashboard data...");
      context.read<GetAllUsersCubit>().fetchStagesStats();
      context.read<NotificationCubit>().fetchAllNotifications();
      _waUnread.refresh();
      _loadLinkedStats();
    }
  }

  // ── Icon Box ──────────────────────────────────
  Widget _iconBox(IconData icon, void Function() onPressed, {int? badgeCount}) {
    final Widget button = Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(_s(12)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            spreadRadius: _s(1),
            blurRadius: _s(10),
          ),
        ],
      ),
      child: IconButton(
        icon: Icon(
          icon,
          size: _s(24),
          color:
              Theme.of(context).brightness == Brightness.light
                  ? Constants.mainlightmodecolor
                  : Constants.mainDarkmodecolor,
        ),
        onPressed: onPressed,
        padding: EdgeInsets.all(_s(8)),
        constraints: BoxConstraints(minWidth: _s(40), minHeight: _s(40)),
      ),
    );

    if (badgeCount == null || badgeCount <= 0) return button;

    final String badgeText = badgeCount > 99 ? '+99' : '$badgeCount';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        Positioned(
          right: -2,
          top: -2,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: _s(5), vertical: _s(2)),
            constraints: BoxConstraints(minWidth: _s(18)),
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(_s(10)),
              border: Border.all(color: Colors.white, width: 1.2),
            ),
            child: Text(
              badgeText,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: _s(9),
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Dashboard Card ────────────────────────────
  Widget _dashboardCard(
    String title,
    String number,
    IconData? icon, {
    void Function()? onTap,
    required int totalCount,
  }) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final count = int.tryParse(number) ?? 0;
    final progress =
        totalCount == 0 ? 0.0 : (count / totalCount).clamp(0.0, 1.0);

    // Icon selection
    IconData selectedIcon;
    switch (title.toLowerCase()) {
      case 'fresh':
        selectedIcon = Icons.fiber_new_rounded;
        break;
      case 'follow':
      case 'follow up':
      case 'long follow':
        selectedIcon = Icons.call;
        break;
      case 'no answer':
        selectedIcon = Icons.phone_missed_rounded;
        break;
      case 'transfer':
        selectedIcon = Icons.sync_alt_rounded;
        break;
      case 'interested':
        selectedIcon = Icons.favorite;
        break;
      case 'not interested':
        selectedIcon = Icons.thumb_down_alt_rounded;
        break;
      case 'follow after meeting':
        selectedIcon = Icons.history;
        break;
      case 'pending':
        selectedIcon = Icons.hourglass_empty_rounded;
        break;
      case 'done deal':
        selectedIcon = Icons.celebration;
        break;
      case 'daily calls':
      case 'daily call':
        selectedIcon = Icons.repeat; // 🔁 يومي
        break;
      case 'eoi':
        selectedIcon = Icons.celebration;
        break;
      case 'cancel meeting':
        selectedIcon = Icons.cancel_rounded;
        break;
      case 'meeting':
        selectedIcon = Icons.people_alt_rounded;
        break;
      case 'assigned':
        selectedIcon = Icons.check;
        break;
      case 'delivered':
        selectedIcon = Icons.done_all;
        break;
      case 'data centre':
        selectedIcon = Icons.dashboard_customize_rounded;
        break;
      case 'leads':
        selectedIcon = Icons.group_rounded;
        break;
      case 'sales':
        selectedIcon = Icons.person_rounded;
        break;
      default:
        selectedIcon = icon ?? Icons.bar_chart_rounded;
    }

    final Color iconBg = _getIconBgColor(title);
    final Color iconColor = _getIconColor(title);
    final Color progressColor = _getProgressColor(title);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(_s(14)),
      child: Container(
        // نفس الـ padding الأصلي (8 تحت)
        padding: EdgeInsets.fromLTRB(_s(10), _s(10), _s(10), _s(8)),
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xff1e1e1e) : Colors.white,
          borderRadius: BorderRadius.circular(_s(14)),
          boxShadow: [
            BoxShadow(
              color:
                  isDarkMode
                      ? Colors.black.withOpacity(0.2)
                      : Colors.black.withOpacity(0.05),
              blurRadius: _s(6),
              offset: Offset(0, _s(2)),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            // ── Icon (left) + Title & Number (right) ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  height: _s(40),
                  width: _s(40),
                  decoration: BoxDecoration(
                    color: isDarkMode ? iconColor.withOpacity(0.15) : iconBg,
                    borderRadius: BorderRadius.circular(_s(10)),
                  ),
                  child: Icon(selectedIcon, color: iconColor, size: _s(20)),
                ),
                SizedBox(width: _s(8)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title.toUpperCase(),
                        style: TextStyle(
                          fontSize: _s(9),
                          color: isDarkMode ? Colors.white54 : Colors.blueGrey,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                          height: 1.1,
                        ),
                        // ✅ سطرين بدل سطر مقطوع
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: _s(2)),
                      Text(
                        number.isEmpty ? '0' : number,
                        style: TextStyle(
                          fontSize: _s(20),
                          color:
                              isDarkMode
                                  ? Colors.white
                                  : const Color(0xFF1a2f5e),
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: _s(18)),
            // ── Progress Bar ──
            ClipRRect(
              borderRadius: BorderRadius.circular(_s(4)),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: _s(4),
                backgroundColor: Colors.grey.withOpacity(0.15),
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Analytics Button (مش مستخدم حاليًا، سبته زي ما هو) ──
  Widget _analyticsButton() {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AnalyticsDashboardScreen()),
        );
      },
      borderRadius: BorderRadius.circular(_s(12)),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: _s(_tablet ? 16 : 12),
          vertical: _s(_tablet ? 12 : 10),
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF003178), Color(0xFF0D47A1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(_s(12)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.analytics_rounded,
              color: Colors.white,
              size: _s(_tablet ? 18 : 16),
            ),
            SizedBox(width: _s(6)),
            Text(
              'Analytics',
              style: TextStyle(
                color: Colors.white,
                fontSize: _s(_tablet ? 15 : 13),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Data Centre Button ─────────────────────────
  Widget _dataCentreButton() {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder:
                (_) => BlocProvider(
                  create:
                      (context) =>
                          GetAllUsersCubit(GetAllUsersApiService())
                            ..fetchLeadStagesSummary(),
                  child: const AdminDataDashboardScreen(),
                ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(_s(12)),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: _s(_tablet ? 16 : 14),
          vertical: _s(_tablet ? 12 : 10),
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF003178), Color(0xFF0D47A1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(_s(12)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.storage_rounded,
              color: Colors.white,
              size: _s(_tablet ? 18 : 16),
            ),
            SizedBox(width: _s(_tablet ? 8 : 6)),
            Text(
              'Data Center',
              style: TextStyle(
                color: Colors.white,
                fontSize: _s(_tablet ? 15 : 13),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Build ──────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    _tablet = _isTabletOf(context);
    _scale = _scaleOf(context);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final double topInset = MediaQuery.of(context).padding.top;

    return Scaffold(
      bottomNavigationBar:
          widget.showNavBar ? SharedAdminNavBar(currentIndex: 0) : null,
      floatingActionButton:
          widget.showNavBar
              ? Column(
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                              ),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isDark ? Colors.black : Colors.white,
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
                      child: const Icon(
                        Icons.add,
                        size: 28,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              )
              : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      backgroundColor:
          isLight
              ? Constants.backgroundlightmode
              : Constants.backgroundDarkmode,

      // ───────────────────────── AppBar ─────────────────────────
      appBar: PreferredSize(
        // ✅ ارتفاع ثابت للمحتوى + الـ status bar (مش .h)
        preferredSize: Size.fromHeight(_s(124) + topInset),
        child: Container(
          color: isLight ? Colors.white : Constants.backgroundDarkmode,
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: _s(16),
                vertical: _s(6),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // ── Row 1: Logo + Icons ──
                  Row(
                    children: [
                      Container(
                        width: _s(30),
                        height: _s(30),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF003178), Color(0xFF0D47A1)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(_s(7)),
                        ),
                        child: Image.asset(
                          'assets/images/icon.jpeg',
                          fit: BoxFit.cover,
                        ),
                      ),
                      SizedBox(width: _s(7)),
                      Text(
                        'REALATIX',
                        style: TextStyle(
                          fontSize: _s(14),
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1a2f5e),
                          letterSpacing: 1,
                        ),
                      ),
                      const Spacer(),
                      BlocBuilder<NotificationCubit, NotificationState>(
                        builder: (context, notifState) {
                          return _iconBox(
                            Icons.notifications_none,
                            () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (context) =>
                                          const SalesNotificationsScreen(),
                                ),
                              );
                            },
                            badgeCount: notifState.unreadCount,
                          );
                        },
                      ),
                      SizedBox(width: _s(6)),
                      _iconBox(Icons.event_outlined, () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => BlocProvider(
                                  create:
                                      (context) => MeetingCommentsCubit(
                                        MeetingCommentsApiService(),
                                      ),
                                  child: MeetingCommentsScreen(),
                                ),
                          ),
                        );
                      }),
                      SizedBox(width: _s(6)),
                      _iconBox(Icons.history, () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const RequestsHistoryScreen(),
                          ),
                        );
                      }),
                    ],
                  ),

                  // ✅ Divider بارتفاع 1 (الافتراضي 16 كان بياكل مساحة)
                  SizedBox(height: _s(6)),
                  const Divider(height: 1),
                  SizedBox(height: _s(6)),

                  // ── Row 2: Welcome + Name + Data Center ──
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // ✅ Expanded: الاسم الطويل يتقص بدل ما يتداخل
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Welcome back',
                              style: TextStyle(
                                fontSize: _s(11),
                                color: Colors.blueGrey,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            Text(
                              _userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: _s(14),
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF1a2f5e),
                                height: 1.15,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: _s(8)),
                      _dataCentreButton(),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),

      // ───────────────────────── Body ─────────────────────────
      body: RefreshIndicator(
        onRefresh: () async {
          _loadLinkedStats();
          await context.read<GetAllUsersCubit>().fetchStagesStats();
        },
        color: Constants.maincolor,
        backgroundColor: isLight ? Colors.white : Constants.backgroundDarkmode,
        strokeWidth: _s(3),
        displacement: _s(40),
        child: SingleChildScrollView(
          // ✅ عشان الـ pull-to-refresh يشتغل حتى لو المحتوى قصير
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: _s(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: _s(16)),

                // ── Stats Grid ───────────────────────
                BlocBuilder<GetAllUsersCubit, GetAllUsersState>(
                  builder: (context, usersState) {
                    if (usersState is StagesStatsLoading) {
                      return const AdminDashboardShimmer();
                    }

                    if (usersState is StagesStatsSuccess) {
                      final allUsers =
                          (usersState.data.totalLeads ?? 0).toInt();
                      final allSales =
                          (usersState.data.activeSales ?? 0).toInt();

                      final List<Widget> statCards = [
                        // Leads
                        _dashboardCard(
                          'Leads',
                          '$allUsers',
                          Icons.group,
                          totalCount: allUsers,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) => BlocProvider(
                                      create:
                                          (_) => AllLeadsCubitWithPagination(
                                            LeadsApiServiceWithQuery(),
                                          ),
                                      child: AdminLeadsScreen(
                                        data: false,
                                        transferefromdata: true,
                                        leadsCount: allUsers,
                                        showNavBar: true,
                                      ),
                                    ),
                              ),
                            );
                          },
                        ),
                        // Sales
                        _dashboardCard(
                          'Sales',
                          '$allSales',
                          Icons.person,
                          totalCount: allSales,
                          onTap:
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (_) => const AdminSalesSceen(
                                        showNavBar: true,
                                      ),
                                ),
                              ),
                        ),
                        // ✅ القسم 3: More deals و Referrals
                        _dashboardCard(
                          'More deals',
                          '${_linkedStats?.moreDeals ?? 0}',
                          Icons.add_business_rounded,
                          totalCount: allUsers,
                          onTap:
                              () => _openLinkedLeads(
                                'another_deal',
                                _linkedStats?.moreDeals.toInt() ?? 0,
                              ),
                        ),
                        _dashboardCard(
                          'Referrals',
                          '${_linkedStats?.referral ?? 0}',
                          Icons.group_add_rounded,
                          totalCount: allUsers,
                          onTap:
                              () => _openLinkedLeads(
                                'referral',
                                _linkedStats?.referral.toInt() ?? 0,
                              ),
                        ),
                        // Stage cards
                        ...usersState.data.stages!
                            .where(
                              (entry) => entry.stage?.toLowerCase() != 'follow',
                            )
                            .map(
                              (entry) => _dashboardCard(
                                entry.stage!,
                                entry.leadsCount.toString(),
                                Icons.timeline,
                                totalCount: allUsers,
                                onTap: () {
                                  if (entry.stage?.toLowerCase() ==
                                      "duplicate") {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (_) => BlocProvider(
                                              create:
                                                  (
                                                    _,
                                                  ) => AllLeadsCubitWithPagination(
                                                    LeadsApiServiceWithQuery(),
                                                  ),
                                              child: AdminLeadsScreen(
                                                showDuplicatesOnly: true,
                                                data: false,
                                                transferefromdata: true,
                                                leadsCount:
                                                    entry.leadsCount?.toInt(),
                                                showNavBar: true,
                                              ),
                                            ),
                                      ),
                                    );
                                  } else {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (_) => BlocProvider(
                                              create:
                                                  (
                                                    _,
                                                  ) => AllLeadsCubitWithPagination(
                                                    LeadsApiServiceWithQuery(),
                                                  ),
                                              child: AdminLeadsScreen(
                                                stageName: entry.stage,
                                                stageId: entry.stageId,
                                                data: false,
                                                transferefromdata: true,
                                                leadsCount:
                                                    entry.leadsCount?.toInt(),
                                                showNavBar: true,
                                              ),
                                            ),
                                      ),
                                    );
                                  }
                                },
                              ),
                            ),
                      ];

                      return GridView.builder(
                        gridDelegate: _statsGridDelegate(context),
                        itemCount: statCards.length,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemBuilder: (_, i) => statCards[i],
                      );
                    }

                    return Center(
                      child: Padding(
                        padding: EdgeInsets.all(_s(16)),
                        child: Text(
                          "Couldn't load data.",
                          style: TextStyle(
                            fontSize: _s(16),
                            color: isLight ? Colors.black87 : Colors.white70,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                SizedBox(height: _s(20)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
