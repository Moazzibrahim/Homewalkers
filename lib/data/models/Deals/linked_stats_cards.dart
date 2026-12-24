// ✅ القسم 3.6: كروت "More deals" و "Referrals" في الداشبورد
// LinkedStatsCards(onTap: (linked) { /* افتح الليدز بفلتر linked */ })

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_api_service.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_model.dart';
import 'package:intl/intl.dart';

class LinkedStatsCards extends StatefulWidget {
  /// القيمة: another_deal أو referral
  final ValueChanged<String> onTap;

  const LinkedStatsCards({super.key, required this.onTap});

  @override
  State<LinkedStatsCards> createState() => _LinkedStatsCardsState();
}

class _LinkedStatsCardsState extends State<LinkedStatsCards> {
  late final Future<LinkedStats> _future =
      LinkedLeadsApiService().fetchStats();

  Widget _card(String title, String value, String subtitle, String filter) {
    return Expanded(
      child: Card(
        child: InkWell(
          onTap: () => widget.onTap(filter),
          child: Padding(
            padding: EdgeInsets.all(14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 13.sp)),
                SizedBox(height: 6.h),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 22.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(subtitle, style: TextStyle(fontSize: 11.sp)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LinkedStats>(
      future: _future,
      builder: (context, snapshot) {
        final s = snapshot.data;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _card(
              "More deals",
              s == null ? "-" : "${s.moreDeals}",
              s == null
                  ? ""
                  : "${s.extraDeals} extra • ${NumberFormat.compact().format(s.extraValue)}",
              "another_deal",
            ),
            _card(
              "Referrals",
              s == null ? "-" : "${s.referral}",
              "",
              "referral",
            ),
          ],
        );
      },
    );
  }
}