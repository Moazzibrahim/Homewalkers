// ignore_for_file: deprecated_member_use

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/models/leads_model.dart';
import 'package:homewalkers_app/presentation/screens/manager/tabs_screen_manager.dart';
import 'package:homewalkers_app/presentation/viewModels/Manager/cubit/get_manager_leads_cubit.dart';
import 'package:homewalkers_app/presentation/widgets/custom_app_bar.dart';

class ManagerTeamLeaderScreen extends StatefulWidget {
  const ManagerTeamLeaderScreen({super.key});

  @override
  State<ManagerTeamLeaderScreen> createState() =>
      _ManagerTeamLeaderScreenState();
}

class _ManagerTeamLeaderScreenState extends State<ManagerTeamLeaderScreen> {
  String? selectedTeamLeaderName;
  Map<String, List<LeadData>> groupedLeads = {};

  bool _tablet = false;
  bool _landscape = false;
  double _scale = 1.0;
  double _s(double v) => v * _scale;

  @override
  void initState() {
    super.initState();
    context.read<GetManagerLeadsCubit>().getManagerDashboardCounts();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    _tablet = mq.size.shortestSide >= 600;
    _landscape = mq.orientation == Orientation.landscape;
    _scale = _tablet ? 1.15 : 1.0;

    final isLight = Theme.of(context).brightness == Brightness.light;

    final maxWidth = _tablet ? (_landscape ? 1200.0 : 760.0) : double.infinity;
    final hPad = _tablet ? 24.0 : 16.0;

    return Scaffold(
      backgroundColor:
          isLight ? const Color(0xffF4F6F8) : Constants.backgroundDarkmode,
      appBar: CustomAppBar(
        title: "Team Leaders",
        onBack: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => TabsScreenManager()),
          );
        },
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 12),
              child: BlocBuilder<GetManagerLeadsCubit, GetManagerLeadsState>(
                builder: (context, state) {
                  if (state is GetManagerDashboardSuccess) {
                    return _buildSuccess(isLight);
                  } else if (state is GetManagerLeadsLoading) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (state is GetManagerLeadsFailure) {
                    return Center(child: Text(state.message));
                  }
                  return const Center(child: Text("No data available."));
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Success layout ────────────────────────────────────────────────────────

  Widget _buildSuccess(bool isLight) {
    final dashboard = context.read<GetManagerLeadsCubit>().dashboardDataS;
    final teamLeaders = dashboard?.data?.teamLeaders ?? [];

    if (teamLeaders.isEmpty) {
      return const Center(child: Text("No Team Leaders."));
    }

    selectedTeamLeaderName ??= teamLeaders.first.teamLeaderInfo?.name;

    final selectedLeader = teamLeaders.firstWhere(
      (leader) => leader.teamLeaderInfo?.name == selectedTeamLeaderName,
      orElse: () => teamLeaders.first,
    );
    final salesList = selectedLeader.sales ?? [];

    final leaderPane = _leaderPane(isLight, teamLeaders, selectedLeader);

    // ✅ تابلت landscape: لوحتين جنب بعض
    if (_tablet && _landscape) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 400, child: SingleChildScrollView(child: leaderPane)),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _salesHeader(isLight, salesList.length),
                const SizedBox(height: 12),
                Expanded(child: _salesList(isLight, salesList)),
              ],
            ),
          ),
        ],
      );
    }

    // ✅ موبايل landscape: الشاشة كلها تتسكرول (مفيش Expanded عشان الارتفاع صغير)
    if (_landscape) {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            leaderPane,
            const SizedBox(height: 20),
            _salesHeader(isLight, salesList.length),
            const SizedBox(height: 12),
            _salesList(isLight, salesList, shrink: true),
          ],
        ),
      );
    }

    // ✅ portrait (موبايل + تابلت)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        leaderPane,
        const SizedBox(height: 20),
        _salesHeader(isLight, salesList.length),
        const SizedBox(height: 12),
        Expanded(child: _salesList(isLight, salesList)),
      ],
    );
  }

  // ── Left pane: subtitle + dropdown + leader card ─────────────────────────

  Widget _leaderPane(bool isLight, List<dynamic> teamLeaders, dynamic leader) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Manage and oversee your executive team leaders and their respective sales associates.",
          style: TextStyle(
            color: const Color(0xff7F8689),
            fontSize: _s(13),
            fontWeight: FontWeight.w400,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          "SELECT LEADER",
          style: TextStyle(
            color: const Color(0xff7F8689),
            fontSize: _s(11),
            fontWeight: FontWeight.w600,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 8),

        // Dropdown
        Container(
          decoration: BoxDecoration(
            color: isLight ? Colors.white : const Color(0xff1E1E1E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color:
                  isLight ? const Color(0xffE0E0E0) : const Color(0xff333333),
              width: 1,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selectedTeamLeaderName,
              isExpanded: true,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              borderRadius: BorderRadius.circular(12),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Constants.maincolor,
                size: _s(26),
              ),
              style: TextStyle(
                color: isLight ? Colors.black87 : Colors.white,
                fontSize: _s(15),
                fontWeight: FontWeight.w500,
              ),
              items:
                  teamLeaders.map<DropdownMenuItem<String>>((l) {
                    return DropdownMenuItem<String>(
                      value: l.teamLeaderInfo?.name,
                      child: Text(
                        l.teamLeaderInfo?.name ?? '',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
              onChanged: (value) {
                setState(() => selectedTeamLeaderName = value);
              },
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Team Leader Info Card
        Container(
          padding: EdgeInsets.all(_s(16)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: isLight ? Colors.white : const Color(0xff1E1E1E),
            boxShadow:
                isLight
                    ? [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ]
                    : [],
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                Container(
                  width: 4,
                  decoration: BoxDecoration(
                    color: Constants.maincolor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 14),
                CircleAvatar(
                  radius: _s(26),
                  backgroundColor: const Color(0xffEAEEF5),
                  child: Icon(
                    Icons.person,
                    color: const Color(0xff8A9BB5),
                    size: _s(28),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        leader.teamLeaderInfo?.name ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: _s(16),
                          color: isLight ? Colors.black87 : Colors.white,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xffEAEEF5),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          "TEAM LEADER",
                          style: TextStyle(
                            color: Constants.maincolor,
                            fontSize: _s(10),
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        leader.teamLeaderInfo?.email ?? 'No email',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: const Color(0xff7F8689),
                          fontSize: _s(12),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Sales header ──────────────────────────────────────────────────────────

  Widget _salesHeader(bool isLight, int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          "Your Sales",
          style: TextStyle(
            fontSize: _s(18),
            fontWeight: FontWeight.w700,
            color: isLight ? Colors.black87 : Colors.white,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Constants.maincolor.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            "$count Members",
            style: TextStyle(
              color: Constants.maincolor,
              fontSize: _s(12),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ── Sales list / grid ─────────────────────────────────────────────────────

  Widget _salesList(
    bool isLight,
    List<dynamic> salesList, {
    bool shrink = false,
  }) {
    final physics = shrink ? const NeverScrollableScrollPhysics() : null;

    // تابلت: عمودين | موبايل: عمود واحد
    if (_tablet) {
      return GridView.builder(
        shrinkWrap: shrink,
        physics: physics,
        itemCount: salesList.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: _s(68),
        ),
        itemBuilder: (_, i) => _salesTile(isLight, salesList[i]),
      );
    }

    return ListView.separated(
      shrinkWrap: shrink,
      physics: physics,
      itemCount: salesList.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _salesTile(isLight, salesList[i]),
    );
  }

  Widget _salesTile(bool isLight, dynamic sales) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: isLight ? Colors.white : const Color(0xff1E1E1E),
        boxShadow:
            isLight
                ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
                : [],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: _s(20),
            backgroundColor: const Color(0xffEAEEF5),
            child: Icon(
              Icons.person,
              color: const Color(0xff8A9BB5),
              size: _s(22),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sales.name ?? "Unknown Sales",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: _s(14),
                    fontWeight: FontWeight.w600,
                    color: isLight ? Colors.black87 : Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "Sales Executive",
                  style: TextStyle(
                    fontSize: _s(12),
                    color: const Color(0xff7F8689),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right,
            color: const Color(0xffB0BEC5),
            size: _s(22),
          ),
        ],
      ),
    );
  }
}
