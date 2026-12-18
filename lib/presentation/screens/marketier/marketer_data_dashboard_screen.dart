// ignore_for_file: file_names, camel_case_types, deprecated_member_use, avoid_print, unnecessary_brace_in_string_interps, unused_local_variable, unused_field

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/data_sources/leads_api_service.dart';
import 'package:homewalkers_app/data/models/marketer_dashboard_model.dart';
import 'package:homewalkers_app/presentation/screens/marketier/leads_marketier_screen.dart';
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
//  Helper Functions
// ─────────────────────────────────────────────
Color _getIconBgColor(String title) => const Color(0xFFE8F0FE);

Color _getIconColor(String title) {
  switch (title.toLowerCase()) {
    case 'leads':
      return const Color(0xFF2563EB);
    case 'delivered':
      return const Color(0xFF16A34A);
    default:
      return const Color(0xFF003178);
  }
}

Color _getProgressColor(String title) => const Color(0xFF003178);

// ─────────────────────────────────────────────
//  Shimmer (private عشان ما يتعارضش مع اللي في الـ Dashboard)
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
//  Main Marketer Data Dashboard Screen
// ─────────────────────────────────────────────
class MarketerDataDashboardScreen extends StatefulWidget {
  const MarketerDataDashboardScreen({super.key});

  @override
  State<MarketerDataDashboardScreen> createState() =>
      _MarketerDashboardScreenState();
}

class _MarketerDashboardScreenState extends State<MarketerDataDashboardScreen>
    with WidgetsBindingObserver {
  late GetLeadsMarketerCubit _marketerCubit;
  String _userName = 'User';

  // ✅ بيتحدّثوا في كل build حسب الشاشة الحالية
  double _scale = 1.0;
  double _s(double v) => v * _scale; // بديل .w / .h / .sp / .r

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserName();

    _marketerCubit = GetLeadsMarketerCubit(GetLeadsService())
      ..fetchMarketerDataDashboard();

    context.read<NotificationCubit>().initNotifications();
    context.read<NotificationCubit>().fetchNotifications();

    print("init notifications called");
  }

  // ✅ الاسم بيتحمّل مرة واحدة (كان FutureBuilder بيتعمل من جديد في كل build)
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
      _marketerCubit.fetchMarketerDataDashboard();
      context.read<NotificationCubit>().fetchNotifications();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _marketerCubit.close();
    super.dispose();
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
      case 'daily calls':
      case 'daily call':
        selectedIcon = Icons.event_repeat_rounded; // 🔁 يومي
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
      case 'leads':
        selectedIcon = Icons.group_rounded;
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

  @override
  Widget build(BuildContext context) {
    final isTablet = _isTabletOf(context);
    _scale = _scaleOf(context);

    final isLight = Theme.of(context).brightness == Brightness.light;

    return BlocProvider.value(
      value: _marketerCubit,
      child: Scaffold(
        backgroundColor:
            isLight
                ? Constants.backgroundlightmode
                : Constants.backgroundDarkmode,
        appBar: AppBar(
          leading: IconButton(
            // ✅ كان أسود ثابت → بيختفي في الدارك مود
            icon: Icon(
              Icons.arrow_back_ios,
              color: isLight ? Colors.black : Colors.white,
            ),
            onPressed: () {
              Navigator.pop(context);
            },
          ),
          backgroundColor:
              isLight ? Colors.white : Constants.backgroundDarkmode,
          elevation: 0,
          // ✅ ارتفاع ثابت (الـ AppBar بيضيف الـ status bar لوحده)
          toolbarHeight: _s(isTablet ? 96 : 84),
          automaticallyImplyLeading: false,
          title: Row(
            children: [
              // ✅ Expanded: الاسم الطويل يتقص بدل ما يزق أيقونة الإشعارات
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
                        fontSize: _s(18),
                        fontWeight: FontWeight.bold,
                        color: isLight ? const Color(0xff080719) : Colors.white,
                      ),
                    ),
                    Text(
                      'Marketer',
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
            _marketerCubit.fetchMarketerDataDashboard();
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
                  BlocBuilder<GetLeadsMarketerCubit, GetLeadsMarketerState>(
                    builder: (context, state) {
                      // ── Loading ──
                      if (state is GetMarketerDashboardLoading) {
                        return const _MarketerShimmer();
                      }

                      // ── Success ──
                      if (state is GetMarketerDashboardSuccess) {
                        final allLeads = state.dashboardModel.data ?? [];
                        final totalLeads = state.dashboardModel.totalLeads ?? 0;

                        final Map<String, StageData> stageMap = {
                          for (var stage in allLeads)
                            if ((stage.stageName ?? '').isNotEmpty &&
                                stage.stageName != "Duplicate")
                              stage.stageName!: stage,
                        };

                        final List<Widget> statCards = [
                          // ── Leads Total Card ──
                          _dashboardCard(
                            'Leads',
                            '$totalLeads',
                            Icons.group_rounded,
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
                                          transferefromdata: false,
                                          leadsCount: totalLeads.toInt(),
                                        ),
                                      ),
                                ),
                              );
                            },
                          ),

                          // ── Stage Cards ──
                          ...stageMap.entries.map((entry) {
                            final stageData = entry.value;
                            return _dashboardCard(
                              entry.key,
                              (stageData.leadCount ?? 0).toString(),
                              Icons.timeline,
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
                                            transferefromdata: false,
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

                      // ── Error / Empty ──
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
