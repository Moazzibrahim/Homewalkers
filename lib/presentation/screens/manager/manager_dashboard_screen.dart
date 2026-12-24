// ignore_for_file: file_names, camel_case_types, deprecated_member_use, avoid_print, unused_field, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/core/constants/event_handler.dart';
import 'package:homewalkers_app/data/data_sources/leads_api_service.dart';
import 'package:homewalkers_app/data/data_sources/meeting/get_meeting_comments.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_api_service.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_model.dart';
import 'package:homewalkers_app/presentation/screens/Admin/meetingCommentsScreen.dart';
import 'package:homewalkers_app/presentation/screens/manager/manager_dashboard_data_screen.dart';
import 'package:homewalkers_app/presentation/screens/manager/manager_leads_screen.dart';
import 'package:homewalkers_app/presentation/screens/manager/manager_team_leader_screen.dart';
import 'package:homewalkers_app/presentation/screens/sales/sales_notifications_screen.dart';
import 'package:homewalkers_app/presentation/viewModels/Manager/cubit/get_manager_leads_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/meeting/cubit/meetingcomments_cubit.dart';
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
    case 'daily calls':
    case 'daily call':
      return Icons.event_repeat_rounded; // 🔁 يومي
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

class ManagerDashboardScreen extends StatefulWidget {
  const ManagerDashboardScreen({super.key});

  @override
  State<ManagerDashboardScreen> createState() => _ManagerDashboardScreenState();
}

class _ManagerDashboardScreenState extends State<ManagerDashboardScreen>
    with WidgetsBindingObserver {
  late GetManagerLeadsCubit _managerCubit;
  String _userName = 'User';

  // ✅ بيتحدّثوا في كل build حسب الشاشة الحالية (portrait / landscape)
  bool _tablet = false;
  double _scale = 1.0;
  double _s(double v) => v * _scale; // بديل .w / .h / .sp / .r

  void _onLeadCreated() {
    if (!mounted) return;
    print("lead created signal -> refreshing manager dashboard");
    _managerCubit.getManagerDashboardCounts();
    context.read<NotificationCubit>().fetchNotifications();
    _loadLinkedStats();
  }

  LinkedStats? _linkedStats;

  Future<void> _loadLinkedStats() async {
    try {
      final stats = await LinkedLeadsApiService().fetchStats();
      if (mounted) setState(() => _linkedStats = stats);
    } catch (e) {
      print('linked stats error: $e');
    }
  }

  void _openLinkedLeads(String filter) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ManagerLeadsScreen(data: true, linkedFilter: filter),
      ),
    ).then((_) => _loadLinkedStats());
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    LeadEvents.leadCreated.addListener(_onLeadCreated);
    _loadLinkedStats();
    _checkAuth();
    _managerCubit = GetManagerLeadsCubit(GetLeadsService())
      ..getManagerDashboardCounts();
    context.read<NotificationCubit>().initNotifications();
    context.read<NotificationCubit>().fetchNotifications();
    print("init notifications called");
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      print("App resumed — refreshing manager dashboard counts...");
      Future.delayed(const Duration(milliseconds: 300), () {
        if (!mounted) return;
        _managerCubit.getManagerDashboardCounts();
        context.read<NotificationCubit>().fetchNotifications();
        _loadLinkedStats();
      });
    }
  }

  Future<void> _checkAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('name');
    if (mounted) {
      setState(() {
        _userName = name ?? 'User';
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    LeadEvents.leadCreated.removeListener(_onLeadCreated);
    _managerCubit.close();
    super.dispose();
  }

  // ✅ Grid واحد: الأعمدة تلقائي من العرض (موبايل 2 | تابلت 3 طولي | 4 عرضي)
  // وارتفاع الكارت ثابت → مفيش overflow ولا تشوه
  SliverGridDelegate get _gridDelegate =>
      SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: _tablet ? 320 : 200,
        crossAxisSpacing: _s(8),
        mainAxisSpacing: _s(8),
        // = المحتوى بالظبط (10 + 42 + 18 + 4 + 4)
        mainAxisExtent: _s(80),
      );

  @override
  Widget build(BuildContext context) {
    final shortest = MediaQuery.of(context).size.shortestSide;
    // ✅ التابلت = أقصر ضلع 600+ ، والـ scale ثابت في الاتجاهين
    _tablet = shortest >= 600;
    _scale = _tablet ? 1.0 : (shortest / 375).clamp(0.85, 1.15);

    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final double topInset = MediaQuery.of(context).padding.top;

    return BlocProvider.value(
      value: _managerCubit,
      child: Scaffold(
        backgroundColor:
            isLight
                ? Constants.backgroundlightmode
                : Constants.backgroundDarkmode,

        // ── AppBar ─────────────────────────────────────────────────────────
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
                    // Row 1: Logo + icons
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
                        _iconBox(Icons.event_outlined, () async {
                          final prefs = await SharedPreferences.getInstance();
                          final userId = prefs.getString('salesId');

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (context) => BlocProvider(
                                    create:
                                        (context) => MeetingCommentsCubit(
                                          MeetingCommentsApiService(),
                                        ),
                                    child: MeetingCommentsScreen(
                                      userId: userId,
                                    ),
                                  ),
                            ),
                          );
                        }),
                        SizedBox(width: _s(12)),
                        BlocBuilder<NotificationCubit, NotificationState>(
                          builder: (context, notifState) {
                            return _iconBox(
                              Icons.notifications_none,
                              () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (_) => const SalesNotificationsScreen(),
                                  ),
                                );
                              },
                              badgeCount: notifState.unreadCount,
                            );
                          },
                        ),
                      ],
                    ),

                    // ✅ Divider بارتفاع 1 (الافتراضي 16 كان بياكل مساحة)
                    SizedBox(height: _s(6)),
                    const Divider(height: 1),
                    SizedBox(height: _s(6)),

                    // Row 2: Welcome + name + Data Center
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
                                  fontSize: _s(20),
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

        // ── Body ───────────────────────────────────────────────────────────
        body: RefreshIndicator(
          onRefresh: () async {
            await _managerCubit.getManagerDashboardCounts();
            _loadLinkedStats();
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.symmetric(
                  horizontal: _s(16),
                  vertical: _s(16),
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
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
                              SizedBox(height: _s(24)),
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
                          final managerid = dashboard.managerInfo?.id;
                          final totalLeads = summary?.totalLeads ?? 0;
                          final totalSales = summary?.totalSales ?? 0;

                          // بناء قائمة الكروت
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
                                          (_) => ManagerLeadsScreen(data: true),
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
                            {
                              'title': 'More deals',
                              'count': _linkedStats?.moreDeals ?? 0,
                              'icon': Icons.add_business_rounded,
                              'onTap': () => _openLinkedLeads('another_deal'),
                            },
                            {
                              'title': 'Referrals',
                              'count': _linkedStats?.referral ?? 0,
                              'icon': Icons.group_add_rounded,
                              'onTap': () => _openLinkedLeads('referral'),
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
                                              data: true,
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
                                              data: true,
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
                                              data: true,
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

                        // ── Failure ────────────────────────────────────────
                        if (state is GetManagerLeadsFailure) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  size: _s(60),
                                  color: Colors.grey,
                                ),
                                SizedBox(height: _s(16)),
                                Text(
                                  'Failed to load dashboard data',
                                  style: TextStyle(
                                    fontSize: _s(16),
                                    color: Colors.grey,
                                  ),
                                ),
                                SizedBox(height: _s(16)),
                                ElevatedButton(
                                  onPressed:
                                      _managerCubit.getManagerDashboardCounts,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Constants.maincolor,
                                  ),
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          );
                        }

                        return const SizedBox();
                      },
                    ),
                    SizedBox(height: _s(25)),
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
        padding: EdgeInsets.fromLTRB(_s(10), _s(10), _s(10), _s(4)),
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
            SizedBox(height: _s(18)),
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

  Widget _dataCentreButton() {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ManagerDashboardDataScreen()),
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
}
