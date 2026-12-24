// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/data_sources/team_leader/get_leads_count.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_api.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_chats_screen.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_unread_cubit.dart';
import 'package:homewalkers_app/presentation/screens/sales/create_leads.dart';
import 'package:homewalkers_app/presentation/screens/team_leader/team_leader_assign_screen.dart';
import 'package:homewalkers_app/presentation/screens/team_leader/team_leader_tabs_screen.dart';
import 'package:homewalkers_app/presentation/viewModels/team_leader/cubit/get_leads_count_in_team_leader_cubit.dart';
import 'package:homewalkers_app/presentation/widgets/custom_app_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';

class TeamLeaderSalesScreen extends StatefulWidget {
  final bool showNavBar;
  const TeamLeaderSalesScreen({super.key, this.showNavBar = false});

  @override
  State<TeamLeaderSalesScreen> createState() => _TeamLeaderSalesScreenState();
}

class _TeamLeaderSalesScreenState extends State<TeamLeaderSalesScreen> {
  // 👈 cubit الـ badge (بيتعمل بس لو الـ FAB ظاهر)
  WaUnreadCubit? _waUnread;

  final TextEditingController nameController = TextEditingController();

  // ✅ اتنقلوا لـ initState: قبل كده كانوا بيتعملوا من جديد في كل build
  // (يعني كل ما التابلت يلف الداتا كانت بتتحمل تاني)
  late final GetLeadsCountInTeamLeaderCubit _countCubit;
  late final Future<String> _userNameFuture;

  // ✅ بيتحدّثوا في كل build حسب الشاشة الحالية (portrait / landscape)
  bool _tablet = false;
  double _scale = 1.0;
  double _s(double v) => v * _scale; // بديل .w / .h / .sp / .r

  @override
  void initState() {
    super.initState();
    if (widget.showNavBar) {
      _waUnread = WaUnreadCubit(WaChatApi())..init();
    }
    _countCubit = GetLeadsCountInTeamLeaderCubit(GetLeadsCountApiService())
      ..fetchLeadsCount();
    _userNameFuture = getCurrentUserName();
  }

  @override
  void dispose() {
    _waUnread?.close();
    _countCubit.close();
    nameController.dispose();
    super.dispose();
  }

  Future<String> getCurrentUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('name') ?? '';
  }

  // ✅ الأعمدة تلقائي من العرض + ارتفاع كارت ثابت (مفيش مساحة فاضية ولا overflow)
  SliverGridDelegate get _gridDelegate =>
      SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 560, // تابلت: 2 طولي | 3 عرضي
        crossAxisSpacing: _s(16),
        mainAxisSpacing: _s(12),
        // = المحتوى بالظبط (16*2 + 56 + 25 + 18) + هامش صغير
        mainAxisExtent: _s(138),
      );

  @override
  Widget build(BuildContext context) {
    final shortest = MediaQuery.of(context).size.shortestSide;
    // ✅ التابلت = أقصر ضلع 600+ ، والـ scale ثابت في الاتجاهين
    _tablet = shortest >= 600;
    _scale = _tablet ? 1.0 : (shortest / 375).clamp(0.85, 1.15);

    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return FutureBuilder<String>(
      future: _userNameFuture,
      builder: (context, snapshot) {
        final currentUserName = snapshot.data ?? '';

        return BlocProvider.value(
          value: _countCubit,
          child: BlocBuilder<
            GetLeadsCountInTeamLeaderCubit,
            GetLeadsCountInTeamLeaderState
          >(
            builder: (context, state) {
              return Scaffold(
                bottomNavigationBar:
                    widget.showNavBar
                        ? SharedTeamLeaderNavBar(currentIndex: 2)
                        : null,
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
                                      colors: [
                                        Color(0xFF25D366),
                                        Color(0xFF00A884),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(
                                          0xFF25D366,
                                        ).withOpacity(0.4),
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
                                          builder:
                                              (_) =>
                                                  const WhatsAppChatsScreen(),
                                        ),
                                      ).then((_) => _waUnread?.refresh());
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
                                      if (count <= 0) {
                                        return const SizedBox.shrink();
                                      }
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
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color:
                                                isDark
                                                    ? Colors.black
                                                    : Colors.white,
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
                                  colors: [
                                    Color(0xFF003178),
                                    Color(0xFF0D47A1),
                                  ],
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
                                      builder:
                                          (context) => const CreateLeadScreen(),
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
                floatingActionButtonLocation:
                    FloatingActionButtonLocation.endFloat,
                backgroundColor:
                    Theme.of(context).brightness == Brightness.light
                        ? Constants.backgroundlightmode
                        : Constants.backgroundDarkmode,
                appBar: CustomAppBar(
                  title: 'Sales',
                  onBack: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TeamLeaderTabsScreen(),
                      ),
                    );
                  },
                ),
                body: Column(
                  children: [
                    // 🔍 Search Bar
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        _s(16),
                        _s(16),
                        _s(16),
                        _s(8),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color:
                              Theme.of(context).brightness == Brightness.light
                                  ? const Color(0xffE6E8EB)
                                  : const Color(0xff333333),
                          borderRadius: BorderRadius.circular(_s(10)),
                        ),
                        child: TextField(
                          controller: nameController,
                          onChanged: (value) {
                            context
                                .read<GetLeadsCountInTeamLeaderCubit>()
                                .filterSalesByName(value);
                          },
                          style: TextStyle(fontSize: _s(14)),
                          decoration: InputDecoration(
                            hintText: 'Search sales agents by name...',
                            hintStyle: TextStyle(
                              color: const Color(0xff737783),
                              fontSize: _s(14),
                            ),
                            prefixIcon: Icon(
                              Icons.search,
                              color: const Color(0xff737783),
                              size: _s(20),
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: _s(16),
                              vertical: _s(14),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // 📃 List
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          if (state is GetLeadsCountInTeamLeaderLoading) {
                            return _buildShimmerList(context);
                          } else if (state is GetLeadsCountInTeamLeaderLoaded) {
                            final salesList = state.data.data;

                            if (salesList == null || salesList.isEmpty) {
                              return Center(
                                child: Text(
                                  'No sales agents found',
                                  style: TextStyle(
                                    fontSize: _s(14),
                                    color: Colors.grey,
                                  ),
                                ),
                              );
                            }

                            Widget cardAt(int index) {
                              final item = salesList[index];
                              final isMe =
                                  item.salesName?.trim().toLowerCase() ==
                                  currentUserName.trim().toLowerCase();
                              return _buildSalesCard(
                                item.salesName ?? 'No Name',
                                item.totalLeads?.toInt() ?? 0,
                                isMe,
                                context,
                                item.salesID,
                              );
                            }

                            if (_tablet) {
                              return GridView.builder(
                                padding: EdgeInsets.all(_s(16)),
                                gridDelegate: _gridDelegate,
                                itemCount: salesList.length,
                                itemBuilder: (context, index) => cardAt(index),
                              );
                            } else {
                              return ListView.builder(
                                padding: EdgeInsets.symmetric(
                                  horizontal: _s(16),
                                  vertical: _s(8),
                                ),
                                itemCount: salesList.length,
                                itemBuilder:
                                    (context, index) => Padding(
                                      padding: EdgeInsets.only(bottom: _s(12)),
                                      child: cardAt(index),
                                    ),
                              );
                            }
                          } else if (state is GetLeadsCountInTeamLeaderError) {
                            return Center(
                              child: Padding(
                                padding: EdgeInsets.all(_s(16)),
                                child: Text(
                                  "Failed to load sales agents",
                                  style: TextStyle(
                                    fontSize: _s(16),
                                    color:
                                        Theme.of(context).brightness ==
                                                Brightness.light
                                            ? Colors.black87
                                            : Colors.white70,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSalesCard(
    String name,
    int leadsCount,
    bool isMe,
    BuildContext context,
    String? salesId,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // ✅ Avatar initials
    final initials =
        name
            .trim()
            .split(' ')
            .take(2)
            .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
            .join();

    // ملحوظة: مفيش margin تحت الكارت هنا (الـ ListView بيحط Padding، والـ Grid بيستخدم mainAxisSpacing)
    return Container(
      decoration: BoxDecoration(
        color:
            isMe
                ? (isDark
                    ? Constants.maincolor.withOpacity(0.1)
                    : Constants.maincolor.withOpacity(0.05))
                : (isDark ? const Color(0xff1e1e1e) : Colors.white),
        borderRadius: BorderRadius.circular(_s(16)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: _s(8),
            offset: Offset(0, _s(2)),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(_s(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Row: Avatar + Name + Leads ──
            Row(
              children: [
                // Avatar
                Container(
                  width: _s(56),
                  height: _s(56),
                  decoration: BoxDecoration(
                    color: Constants.maincolor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(_s(12)),
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: TextStyle(
                        fontSize: _s(18),
                        fontWeight: FontWeight.bold,
                        color: Constants.maincolor,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: _s(12)),

                // Name + Role
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          text: name,
                          style: TextStyle(
                            fontSize: _s(15),
                            fontWeight: FontWeight.bold,
                            color:
                                isDark ? Colors.white : const Color(0xFF0D1B2A),
                          ),
                          children:
                              isMe
                                  ? [
                                    TextSpan(
                                      text: ' (Me)',
                                      style: TextStyle(
                                        color: Constants.maincolor,
                                        fontSize: _s(13),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ]
                                  : [],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: _s(2)),
                      Text(
                        'Sales',
                        style: TextStyle(
                          fontSize: _s(13),
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),

                // Leads Badge
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: _s(12),
                    vertical: _s(6),
                  ),
                  decoration: BoxDecoration(
                    color:
                        isDark
                            ? Constants.maincolor.withOpacity(0.2)
                            : const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(_s(20)),
                  ),
                  child: Text(
                    '$leadsCount Leads',
                    style: TextStyle(
                      fontSize: _s(13),
                      fontWeight: FontWeight.w600,
                      color: Constants.maincolor,
                    ),
                  ),
                ),
              ],
            ),

            // ── Divider ──
            Padding(
              padding: EdgeInsets.symmetric(vertical: _s(12)),
              child: Divider(
                height: 1,
                color: isDark ? Colors.grey[800] : Colors.grey[100],
              ),
            ),

            // ── View Details ──
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => TeamLeaderAssignScreen(
                          data: false,
                          transferfromdata: true,
                          salesName: salesId,
                        ),
                  ),
                );
              },
              child: Row(
                children: [
                  Text(
                    'View Details',
                    style: TextStyle(
                      fontSize: _s(14),
                      fontWeight: FontWeight.w600,
                      color: const Color(0xff003178),
                    ),
                  ),
                  SizedBox(width: _s(4)),
                  Icon(
                    Icons.chevron_right,
                    size: _s(16),
                    color: Constants.maincolor,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerList(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: _s(16), vertical: _s(8)),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Shimmer.fromColors(
          baseColor: isDark ? Colors.grey[800]! : Colors.grey[200]!,
          highlightColor: isDark ? Colors.grey[700]! : Colors.grey[100]!,
          child: Container(
            margin: EdgeInsets.only(bottom: _s(12)),
            padding: EdgeInsets.all(_s(16)),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(_s(16)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: _s(56),
                      height: _s(56),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(_s(12)),
                      ),
                    ),
                    SizedBox(width: _s(12)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: _s(16),
                            width: double.infinity,
                            color: Colors.white,
                          ),
                          SizedBox(height: _s(6)),
                          Container(
                            height: _s(12),
                            width: _s(80),
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: _s(80),
                      height: _s(32),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(_s(20)),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: _s(12)),
                Container(height: 1, color: Colors.white),
                SizedBox(height: _s(12)),
                Container(height: _s(13), width: _s(100), color: Colors.white),
              ],
            ),
          ),
        );
      },
    );
  }
}
