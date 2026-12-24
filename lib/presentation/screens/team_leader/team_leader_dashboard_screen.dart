// ignore_for_file: file_names, camel_case_types, deprecated_member_use, use_build_context_synchronously, avoid_print

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/core/constants/event_handler.dart';
import 'package:homewalkers_app/data/data_sources/meeting/get_meeting_comments.dart';
import 'package:homewalkers_app/data/data_sources/team_leader/get_dashboard_leads_count.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_api.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_chats_screen.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_unread_cubit.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_api_service.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_model.dart';
import 'package:homewalkers_app/presentation/screens/Admin/meetingCommentsScreen.dart';
import 'package:homewalkers_app/presentation/screens/sales/create_leads.dart';
import 'package:homewalkers_app/presentation/screens/sales/sales_notifications_screen.dart';
import 'package:homewalkers_app/presentation/screens/team_leader/team_leader_assign_screen.dart';
import 'package:homewalkers_app/presentation/screens/team_leader/team_leader_tabs_screen.dart';
import 'package:homewalkers_app/presentation/screens/team_leader/teamleader_data_dashboard_screen.dart';
import 'package:homewalkers_app/presentation/viewModels/meeting/cubit/meetingcomments_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/get_all_sales/get_all_sales_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/sales/notifications/notifications_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/team_leader/cubit/cubit/teamleader_dashboard_cubit.dart';
import 'package:homewalkers_app/presentation/viewModels/team_leader/cubit/cubit/teamleader_dashboard_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ───────────── ألوان الكروت (نفس الألوان القديمة بالظبط، مختصرة) ─────────────
Color _getIconBgColor(String title) {
  return const Color(0xFFE8F0FE);
}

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

Color _getProgressColor(String title) {
  if (title.toLowerCase() == 'not interested') return Colors.black;
  return const Color(0xFF003178);
}

class TeamLeaderDashboardScreen extends StatefulWidget {
  final bool showNavBar;
  const TeamLeaderDashboardScreen({super.key, this.showNavBar = false});

  @override
  State<TeamLeaderDashboardScreen> createState() =>
      _TeamLeaderDashboardScreenState();
}

class _TeamLeaderDashboardScreenState extends State<TeamLeaderDashboardScreen>
    with WidgetsBindingObserver {
  String _userName = 'User';
  late TeamleaderDashboardCubit _dashboardCubit;
  late final WaUnreadCubit _waUnread;

  // ✅ بيتحدّثوا في كل build حسب الشاشة الحالية (portrait / landscape)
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
            (_) => TeamLeaderAssignScreen(
              linkedFilter: filter,
              data: false,
              transferfromdata: true,
            ),
      ),
    ).then((_) => _loadLinkedStats());
  }

  void _onLeadCreated() {
    if (!mounted) return;
    print("lead created signal -> refreshing team leader dashboard");
    _dashboardCubit.fetchDashboard();
    context.read<NotificationCubit>().fetchNotifications();
    _loadLinkedStats();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _waUnread = WaUnreadCubit(WaChatApi())..init();
    LeadEvents.leadCreated.addListener(_onLeadCreated);

    _loadLinkedStats();

    _checkAuth();

    _dashboardCubit = TeamleaderDashboardCubit(TeamleaderDashboardApiService());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _dashboardCubit.fetchDashboard();
    });

    context.read<NotificationCubit>().initNotifications();
    context.read<NotificationCubit>().fetchNotifications();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _waUnread.refresh();
      Future.delayed(const Duration(milliseconds: 300), () {
        if (!mounted) return;
        _dashboardCubit.fetchDashboard();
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
    _waUnread.close();
    LeadEvents.leadCreated.removeListener(_onLeadCreated);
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
        // = المحتوى بالظبط (12 + 42 + 12 + 3.5 + 12) + هامش صغير
        mainAxisExtent: _s(84),
      );

  @override
  Widget build(BuildContext context) {
    final shortest = MediaQuery.of(context).size.shortestSide;
    // ✅ التابلت = أقصر ضلع 600+ ، والـ scale ثابت في الاتجاهين
    _tablet = shortest >= 600;
    _scale = _tablet ? 1.0 : (shortest / 375).clamp(0.85, 1.15);

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final double topInset = MediaQuery.of(context).padding.top;

    return BlocProvider.value(
      value: _dashboardCubit,
      child: Scaffold(
        bottomNavigationBar:
            widget.showNavBar ? SharedTeamLeaderNavBar(currentIndex: 0) : null,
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

                    // ── Row 2: Welcome + Name + Data Center ──
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // ✅ Expanded: الاسم الطويل يتقص بدل ما يتداخل مع باقي الشاشة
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

        // ───────────────────────── Body ─────────────────────────
        body: RefreshIndicator(
          onRefresh: () async {
            await _dashboardCubit.fetchDashboard();
            await context.read<SalesCubit>().fetchAllSales();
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
                    BlocBuilder<
                      TeamleaderDashboardCubit,
                      TeamleaderDashboardState
                    >(
                      builder: (context, state) {
                        if (state is TeamleaderDashboardLoading) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GridView.builder(
                                gridDelegate: _gridDelegate,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: 1,
                                itemBuilder: (context, index) {
                                  return _dashboardCard(
                                    'Leads',
                                    '...',
                                    Icons.group,
                                    totalCount: 0,
                                  );
                                },
                              ),
                              SizedBox(height: _s(24)),
                              const Center(child: CircularProgressIndicator()),
                            ],
                          );
                        } else if (state is TeamleaderDashboardError) {
                          return const Center(child: Text("No Data Found"));
                        } else if (state is TeamleaderDashboardSuccess) {
                          final dashboard =
                              state.response.data?.dashboard ?? [];
                          final teamleaderInfooFresh =
                              state
                                  .response
                                  .data
                                  ?.teamLeaderPending
                                  ?.salesIds ??
                              [];
                          final String firstSalesIdFresh =
                              teamleaderInfooFresh.isNotEmpty
                                  ? teamleaderInfooFresh.first
                                  : '';

                          final totalLeads =
                              state.response.data?.summary?.totalLeads ?? 0;
                          final teamLeaderFresh =
                              state.response.data?.teamLeaderFresh;
                          final teamleaderfreshcount =
                              teamLeaderFresh?.leadsCount ?? 0;
                          final teamLeaderPending =
                              state.response.data?.teamLeaderPending;
                          final teamleaderpendingcount =
                              teamLeaderPending?.leadsCount ?? 0;

                          /// ✅ نظهر كل الـ stages حتى لو عددها = 0 (ما عدا fresh لأنه بيتعرض لوحده)
                          final visibleStages =
                              dashboard
                                  .where(
                                    (e) =>
                                        e.stageName?.toLowerCase() != 'fresh',
                                  )
                                  .toList();

                          // عدد الـ items = Leads + Fresh + Pending + باقي الـ stages
                          int itemCount = 3; // Leads card
                          if (teamLeaderFresh != null &&
                              teamleaderfreshcount > 0) {
                            itemCount++; // Fresh card
                          }
                          if (teamLeaderPending != null &&
                              teamleaderpendingcount > 0) {
                            itemCount++; // Pending card
                          }
                          itemCount += visibleStages.length;

                          return GridView.builder(
                            gridDelegate: _gridDelegate,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: itemCount,
                            itemBuilder: (context, index) {
                              int currentIndex = 0;

                              // 📊 Leads Card (always first)
                              if (index == currentIndex) {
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
                                            (_) => const TeamLeaderAssignScreen(
                                              data: false,
                                              transferfromdata: true,
                                            ),
                                      ),
                                    );
                                  },
                                );
                              }
                              currentIndex++;
                              if (index == currentIndex ||
                                  index == currentIndex + 1) {
                                final isDeals = index == currentIndex;
                                final count =
                                    (isDeals
                                        ? _linkedStats?.moreDeals
                                        : _linkedStats?.referral) ??
                                    0;
                                return _dashboardCard(
                                  isDeals ? 'More deals' : 'Referrals',
                                  '$count',
                                  isDeals
                                      ? Icons.add_business_rounded
                                      : Icons.group_add_rounded,
                                  totalCount: totalLeads.toInt(),
                                  onTap:
                                      () => _openLinkedLeads(
                                        isDeals ? 'another_deal' : 'referral',
                                      ),
                                );
                              }
                              currentIndex += 2;
                              // 🌱 Fresh Card (if exists)
                              if (teamLeaderFresh != null &&
                                  teamleaderfreshcount > 0) {
                                if (index == currentIndex) {
                                  return _dashboardCard(
                                    'Fresh',
                                    '$teamleaderfreshcount',
                                    Icons.timeline,
                                    totalCount: totalLeads.toInt(),
                                    onTap: () async {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder:
                                              (_) => TeamLeaderAssignScreen(
                                                stageName: "fresh",
                                                data: false,
                                                transferfromdata: true,
                                                stageId:
                                                    teamLeaderFresh.stageId,
                                                salesName: firstSalesIdFresh,
                                              ),
                                        ),
                                      );
                                    },
                                  );
                                }
                                currentIndex++;
                              }

                              // ⏳ Pending Card (if exists)
                              if (teamLeaderPending != null &&
                                  teamleaderpendingcount > 0) {
                                if (index == currentIndex) {
                                  return _dashboardCard(
                                    'Team Leader Pending',
                                    '$teamleaderpendingcount',
                                    Icons.pending_actions,
                                    totalCount: totalLeads.toInt(),
                                    onTap: () async {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder:
                                              (_) => TeamLeaderAssignScreen(
                                                stageName:
                                                    "Team Leader Pending",
                                                data: false,
                                                transferfromdata: true,
                                                stageId:
                                                    teamLeaderPending.stageId,
                                                salesName: firstSalesIdFresh,
                                              ),
                                        ),
                                      );
                                    },
                                  );
                                }
                                currentIndex++;
                              }

                              // 🎯 باقي الـ stages
                              final stageIndex = index - currentIndex;
                              if (stageIndex >= 0 &&
                                  stageIndex < visibleStages.length) {
                                final item = visibleStages[stageIndex];
                                return _dashboardCard(
                                  item.stageName ?? '',
                                  '${item.leadsCount ?? 0}',
                                  Icons.timeline,
                                  totalCount: totalLeads.toInt(),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (_) => TeamLeaderAssignScreen(
                                              stageName: item.stageName,
                                              data: false,
                                              transferfromdata: true,
                                              stageId: item.stageId,
                                            ),
                                      ),
                                    );
                                  },
                                );
                              }

                              return const SizedBox();
                            },
                          );
                        } else {
                          return GridView.builder(
                            gridDelegate: _gridDelegate,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: 1,
                            itemBuilder: (context, index) {
                              return _dashboardCard(
                                'Leads',
                                '0',
                                Icons.group,
                                totalCount: 0,
                              );
                            },
                          );
                        }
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
      case 'team leader pending':
        selectedIcon = Icons.pending_actions;
        break;
      case 'follow':
      case 'follow up':
      case 'long follow':
        selectedIcon = Icons.call;
        break;
      case 'no answer':
        selectedIcon = Icons.phone_missed_rounded;
        break;
      case 'daily calls':
      case 'daily call':
        selectedIcon = Icons.event_repeat_rounded; // 🔁 يومي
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
      case 'data centre':
        selectedIcon = Icons.dashboard_customize_rounded;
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
            // ── Icon (left) + Title & Number (right) ──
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
                        // ✅ سطرين بدل سطر مقطوع (مهم لـ "Team Leader Pending")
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
            // ── Progress Bar ──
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

  // ✅ زر Data Centre
  Widget _dataCentreButton() {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder:
                (_) => BlocProvider(
                  create:
                      (context) => TeamleaderDashboardCubit(
                        TeamleaderDashboardApiService(),
                      ),
                  child: const TeamleaderDataDashboardScreen(),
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
}

// ✅ Helper Class for Responsive
// (سبته زي ما هو عشان لو أي ملف تاني بيستورده من هنا)
class ResponsiveHelper {
  static bool isTablet(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= 600 && width < 900;
  }

  static bool isLargeTablet(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= 900;
  }
}
