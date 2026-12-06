// lib/presentation/analytics_dashboard.dart
// ignore_for_file: deprecated_member_use, unused_element, unused_element_parameter
//
// Analytics Dashboard UI (Admin / Manager only)
// - ألوان وستايل متوافق مع Constants وباقي شاشات الأدمن (light / dark)
// - بحث بالاسم في فلتر السيلز (Bottom sheet) + بحث في Sales Board
// - الضغط على ليد (Oldest idle leads) بيفتح شاشة الليدز مبحوثة بالتليفون (_openLeads)
// - آخر Sectionين (Stage delay / Sales board): أول 5 بس + زرار View more
// - مفيش أي domain ثابت: كل الطلبات بتتبني على Constants.baseUrl وقت التنفيذ

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/core/utils/permissions.dart';
import 'package:homewalkers_app/data/data_sources/Admin_with_pagination/fetch_data_with_pagination.dart';
import 'package:homewalkers_app/data/data_sources/Data/crm_client_api.dart';
import 'package:homewalkers_app/data/data_sources/dashboard_analytics_api.dart';
import 'package:homewalkers_app/presentation/screens/Admin/admin_leads_screen.dart';
import 'package:homewalkers_app/presentation/screens/lead_insights.dart';
import 'package:homewalkers_app/presentation/viewModels/All_leads_with_pagination/cubit/all_leads_cubit_with_pagination_cubit.dart';
import 'package:homewalkers_app/presentation/widgets/custom_app_bar.dart';

// ───────────────────────── Theme helpers ─────────────────────────
// ألوان الحالات (نفس اللي في الـ Admin dashboard)
const _green = Color(0xFF16A34A);
const _red = Color(0xFFDC2626);
const _amber = Color(0xFFF59E0B);

bool _isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

// اللون الأساسي: Constants.maincolor في الـ light، ودرجة أفتح في الـ dark عشان يبان على الخلفية الغامقة
Color _accent(bool d) => d ? const Color(0xFF6FA0FF) : Constants.maincolor;
Color _cardColor(bool d) => d ? const Color(0xff1e1e1e) : Colors.white;
Color _textColor(bool d) => d ? Colors.white : const Color(0xFF1a2f5e);
Color _subColor(bool d) => d ? Colors.white54 : Colors.blueGrey;

BoxDecoration _cardDeco(bool dark) => BoxDecoration(
  color: _cardColor(dark),
  borderRadius: BorderRadius.circular(18.r),
  boxShadow: [
    BoxShadow(
      color: Colors.black.withOpacity(dark ? 0.2 : 0.05),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ],
);

String _pct(num a, num b) => b == 0 ? '0' : _n(a * 100 / b);

String _d(DateTime? d) =>
    d == null
        ? '—'
        : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _rangeLabel(DateTime? f, DateTime? t) =>
    (f == null || t == null)
        ? 'Last 30 days (default)'
        : '${_d(f)}  →  ${_d(t)}';

Future<DateTimeRange?> _pickDateRange(
  BuildContext context,
  DateTime? from,
  DateTime? to,
) {
  final now = DateTime.now();
  return showDateRangePicker(
    context: context,
    firstDate: DateTime(now.year - 2),
    lastDate: now,
    initialDateRange:
        from != null && to != null
            ? DateTimeRange(start: from, end: to)
            : DateTimeRange(
              start: now.subtract(const Duration(days: 29)),
              end: now,
            ),
  );
}

/// فلتر تاريخ صغير يتحط جوه أي كارت: اختيار فترة + 7d/30d/90d + زرار مسح (اختياري)
class _RangeBar extends StatelessWidget {
  final String label;
  final DateTime? from, to;
  final void Function(DateTime from, DateTime to) onChanged;
  final VoidCallback? onReset; // لو null مش بيظهر زرار ✕
  const _RangeBar({
    required this.label,
    required this.onChanged,
    this.from,
    this.to,
    this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final acc = _accent(dark);

    Widget preset(String t, int days) => Padding(
      padding: EdgeInsets.only(right: 6.w),
      child: ActionChip(
        label: Text(t, style: TextStyle(fontSize: 11.sp)),
        visualDensity: VisualDensity.compact,
        backgroundColor: _cardColor(dark),
        side: BorderSide(color: acc.withOpacity(0.3)),
        onPressed: () {
          final now = DateTime.now();
          onChanged(now.subtract(Duration(days: days - 1)), now);
        },
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(12.r),
          onTap: () async {
            final p = await _pickDateRange(context, from, to);
            if (p != null) onChanged(p.start, p.end);
          },
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            decoration: BoxDecoration(
              border: Border.all(color: acc.withOpacity(0.3)),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Row(
              children: [
                Icon(Icons.date_range, size: 16.sp, color: acc),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      color: _textColor(dark),
                    ),
                  ),
                ),
                if (onReset != null)
                  GestureDetector(
                    onTap: onReset,
                    child: Icon(Icons.close, size: 16.sp, color: acc),
                  ),
              ],
            ),
          ),
        ),
        SizedBox(height: 6.h),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [preset('7d', 7), preset('30d', 30), preset('90d', 90)],
          ),
        ),
      ],
    );
  }
}

String _n(num v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

// ───────────────────────── Navigation helpers ─────────────────────────

/// يفتح صفحة الليدز بالفلاتر المطلوبة
void _openLeads(
  BuildContext context, {
  String? stageId,
  String? stageName,
  List<String>? salesIds,
  List<String>? channelIds,
  List<String>? projectIds,
  List<String>? campaignIds,
  DashRange? range,
  String? search,
  int? count,
}) {
  DateTime? from, to;
  if (range != null) {
    from = DateTime.tryParse(range.from);
    to = DateTime.tryParse(range.to);
  }
  Navigator.push(
    context,
    MaterialPageRoute(
      builder:
          (_) => BlocProvider(
            create:
                (_) => AllLeadsCubitWithPagination(LeadsApiServiceWithQuery()),
            child: AdminLeadsScreen(
              data: false,
              transferefromdata: true,
              showNavBar: false,
              stageId: stageId,
              stageName: stageName,
              salesIdss: salesIds,
              channelIds: channelIds,
              projectIds: projectIds,
              campaignIds: campaignIds,
              creationFrom: from,
              creationTo: to,
              initialSearch: search,
              leadsCount: count,
            ),
          ),
    ),
  );
}

// ───────────────────────── Screen ─────────────────────────

class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  State<AnalyticsDashboardScreen> createState() =>
      _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen> {
  late final Future<AppPermissions> _perm = AppPermissions.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppPermissions>(
      future: _perm,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final p = snap.data!;

        // Admin / Manager → الداشبورد كامل
        // (الـ cubit بيتعمل هنا بس، عشان overview و sales-board هيرجعوا 403 لغيرهم)
        if (p.canSeeAnalytics) {
          return BlocProvider(
            create: (_) => DashboardCubit()..load(),
            child: const _Body(),
          );
        }

        // Marketer → كارت Response speed بس
        if (p.canSeeResponseReport) return const _ResponseOnlyScreen();

        // Team Leader / Sales / غير معروف
        return const _NoAccessScreen();
      },
    );
  }
}

class _ResponseOnlyScreen extends StatelessWidget {
  const _ResponseOnlyScreen();

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    return Scaffold(
      backgroundColor:
          dark ? Constants.backgroundDarkmode : Constants.backgroundlightmode,
      appBar: CustomAppBar(
        title: 'Response speed',
        onBack: () => Navigator.pop(context),
      ),
      // salesRows فاضية → زرار فلتر السيلز مش بيظهر (قايمة السيلز جاية من sales-board وهو للأدمن/المانجر بس)
      body: ListView(
        padding: EdgeInsets.all(14.r),
        children: const [_ResponseSpeedCard()],
      ),
    );
  }
}

class _NoAccessScreen extends StatelessWidget {
  const _NoAccessScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'Analytics',
        onBack: () => Navigator.pop(context),
      ),
      body: const Center(child: Text("You don't have access to this page")),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    return Scaffold(
      backgroundColor:
          dark ? Constants.backgroundDarkmode : Constants.backgroundlightmode,
      appBar: CustomAppBar(
        title: 'Analytics',
        onBack: () => Navigator.pop(context),
      ),
      body: BlocBuilder<DashboardCubit, DashboardState>(
        builder: (context, st) {
          final cubit = context.read<DashboardCubit>();
          final ov = st.overview;

          // أول تحميل / خطأ
          if (ov == null) {
            if (st.status == LoadStatus.failure) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(24.r),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline, color: _red, size: 40.sp),
                      SizedBox(height: 8.h),
                      Text(
                        st.error ?? 'Could not load',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _red),
                      ),
                      SizedBox(height: 8.h),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Constants.maincolor,
                        ),
                        onPressed: cubit.load,
                        child: const Text(
                          'Retry',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            color: Constants.maincolor,
            onRefresh: cubit.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              cacheExtent: 800, // يبني العناصر قبل ما توصلها بشوية
              padding: EdgeInsets.all(14.r),
              children: [
                _Filters(st: st),
                if (st.status == LoadStatus.loading)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: LinearProgressIndicator(
                      minHeight: 2,
                      color: _accent(dark),
                    ),
                  ),
                SizedBox(height: 14.h),
                _KpiSections(
                  k: ov.kpis,
                  range: ov.range,
                  stages: ov.byStage,
                  delay: ov.delay.totals,
                ),
                SizedBox(height: 4.h),
                _Card(
                  title: 'NEW LEADS TREND',
                  icon: Icons.show_chart_rounded,
                  trailing: const _Legend(),
                  child: _Trend(ov.trend),
                ),
                _Card(
                  title: 'LEADS BY STAGE',
                  icon: Icons.layers_outlined,
                  child: _StageBars(ov.byStage),
                ),
                _Card(
                  title: 'DISTRIBUTION',
                  icon: Icons.pie_chart_outline_rounded,
                  child: _Distribution(ov: ov),
                ),
                _Card(
                  title: 'LEAD ARRIVAL HEATMAP',
                  icon: Icons.grid_view_rounded,
                  child: _Heat(ov.heat),
                ),
                _DelayCard(st: st),
                _ResponseSpeedCard(
                  from: st.from,
                  to: st.to,
                  salesRows: st.board?.rows ?? const [],
                ),
                _SalesBoardCard(
                  board: st.board,
                  from: st.from,
                  to: st.to,
                  threshold: st.threshold,
                ),
                SizedBox(height: 24.h),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ───────────────────────── Filters ─────────────────────────

class _Filters extends StatelessWidget {
  final DashboardState st;
  const _Filters({required this.st});

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final acc = _accent(dark);
    final cubit = context.read<DashboardCubit>();
    final r = st.overview?.range;
    final label = r == null ? '' : '${r.from}  →  ${r.to}';

    // اختصارات سريعة للفترة
    Widget preset(String t, int days) => Padding(
      padding: EdgeInsets.only(right: 6.w),
      child: ActionChip(
        label: Text(t, style: TextStyle(fontSize: 12.sp)),
        backgroundColor: _cardColor(dark),
        side: BorderSide(color: acc.withOpacity(0.3)),
        onPressed: () {
          final now = DateTime.now();
          cubit.setRange(now.subtract(Duration(days: days - 1)), now);
        },
      ),
    );

    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: _cardDeco(dark),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12.r),
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(now.year - 2),
                lastDate: now,
                initialDateRange:
                    st.from != null && st.to != null
                        ? DateTimeRange(start: st.from!, end: st.to!)
                        : DateTimeRange(
                          start: now.subtract(const Duration(days: 29)),
                          end: now,
                        ),
              );
              if (picked != null) cubit.setRange(picked.start, picked.end);
            },
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              decoration: BoxDecoration(
                border: Border.all(color: acc.withOpacity(0.3)),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                children: [
                  Icon(Icons.date_range, size: 18.sp, color: acc),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: _textColor(dark),
                      ),
                    ),
                  ),
                  if (r != null)
                    Text(
                      '${r.days}d',
                      style: TextStyle(fontSize: 12.sp, color: Colors.grey),
                    ),
                ],
              ),
            ),
          ),
          if (r != null && r.prevFrom.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: 6.h, left: 4.w),
              child: Text(
                'Compared with ${r.prevFrom}  →  ${r.prevTo}',
                style: TextStyle(fontSize: 10.5.sp, color: Colors.grey),
              ),
            ),
          SizedBox(height: 8.h),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [preset('7d', 7), preset('30d', 30), preset('90d', 90)],
            ),
          ),
          // Divider(height: 18.h, color: Colors.grey.withOpacity(0.2)),
          // Row(
          //   children: [
          //     Text(
          //       'Delayed after',
          //       style: TextStyle(fontSize: 12.sp, color: _subColor(dark)),
          //     ),
          //     SizedBox(width: 8.w),
          //     ...[1, 3, 7, 14].map(
          //       (d) => Padding(
          //         padding: EdgeInsets.only(right: 6.w),
          //         child: ChoiceChip(
          //           label: Text('${d}d', style: TextStyle(fontSize: 12.sp)),
          //           selected: st.threshold == d,
          //           selectedColor: acc.withOpacity(0.18),
          //           onSelected: (_) => cubit.setThreshold(d),
          //         ),
          //       ),
          //     ),
          //   ],
          // ),
        ],
      ),
    );
  }
}

// ───────────────────────── KPIs ─────────────────────────

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 8.h, top: 2.h),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 12.sp,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
        color: _subColor(_isDark(context)),
      ),
    ),
  );
}

class _KpiSections extends StatelessWidget {
  final DashKpis k;
  final DashRange range;
  final List<StageCount> stages;
  final DelayTotals delay;
  const _KpiSections({
    required this.k,
    required this.range,
    required this.stages,
    required this.delay,
  });
  // ... _doneStage و _grid زي ما هم

  // ستيج Done Deal (بالاسم) عشان نفلتر بيه
  StageCount? get _doneStage {
    for (final s in stages) {
      if (s.name.trim().toLowerCase() == 'done deal') return s;
    }
    return null;
  }

  Widget _grid(List<Widget> items) => GridView.count(
    crossAxisCount: 2,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    crossAxisSpacing: 10.w,
    mainAxisSpacing: 10.h,
    childAspectRatio: 1.45,
    children: items,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── الأداء العام
        const _SectionTitle('PERFORMANCE'),
        _grid([
          _Kpi(
            'NEW LEADS',
            _n(k.newLeads.cur),
            Icons.person_add_alt_1,
            sub: 'prev ${_n(k.newLeads.prev)}',
            change: k.newLeads.change,
            onTap:
                () => _openLeads(
                  context,
                  range: range,
                  count: k.newLeads.cur.toInt(),
                ),
          ),
          _Kpi(
            'DONE DEALS',
            _n(k.doneDeals.cur),
            Icons.celebration,
            sub: 'prev ${_n(k.doneDeals.prev)}',
            change: k.doneDeals.change,
            color: _green,
            // ✅ لو فيه Done Deals يفتح الليدز في ستيج Done Deal
            onTap:
                _doneStage != null && k.doneDeals.cur > 0
                    ? () => _openLeads(
                      context,
                      stageId: _doneStage!.id,
                      stageName: _doneStage!.name,
                      count: _doneStage!.count,
                    )
                    : null,
          ),
          _Kpi(
            'CONVERSION',
            '${_n(k.conversion.cur)}%',
            Icons.trending_up,
            sub: 'prev ${_n(k.conversion.prev)}%',
          ),
          _Kpi(
            'COMMENTS',
            _n(k.comments.cur),
            Icons.comment_outlined,
            change: k.comments.change,
            sub: '${k.leadsTouched} touched · prev ${_n(k.comments.prev)}',
          ),
        ]),
        SizedBox(height: 14.h),
        // ── اللي محتاج متابعة
        const _SectionTitle('NEEDS ATTENTION'),
        _grid([
          _Kpi(
            'DELAYED',
            _n(k.delayed),
            Icons.warning_amber_rounded,
            color: _red,
            sub: '${_n(k.delayedPct)}% · > ${k.threshold}d',
          ),
          _Kpi(
            'NO COMMENT',
            _n(k.noComment),
            Icons.speaker_notes_off_outlined,
            color: _amber,
          ),
          _Kpi('AVG DAYS IN STAGE', _n(k.avgDaysInStage), Icons.timelapse),
          _Kpi(
            'TOTAL LEADS',
            _n(k.total),
            Icons.group_rounded,
            sub: '${k.assigned} assigned · ${k.unassigned} unassigned',
            onTap: () => _openLeads(context, count: k.total),
          ),
        ]),
        const _SectionTitle('PIPELINE HEALTH'),
        _grid([
          _Kpi(
            'AVG IDLE',
            '${_n(delay.avgIdle)}d',
            Icons.hourglass_empty_rounded,
            sub: 'since last activity',
          ),
          _Kpi(
            'MEDIAN IN STAGE',
            '${_n(delay.medianDays)}d',
            Icons.timelapse,
            sub: 'avg ${_n(delay.avgDays)}d',
          ),
          _Kpi(
            'ASSIGNED',
            '${_pct(k.assigned, k.total)}%',
            Icons.assignment_ind_outlined,
            color: _green,
            sub: '${k.assigned}/${k.total}',
          ),
          _Kpi(
            'COMMENTED',
            '${_pct(k.total - k.noComment, k.total)}%',
            Icons.mark_chat_read_outlined,
            sub: 'leads with ≥1 comment',
          ),
        ]),
        SizedBox(height: 14.h),
      ],
    );
  }
}

class _Kpi extends StatelessWidget {
  final String title, value;
  final IconData icon;
  final double? change;
  final String? sub;
  final Color? color;
  final VoidCallback? onTap;
  const _Kpi(
    this.title,
    this.value,
    this.icon, {
    this.change,
    this.sub,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final c = color ?? _accent(dark);
    return Container(
      decoration: _cardDeco(dark),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18.r),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(12.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(5.r),
                      decoration: BoxDecoration(
                        color: c.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Icon(icon, size: 16.sp, color: c),
                    ),
                    SizedBox(width: 6.w),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5.sp,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: _subColor(dark),
                        ),
                      ),
                    ),
                    if (onTap != null)
                      Icon(
                        Icons.chevron_right,
                        size: 16.sp,
                        color: Colors.grey,
                      ),
                  ],
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 22.sp,
                        fontWeight: FontWeight.w800,
                        color: _textColor(dark),
                      ),
                    ),
                    SizedBox(width: 6.w),
                    if (change != null) _ChangePill(change!),
                  ],
                ),
                Text(
                  sub ?? ' ',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.sp, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChangePill extends StatelessWidget {
  final double v;
  const _ChangePill(this.v);

  @override
  Widget build(BuildContext context) {
    final up = v >= 0;
    final c = up ? _green : _red;
    return Container(
      margin: EdgeInsets.only(bottom: 4.h),
      padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.h),
      decoration: BoxDecoration(
        color: c.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6.r),
      ),
      child: Text(
        '${up ? '▲' : '▼'} ${v.abs().toStringAsFixed(1)}%',
        style: TextStyle(
          fontSize: 9.5.sp,
          fontWeight: FontWeight.w700,
          color: c,
        ),
      ),
    );
  }
}

// ───────────────────────── Trend chart ─────────────────────────

class _Legend extends StatelessWidget {
  const _Legend();

  Widget _dot(Color c, String t) => Row(
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      ),
      const SizedBox(width: 4),
      Text(t, style: const TextStyle(fontSize: 10, color: Colors.grey)),
    ],
  );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _dot(_accent(_isDark(context)), 'Current'),
      const SizedBox(width: 10),
      _dot(Colors.grey, 'Previous'),
    ],
  );
}

class _Trend extends StatelessWidget {
  final List<TrendDay> data;
  const _Trend(this.data);

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    if (data.length < 2) return const _Empty();
    return Column(
      children: [
        SizedBox(
          height: 150.h,
          child: CustomPaint(
            size: Size.infinite,
            painter: _TrendPainter(
              data,
              dark ? Colors.white54 : Colors.grey.shade400,
              _accent(dark),
            ),
          ),
        ),
        SizedBox(height: 4.h),
        // أول وآخر يوم تحت الرسم
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              data.first.day,
              style: TextStyle(fontSize: 9.sp, color: Colors.grey),
            ),
            Text(
              data.last.day,
              style: TextStyle(fontSize: 9.sp, color: Colors.grey),
            ),
          ],
        ),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  final List<TrendDay> data;
  final Color gridColor, lineColor;
  _TrendPainter(this.data, this.gridColor, this.lineColor);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    final maxV = math.max(
      1,
      data.map((e) => math.max(e.cur, e.prev)).reduce(math.max),
    );
    final dx = size.width / (data.length - 1);

    final grid =
        Paint()
          ..color = gridColor.withOpacity(0.25)
          ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    Path line(int Function(TrendDay) f) {
      final p = Path();
      for (var i = 0; i < data.length; i++) {
        final x = dx * i;
        final y = size.height - (f(data[i]) / maxV) * size.height;
        i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
      }
      return p;
    }

    canvas.drawPath(
      line((e) => e.prev),
      Paint()
        ..color = Colors.grey.withOpacity(0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final cur = line((e) => e.cur);
    final fill =
        Path.from(cur)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
    canvas.drawPath(fill, Paint()..color = lineColor.withOpacity(0.10));
    canvas.drawPath(
      cur,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: _n(maxV),
        style: const TextStyle(fontSize: 9, color: Colors.grey),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, const Offset(2, 2));
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) =>
      old.data != data || old.lineColor != lineColor;
}

// ───────────────────────── Stage bars ─────────────────────────

class _StageBars extends StatefulWidget {
  final List<StageCount> stages;
  const _StageBars(this.stages);

  @override
  State<_StageBars> createState() => _StageBarsState();
}

class _StageBarsState extends State<_StageBars> {
  static const _limit = 5;
  bool showAll = false;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final stages = widget.stages;
    if (stages.isEmpty) return const _Empty();

    final maxC = stages.map((e) => e.count).reduce(math.max);
    final visible = showAll ? stages : stages.take(_limit).toList();

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.topCenter,
      child: Column(
        children: [
          ...visible.map(
            (s) => InkWell(
              borderRadius: BorderRadius.circular(8.r),
              onTap:
                  () => _openLeads(
                    context,
                    stageId: s.id,
                    stageName: s.name,
                    count: s.count,
                  ),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 6.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.name,
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: _textColor(dark),
                            ),
                          ),
                        ),
                        Text(
                          '${s.count}  ·  ${_n(s.pct)}%',
                          style: TextStyle(fontSize: 12.sp, color: Colors.grey),
                        ),
                        Icon(
                          Icons.chevron_right,
                          size: 16.sp,
                          color: Colors.grey,
                        ),
                      ],
                    ),
                    SizedBox(height: 4.h),
                    _Bar(value: maxC == 0 ? 0 : s.count / maxC),
                    SizedBox(height: 2.h),
                    Text(
                      '${s.enteredInRange} entered · ${s.delayed} delayed · avg ${_n(s.avgDays)}d',
                      style: TextStyle(fontSize: 10.sp, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (stages.length > _limit)
            _ViewMore(
              expanded: showAll,
              remaining: stages.length - _limit,
              onTap: () => setState(() => showAll = !showAll),
            ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double value;
  final Color? color;
  const _Bar({required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? _accent(_isDark(context));
    final radius = BorderRadius.circular(4.r);
    return Container(
      height: 6.h,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.15),
        borderRadius: radius,
      ),
      child: FractionallySizedBox(
        widthFactor: value.isNaN ? 0 : value.clamp(0.0, 1.0),
        heightFactor: 1, // ← ده الناقص
        child: DecoratedBox(
          decoration: BoxDecoration(color: c, borderRadius: radius),
        ),
      ),
    );
  }
}

// ───────────────────────── Distribution ─────────────────────────

class _Distribution extends StatefulWidget {
  final DashOverview ov;
  const _Distribution({required this.ov});

  @override
  State<_Distribution> createState() => _DistributionState();
}

class _DistributionState extends State<_Distribution> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final acc = _accent(dark);
    final ov = widget.ov;
    final tabs = <String, List<NameCount>>{
      'Channel': ov.byChannel,
      'Project': ov.byProject,
      'Campaign': ov.byCampaign,
      'Type': ov.byType,
    };
    final keys = tabs.keys.toList();
    final items = tabs[keys[tab]]!;
    final maxN = items.isEmpty ? 1 : items.map((e) => e.n).reduce(math.max);
    final totalN = items.fold<int>(0, (a, e) => a + e.n);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6.w,
          children: List.generate(
            keys.length,
            (i) => ChoiceChip(
              label: Text(keys[i], style: TextStyle(fontSize: 12.sp)),
              selected: tab == i,
              selectedColor: acc.withOpacity(0.18),
              onSelected: (_) => setState(() => tab = i),
            ),
          ),
        ),
        SizedBox(height: 6.h),
        if (items.isEmpty)
          const _Empty()
        else
          ...items.map(
            (e) => InkWell(
              // "Type" ملهوش id فمش قابل للضغط
              onTap:
                  tab == 3
                      ? null
                      : () => _openLeads(
                        context,
                        channelIds: tab == 0 ? [e.id] : null,
                        projectIds: tab == 1 ? [e.id] : null,
                        campaignIds: tab == 2 ? [e.id] : null,
                        range: ov.range,
                        count: e.n,
                      ),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 5.h),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            e.name,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: _textColor(dark),
                            ),
                          ),
                        ),
                        Text(
                          totalN == 0
                              ? '${e.n}'
                              : '${e.n}  ·  ${_pct(e.n, totalN)}%',
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w800,
                            color: _textColor(dark),
                          ),
                        ),
                        if (tab != 3)
                          Icon(
                            Icons.chevron_right,
                            size: 16.sp,
                            color: Colors.grey,
                          ),
                      ],
                    ),
                    SizedBox(height: 3.h),
                    _Bar(value: e.n / maxN),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ───────────────────────── Heatmap ─────────────────────────

class _Heat extends StatefulWidget {
  final List<HeatCell> cells;
  const _Heat(this.cells);

  @override
  State<_Heat> createState() => _HeatState();
}

class _HeatState extends State<_Heat> {
  static const _days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  late List<List<int>> grid;
  late int maxN;
  int? selD, selH;

  String get _summary {
    final dayT = grid.map((r) => r.fold<int>(0, (a, b) => a + b)).toList();
    final hourT = List.generate(
      24,
      (h) => grid.fold<int>(0, (a, r) => a + r[h]),
    );
    final total = dayT.fold<int>(0, (a, b) => a + b);
    if (total == 0) return '';
    final bd = dayT.indexOf(dayT.reduce(math.max));
    final bh = hourT.indexOf(hourT.reduce(math.max));
    return 'Total $total · Busiest day ${_days[bd]} (${dayT[bd]}) · Peak hour $bh:00 (${hourT[bh]})';
  }

  @override
  void initState() {
    super.initState();
    _build();
  }

  @override
  void didUpdateWidget(covariant _Heat old) {
    super.didUpdateWidget(old);
    if (old.cells != widget.cells) _build();
  }

  void _build() {
    grid = List.generate(7, (_) => List.filled(24, 0));
    for (final c in widget.cells) {
      if (c.d >= 0 && c.d < 7 && c.h >= 0 && c.h < 24) grid[c.d][c.h] = c.n;
    }
    maxN =
        widget.cells.isEmpty
            ? 1
            : math.max(1, widget.cells.map((e) => e.n).reduce(math.max));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.cells.isEmpty) return const _Empty();
    final dark = _isDark(context);
    final left = 34.w, pitch = 16.w, top = 16.h;
    final w = left + pitch * 24, h = top + pitch * 7;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          selD == null
              ? 'Tap a cell for details'
              : '${_days[selD!]} ${selH!}:00 — ${grid[selD!][selH!]} leads',
          style: TextStyle(fontSize: 11.sp, color: Colors.grey),
        ),
        if (_summary.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: 2.h),
            child: Text(
              _summary,
              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: _textColor(dark),
              ),
            ),
          ),
        SizedBox(height: 6.h),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: GestureDetector(
            onTapDown: (d) {
              final dx = d.localPosition.dx - left;
              final dy = d.localPosition.dy - top;
              if (dx < 0 || dy < 0) return;
              final hh = (dx / pitch).floor(), dd = (dy / pitch).floor();
              if (hh < 24 && dd < 7) {
                setState(() {
                  selD = dd;
                  selH = hh;
                });
              }
            },
            child: CustomPaint(
              size: Size(w, h),
              painter: _HeatPainter(
                grid: grid,
                maxN: maxN,
                color: _accent(dark),
                labelColor: Colors.grey,
                left: left,
                top: top,
                pitch: pitch,
                gap: 2.w,
                selD: selD,
                selH: selH,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeatPainter extends CustomPainter {
  final List<List<int>> grid;
  final int maxN;
  final Color color, labelColor;
  final double left, top, pitch, gap;
  final int? selD, selH;
  _HeatPainter({
    required this.grid,
    required this.maxN,
    required this.color,
    required this.labelColor,
    required this.left,
    required this.top,
    required this.pitch,
    required this.gap,
    required this.selD,
    required this.selH,
  });

  static const _days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  void _text(Canvas c, String s, Offset o, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(fontSize: size, color: labelColor),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, o);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final cell = pitch - gap;

    for (var h = 0; h < 24; h += 3) {
      _text(canvas, '$h', Offset(left + h * pitch, 0), 9);
    }
    for (var d = 0; d < 7; d++) {
      _text(canvas, _days[d], Offset(0, top + d * pitch + (cell - 12) / 2), 10);
      for (var h = 0; h < 24; h++) {
        final v = grid[d][h];
        paint.color =
            v == 0
                ? Colors.grey.withOpacity(0.12)
                : color.withOpacity(0.15 + 0.85 * v / maxN);
        final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(left + h * pitch, top + d * pitch, cell, cell),
          const Radius.circular(3),
        );
        canvas.drawRRect(r, paint);
        if (d == selD && h == selH) {
          canvas.drawRRect(
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = color,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HeatPainter old) =>
      old.grid != grid ||
      old.selD != selD ||
      old.selH != selH ||
      old.color != color;
}

// ───────────────────────── Sales picker (search by name) ─────────────────────────

class _PickResult {
  final String? id; // null = All sales
  const _PickResult(this.id);
}

/// Bottom sheet فيه بحث بالاسم، بيرجع _PickResult أو null لو اتقفل من غير اختيار
Future<_PickResult?> _pickSales(
  BuildContext context,
  List<SalesBoardRow> rows,
  String? current,
) {
  return showModalBottomSheet<_PickResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SalesPickerSheet(rows: rows, current: current),
  );
}

class _SalesPickerSheet extends StatefulWidget {
  final List<SalesBoardRow> rows;
  final String? current;
  const _SalesPickerSheet({required this.rows, required this.current});

  @override
  State<_SalesPickerSheet> createState() => _SalesPickerSheetState();
}

class _SalesPickerSheetState extends State<_SalesPickerSheet> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final acc = _accent(dark);
    final list =
        widget.rows
            .where((r) => r.name.toLowerCase().contains(q.toLowerCase().trim()))
            .toList();

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        decoration: BoxDecoration(
          color: _cardColor(dark),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
        ),
        padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 16.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.4),
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            SizedBox(height: 12.h),
            TextField(
              autofocus: true,
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(
                hintText: 'Search sales by name...',
                prefixIcon: Icon(Icons.search, color: acc),
                filled: true,
                fillColor: Colors.grey.withOpacity(0.10),
                contentPadding: EdgeInsets.symmetric(vertical: 10.h),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            SizedBox(height: 8.h),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (q.trim().isEmpty)
                    ListTile(
                      dense: true,
                      leading: Icon(Icons.groups_rounded, color: acc),
                      title: Text(
                        'All sales',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _textColor(dark),
                        ),
                      ),
                      trailing:
                          widget.current == null
                              ? Icon(Icons.check, color: acc)
                              : null,
                      onTap:
                          () => Navigator.pop(context, const _PickResult(null)),
                    ),
                  ...list.map(
                    (r) => ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 14.r,
                        backgroundColor: acc.withOpacity(0.12),
                        child: Text(
                          r.name.isEmpty ? '?' : r.name[0].toUpperCase(),
                          style: TextStyle(
                            color: acc,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.sp,
                          ),
                        ),
                      ),
                      title: Text(
                        r.name,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: r.active ? _textColor(dark) : Colors.grey,
                        ),
                      ),
                      subtitle:
                          r.active
                              ? null
                              : Text(
                                'inactive',
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  color: Colors.grey,
                                ),
                              ),
                      trailing:
                          widget.current == r.id
                              ? Icon(Icons.check, color: acc)
                              : null,
                      onTap: () => Navigator.pop(context, _PickResult(r.id)),
                    ),
                  ),
                  if (list.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 20.h),
                      child: Center(
                        child: Text(
                          'No sales found',
                          style: TextStyle(color: Colors.grey, fontSize: 12.sp),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Stage delay ─────────────────────────

class _DelayCard extends StatefulWidget {
  final DashboardState st;
  const _DelayCard({required this.st});

  @override
  State<_DelayCard> createState() => _DelayCardState();
}

class _DelayCardState extends State<_DelayCard> {
  static const _limit = 5;
  bool showAll = false;
  DashboardState get st => widget.st;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final acc = _accent(dark);
    final cubit = context.read<DashboardCubit>();
    final d = st.delay;
    if (d == null) return const SizedBox.shrink();
    final rows = st.board?.rows ?? const <SalesBoardRow>[];

    // اسم السيلز المختار (لو فيه)
    String? selectedName;
    for (final r in rows) {
      if (r.id == st.delaySalesId) selectedName = r.name;
    }

    return _Card(
      title: 'STAGE DELAY',
      icon: Icons.hourglass_bottom_rounded,
      trailing:
          rows.isEmpty
              ? null
              : InkWell(
                borderRadius: BorderRadius.circular(20.r),
                onTap: () async {
                  final res = await _pickSales(context, rows, st.delaySalesId);
                  if (res != null) cubit.filterDelayBySales(res.id);
                },
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: acc.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.search, size: 14.sp, color: acc),
                      SizedBox(width: 4.w),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: 110.w),
                        child: Text(
                          selectedName ?? 'All sales',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                            color: acc,
                          ),
                        ),
                      ),
                      if (st.delaySalesId != null) ...[
                        SizedBox(width: 4.w),
                        // مسح الفلتر
                        GestureDetector(
                          onTap: () => cubit.filterDelayBySales(null),
                          child: Icon(Icons.close, size: 14.sp, color: acc),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (st.delayLoading)
            Padding(
              padding: EdgeInsets.only(bottom: 6.h),
              child: LinearProgressIndicator(minHeight: 2, color: acc),
            ),
          Row(
            children: [
              _mini(
                context,
                'Delayed',
                '${d.totals.delayed}/${d.totals.leads}',
                _red,
              ),
              _mini(context, 'Delayed %', '${_n(d.totals.delayedPct)}%', _red),
              _mini(context, 'Median', '${_n(d.totals.medianDays)}d', acc),
              _mini(context, 'No comment', '${d.totals.noComment}', _amber),
            ],
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              _mini(context, 'Avg days', '${_n(d.totals.avgDays)}d', acc),
              _mini(context, 'Avg idle', '${_n(d.totals.avgIdle)}d', acc),
              _mini(context, 'Delayed after', '> ${d.threshold}d', _amber),
            ],
          ),
          SizedBox(height: 8.h),
          ...(showAll ? d.stages : d.stages.take(_limit)).map(
            (s) => _StageDelayTile(
              s: s,
              labels: d.buckets,
              salesId: st.delaySalesId,
            ),
          ),
          if (d.stages.length > _limit)
            _ViewMore(
              expanded: showAll,
              remaining: d.stages.length - _limit,
              onTap: () => setState(() => showAll = !showAll),
            ),
        ],
      ),
    );
  }

  Widget _mini(BuildContext context, String t, String v, Color c) => Expanded(
    child: Column(
      children: [
        Text(
          v,
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w800,
            color: c,
          ),
        ),
        Text(t, style: TextStyle(fontSize: 10.sp, color: Colors.grey)),
      ],
    ),
  );
}

class _StageDelayTile extends StatelessWidget {
  final StageDelay s;
  final List<String> labels;
  final String? salesId;
  const _StageDelayTile({required this.s, required this.labels, this.salesId});

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final acc = _accent(dark);
    final maxB =
        s.buckets.isEmpty ? 1 : math.max(1, s.buckets.reduce(math.max));
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.only(bottom: 8.h),
        title: Row(
          children: [
            Expanded(
              child: Text(
                s.stageName,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: _textColor(dark),
                ),
              ),
            ),
            Text(
              '${s.delayed}/${s.count}',
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w800,
                color: _red,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: EdgeInsets.only(top: 4.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Bar(value: s.delayedPct / 100, color: _red),
              SizedBox(height: 3.h),
              Text(
                '${_n(s.delayedPct)}% delayed · ${s.noComment} no comment · '
                'avg ${_n(s.avgDays)}d · median ${_n(s.medianDays)}d · max ${_n(s.maxDays)}d',
                style: TextStyle(fontSize: 10.sp, color: Colors.grey),
              ),
            ],
          ),
        ),
        children: [
          // توزيع الأعمار
          SizedBox(
            height: 90,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: List.generate(s.buckets.length, (i) {
                final v = s.buckets[i];
                final frac = (v / maxB).clamp(0.04, 1.0).toDouble();
                return Expanded(
                  child: Column(
                    children: [
                      Text(
                        '$v',
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w700,
                          color: _textColor(dark),
                        ),
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: frac,
                            child: Container(
                              margin: EdgeInsets.symmetric(horizontal: 4.w),
                              decoration: BoxDecoration(
                                color: acc.withOpacity(0.75),
                                borderRadius: BorderRadius.circular(4.r),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        child: Text(
                          i < labels.length ? labels[i] : '',
                          style: TextStyle(
                            fontSize: 8.5.sp,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
          if (s.oldest.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Oldest idle leads',
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  color: _subColor(dark),
                ),
              ),
            ),
            ...s.oldest
                .take(5)
                .map(
                  (o) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    // ✅ الضغط على الليد يفتح شاشة الليدز مبحوثة بالتليفون
                    onTap:
                        () => _openLeads(
                          context,
                          search: o.phone.isNotEmpty ? o.phone : o.name,
                          count: 1,
                        ),
                    leading: CircleAvatar(
                      radius: 16.r,
                      backgroundColor: acc.withOpacity(0.12),
                      child: Text(
                        o.name.isEmpty ? '?' : o.name[0].toUpperCase(),
                        style: TextStyle(
                          color: acc,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    title: Text(
                      o.name,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: _textColor(dark),
                      ),
                    ),
                    isThreeLine: true,
                    subtitle: Text(
                      '${o.sales} · ${o.phone}\n'
                      '${o.lastComment == null ? 'no comment yet' : 'last comment ${_ago(o.lastComment)}'}'
                      ' · ${_n(o.daysInStage)}d in stage',
                      style: TextStyle(fontSize: 11.sp, color: Colors.grey),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: _red.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: Text(
                            '${_n(o.idleDays)}d',
                            style: const TextStyle(
                              color: _red,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          size: 18.sp,
                          color: Colors.grey,
                        ),
                      ],
                    ),
                  ),
                ),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: acc),
              onPressed:
                  () => _openLeads(
                    context,
                    stageId: s.stageId,
                    stageName: s.stageName,
                    salesIds: salesId == null ? null : [salesId!],
                    count: s.count,
                  ),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: Text('View ${s.count} leads'),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Sales board ─────────────────────────

class _SalesBoardCard extends StatefulWidget {
  final SalesBoard? board;
  final DateTime? from, to;
  final num threshold;
  const _SalesBoardCard({
    required this.board,
    this.from,
    this.to,
    this.threshold = 3,
  });

  @override
  State<_SalesBoardCard> createState() => _SalesBoardCardState();
}

class _SalesBoardCardState extends State<_SalesBoardCard> {
  static const _limit = 5;
  final _svc = DashboardAnalyticsService();
  String q = '';
  bool showAll = false;

  // فلتر الكارت لوحده (لو null يبقى بيمشي على فلتر الصفحة)
  DateTime? _from, _to;
  SalesBoard? _board;
  bool _loading = false;
  String? _err;
  int _req = 0;

  bool get _custom => _from != null && _to != null;

  @override
  void didUpdateWidget(covariant _SalesBoardCard old) {
    super.didUpdateWidget(old);
    // لو فلتر الصفحة / الـ threshold اتغير نرجع للفلتر العام
    if (old.from != widget.from ||
        old.to != widget.to ||
        old.threshold != widget.threshold) {
      _req++;
      _from = _to = null;
      _board = null;
      _loading = false;
      _err = null;
    }
  }

  Future<void> _apply(DateTime f, DateTime t) async {
    final id = ++_req;
    setState(() {
      _from = f;
      _to = t;
      _loading = true;
      _err = null;
    });
    try {
      final b = await _svc.salesBoard(
        from: f,
        to: t,
        threshold: widget.threshold,
      );
      if (!mounted || id != _req) return;
      setState(() {
        _board = b;
        _loading = false;
      });
    } on CrmApiException catch (e) {
      if (!mounted || id != _req) return;
      setState(() {
        _loading = false;
        _err = e.message;
      });
    } catch (e) {
      if (!mounted || id != _req) return;
      setState(() {
        _loading = false;
        _err = 'Error: $e';
      });
    }
  }

  void _reset() {
    _req++;
    setState(() {
      _from = _to = null;
      _board = null;
      _loading = false;
      _err = null;
    });
  }

  void _openSales(SalesBoardRow r) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => SalesDashboardScreen(
              salesId: r.id,
              salesName: r.name,
              from: _custom ? _from : widget.from,
              to: _custom ? _to : widget.to,
              threshold: widget.threshold,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final acc = _accent(dark);
    final board = _custom ? _board : widget.board;
    final all = board?.rows ?? const <SalesBoardRow>[];
    final r0 = board?.range;
    final label =
        r0 != null
            ? '${r0.from}  →  ${r0.to}  ·  ${r0.days}d'
            : _rangeLabel(_from ?? widget.from, _to ?? widget.to);

    final rows =
        all
            .where((r) => r.name.toLowerCase().contains(q.toLowerCase().trim()))
            .toList();
    final searching = q.trim().isNotEmpty;
    final visible = (showAll || searching) ? rows : rows.take(_limit).toList();

    return _Card(
      title: 'SALES BOARD',
      icon: Icons.leaderboard_rounded,
      trailing: Text(
        '${rows.length}/${all.length}',
        style: TextStyle(fontSize: 11.sp, color: Colors.grey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RangeBar(
            label: label,
            from: _from ?? widget.from,
            to: _to ?? widget.to,
            onChanged: _apply,
            onReset: _custom ? _reset : null,
          ),
          if (_loading)
            Padding(
              padding: EdgeInsets.only(top: 6.h),
              child: LinearProgressIndicator(minHeight: 2, color: acc),
            ),
          if (_err != null)
            Padding(
              padding: EdgeInsets.only(top: 6.h),
              child: Text(
                _err!,
                style: TextStyle(fontSize: 11.sp, color: _red),
              ),
            ),
          SizedBox(height: 10.h),
          if (all.isEmpty)
            (_loading ? const SizedBox.shrink() : const _Empty())
          else ...[
            TextField(
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(
                hintText: 'Search sales...',
                prefixIcon: Icon(Icons.search, color: acc, size: 20.sp),
                isDense: true,
                filled: true,
                fillColor: Colors.grey.withOpacity(0.10),
                contentPadding: EdgeInsets.symmetric(vertical: 10.h),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            SizedBox(height: 6.h),
            if (rows.isEmpty)
              const _Empty()
            else
              ...visible.map(
                (r) => InkWell(
                  borderRadius: BorderRadius.circular(10.r),
                  onTap: () => _openSales(r), // داشبورد السيلز
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 14.r,
                              backgroundColor: acc.withOpacity(0.12),
                              child: Text(
                                r.name.isEmpty ? '?' : r.name[0].toUpperCase(),
                                style: TextStyle(
                                  color: acc,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.sp,
                                ),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    r.name,
                                    style: TextStyle(
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.w800,
                                      color: _textColor(dark),
                                    ),
                                  ),
                                  Text(
                                    r.lastActivity == null
                                        ? 'No activity yet'
                                        : 'Active ${_ago(r.lastActivity)}',
                                    style: TextStyle(
                                      fontSize: 10.sp,
                                      color: _activityColor(r.lastActivity),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!r.active)
                              Text(
                                'inactive',
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  color: Colors.grey,
                                ),
                              ),
                            Icon(
                              Icons.chevron_right,
                              size: 18.sp,
                              color: Colors.grey,
                            ),
                          ],
                        ),
                        SizedBox(height: 6.h),
                        Wrap(
                          spacing: 6.w,
                          runSpacing: 4.h,
                          children: [
                            _chip('Leads ${r.leads}', acc),
                            _chip('New ${r.newLeads}', acc),
                            _chip('Done ${r.done}', _green),
                            _chip('Comments ${r.comments}', acc),
                            _chip('Touched ${r.leadsTouched}', acc),
                            _chip(
                              'Delayed ${r.delayed} (${_n(r.delayedPct)}%)',
                              _red,
                            ),
                            _chip('No comment ${r.noComment}', _amber),
                            _chip(
                              'Avg idle ${_n(r.avgIdle)}d',
                              Colors.blueGrey,
                            ),
                            // فتح الليدز بتاعته
                            InkWell(
                              borderRadius: BorderRadius.circular(8.r),
                              onTap:
                                  () => _openLeads(
                                    context,
                                    salesIds: [r.id],
                                    count: r.leads,
                                  ),
                              child: _chip('View leads ↗', acc),
                            ),
                          ],
                        ),
                        SizedBox(height: 6.h),
                        _Bar(value: r.delayedPct / 100, color: _red),
                        Divider(
                          height: 18,
                          color: Colors.grey.withOpacity(0.2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (!searching && rows.length > _limit)
              _ViewMore(
                expanded: showAll,
                remaining: rows.length - _limit,
                onTap: () => setState(() => showAll = !showAll),
              ),
          ],
        ],
      ),
    );
  }

  Widget _chip(String t, Color c) => Container(
    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
    decoration: BoxDecoration(
      color: c.withOpacity(0.1),
      borderRadius: BorderRadius.circular(8.r),
    ),
    child: Text(
      t,
      style: TextStyle(
        fontSize: 10.5.sp,
        fontWeight: FontWeight.w700,
        color: c,
      ),
    ),
  );
}

// ───────────────────────── Shared ─────────────────────────

/// زرار View more / Show less المشترك
class _ViewMore extends StatelessWidget {
  final bool expanded;
  final int remaining;
  final VoidCallback onTap;
  const _ViewMore({
    required this.expanded,
    required this.remaining,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final acc = _accent(_isDark(context));
    return Center(
      child: TextButton.icon(
        onPressed: onTap,
        icon: Icon(
          expanded ? Icons.expand_less : Icons.expand_more,
          color: acc,
          size: 20.sp,
        ),
        label: Text(
          expanded ? 'Show less' : 'View more ($remaining)',
          style: TextStyle(
            color: acc,
            fontWeight: FontWeight.w700,
            fontSize: 12.sp,
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final String title;
  final IconData? icon;
  final Widget child;
  final Widget? trailing;
  const _Card({
    required this.title,
    required this.child,
    this.trailing,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final acc = _accent(dark);
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(14.r),
      decoration: _cardDeco(dark),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  padding: EdgeInsets.all(5.r),
                  decoration: BoxDecoration(
                    color: acc.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Icon(icon, size: 15.sp, color: acc),
                ),
                SizedBox(width: 8.w),
              ],
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: _subColor(dark),
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          SizedBox(height: 12.h),
          child,
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: 12.h),
    child: Center(
      child: Text(
        'No data',
        style: TextStyle(fontSize: 12.sp, color: Colors.grey),
      ),
    ),
  );
}
// ───────────────────────── Time helpers ─────────────────────────

String _ago(DateTime? d) {
  if (d == null) return '—';
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 30) return '${diff.inDays}d ago';
  return '${diff.inDays ~/ 30}mo ago';
}

// أخضر لو نشط في آخر 24 ساعة، أصفر لو أكتر من 7 أيام، غير كده رمادي
Color _activityColor(DateTime? d) {
  if (d == null) return Colors.grey;
  final h = DateTime.now().difference(d).inHours;
  if (h < 24) return _green;
  if (h > 24 * 7) return _amber;
  return Colors.grey;
}

Widget _miniStat(String t, String v, Color c) => Expanded(
  child: Column(
    children: [
      Text(
        v,
        style: TextStyle(
          fontSize: 15.sp,
          fontWeight: FontWeight.w800,
          color: c,
        ),
      ),
      Text(t, style: TextStyle(fontSize: 10.sp, color: Colors.grey)),
    ],
  ),
);

Widget _legendDot(Color c, String t) => Row(
  children: [
    Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
    ),
    const SizedBox(width: 4),
    Text(t, style: const TextStyle(fontSize: 10, color: Colors.grey)),
  ],
);

// ───────────────────────── Response speed card (3.2) ─────────────────────────

// ───────────────────────── Response speed card (3.2) ─────────────────────────
// امسح الكلاس القديم _ResponseSpeedCard + _ResponseSpeedCardState من analytics_dashboard
// وحط ده مكانه (لازم يفضل في نفس الملف عشان بيستخدم الـ helpers الـ private).

class _ResponseSpeedCard extends StatefulWidget {
  final DateTime? from, to;

  /// صفوف السيلز (من Sales Board) للبحث والفلترة
  final List<SalesBoardRow> salesRows;

  /// لو متحدد (شاشة داشبورد سيلز واحد): الكارت بيتفلتر عليه ومفيش picker
  final String? fixedSalesId;

  const _ResponseSpeedCard({
    this.from,
    this.to,
    this.salesRows = const [],
    this.fixedSalesId,
  });

  @override
  State<_ResponseSpeedCard> createState() => _ResponseSpeedCardState();
}

class _ResponseSpeedCardState extends State<_ResponseSpeedCard> {
  static const _limit = 5;
  late final ResponseReportCubit _cubit;
  bool showAll = false;

  DateTime? _from, _to; // فلتر الكارت (null = فلتر الصفحة)
  String? _salesId; // فلتر السيلز اللي اتختار من الـ picker

  bool get _custom => _from != null && _to != null;
  DateTime? get _effFrom => _custom ? _from : widget.from;
  DateTime? get _effTo => _custom ? _to : widget.to;
  String? get _effSalesId => widget.fixedSalesId ?? _salesId;

  void _load() => _cubit.load(
    from: _effFrom,
    to: _effTo,
    salesIds: _effSalesId == null ? null : [_effSalesId!],
  );

  @override
  void initState() {
    super.initState();
    _cubit = ResponseReportCubit();
    _load();
  }

  @override
  void didUpdateWidget(covariant _ResponseSpeedCard old) {
    super.didUpdateWidget(old);
    if (old.from != widget.from ||
        old.to != widget.to ||
        old.fixedSalesId != widget.fixedSalesId) {
      _from = _to = null; // نرجع للفلتر العام (فلتر السيلز بيفضل)
      _load();
    }
  }

  void _apply(DateTime f, DateTime t) {
    // السيرفر بيقبل سنة بالكتير في response-report
    if (t.difference(f).inDays > 365) f = t.subtract(const Duration(days: 365));
    setState(() {
      _from = f;
      _to = t;
    });
    _load();
  }

  void _reset() {
    setState(() => _from = _to = null);
    _load();
  }

  Future<void> _pickSalesFilter() async {
    final res = await _pickSales(context, widget.salesRows, _salesId);
    if (res == null) return;
    setState(() {
      _salesId = res.id; // null = All sales
      showAll = false;
    });
    _load();
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Color _speedColor(int? m, {required int good, required int ok}) {
    if (m == null) return Colors.grey;
    if (m <= good) return _green;
    if (m <= ok) return _amber;
    return _red;
  }

  Widget _pair(
    String title,
    int? avg,
    int? median,
    bool dark, {
    required int good,
    required int ok,
    required String emptyHint,
  }) {
    final c = _speedColor(avg, good: good, ok: ok);
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(10.r),
        decoration: BoxDecoration(
          color: c.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: c.withOpacity(0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 9.5.sp,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: _subColor(dark),
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              fmtMinutes(avg),
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                color: avg == null ? _subColor(dark) : c,
              ),
            ),
            Text(
              avg == null ? emptyHint : 'avg · median ${fmtMinutes(median)}',
              style: TextStyle(fontSize: 10.sp, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  /// زرار فلتر السيلز (بحث بالاسم) — نفس ستايل Stage delay
  Widget? _salesFilterPill(bool dark) {
    if (widget.fixedSalesId != null || widget.salesRows.isEmpty) return null;
    final acc = _accent(dark);
    String? name;
    for (final r in widget.salesRows) {
      if (r.id == _salesId) name = r.name;
    }
    return InkWell(
      borderRadius: BorderRadius.circular(20.r),
      onTap: _pickSalesFilter,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
        decoration: BoxDecoration(
          color: acc.withOpacity(0.10),
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search, size: 14.sp, color: acc),
            SizedBox(width: 4.w),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 110.w),
              child: Text(
                name ?? 'All sales',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: acc,
                ),
              ),
            ),
            if (_salesId != null) ...[
              SizedBox(width: 4.w),
              GestureDetector(
                onTap: () {
                  setState(() => _salesId = null);
                  _load();
                },
                child: Icon(Icons.close, size: 14.sp, color: acc),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final acc = _accent(dark);

    return _Card(
      title: 'RESPONSE SPEED',
      icon: Icons.bolt_rounded,
      trailing: _salesFilterPill(dark),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RangeBar(
            label: _rangeLabel(_effFrom, _effTo),
            from: _effFrom,
            to: _effTo,
            onChanged: _apply,
            onReset: _custom ? _reset : null,
          ),
          SizedBox(height: 10.h),
          BlocBuilder<ResponseReportCubit, LoadState<ResponseReport>>(
            bloc: _cubit,
            builder: (context, st) {
              final r = st.data;
              if (r == null) {
                if (st.status == LoadStatus.failure) {
                  return Row(
                    children: [
                      Expanded(
                        child: Text(
                          st.error ?? 'Could not load',
                          style: TextStyle(fontSize: 12.sp, color: _red),
                        ),
                      ),
                      TextButton(onPressed: _load, child: const Text('Retry')),
                    ],
                  );
                }
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: acc,
                      ),
                    ),
                  ),
                );
              }

              final t = r.totals;
              final rows = r.sales;
              final visible = showAll ? rows : rows.take(_limit).toList();
              // لو متفلتر على سيلز واحد، الإجمالي هو نفسه ومفيش لازمة للترتيب
              final showRanking = _effSalesId == null && rows.isNotEmpty;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (st.status == LoadStatus.loading)
                    Padding(
                      padding: EdgeInsets.only(bottom: 6.h),
                      child: LinearProgressIndicator(minHeight: 2, color: acc),
                    ),
                  Row(
                    children: [
                      _miniStat('Assigned', '${t.assigned}', acc),
                      _miniStat('Received', '${t.received}', _green),
                      _miniStat('Commented', '${t.commented}', acc),
                      _miniStat('Pending', '${t.pending}', _amber),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  Row(
                    children: [
                      _pair(
                        'TO RECEIVE',
                        t.avgReceiveMinutes,
                        t.medianReceiveMinutes,
                        dark,
                        good: 15,
                        ok: 60,
                        emptyHint:
                            t.received == 0 ? 'No one received yet' : 'No data',
                      ),
                      SizedBox(width: 8.w),
                      _pair(
                        'TO FIRST COMMENT',
                        t.avgFirstCommentMinutes,
                        t.medianFirstCommentMinutes,
                        dark,
                        good: 60,
                        ok: 240,
                        emptyHint:
                            t.commented == 0 ? 'No comments yet' : 'No data',
                      ),
                    ],
                  ),
                  if (r.truncated)
                    Padding(
                      padding: EdgeInsets.only(top: 6.h),
                      child: Text(
                        'Partial data: more than 50,000 assignments in this period.',
                        style: TextStyle(fontSize: 10.sp, color: _amber),
                      ),
                    ),
                  if (showRanking) ...[
                    SizedBox(height: 10.h),
                    Text(
                      'FASTEST → SLOWEST',
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: _subColor(dark),
                      ),
                    ),
                    SizedBox(height: 4.h),
                    ...visible.map((s) {
                      final x = s.stats;
                      return Padding(
                        padding: EdgeInsets.symmetric(vertical: 6.h),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 12.r,
                                  backgroundColor: acc.withOpacity(0.12),
                                  child: Text(
                                    s.salesName.isEmpty
                                        ? '?'
                                        : s.salesName[0].toUpperCase(),
                                    style: TextStyle(
                                      color: acc,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11.sp,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Expanded(
                                  child: Text(
                                    s.salesName,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.sp,
                                      fontWeight: FontWeight.w700,
                                      color: _textColor(dark),
                                    ),
                                  ),
                                ),
                                Text(
                                  '${x.received}/${x.assigned}',
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 4.h),
                            Wrap(
                              spacing: 6.w,
                              runSpacing: 4.h,
                              children: [
                                _respChip(
                                  'Receive ${fmtMinutes(x.avgReceiveMinutes)}',
                                  acc,
                                ),
                                _respChip(
                                  'Median recv ${fmtMinutes(x.medianReceiveMinutes)}',
                                  Colors.blueGrey,
                                ),
                                _respChip(
                                  'Comment ${fmtMinutes(x.avgFirstCommentMinutes)}',
                                  acc,
                                ),
                                _respChip(
                                  'Median cmt ${fmtMinutes(x.medianFirstCommentMinutes)}',
                                  Colors.blueGrey,
                                ),
                                _respChip('Commented ${x.commented}', _green),
                                if (x.pending > 0)
                                  _respChip('Pending ${x.pending}', _amber),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                    if (rows.length > _limit)
                      _ViewMore(
                        expanded: showAll,
                        remaining: rows.length - _limit,
                        onTap: () => setState(() => showAll = !showAll),
                      ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _respChip(String t, Color c) => Container(
    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
    decoration: BoxDecoration(
      color: c.withOpacity(0.1),
      borderRadius: BorderRadius.circular(8.r),
    ),
    child: Text(
      t,
      style: TextStyle(
        fontSize: 10.5.sp,
        fontWeight: FontWeight.w700,
        color: c,
      ),
    ),
  );
}

// ───────────────────────── Sales dashboard screen (1.4) ─────────────────────────

class SalesDashboardScreen extends StatelessWidget {
  final String salesId, salesName;
  final DateTime? from, to;
  final num threshold;
  const SalesDashboardScreen({
    super.key,
    required this.salesId,
    required this.salesName,
    this.from,
    this.to,
    this.threshold = 3,
  });

  @override
  Widget build(BuildContext context) => BlocProvider(
    create:
        (_) =>
            SalesDashboardCubit(salesId)
              ..load(from: from, to: to, threshold: threshold),
    child: _SalesDashBody(
      salesId: salesId,
      salesName: salesName,
      from: from,
      to: to,
      threshold: threshold,
    ),
  );
}

class _SalesDashBody extends StatefulWidget {
  final String salesId, salesName;
  final DateTime? from, to;
  final num threshold;
  const _SalesDashBody({
    required this.salesId,
    required this.salesName,
    required this.from,
    required this.to,
    required this.threshold,
  });

  @override
  State<_SalesDashBody> createState() => _SalesDashBodyState();
}

class _SalesDashBodyState extends State<_SalesDashBody> {
  DateTime? _from, _to;

  @override
  void initState() {
    super.initState();
    _from = widget.from;
    _to = widget.to;
  }

  Future<void> _reload() => context.read<SalesDashboardCubit>().load(
    from: _from,
    to: _to,
    threshold: widget.threshold,
  );

  Future<void> _pickRange(SalesDashboard d) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange:
          _from != null && _to != null
              ? DateTimeRange(start: _from!, end: _to!)
              : DateTimeRange(
                start: now.subtract(const Duration(days: 29)),
                end: now,
              ),
    );
    if (picked == null) return;
    _from = picked.start;
    _to = picked.end;
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final acc = _accent(dark);

    return Scaffold(
      backgroundColor:
          dark ? Constants.backgroundDarkmode : Constants.backgroundlightmode,
      appBar: CustomAppBar(
        title: widget.salesName.isEmpty ? 'Sales' : widget.salesName,
        onBack: () => Navigator.pop(context),
      ),
      body: BlocBuilder<SalesDashboardCubit, LoadState<SalesDashboard>>(
        builder: (context, st) {
          final d = st.data;
          if (d == null) {
            if (st.status == LoadStatus.failure) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(24.r),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline, color: _red, size: 40.sp),
                      SizedBox(height: 8.h),
                      Text(
                        st.error ?? 'Could not load',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _red),
                      ),
                      SizedBox(height: 8.h),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Constants.maincolor,
                        ),
                        onPressed: _reload,
                        child: const Text(
                          'Retry',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return const Center(child: CircularProgressIndicator());
          }

          final k = d.kpis;
          final s = d.sales;
          Widget grid(List<Widget> items) => GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10.w,
            mainAxisSpacing: 10.h,
            childAspectRatio: 1.45,
            children: items,
          );

          return RefreshIndicator(
            color: Constants.maincolor,
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(14.r),
              children: [
                // ── Header
                Container(
                  padding: EdgeInsets.all(14.r),
                  decoration: _cardDeco(dark),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22.r,
                        backgroundColor: acc.withOpacity(0.12),
                        child: Text(
                          s.name.isEmpty ? '?' : s.name[0].toUpperCase(),
                          style: TextStyle(
                            color: acc,
                            fontWeight: FontWeight.w800,
                            fontSize: 18.sp,
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    s.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w800,
                                      color: _textColor(dark),
                                    ),
                                  ),
                                ),
                                if (!s.active) ...[
                                  SizedBox(width: 6.w),
                                  Text(
                                    'inactive',
                                    style: TextStyle(
                                      fontSize: 10.sp,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (s.teamLeader.isNotEmpty)
                              Text(
                                'Team leader: ${s.teamLeader}',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: Colors.grey,
                                ),
                              ),
                            if (s.manager.isNotEmpty)
                              Text(
                                'Manager: ${s.manager}',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: Colors.grey,
                                ),
                              ),
                            Text(
                              k.lastComment == null
                                  ? 'No comments yet'
                                  : 'Last comment ${_ago(k.lastComment)}',
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: _activityColor(k.lastComment),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 10.h),

                // ── Range
                InkWell(
                  borderRadius: BorderRadius.circular(12.r),
                  onTap: () => _pickRange(d),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: _cardColor(dark),
                      border: Border.all(color: acc.withOpacity(0.3)),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.date_range, size: 18.sp, color: acc),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            '${d.range.from}  →  ${d.range.to}',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: _textColor(dark),
                            ),
                          ),
                        ),
                        Text(
                          '${d.range.days}d',
                          style: TextStyle(fontSize: 12.sp, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
                if (st.status == LoadStatus.loading)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: LinearProgressIndicator(minHeight: 2, color: acc),
                  ),
                SizedBox(height: 14.h),

                // ── KPIs
                grid([
                  _Kpi(
                    'LEADS',
                    _n(k.leads),
                    Icons.group_rounded,
                    onTap:
                        () => _openLeads(
                          context,
                          salesIds: [s.id],
                          count: k.leads,
                        ),
                  ),
                  _Kpi('DONE', _n(k.done), Icons.celebration, color: _green),
                  _Kpi(
                    'ASSIGNED',
                    _n(k.assignedInRange),
                    Icons.assignment_ind_outlined,
                    sub: 'in this range',
                  ),
                  _Kpi(
                    'COMMENTS',
                    _n(k.comments),
                    Icons.comment_outlined,
                    sub: '${k.leadsTouched} leads touched',
                  ),
                  _Kpi(
                    'DELAYED',
                    _n(k.delayed),
                    Icons.warning_amber_rounded,
                    color: _red,
                    sub: '${_n(k.delayedPct)}% · > ${d.threshold}d',
                  ),
                  _Kpi(
                    'NO COMMENT',
                    _n(k.noComment),
                    Icons.speaker_notes_off_outlined,
                    color: _amber,
                  ),
                  _Kpi('AVG IDLE', '${_n(k.avgIdle)}d', Icons.timelapse),
                  _Kpi(
                    'AVG IN STAGE',
                    '${_n(k.avgDaysInStage)}d',
                    Icons.hourglass_bottom_rounded,
                  ),
                  _Kpi(
                    'DONE RATE',
                    '${_pct(k.done, k.leads)}%',
                    Icons.pie_chart_outline_rounded,
                    color: _green,
                    sub: '${k.done} of ${k.leads} leads',
                  ),
                  _Kpi(
                    'COMMENTS / DAY',
                    _n(d.range.days == 0 ? 0 : k.comments / d.range.days),
                    Icons.chat_bubble_outline_rounded,
                    sub: 'over ${d.range.days} days',
                  ),
                ]),
                SizedBox(height: 14.h),

                // ── Daily activity
                _Card(
                  title: 'DAILY ACTIVITY',
                  icon: Icons.show_chart_rounded,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _legendDot(acc, 'Comments'),
                      const SizedBox(width: 10),
                      _legendDot(_amber, 'Assigned'),
                    ],
                  ),
                  child:
                      d.daily.length < 2
                          ? const _Empty()
                          : Column(
                            children: [
                              SizedBox(
                                height: 140.h,
                                child: CustomPaint(
                                  size: Size.infinite,
                                  painter: _DailyPainter(
                                    d.daily,
                                    dark
                                        ? Colors.white54
                                        : Colors.grey.shade400,
                                    acc,
                                    _amber,
                                  ),
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    d.daily.first.day,
                                    style: TextStyle(
                                      fontSize: 9.sp,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  Text(
                                    d.daily.last.day,
                                    style: TextStyle(
                                      fontSize: 9.sp,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 8.h),
                              Builder(
                                builder: (_) {
                                  final totC = d.daily.fold<int>(
                                    0,
                                    (a, e) => a + e.comments,
                                  );
                                  final totA = d.daily.fold<int>(
                                    0,
                                    (a, e) => a + e.assigned,
                                  );
                                  final best = d.daily.reduce(
                                    (a, b) => b.comments > a.comments ? b : a,
                                  );
                                  final bd =
                                      best.day.length >= 10
                                          ? best.day.substring(5)
                                          : best.day;
                                  return Row(
                                    children: [
                                      _miniStat('Comments', '$totC', acc),
                                      _miniStat('Assigned', '$totA', _amber),
                                      _miniStat(
                                        'Best day · $bd',
                                        '${best.comments}',
                                        _green,
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                ),
                _ResponseSpeedCard(from: _from, to: _to, fixedSalesId: s.id),
                // ── Stage delay
                _SalesDelayCard(report: d.delay, salesId: s.id),
                // ── View leads
                SizedBox(height: 4.h),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Constants.maincolor,
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  onPressed:
                      () =>
                          _openLeads(context, salesIds: [s.id], count: k.leads),
                  icon: const Icon(Icons.open_in_new, color: Colors.white),
                  label: Text(
                    'View ${k.leads} leads',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                SizedBox(height: 24.h),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SalesDelayCard extends StatefulWidget {
  final DelayReport report;
  final String salesId;
  const _SalesDelayCard({required this.report, required this.salesId});

  @override
  State<_SalesDelayCard> createState() => _SalesDelayCardState();
}

class _SalesDelayCardState extends State<_SalesDelayCard> {
  static const _limit = 5;
  bool showAll = false;

  @override
  Widget build(BuildContext context) {
    final acc = _accent(_isDark(context));
    final d = widget.report;
    final stages = d.stages;

    return _Card(
      title: 'STAGE DELAY',
      icon: Icons.hourglass_bottom_rounded,
      child:
          stages.isEmpty
              ? const _Empty()
              : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _miniStat(
                        'Delayed',
                        '${d.totals.delayed}/${d.totals.leads}',
                        _red,
                      ),
                      _miniStat(
                        'Delayed %',
                        '${_n(d.totals.delayedPct)}%',
                        _red,
                      ),
                      _miniStat('Median', '${_n(d.totals.medianDays)}d', acc),
                      _miniStat('No comment', '${d.totals.noComment}', _amber),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  ...(showAll ? stages : stages.take(_limit)).map(
                    (s) => _StageDelayTile(
                      s: s,
                      labels: d.buckets,
                      salesId: widget.salesId,
                    ),
                  ),
                  if (stages.length > _limit)
                    _ViewMore(
                      expanded: showAll,
                      remaining: stages.length - _limit,
                      onTap: () => setState(() => showAll = !showAll),
                    ),
                ],
              ),
    );
  }
}

class _DailyPainter extends CustomPainter {
  final List<SalesDailyPoint> data;
  final Color gridColor, commentsColor, assignedColor;
  _DailyPainter(
    this.data,
    this.gridColor,
    this.commentsColor,
    this.assignedColor,
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    final maxV = math.max(
      1,
      data.map((e) => math.max(e.comments, e.assigned)).reduce(math.max),
    );
    final dx = size.width / (data.length - 1);

    final grid =
        Paint()
          ..color = gridColor.withOpacity(0.25)
          ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    Path line(int Function(SalesDailyPoint) f) {
      final p = Path();
      for (var i = 0; i < data.length; i++) {
        final x = dx * i;
        final y = size.height - (f(data[i]) / maxV) * size.height;
        i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
      }
      return p;
    }

    void stroke(Path p, Color c, double w) => canvas.drawPath(
      p,
      Paint()
        ..color = c
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeJoin = StrokeJoin.round,
    );

    stroke(line((e) => e.assigned), assignedColor, 1.8);
    stroke(line((e) => e.comments), commentsColor, 2.2);

    final tp = TextPainter(
      text: TextSpan(
        text: _n(maxV),
        style: const TextStyle(fontSize: 9, color: Colors.grey),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, const Offset(2, 2));
  }

  @override
  bool shouldRepaint(covariant _DailyPainter old) => old.data != data;
}
