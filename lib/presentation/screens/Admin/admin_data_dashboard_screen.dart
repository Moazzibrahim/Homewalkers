// ignore_for_file: file_names, camel_case_types, deprecated_member_use, use_build_context_synchronously, unused_field, avoid_print

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/data_sources/Admin_with_pagination/fetch_data_with_pagination.dart';
import 'package:homewalkers_app/presentation/screens/Admin/admin_leads_screen.dart';
import 'package:homewalkers_app/presentation/screens/Admin/admin_tabs_screen.dart';
import 'package:homewalkers_app/presentation/screens/sales/sales_notifications_screen.dart';
import 'package:homewalkers_app/presentation/viewModels/All_leads_with_pagination/cubit/all_leads_cubit_with_pagination_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/get_all_users/cubit/get_all_users_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/notifications/notifications_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';

// ─────────────────────────────────────────────
//  ✅ Responsive helpers (من غير screenutil → ثابتة في portrait/landscape)
// ─────────────────────────────────────────────
bool _isTabletOf(BuildContext c) => MediaQuery.of(c).size.shortestSide >= 600;

double _scaleOf(BuildContext c) {
  final shortest = MediaQuery.of(c).size.shortestSide;
  return shortest >= 600 ? 1.0 : (shortest / 375).clamp(0.85, 1.15);
}

// الأعمدة تلقائي من العرض (تابلت: 3 طولي | 4 عرضي) + ارتفاع كارت ثابت
SliverGridDelegate _statsGridDelegate(BuildContext c) {
  final s = _scaleOf(c);
  return SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: _isTabletOf(c) ? 320 : 200,
    crossAxisSpacing: 8 * s,
    mainAxisSpacing: 8 * s,
    mainAxisExtent: 86 * s, // = المحتوى بالظبط (10 + 44 + 18 + 4 + 8)
  );
}

// ─────────────────────────────────────────────
//  Helper Functions (ألوان الكروت)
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
  if (title.toLowerCase() == 'not interested') return Colors.black;
  return const Color(0xFF003178);
}

// ─────────────────────────────────────────────
//  Shimmer (private عشان ما يتعارضش مع AdminDashboardShimmer)
// ─────────────────────────────────────────────
class _DataShimmer extends StatelessWidget {
  const _DataShimmer();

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
//  Main Data Center Screen
// ─────────────────────────────────────────────
class AdminDataDashboardScreen extends StatefulWidget {
  const AdminDataDashboardScreen({super.key});

  @override
  State<AdminDataDashboardScreen> createState() =>
      _AdminDataDashboardScreenState();
}

class _AdminDataDashboardScreenState extends State<AdminDataDashboardScreen>
    with WidgetsBindingObserver {
  String _userName = 'User';
  Timer? _autoRefreshTimer;

  // ✅ بيتحدّثوا في كل build حسب الشاشة الحالية
  double _scale = 1.0;
  double _s(double v) => v * _scale; // بديل .w / .h / .sp / .r

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    context.read<GetAllUsersCubit>().fetchLeadStagesSummary();
    context.read<NotificationCubit>().fetchAllNotifications();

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
    WidgetsBinding.instance.removeObserver(this);
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      print("App resumed — refreshing admin dashboard data...");
      context.read<GetAllUsersCubit>().fetchLeadStagesSummary();
      context.read<NotificationCubit>().fetchAllNotifications();
    }
  }

  // ── Icon Box ──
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

  // ── Dashboard Card ──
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
      case 'eoi':
        selectedIcon = Icons.celebration;
        break;
      case 'daily calls':
      case 'daily call':
        selectedIcon = Icons.event_repeat_rounded; // 🔁 يومي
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
          mainAxisSize: MainAxisSize.min,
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

  @override
  Widget build(BuildContext context) {
    final isTablet = _isTabletOf(context);
    _scale = _scaleOf(context);

    final isLight = Theme.of(context).brightness == Brightness.light;

    return Scaffold(
      backgroundColor:
          isLight
              ? Constants.backgroundlightmode
              : Constants.backgroundDarkmode,
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios,
            // ✅ كان أسود ثابت → بيختفي في الدارك مود
            color: isLight ? Colors.black : Colors.white,
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AdminTabsScreen()),
            );
          },
        ),
        // ✅ ارتفاع ثابت (الـ AppBar بيضيف الـ status bar لوحده)
        toolbarHeight: _s(isTablet ? 96 : 84),
        backgroundColor: isLight ? Colors.white : Constants.backgroundDarkmode,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            // ✅ Expanded: العنوان الطويل يتقص بدل ما يزق الأيقونة
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Data centre Dashboard",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: _s(18),
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).textTheme.titleLarge?.color,
                    ),
                  ),
                  Text(
                    'Admin',
                    style: TextStyle(
                      color: Colors.blueGrey,
                      fontSize: _s(16),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            BlocBuilder<NotificationCubit, NotificationState>(
              builder: (context, notifState) {
                return _iconBox(Icons.notifications_none, () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SalesNotificationsScreen(),
                    ),
                  );
                }, badgeCount: notifState.unreadCount);
              },
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await context.read<GetAllUsersCubit>().fetchLeadStagesSummary();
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

                BlocBuilder<GetAllUsersCubit, GetAllUsersState>(
                  builder: (context, state) {
                    if (state is LeadStagesSummaryLoading) {
                      return const _DataShimmer();
                    }

                    if (state is LeadStagesSummarySuccess) {
                      final totalLeads = (state.data.totalLeads ?? 0).toInt();
                      final stages =
                          (state.data.data ?? [])..sort(
                            (a, b) =>
                                (b.leadCount ?? 0).compareTo(a.leadCount ?? 0),
                          );

                      final List<Widget> statCards = [
                        // Leads Card
                        _dashboardCard(
                          'Leads',
                          totalLeads.toString(),
                          Icons.group_rounded,
                          totalCount: totalLeads,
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
                                        transferefromdata: false,
                                        leadsCount: totalLeads,
                                      ),
                                    ),
                              ),
                            );
                          },
                        ),

                        // Stage Cards
                        ...stages.map(
                          (stage) => _dashboardCard(
                            stage.stageName ?? 'Unknown',
                            (stage.leadCount ?? 0).toString(),
                            Icons.timeline,
                            totalCount: totalLeads,
                            onTap: () {
                              if (stage.stageName?.toLowerCase() ==
                                  'duplicate') {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (_) => BlocProvider(
                                          create:
                                              (_) =>
                                                  AllLeadsCubitWithPagination(
                                                    LeadsApiServiceWithQuery(),
                                                  ),
                                          child: AdminLeadsScreen(
                                            showDuplicatesOnly: true,
                                            data: false,
                                            transferefromdata: false,
                                            leadsCount:
                                                stage.leadCount?.toInt() ?? 0,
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
                                              (_) =>
                                                  AllLeadsCubitWithPagination(
                                                    LeadsApiServiceWithQuery(),
                                                  ),
                                          child: AdminLeadsScreen(
                                            stageName: stage.stageName,
                                            stageId: stage.stageId,
                                            data: false,
                                            transferefromdata: false,
                                            leadsCount:
                                                stage.leadCount?.toInt() ?? 0,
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

                    if (state is LeadStagesSummaryFailure) {
                      return Center(
                        child: Padding(
                          padding: EdgeInsets.all(_s(16)),
                          child: Text(
                            "No Data found",
                            style: TextStyle(
                              fontSize: _s(16),
                              color: isLight ? Colors.black87 : Colors.white70,
                            ),
                          ),
                        ),
                      );
                    }

                    return const SizedBox.shrink();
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
