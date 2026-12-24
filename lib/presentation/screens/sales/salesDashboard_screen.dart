// ignore_for_file: file_names, camel_case_types, deprecated_member_use, avoid_print, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/core/constants/event_handler.dart';
import 'package:homewalkers_app/data/data_sources/get_sales_dashboard_count_api_service.dart';
import 'package:homewalkers_app/data/data_sources/meeting/get_meeting_comments.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_api.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_chats_screen.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_unread_cubit.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_api_service.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_model.dart';
import 'package:homewalkers_app/presentation/screens/Admin/meetingCommentsScreen.dart';
import 'package:homewalkers_app/presentation/screens/sales/create_leads.dart';
import 'package:homewalkers_app/presentation/screens/sales/sales_data_dashboard_screen.dart';
import 'package:homewalkers_app/presentation/screens/sales/sales_leads_screen.dart';
import 'package:homewalkers_app/presentation/screens/sales/sales_notifications_screen.dart';
import 'package:homewalkers_app/presentation/screens/sales_tabs_screen.dart';
import 'package:homewalkers_app/presentation/viewModels/meeting/cubit/meetingcomments_cubit.dart';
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

class SalesdashboardScreen extends StatefulWidget {
  final bool showNavBar;
  const SalesdashboardScreen({super.key, this.showNavBar = true});

  @override
  State<SalesdashboardScreen> createState() => _SalesdashboardScreenState();
}

class _SalesdashboardScreenState extends State<SalesdashboardScreen>
    with WidgetsBindingObserver {
  String _userName = 'User';
  late SalesDashboardCubit _dashboardCubit;
  late final WaUnreadCubit _waUnread;

  late bool isTabletDevice;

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
            (_) => SalesLeadsScreen(
              linkedFilter: filter,
              data: false,
              transferfromdata: true,
            ),
      ),
    ).then((_) => _loadLinkedStats());
  }

  // ✅ scale واحد مبني على أقصر ضلع للشاشة → ثابت في portrait و landscape
  // (ده بديل .w / .h / .sp / .r اللي كانت بتبوّظ في landscape)
  late double _uiScale;
  double _s(double v) => v * _uiScale;

  void _onLeadCreated() {
    if (!mounted) return;
    print("lead created signal -> refreshing sales dashboard");
    _dashboardCubit.fetchDashboard();
    context.read<NotificationCubit>().fetchNotifications();
    _loadLinkedStats();
  }

  @override
  void initState() {
    super.initState();
    _waUnread = WaUnreadCubit(WaChatApi())..init();
    WidgetsBinding.instance.addObserver(this);
    _checkAuth();
    LeadEvents.leadCreated.addListener(_onLeadCreated);
    _dashboardCubit = SalesDashboardCubit(SalesDashboardApiService());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _dashboardCubit.fetchDashboard();
    });
    context.read<NotificationCubit>().initNotifications();
    context.read<NotificationCubit>().fetchNotifications();
    _loadLinkedStats();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initializeResponsiveVariables();
  }

  void _initializeResponsiveVariables() {
    final size = MediaQuery.of(context).size;
    // ✅ التابلت = أقصر ضلع 600+ (المعادلة القديمة بالبوصة كانت بتقسم على الـ pixel ratio مرتين
    // فبعض التابلتس كانت بتتحسب موبايل)
    isTabletDevice = size.shortestSide >= 600;

    // التابلت = 1.0 (عدّل الرقم لو عايز كل حاجة أكبر/أصغر)
    // الموبايل = نسبة لـ 375 مع حدود
    _uiScale =
        isTabletDevice ? 1.0 : (size.shortestSide / 375).clamp(0.85, 1.15);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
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

  // ✅ Grid واحد لكل الحالات:
  // - عدد الأعمدة بيتحسب تلقائي من العرض (موبايل 2 | تابلت portrait 3 | landscape 4)
  // - ارتفاع الكارت ثابت (mainAxisExtent) → مفيش overflow ولا تشوه
  SliverGridDelegate
  get _gridDelegate => SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: isTabletDevice ? 320 : 200, // تابلت: 3 طولي | 4 عرضي
    crossAxisSpacing: _s(8),
    mainAxisSpacing: _s(8),
    // ارتفاع الكارت = المحتوى بالظبط (10 + 42 + 18 + 4 + 4) عشان مفيش فراغ زيادة
    mainAxisExtent: _s(80),
  );

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    // ارتفاع الـ status bar عشان نضيفه على ارتفاع الـ AppBar
    final double topInset = MediaQuery.of(context).padding.top;

    return BlocProvider.value(
      value: _dashboardCubit,
      child: Scaffold(
        bottomNavigationBar:
            widget.showNavBar ? SharedSalesNavBar(currentIndex: 0) : null,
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
                    BlocBuilder<SalesDashboardCubit, SalesDashboardState>(
                      builder: (context, state) {
                        if (state is SalesDashboardLoading) {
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
                        } else if (state is SalesDashboardError) {
                          return const Center(child: Text("No Data Found"));
                        } else if (state is SalesDashboardSuccess) {
                          final stages = state.response.data?.stages ?? [];

                          // مجموع leads بتاعة No Stage (بيتدمج جوه Fresh)
                          final noStageCount = stages
                              .where((e) => e.stageName == 'No Stage')
                              .fold<int>(
                                0,
                                (sum, e) => sum + (e.leadsCount ?? 0).toInt(),
                              );

                          final hasFresh = stages.any(
                            (e) => e.stageName == 'Fresh',
                          );
                          // id بتاع No Stage (بيتبعت لما ندوس على كارت Fresh)
                          final noStageId =
                              stages
                                  .where((e) => e.stageName == 'No Stage')
                                  .map((e) => e.stageId)
                                  .firstOrNull;

                          final List<_StageItem> filteredStages = [];

                          // لو مفيش Fresh بس فيه No Stage → نضيف Fresh بعدد No Stage
                          if (!hasFresh && noStageCount > 0) {
                            final noStage = stages.firstWhere(
                              (e) => e.stageName == 'No Stage',
                            );
                            filteredStages.add(
                              _StageItem(
                                name: 'Fresh',
                                count: noStageCount,
                                id: noStage.stageId,
                                isNoStage: true,
                              ),
                            );
                          }

                          for (final e in stages) {
                            if (e.stageName == 'No Stage') continue;

                            if (e.stageName == 'Fresh') {
                              filteredStages.add(
                                _StageItem(
                                  name: 'Fresh',
                                  count:
                                      (e.leadsCount ?? 0).toInt() +
                                      noStageCount,
                                  id: noStageId ?? e.stageId,
                                  isNoStage: false,
                                ),
                              );
                            } else {
                              filteredStages.add(
                                _StageItem(
                                  name: e.stageName ?? '',
                                  count: (e.leadsCount ?? 0).toInt(),
                                  id: e.stageId,
                                  isNoStage: false,
                                ),
                              );
                            }
                          }
                          final totalLeads =
                              state.response.data?.summary?.totalLeads ?? 0;

                          return GridView.builder(
                            gridDelegate: _gridDelegate,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            // itemCount: filteredStages.length + 1, // +1 Leads
                            itemCount:
                                filteredStages.length +
                                3, // Leads + More deals + Referrals
                            itemBuilder: (context, index) {
                              // أول item = Leads card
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
                                              transferfromdata: true,
                                            ),
                                      ),
                                    );
                                  },
                                );
                              }
                              if (index == 1 || index == 2) {
                                final isDeals = index == 1;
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

                              // باقي الـ items = stages
                              final stage = filteredStages[index - 3];
                              return _dashboardCard(
                                stage.name,
                                '${stage.count}',
                                Icons.timeline,
                                totalCount: totalLeads.toInt(),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder:
                                          (_) => SalesLeadsScreen(
                                            stageName:
                                                stage.name == 'Fresh'
                                                    ? 'No Stage'
                                                    : stage.name,
                                            stageId: stage.id,
                                            data: false,
                                            transferfromdata: true,
                                          ),
                                    ),
                                  );
                                },
                              );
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
      case 'daily calls':
      case 'daily call':
        selectedIcon = Icons.event_repeat_rounded; // 🔁 يومي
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
          // ✅ start بدل spaceBetween: المسافات ثابتة زي الأصلي ومش بتتمطّط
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
                          letterSpacing: 0.3,
                          height: 1.1,
                        ),
                        // ✅ سطرين بدل سطر واحد مقطوع (TRANS... / FOLLO...)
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
            // نفس المسافة الأصلية بين الصف والـ progress bar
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

  // ✅ زر Data Centre
  Widget _dataCentreButton() {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SalesDataDashboardScreen()),
        );
      },
      borderRadius: BorderRadius.circular(_s(12)),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: _s(isTabletDevice ? 16 : 14),
          vertical: _s(isTabletDevice ? 12 : 10),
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
              size: _s(isTabletDevice ? 18 : 16),
            ),
            SizedBox(width: _s(isTabletDevice ? 8 : 6)),
            Text(
              'Data Center',
              style: TextStyle(
                color: Colors.white,
                fontSize: _s(isTabletDevice ? 15 : 13),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ✅ موديل بسيط لعرض الكارت
class _StageItem {
  final String name;
  final int count;
  final String? id;
  final bool isNoStage;

  _StageItem({
    required this.name,
    required this.count,
    required this.id,
    required this.isNoStage,
  });
}
