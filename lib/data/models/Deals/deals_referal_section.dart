// ✅ القسم 3: قسم "Deals & referrals" في تفاصيل الليد
// الاستخدام: DealsReferralsSection(leadId: widget.leedId)

// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/models/Deals/deal_form_sheet.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_cubit.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_model.dart';
import 'package:intl/intl.dart';

class DealsReferralsSection extends StatelessWidget {
  final String leadId;

  /// بيتنده بعد إضافة/مسح (لو الشاشة محتاجة تعمل refresh)
  final VoidCallback? onChanged;

  const DealsReferralsSection({
    super.key,
    required this.leadId,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LinkedLeadsCubit(leadId)..load(),
      child: BlocBuilder<LinkedLeadsCubit, LinkedLeadsState>(
        builder: (context, state) {
          if (state is! LinkedLeadsLoaded) return const SizedBox.shrink();

          final data = state.data;
          final hasContent =
              data.deals.any((d) => !d.main || d.unitPrice > 0) ||
              data.parent != null ||
              data.linked.isNotEmpty;
          if (!hasContent) return const SizedBox.shrink();

          final isDark = Theme.of(context).brightness == Brightness.dark;
          final color =
              isDark ? Constants.mainDarkmodecolor : Constants.maincolor;

          return Container(
            width: double.infinity,
            margin: EdgeInsets.only(bottom: 16.h), // المسافة بتختفي مع القسم
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E2E) : Colors.white,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.handshake, color: color, size: 20.sp),
                    SizedBox(width: 8.w),
                    Text(
                      "Deals & referrals",
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                ..._content(context, data, color),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    LinkedLeadsData data,
    Color color,
  ) {
    final money = NumberFormat('#,##0.##');
    // الليد من غير صفقة: الصفقة الأساسية بتبقى فاضية فمابنعرضهاش
    final deals = data.deals.where((d) => !d.main || d.unitPrice > 0).toList();

    return [
      if (deals.isEmpty) const Text("No deals yet"),
      for (final d in deals)
        _box(
          color,
          title:
              "${d.main ? 'Main deal' : 'Extra deal'} • ${d.unitNumber.isEmpty ? '-' : d.unitNumber}",
          lines: [
            "Price: ${money.format(d.unitPrice)}",
            "Commission: ${money.format(d.commissionMoney)} (${d.commissionRatio}%)",
            "Cashback: ${money.format(d.cashbackMoney)} (${d.cashbackRatio}%)",
            if (d.project.isNotEmpty) "Project: ${d.project}",
            if (d.date != null)
              "Date: ${DateFormat('dd/MM/yyyy').format(d.date!.toLocal())}",
            if (d.note.isNotEmpty) "Note: ${d.note}",
            if (d.addedBy.isNotEmpty) "Added by: ${d.addedBy}",
          ],
          trailing:
              data.canRemove && !d.main
                  ? IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _confirmRemove(context, d),
                  )
                  : null,
        ),
      if (data.totals.count > 1)
        Padding(
          padding: EdgeInsets.only(bottom: 8.h),
          child: Text(
            "Total (${data.totals.count}): ${money.format(data.totals.unitPrice)}"
            " • Commission ${money.format(data.totals.commissionMoney)}"
            " • Cashback ${money.format(data.totals.cashbackMoney)}",
            style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
          ),
        ),
      if (data.parent != null) _leadBox(color, "Referred by", data.parent!),
      for (final l in data.linked)
        _leadBox(
          color,
          l.reason == 'referral' ? "Referral" : "Another deal",
          l,
        ),
      if (data.canAdd)
        Row(
          children: [
            for (final isReferral in [false, true]) ...[
              if (isReferral) SizedBox(width: 8.w),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 10.h,
                    ),
                  ),
                  onPressed: () => _openForm(context, isReferral: isReferral),
                  icon: Icon(
                    isReferral ? Icons.person_add : Icons.add,
                    size: 18.sp,
                  ),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      isReferral ? "Add referral" : "Add another deal",
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
    ];
  }

  Widget _leadBox(Color color, String label, LinkedLead l) => _box(
    color,
    title: "$label • ${l.name}",
    lines: [
      l.phone,
      "Stage: ${l.stage}",
      if (l.sales.isNotEmpty) "Sales: ${l.sales}",
      if (l.project.isNotEmpty) "Project: ${l.project}",
      if (l.isDeal) "Price: ${NumberFormat('#,##0.##').format(l.unitPrice)}",
    ],
  );

  Widget _box(
    Color color, {
    required String title,
    required List<String> lines,
    Widget? trailing,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        border: Border.all(color: color.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4.h),
                for (final line in lines)
                  Text(line, style: TextStyle(fontSize: 12.sp)),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Future<void> _openForm(
    BuildContext context, {
    required bool isReferral,
  }) async {
    final cubit = context.read<LinkedLeadsCubit>();
    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled)
                ? Constants.maincolor.withOpacity(0.5)
                : Constants.maincolor,
      ),
      foregroundColor: const WidgetStatePropertyAll(Colors.white),
    );

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true, // عشان الشيت ما يدخلش تحت النوتش من فوق
      builder:
          (sheetContext) => Theme(
            data: Theme.of(sheetContext).copyWith(
              elevatedButtonTheme: ElevatedButtonThemeData(style: style),
              filledButtonTheme: FilledButtonThemeData(style: style),
            ),
            child: SafeArea(
              top: false, // يحمي الزرار من تحت
              child: DealFormSheet(cubit: cubit, isReferral: isReferral),
            ),
          ),
    );
    if (saved == true) onChanged?.call();
  }

  Future<void> _confirmRemove(BuildContext context, Deal deal) async {
    final cubit = context.read<LinkedLeadsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text("Remove deal?"),
            content: Text("Unit ${deal.unitNumber}"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text("Remove"),
              ),
            ],
          ),
    );
    if (ok != true) return;

    final error = await cubit.removeDeal(deal.id);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    } else {
      onChanged?.call();
    }
  }
}
