// ignore_for_file: file_names, camel_case_types, deprecated_member_use, avoid_print, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/data_sources/get_sales_dashboard_count_api_service.dart';
import 'package:homewalkers_app/presentation/screens/Admin/all_request_leads_screen.dart';
import 'package:homewalkers_app/presentation/screens/request_leads_screen.dart';
import 'package:homewalkers_app/presentation/screens/sales/sales_leads_screen.dart';
import 'package:homewalkers_app/presentation/screens/sales/sales_notifications_screen.dart';
import 'package:homewalkers_app/presentation/screens/sales_tabs_screen.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/cubit/sales_dashboard_count_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/cubit/sales_dashboard_count_state.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/notifications/notifications_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ───────────── ألوان الكروت (نفس الألوان القديمة بالظبط، مختصرة) ─────────────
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

class SalesDataDashboardScreen extends StatefulWidget {
  const SalesDataDashboardScreen({super.key});

  @override
  State<SalesDataDashboardScreen> createState() =>
      _SalesDataDashboardScreenState();
}

class _SalesDataDashboardScreenState extends State<SalesDataDashboardScreen>
    with WidgetsBindingObserver {
  String _userName = 'User';
  late SalesDashboardCubit _dashboardCubit;

  // ✅ بيتحدّثوا في كل build حسب الشاشة الحالية (portrait / landscape)
  bool _tablet = false;
  double _scale = 1.0;
  double _s(double v) => v * _scale; // بديل .w / .h / .sp / .r

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkAuth();

    _dashboardCubit = SalesDashboardCubit(SalesDashboardApiService());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _dashboardCubit.fetchDashboardDataCount();
    });

    context.read<NotificationCubit>().initNotifications();
    context.read<NotificationCubit>().fetchNotifications();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (!mounted) return;
        _dashboardCubit.fetchDashboardDataCount();
        context.read<NotificationCubit>().fetchNotifications();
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
    _dashboardCubit.close();
    super.dispose();
  }

  // ✅ Grid واحد: الأعمدة تلقائي من العرض (موبايل 2 | تابلت 3 طولي | 4 عرضي)
  // وارتفاع الكارت ثابت → مفيش overflow ولا تشوه
  SliverGridDelegate get _gridDelegate =>
      SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: _tablet ? 320 : 200,
        crossAxisSpacing: _s(8),
        mainAxisSpacing: _s(8),
        mainAxisExtent: _s(80), // = المحتوى بالظبط (10 + 42 + 18 + 4 + 4)
      );

  @override
  Widget build(BuildContext context) {
    final shortest = MediaQuery.of(context).size.shortestSide;
    // ✅ التابلت = أقصر ضلع 600+ ، والـ scale ثابت في الاتجاهين
    _tablet = shortest >= 600;
    _scale = _tablet ? 1.0 : (shortest / 375).clamp(0.85, 1.15);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocProvider.value(
      value: _dashboardCubit,
      child: Scaffold(
        backgroundColor:
            isDark
                ? Constants.backgroundDarkmode
                : Constants.backgroundlightmode,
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
                  MaterialPageRoute(
                    builder: (context) => const SalesTabsScreen(),
                  ),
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
                        'Sales',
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
              SizedBox(width: _s(6)),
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
            await _dashboardCubit.fetchDashboardDataCount();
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

                    const SizedBox(height: 12),

                    // ── Request Leads button ──
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF003178), Color(0xFF0D47A1)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(_s(16)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF003178).withOpacity(0.15),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(_s(16)),
                          onTap: () async {
                            final shouldRefresh = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const RequestLeadsScreen(),
                              ),
                            );

                            if (shouldRefresh == true && mounted) {
                              await _dashboardCubit.fetchDashboardDataCount();
                              setState(() {});
                            }
                          },
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: _s(16),
                              vertical: _s(10),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(_s(10)),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(_s(12)),
                                  ),
                                  child: Icon(
                                    Icons.add_chart_rounded,
                                    color: Colors.white,
                                    size: _s(22),
                                  ),
                                ),
                                SizedBox(width: _s(14)),
                                Expanded(
                                  child: Text(
                                    'Request Leads',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: _s(16),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  color: Colors.white,
                                  size: _s(18),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),

                    // ── Cards ──
                    BlocBuilder<SalesDashboardCubit, SalesDashboardState>(
                      builder: (context, state) {
                        if (state is SalesDashboardLoading) {
                          return Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _dashboardCard(
                                      'Leads',
                                      '...',
                                      Icons.group,
                                      totalCount: 1,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              const Center(child: CircularProgressIndicator()),
                            ],
                          );
                        }

                        if (state is SalesDashboardError) {
                          return Center(
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  size: 48,
                                  color: Colors.grey,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  "No Data Found",
                                  style: TextStyle(
                                    color:
                                        isDark
                                            ? Colors.grey.shade400
                                            : Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        if (state is SalesDashboardCountSuccess) {
                          final cubit = context.read<SalesDashboardCubit>();
                          final stages = cubit.getVisibleStagesFromCount(
                            state.data,
                          );
                          final totalLeads =
                              state.data.data?.summary?.totalLeads ?? 0;

                          return GridView.builder(
                            gridDelegate: _gridDelegate,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: stages.length + 1, // +1 for Leads card
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                return _dashboardCard(
                                  'Leads',
                                  totalLeads.toString(),
                                  Icons.group,
                                  totalCount: totalLeads.toInt(),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (_) => const SalesLeadsScreen(
                                              data: false,
                                              transferfromdata: false,
                                            ),
                                      ),
                                    );
                                  },
                                );
                              }
                              final stage = stages[index - 1];
                              final stageName = stage.stageName ?? '';
                              return _dashboardCard(
                                stageName == 'No Stage' ? 'Fresh' : stageName,
                                '${stage.leadsCount ?? 0}',
                                Icons.timeline,
                                totalCount: totalLeads.toInt(),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder:
                                          (_) => SalesLeadsScreen(
                                            stageName:
                                                stageName == 'Fresh'
                                                    ? 'No Stage'
                                                    : stageName,
                                            stageId: stage.stageId,
                                            data: false,
                                            transferfromdata: false,
                                          ),
                                    ),
                                  );
                                },
                              );
                            },
                          );
                        }
                        return Row(
                          children: [
                            Expanded(
                              child: _dashboardCard(
                                'Leads',
                                '0',
                                Icons.group,
                                totalCount: 1,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ IconBox Widget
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

  // ✅ Dashboard Card Widget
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
        // نفس الـ padding الأصلي (4 تحت)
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
}
