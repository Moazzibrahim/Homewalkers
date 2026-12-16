// ignore_for_file: file_names, camel_case_types, deprecated_member_use, avoid_print, unused_field, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/data_sources/leads_api_service.dart';
import 'package:homewalkers_app/presentation/screens/Admin/all_request_leads_screen.dart';
import 'package:homewalkers_app/presentation/screens/manager/manager_leads_screen.dart';
import 'package:homewalkers_app/presentation/screens/manager/manager_team_leader_screen.dart';
import 'package:homewalkers_app/presentation/screens/manager/tabs_screen_manager.dart';
import 'package:homewalkers_app/presentation/screens/sales/sales_notifications_screen.dart';
import 'package:homewalkers_app/presentation/viewModels/Manager/cubit/get_manager_leads_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/notifications/notifications_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Color helpers ─────────────────────────────────────────────────────────────

Color _getIconBgColor(String title) {
  switch (title.toLowerCase()) {
    case 'total sales':
    case 'sales':
      return const Color(0xFFFFF8E6);
    default:
      return const Color(0xFFE8F0FE);
  }
}

Color _getIconColor(String title) {
  switch (title.toLowerCase()) {
    case 'total leads':
    case 'leads':
      return const Color(0xFF2563EB);
    case 'total sales':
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
    case 'total sales':
    case 'sales':
      return const Color(0xFFF59E0B);
    case 'not interested':
      return Colors.black;
    default:
      return const Color(0xFF003178);
  }
}

IconData _getIcon(String title, IconData? fallback) {
  switch (title.toLowerCase()) {
    case 'total leads':
    case 'leads':
      return Icons.group_rounded;
    case 'total sales':
    case 'sales':
      return Icons.supervisor_account_rounded;
    case 'fresh':
      return Icons.fiber_new_rounded;
    case 'follow':
    case 'follow up':
    case 'long follow':
      return Icons.call;
    case 'no answer':
      return Icons.phone_missed_rounded;
    case 'transfer':
      return Icons.sync_alt_rounded;
    case 'interested':
      return Icons.favorite;
    case 'not interested':
      return Icons.thumb_down_alt_rounded;
    case 'follow after meeting':
      return Icons.history;
    case 'daily calls':
    case 'daily call':
      return Icons.event_repeat_rounded; // 🔁 يومي
    case 'pending':
      return Icons.hourglass_empty_rounded;
    case 'done deal':
    case 'eoi':
      return Icons.celebration;
    case 'cancel meeting':
      return Icons.cancel_rounded;
    case 'meeting':
      return Icons.people_alt_rounded;
    case 'assigned':
      return Icons.check;
    case 'delivered':
      return Icons.done_all;
    case 'data centre':
      return Icons.dashboard_customize_rounded;
    default:
      return fallback ?? Icons.bar_chart_rounded;
  }
}

// ── Screen ────────────────────────────────────────────────────────────────────

class ManagerDashboardDataScreen extends StatefulWidget {
  const ManagerDashboardDataScreen({super.key});

  @override
  State<ManagerDashboardDataScreen> createState() =>
      _ManagerDashboardDataScreenState();
}

class _ManagerDashboardDataScreenState extends State<ManagerDashboardDataScreen>
    with WidgetsBindingObserver {
  late GetManagerLeadsCubit _managerCubit;
  String _userName = 'User';

  // ✅ بيتحدّثوا في كل build حسب الشاشة الحالية (portrait / landscape)
  bool _tablet = false;
  double _scale = 1.0;
  double _s(double v) => v * _scale; // بديل .w / .h / .sp / .r

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserName();

    _managerCubit = GetManagerLeadsCubit(GetLeadsService())
      ..getManagerDashboardDataCounts();

    context.read<NotificationCubit>().initNotifications();
    context.read<NotificationCubit>().fetchNotifications();

    print("init notifications called");
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _userName = prefs.getString('name') ?? 'User';
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      print("App resumed — refreshing manager dashboard data counts...");
      Future.delayed(const Duration(milliseconds: 300), () {
        if (!mounted) return;
        _managerCubit.getManagerDashboardDataCounts();
        context.read<NotificationCubit>().fetchNotifications();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _managerCubit.close();
    super.dispose();
  }

  // ✅ Grid واحد: الأعمدة تلقائي من العرض (موبايل 2 | تابلت 3 طولي | 4 عرضي)
  // وارتفاع الكارت ثابت → مفيش overflow ولا تشوه
  SliverGridDelegate get _gridDelegate =>
      SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: _tablet ? 320 : 200,
        crossAxisSpacing: _s(10),
        mainAxisSpacing: _s(10),
        // = المحتوى بالظبط (12 + 42 + 12 + 3.5 + 12) + هامش صغير
        mainAxisExtent: _s(84),
      );

  @override
  Widget build(BuildContext context) {
    final shortest = MediaQuery.of(context).size.shortestSide;
    // ✅ التابلت = أقصر ضلع 600+ ، والـ scale ثابت في الاتجاهين
    _tablet = shortest >= 600;
    _scale = _tablet ? 1.0 : (shortest / 375).clamp(0.85, 1.15);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocProvider.value(
      value: _managerCubit,
      child: Scaffold(
        backgroundColor:
            isDark
                ? Constants.backgroundDarkmode
                : Constants.backgroundlightmode,

        // ── AppBar ─────────────────────────────────────────────────────────
        appBar: AppBar(
          backgroundColor: isDark ? Constants.backgroundDarkmode : Colors.white,
          elevation: 0,
          toolbarHeight: _s(_tablet ? 90 : 80),
          automaticallyImplyLeading: false,
          leading: Padding(
            padding: const EdgeInsets.only(left: 8.0),
            child: IconButton(
              icon: Icon(
                Icons.arrow_back_ios,
                color: isDark ? Colors.white : Colors.black87,
                size: 20,
              ),
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => TabsScreenManager()),
                );
              },
            ),
          ),
          title: Row(
            children: [
              // ✅ Expanded: الاسم الطويل يتقص بدل ما يزق الأيقونات
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: _s(_tablet ? 18 : 16),
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Constants.maincolor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Manager',
                        style: TextStyle(
                          color: Constants.maincolor,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _iconBox(Icons.history, () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const RequestsHistoryScreen(),
                  ),
                );
              }),
              const SizedBox(width: 8),
              BlocBuilder<NotificationCubit, NotificationState>(
                builder: (context, notifState) {
                  return _iconBox(Icons.notifications_none, () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SalesNotificationsScreen(),
                      ),
                    );
                  }, badgeCount: notifState.unreadCount);
                },
              ),
            ],
          ),
        ),

        // ── Body ───────────────────────────────────────────────────────────
        body: RefreshIndicator(
          onRefresh: () async {
            await _managerCubit.getManagerDashboardDataCounts();
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.symmetric(
                  horizontal: _s(_tablet ? 32 : 20),
                  vertical: _s(20),
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // ── Header ─────────────────────────────────────────────
                    Row(
                      children: [
                        // ✅ Flexible: العنوان ما يعملش overflow على الشاشات الضيقة
                        Flexible(
                          child: Text(
                            'Data Centre Dashboard',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: _s(_tablet ? 24 : 20),
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '👋',
                          style: TextStyle(fontSize: _s(_tablet ? 28 : 24)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Track your team and leads performance',
                      style: TextStyle(
                        fontSize: _s(_tablet ? 14 : 12),
                        color:
                            isDark
                                ? Colors.grey.shade400
                                : Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // ── Cards ──────────────────────────────────────────────
                    BlocBuilder<GetManagerLeadsCubit, GetManagerLeadsState>(
                      builder: (context, state) {
                        // ── Loading ────────────────────────────────────────
                        if (state is GetManagerLeadsLoading) {
                          return Column(
                            children: [
                              GridView.builder(
                                gridDelegate: _gridDelegate,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: 1,
                                itemBuilder:
                                    (_, __) => _dashboardCard(
                                      'Total Leads',
                                      '...',
                                      Icons.group_rounded,
                                      totalCount: 0,
                                    ),
                              ),
                              const SizedBox(height: 24),
                              const Center(child: CircularProgressIndicator()),
                            ],
                          );
                        }

                        // ── Success ────────────────────────────────────────
                        if (state is GetManagerDashboardSuccess) {
                          final dashboard = state.dashboard.data!;
                          final stages = dashboard.dashboard ?? [];
                          final summary = dashboard.summary;
                          final managerFresh = dashboard.managerFresh;
                          final managerPending = dashboard.managerPending;
                          final totalLeads = summary?.totalLeads ?? 0;
                          final totalSales = summary?.totalSales ?? 0;
                          final managerid = dashboard.managerInfo?.id;

                          final List<Map<String, dynamic>> cards = [
                            {
                              'title': 'Total Leads',
                              'count': totalLeads,
                              'icon': Icons.group_rounded,
                              'onTap':
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder:
                                          (_) =>
                                              ManagerLeadsScreen(data: false),
                                    ),
                                  ),
                            },
                            {
                              'title': 'Total Sales',
                              'count': totalSales,
                              'icon': Icons.supervisor_account_rounded,
                              'onTap':
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ManagerTeamLeaderScreen(),
                                    ),
                                  ),
                            },
                            if (managerFresh != null)
                              {
                                'title': managerFresh.stageName ?? 'Fresh',
                                'count': managerFresh.leadsCount ?? 0,
                                'icon': Icons.fiber_new_rounded,
                                'onTap':
                                    () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (_) => ManagerLeadsScreen(
                                              stageName: managerFresh.stageId,
                                              data: false,
                                              salesIds:
                                                  managerid != null
                                                      ? [managerid]
                                                      : null,
                                            ),
                                      ),
                                    ),
                              },
                            if (managerPending != null)
                              {
                                'title': managerPending.stageName ?? 'Pending',
                                'count': managerPending.leadsCount ?? 0,
                                'icon': Icons.hourglass_empty_rounded,
                                'onTap':
                                    () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (_) => ManagerLeadsScreen(
                                              stageName: managerPending.stageId,
                                              data: false,
                                              salesIds:
                                                  managerid != null
                                                      ? [managerid]
                                                      : null,
                                            ),
                                      ),
                                    ),
                              },
                            ...stages.map(
                              (stage) => {
                                'title': stage.stageName ?? 'Unknown',
                                'count': stage.leadsCount ?? 0,
                                'icon': Icons.timeline,
                                'onTap':
                                    () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (_) => ManagerLeadsScreen(
                                              stageName: stage.stageId,
                                              data: false,
                                            ),
                                      ),
                                    ),
                              },
                            ),
                          ];

                          return GridView.builder(
                            gridDelegate: _gridDelegate,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: cards.length,
                            itemBuilder: (_, index) {
                              final card = cards[index];
                              return _dashboardCard(
                                card['title'] as String,
                                (card['count'] as num).toString(),
                                card['icon'] as IconData,
                                totalCount: totalLeads.toInt(),
                                onTap: card['onTap'] as void Function(),
                              );
                            },
                          );
                        }

                        return const SizedBox();
                      },
                    ),
                    const SizedBox(height: 25),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Widgets ───────────────────────────────────────────────────────────────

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

    final IconData selectedIcon = _getIcon(title, icon);
    final Color iconBg = _getIconBgColor(title);
    final Color iconColor = _getIconColor(title);
    final Color progressColor = _getProgressColor(title);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(_s(14)),
      child: Container(
        padding: EdgeInsets.all(_s(12)),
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
          // ✅ المسافات ثابتة (start) مش بتتمطّط
          mainAxisAlignment: MainAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  height: _s(38),
                  width: _s(38),
                  decoration: BoxDecoration(
                    color: isDarkMode ? iconColor.withOpacity(0.15) : iconBg,
                    borderRadius: BorderRadius.circular(_s(10)),
                  ),
                  child: Icon(selectedIcon, color: iconColor, size: _s(19)),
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
                          letterSpacing: 0.3,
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
                          fontSize: _s(18),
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
            SizedBox(height: _s(12)),
            ClipRRect(
              borderRadius: BorderRadius.circular(_s(4)),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: _s(3.5),
                backgroundColor: Colors.grey.withOpacity(0.15),
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
