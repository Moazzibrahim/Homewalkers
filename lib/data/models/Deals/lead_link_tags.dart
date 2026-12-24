// ✅ القسم 3.7: tags على صف الليد
// LeadLinkTags(moreDealsCount: lead.moreDeals.length, linkedReason: lead.linkedReason)

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class LeadLinkTags extends StatelessWidget {
  final int moreDealsCount;
  final String? linkedReason;

  const LeadLinkTags({
    super.key,
    required this.moreDealsCount,
    this.linkedReason,
  });

  Widget _tag(String text, Color color) => Container(
    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
    decoration: BoxDecoration(
      color: color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(10.r),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 11.sp,
        color: color,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final isReferral = linkedReason == 'referral';
    if (moreDealsCount == 0 && !isReferral) return const SizedBox.shrink();

    return Wrap(
      spacing: 6.w,
      children: [
        if (moreDealsCount > 0) _tag("$moreDealsCount deals+", Colors.green),
        if (isReferral) _tag("Referral", Colors.purple),
      ],
    );
  }
}
