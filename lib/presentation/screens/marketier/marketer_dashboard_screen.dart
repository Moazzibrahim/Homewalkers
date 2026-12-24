// ignore_for_file: file_names, camel_case_types, deprecated_member_use, avoid_print, unnecessary_brace_in_string_interps, unused_local_variable

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/core/constants/event_handler.dart';
import 'package:homewalkers_app/data/data_sources/leads_api_service.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_api_service.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_model.dart';
import 'package:homewalkers_app/data/models/marketer_dashboard_model.dart';
import 'package:homewalkers_app/presentation/screens/marketier/leads_marketier_screen.dart';
import 'package:homewalkers_app/presentation/screens/marketier/marketer_data_dashboard_screen.dart';
import 'package:homewalkers_app/presentation/screens/sales/sales_notifications_screen.dart';
import 'package:homewalkers_app/presentation/viewModels/Marketer/leads/cubit/get_leads_marketer_cubit.dart';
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
    crossAxisSpacing: 10 * s,
    mainAxisSpacing: 10 * s,
    mainAxisExtent: 86 * s, // = المحتوى بالظبط (10 + 44 + 18 + 4 + 8)
  );
}

// ─────────────────────────────────────────────
//  Helper: icon bg / icon color / progress color
// ─────────────────────────────────────────────
Color _getIconBgColor(String title) {
  if (title.toLowerCase() == 'duplicates') return const Color(0xFFFFF3E0);
  return const Color(0xFFE8F0FE);
}

Color _getIconColor(String title) {
  switch (title.toLowerCase()) {
    case 'leads':
      return const Color(0xFF2563EB);
    case 'duplicates':
      return const Color(0xFFF59E0B);
    default:
      return const Color(0xFF003178);
  }
}

Color _getProgressColor(String title) {
  switch (title.toLowerCase()) {
    case 'leads':
      return const Color(0xFF2563EB);
    case 'duplicates':
      return const Color(0xFFF59E0B);
    case 'not interested':
      return Colors.black;
    default:
      return const Color(0xFF003178);
  }
}

IconData _getStageIcon(String title) {
  switch (title.toLowerCase()) {
    case 'leads':
      return Icons.group_rounded;
    case 'duplicates':
      return Icons.copy_all_rounded;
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
    case 'more deals':
      return Icons.add_business_rounded;
    case 'referrals':
      return Icons.group_add_rounded;
    default:
      return Icons.timeline;
  }
}

// ─────────────────────────────────────────────
//  Shimmer (private عشان ما يتعارضش مع اللي في الـ Data Dashboard)
// ─────────────────────────────────────────────
class _MarketerShimmer extends StatelessWidget {
  const _MarketerShimmer();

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
class MarketerDashboardScreen extends StatefulWidget {
  const MarketerDashboardScreen({super.key});

  @override
  State<MarketerDashboardScreen> createState() =>
      _MarketerDashboardScreenState();
}

class _MarketerDashboardScreenState extends State<MarketerDashboardScreen>
    with WidgetsBindingObserver {
  late GetLeadsMarketerCubit _marketerCubit;
  String _userName = 'User';

  // ✅ بيتحدّثوا في كل build حسب الشاشة الحالية
  bool _tablet = false;
  double _scale = 1.0;
  double _s(double v) => v * _scale; // بديل .w / .h / .sp / .r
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
        builder:
            (_) => BlocProvider(
              create: (_) => GetLeadsMarketerCubit(GetLeadsService()),
              child: LeadsMarketierScreen(
                linkedFilter: filter,
                data: false,
                transferefromdata: true,
              ),
            ),
      ),
    ).then((_) => _loadLinkedStats());
  }

  void _onLeadCreated() {
    if (!mounted) return;
    print("lead created signal -> refreshing marketer dashboard");
    _marketerCubit.fetchMarketerDashboard();
    context.read<NotificationCubit>().fetchNotifications();
    _loadLinkedStats();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    LeadEvents.leadCreated.addListener(_onLeadCreated);

    _loadUserName();
    _loadLinkedStats();

    _marketerCubit = GetLeadsMarketerCubit(GetLeadsService())
      ..fetchMarketerDashboard();

    context.read<NotificationCubit>().initNotifications();
    context.read<NotificationCubit>().fetchNotifications();

    print("init notifications called");
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _userName = prefs.getString('name') ?? 'User';
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      print("App resumed — refreshing marketer dashboard...");
      _marketerCubit.fetchMarketerDashboard();
      context.read<NotificationCubit>().fetchNotifications();
      _loadLinkedStats();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    LeadEvents.leadCreated.removeListener(_onLeadCreated);
    _marketerCubit.close();
    super.dispose();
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
    String number, {
    void Function()? onTap,
    required int totalCount,
  }) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final count = int.tryParse(number) ?? 0;
    final progress =
        totalCount == 0 ? 0.0 : (count / totalCount).clamp(0.0, 1.0);

    final IconData selectedIcon = _getStageIcon(title);
    final Color iconBg = _getIconBgColor(title);
    final Color iconColor = _getIconColor(title);
    final Color progressColor = _getProgressColor(title);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(_s(14)),
      child: Container(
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

  // ── Data Centre Button ─────────────────────────
  Widget _dataCentreButton() {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const MarketerDataDashboardScreen(),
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
              'Data Centre',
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

    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final double topInset = MediaQuery.of(context).padding.top;

    return BlocProvider.value(
      value: _marketerCubit,
      child: Scaffold(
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
                    // ── Row 1: Logo + Notifications ──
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
                      ],
                    ),

                    // ✅ Divider بارتفاع 1 (الافتراضي 16 كان بياكل مساحة)
                    SizedBox(height: _s(6)),
                    const Divider(height: 1),
                    SizedBox(height: _s(6)),

                    // ── Row 2: Welcome + Name + Data Centre ──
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
            _marketerCubit.fetchMarketerDashboard();
            _loadLinkedStats();
            await Future.delayed(const Duration(milliseconds: 500));
          },
          color: Constants.maincolor,
          backgroundColor:
              isLight ? Colors.white : Constants.backgroundDarkmode,
          strokeWidth: _s(3),
          displacement: _s(40),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: _s(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: _s(16)),

                  // ── Stats Grid ───────────────────────
                  BlocBuilder<GetLeadsMarketerCubit, GetLeadsMarketerState>(
                    builder: (context, state) {
                      if (state is GetMarketerDashboardLoading) {
                        return const _MarketerShimmer();
                      }

                      if (state is GetMarketerDashboardSuccess) {
                        final allLeads = state.dashboardModel.data ?? [];
                        final totalLeads = state.dashboardModel.totalLeads ?? 0;
                        final duplicatesCount =
                            allLeads
                                .firstWhere(
                                  (e) => e.stageName == "Duplicate",
                                  orElse: () => StageData(),
                                )
                                .leadCount ??
                            0;

                        final Map<String, StageData> stageMap = {
                          for (var stage in allLeads)
                            if ((stage.stageName ?? '').isNotEmpty &&
                                stage.stageName != "Duplicate")
                              stage.stageName!: stage,
                        };

                        final List<Widget> statCards = [
                          // Leads card
                          _dashboardCard(
                            'Leads',
                            '$totalLeads',
                            totalCount: totalLeads.toInt(),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (context) => BlocProvider(
                                        create:
                                            (_) => GetLeadsMarketerCubit(
                                              GetLeadsService(),
                                            ),
                                        child: LeadsMarketierScreen(
                                          showDuplicatesOnly: true,
                                          data: false,
                                          transferefromdata: true,
                                          leadsCount: totalLeads.toInt(),
                                        ),
                                      ),
                                ),
                              );
                            },
                          ),
                          _dashboardCard(
                            'More deals',
                            '${_linkedStats?.moreDeals ?? 0}',
                            totalCount: totalLeads.toInt(),
                            onTap: () => _openLinkedLeads('another_deal'),
                          ),
                          _dashboardCard(
                            'Referrals',
                            '${_linkedStats?.referral ?? 0}',
                            totalCount: totalLeads.toInt(),
                            onTap: () => _openLinkedLeads('referral'),
                          ),
                          // Duplicates card (only if count > 0)
                          if (duplicatesCount > 0)
                            _dashboardCard(
                              'Duplicates',
                              '$duplicatesCount',
                              totalCount: totalLeads.toInt(),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (context) => BlocProvider(
                                          create:
                                              (_) => GetLeadsMarketerCubit(
                                                GetLeadsService(),
                                              ),
                                          child: LeadsMarketierScreen(
                                            showDuplicatesOnly: false,
                                            data: false,
                                            transferefromdata: true,
                                            leadsCount: duplicatesCount.toInt(),
                                          ),
                                        ),
                                  ),
                                );
                              },
                            ),

                          // Stage cards
                          ...stageMap.entries.map((entry) {
                            final stageData = entry.value;
                            return _dashboardCard(
                              entry.key,
                              (stageData.leadCount ?? 0).toString(),
                              totalCount: totalLeads.toInt(),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (context) => BlocProvider(
                                          create:
                                              (_) => GetLeadsMarketerCubit(
                                                GetLeadsService(),
                                              ),
                                          child: LeadsMarketierScreen(
                                            stageName: stageData.stageId,
                                            showDuplicatesOnly: true,
                                            data: false,
                                            transferefromdata: true,
                                            leadsCount:
                                                stageData.leadCount?.toInt(),
                                          ),
                                        ),
                                  ),
                                );
                              },
                            );
                          }),
                        ];

                        return GridView.builder(
                          gridDelegate: _statsGridDelegate(context),
                          itemCount: statCards.length,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemBuilder: (_, i) => statCards[i],
                        );
                      }

                      // Error / empty state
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
      ),
    );
  }
}
