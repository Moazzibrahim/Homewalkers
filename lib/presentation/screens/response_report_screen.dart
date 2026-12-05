// lib/presentation/screens/response_report_screen.dart
// 3.2 — Sales response speed report (Admin / Manager / Marketer)
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/data_sources/Data/crm_client_api.dart';
import 'package:homewalkers_app/presentation/screens/lead_insights.dart';
import 'package:homewalkers_app/presentation/widgets/custom_app_bar.dart';

class ResponseReportScreen extends StatefulWidget {
  const ResponseReportScreen({super.key});

  @override
  State<ResponseReportScreen> createState() => _ResponseReportScreenState();
}

class _ResponseReportScreenState extends State<ResponseReportScreen> {
  late DateTime _to = DateTime.now();
  late DateTime _from = _to.subtract(const Duration(days: 30));
  late final ResponseReportCubit _cubit =
      ResponseReportCubit()..load(from: _from, to: _to);

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  String _d(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (r == null) return;
    if (r.end.difference(r.start).inDays > 365) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum period is 1 year'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    setState(() {
      _from = r.start;
      _to = r.end;
    });
    _cubit.load(from: _from, to: _to);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final primary = dark ? Constants.mainDarkmodecolor : Constants.maincolor;
    return Scaffold(
      backgroundColor:
          dark ? Constants.backgroundDarkmode : Constants.backgroundlightmode,
      appBar: CustomAppBar(
        title: 'Response Speed',
        onBack: () => Navigator.pop(context),
      ),
      body: SafeArea(
        child: BlocBuilder<ResponseReportCubit, LoadState<ResponseReport>>(
          bloc: _cubit,
          builder: (context, st) {
            final r = st.data;
            return RefreshIndicator(
              onRefresh: () => _cubit.load(from: _from, to: _to),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.all(16.w),
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickRange,
                    icon: const Icon(Icons.date_range),
                    label: Text('${_d(_from)}  →  ${_d(_to)}'),
                  ),
                  SizedBox(height: 14.h),
                  if (st.status == LoadStatus.loading && r == null)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 40.h),
                      child: Center(
                        child: CircularProgressIndicator(color: primary),
                      ),
                    )
                  else if (st.status == LoadStatus.failure && r == null)
                    Column(
                      children: [
                        Text(
                          st.error ?? 'Could not load',
                          style: TextStyle(color: Colors.red.shade400),
                        ),
                        TextButton(
                          onPressed: () => _cubit.load(from: _from, to: _to),
                          child: const Text('Retry'),
                        ),
                      ],
                    )
                  else if (r != null) ...[
                    if (r.truncated)
                      Container(
                        margin: EdgeInsets.only(bottom: 12.h),
                        padding: EdgeInsets.all(10.r),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Text(
                          'This period has more than 50,000 assignments — results are partial. Choose a shorter period.',
                          style: TextStyle(fontSize: 12.sp),
                        ),
                      ),
                    _card(dark, 'TOTAL', r.totals, primary),
                    SizedBox(height: 14.h),
                    Text(
                      'FASTEST → SLOWEST',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: Colors.grey,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    if (r.sales.isEmpty)
                      Padding(
                        padding: EdgeInsets.all(16.r),
                        child: const Center(child: Text('No data in this period')),
                      )
                    else
                      for (var i = 0; i < r.sales.length; i++) ...[
                        _card(
                          dark,
                          '#${i + 1}  ${r.sales[i].salesName.isEmpty ? '—' : r.sales[i].salesName}',
                          r.sales[i].stats,
                          primary,
                        ),
                        SizedBox(height: 10.h),
                      ],
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _card(bool dark, String title, ResponseStats s, Color primary) {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1E1E2E) : Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              _num('Assigned', s.assigned, primary),
              _num('Received', s.received, Colors.green),
              _num('Commented', s.commented, Colors.blue),
              _num('Pending', s.pending, Colors.orange),
            ],
          ),
          Divider(height: 22.h),
          _line('Receive time', s.avgReceiveMinutes, s.medianReceiveMinutes),
          SizedBox(height: 6.h),
          _line(
            'First comment',
            s.avgFirstCommentMinutes,
            s.medianFirstCommentMinutes,
          ),
        ],
      ),
    );
  }

  Widget _num(String k, int v, Color c) => Expanded(
    child: Column(
      children: [
        Text(
          '$v',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w800,
            color: c,
          ),
        ),
        Text(k, style: TextStyle(fontSize: 10.sp, color: Colors.grey)),
      ],
    ),
  );

  Widget _line(String k, int? avg, int? median) => Row(
    children: [
      Expanded(
        child: Text(k, style: TextStyle(fontSize: 12.sp, color: Colors.grey)),
      ),
      Text(
        'avg ${fmtMinutes(avg)}  ·  median ${fmtMinutes(median)}',
        style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
      ),
    ],
  );
}