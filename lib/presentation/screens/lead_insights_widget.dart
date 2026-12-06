// lib/presentation/widgets/lead_insights_widgets.dart
// ignore_for_file: deprecated_member_use, use_build_context_synchronously, unused_element_parameter
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/data_sources/Data/crm_client_api.dart';
import 'package:homewalkers_app/presentation/screens/lead_insights.dart';

const _dubai = Duration(hours: 4);

String _dt(DateTime? d) {
  if (d == null) return '—';
  final x = d.toUtc().add(_dubai); // Dubai
  String p(int v) => v.toString().padLeft(2, '0');
  final h12 = x.hour == 0 ? 12 : (x.hour > 12 ? x.hour - 12 : x.hour);
  return '${p(x.day)}/${p(x.month)}/${x.year} - ${p(h12)}:${p(x.minute)} ${x.hour >= 12 ? 'PM' : 'AM'}';
}

// ───────────────────────── Theme helpers ─────────────────────────
// الأزرق الغامق (0xff003178) مش باين على الخلفية الغامقة، فبنستخدم
// درجة أفتح منه في الدارك مود بس.
bool _isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

Color _accent(bool dark) =>
    dark ? const Color(0xFF7FA8FF) : Constants.maincolor;
Color _text(bool dark) => dark ? Colors.white : const Color(0xFF1C1C1E);
Color _muted(bool dark) => dark ? Colors.white60 : Colors.grey.shade600;
Color _card(bool dark) => dark ? const Color(0xFF1E1E2E) : Colors.white;

/// زرار أساسي (مليان)
ButtonStyle _filledStyle(bool dark) => ElevatedButton.styleFrom(
  backgroundColor: _accent(dark),
  foregroundColor: dark ? const Color(0xFF0D0707) : Colors.white,
  elevation: 0,
  padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 16.w),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
  textStyle: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700),
);

/// زرار ثانوي (بإطار)
ButtonStyle _outlinedStyle(bool dark) => OutlinedButton.styleFrom(
  foregroundColor: _accent(dark),
  side: BorderSide(color: _accent(dark).withOpacity(0.55), width: 1.2),
  padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 16.w),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
  textStyle: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700),
);

// ───────────────────────── Date chooser ─────────────────────────

/// اختيار "Now" أو تاريخ/وقت معيّن (بتوقيت دبي). القيمة null = دلوقتي.
/// بيرجع DateTime بالـ UTC جاهز للإرسال.
class CreationDateChooser extends StatefulWidget {
  final ValueChanged<DateTime?> onChanged;
  const CreationDateChooser({super.key, required this.onChanged});

  @override
  State<CreationDateChooser> createState() => _CreationDateChooserState();
}

class _CreationDateChooserState extends State<CreationDateChooser> {
  bool _now = true;
  DateTime? _at;

  Future<void> _pick() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (t == null || !mounted) return;
    // الوقت اللي اليوزر اختاره = وقت دبي، مش وقت الموبايل
    final utc = DateTime.utc(
      d.year,
      d.month,
      d.day,
      t.hour,
      t.minute,
    ).subtract(_dubai);
    setState(() {
      _now = false;
      _at = utc;
    });
    widget.onChanged(utc);
  }

  Widget _option({
    required bool selected,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required bool dark,
  }) {
    final accent = _accent(dark);
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: selected ? accent.withOpacity(0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: selected ? accent : _muted(dark).withOpacity(0.35),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 20.sp,
                color: selected ? accent : _muted(dark),
              ),
              SizedBox(width: 10.w),
              Icon(icon, size: 18.sp, color: selected ? accent : _muted(dark)),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? _text(dark) : _muted(dark),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _option(
          selected: _now,
          icon: Icons.bolt_rounded,
          label: 'Now',
          dark: dark,
          onTap: () {
            setState(() => _now = true);
            widget.onChanged(null);
          },
        ),
        _option(
          selected: !_now,
          icon: Icons.event_rounded,
          label: _at == null ? 'Pick date & time (Dubai)' : _dt(_at),
          dark: dark,
          onTap: _pick,
        ),
      ],
    );
  }
}

// ───────────────────── Option for the Assign dialog ─────────────────────

/// للاستخدام جوه دايالوج الـ Assign (3.6) — Admin / Marketer بس.
/// onChanged(reset, at) -> حطهم في الـ body بـ resetCreationBody(reset, at)
class ResetCreationOption extends StatefulWidget {
  final void Function(bool reset, DateTime? at) onChanged;
  const ResetCreationOption({super.key, required this.onChanged});

  @override
  State<ResetCreationOption> createState() => _ResetCreationOptionState();
}

class _ResetCreationOptionState extends State<ResetCreationOption> {
  bool _reset = false;
  DateTime? _at;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: _accent(dark),
          checkColor: dark ? const Color(0xFF0D0707) : Colors.white,
          value: _reset,
          title: Text(
            'Reset creation date',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: _text(dark),
            ),
          ),
          onChanged: (v) {
            setState(() => _reset = v == true);
            widget.onChanged(_reset, _at);
          },
        ),
        if (_reset)
          CreationDateChooser(
            onChanged: (v) {
              _at = v;
              widget.onChanged(_reset, _at);
            },
          ),
      ],
    );
  }
}

// ───────────────────────── Main section ─────────────────────────

/// Drop it in the lead details screen (كل الأدوار):
///   LeadInsightsSection(leadId: widget.leedId, onChanged: (d) => setState(() => _displayed = d))
/// Shows: creation date (+ reset / history for Admin & Marketer) and the response time per assignment.
/// [onChanged] بتتنده بعد reset ناجح بالتاريخ الجديد المعروض.
class LeadInsightsSection extends StatelessWidget {
  final String leadId;
  final ValueChanged<DateTime?>? onChanged;

  /// ✅ للـ Sales / Team Leader / Manager: مايظهرش إن الليد اتعمله assign لحد تاني
  /// (بيخفي التعيينات اللي movedOn=true + سجل الـ reset الأصلي)
  final bool hideOtherAssignments;
  const LeadInsightsSection({
    super.key,
    required this.leadId,
    this.onChanged,
    this.hideOtherAssignments = false,
  });

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LeadInsightsCubit(leadId)..load(),
    child: _View(
      onChanged: onChanged,
      hideOtherAssignments: hideOtherAssignments,
    ),
  );
}

/// قايمة التعيينات: بتعرض أول [limit] بس، وزرار SHOW MORE / SHOW LESS للباقي
class _AssignmentsList extends StatefulWidget {
  final List<AssignmentResponse> items;
  final Widget Function(AssignmentResponse) itemBuilder;
  final int limit;
  const _AssignmentsList({
    required this.items,
    required this.itemBuilder,
    this.limit = 1,
  });

  @override
  State<_AssignmentsList> createState() => _AssignmentsListState();
}

class _AssignmentsListState extends State<_AssignmentsList> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final accent = _accent(dark);
    final items = widget.items;
    final hasMore = items.length > widget.limit;
    final visible = (_expanded || !hasMore) ? items : items.take(widget.limit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...visible.map(widget.itemBuilder),
        if (hasMore)
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(12.r),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 8.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _expanded
                        ? 'SHOW LESS'
                        : 'SHOW MORE (${items.length - widget.limit})',
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                      fontSize: 13.sp,
                    ),
                  ),
                  SizedBox(width: 6.w),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 300),
                    child: Icon(Icons.keyboard_arrow_down, color: accent),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _View extends StatelessWidget {
  final ValueChanged<DateTime?>? onChanged;
  final bool hideOtherAssignments;
  const _View({this.onChanged, this.hideOtherAssignments = false});

  Widget _head(IconData icon, String title, bool dark) {
    final c = _accent(dark);
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(6.h),
          decoration: BoxDecoration(
            color: c.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Icon(icon, size: 18.sp, color: c),
        ),
        SizedBox(width: 10.w),
        Text(
          title,
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
            color: _muted(dark),
          ),
        ),
      ],
    );
  }

  Widget _label(String t, bool dark) => Text(
    t,
    style: TextStyle(
      fontSize: 11.sp,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.2,
      color: _muted(dark),
    ),
  );

  Future<void> _reset(BuildContext context) async {
    final dark = _isDark(context);
    DateTime? at; // null = now
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: _card(dark),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20.r),
            ),
            title: Text(
              'Reset creation date',
              style: TextStyle(
                fontSize: 17.sp,
                fontWeight: FontWeight.w800,
                color: _text(dark),
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'The displayed creation date will change. The original registration date is kept in the history.',
                    style: TextStyle(fontSize: 13.sp, color: _muted(dark)),
                  ),
                  SizedBox(height: 14.h),
                  CreationDateChooser(onChanged: (v) => at = v),
                ],
              ),
            ),
            actionsPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 14.h),
            actions: [
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: _muted(dark),
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 12.h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: _filledStyle(dark),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Reset'),
              ),
            ],
          ),
    );
    if (ok != true) return;
    final cubit = context.read<LeadInsightsCubit>();
    final err = await cubit.resetCreationDate(at: at);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
        content: Text(err ?? 'Creation date reset'),
        backgroundColor: err == null ? Colors.green.shade600 : Colors.red,
      ),
    );
    if (err == null) onChanged?.call(cubit.state.data?.creation.shown);
  }

  void _history(BuildContext context, CreationInfo c) {
    final dark = _isDark(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card(dark),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder:
          (_) => DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.55,
            maxChildSize: 0.9,
            builder:
                (_, ctrl) => ListView(
                  controller: ctrl,
                  padding: EdgeInsets.all(16.r),
                  children: [
                    Text(
                      'Creation date history',
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w800,
                        color: _text(dark),
                      ),
                    ),
                    SizedBox(height: 10.h),
                    _historyTile(
                      Icons.flag_outlined,
                      'Original registration',
                      _dt(c.registeredAt),
                      dark,
                    ),
                    ...c.resets.reversed.map(
                      (r) => _historyTile(
                        Icons.restart_alt,
                        '${r.byName}${r.byRole.isEmpty ? '' : ' (${r.byRole})'}',
                        '${_dt(r.at)} · ${r.source}${r.salesName.isEmpty ? '' : ' · ${r.salesName}'}',
                        dark,
                      ),
                    ),
                  ],
                ),
          ),
    );
  }

  Widget _historyTile(IconData icon, String title, String sub, bool dark) =>
      ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: _accent(dark)),
        title: Text(
          title,
          style: TextStyle(fontWeight: FontWeight.w600, color: _text(dark)),
        ),
        subtitle: Text(sub, style: TextStyle(color: _muted(dark))),
      );

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final accent = _accent(dark);
    return BlocBuilder<LeadInsightsCubit, LoadState<LeadResponseInfo>>(
      builder: (context, st) {
        final d = st.data;
        Widget body;
        if (st.status == LoadStatus.failure && d == null) {
          body = Row(
            children: [
              Expanded(
                child: Text(
                  st.error ?? 'Could not load',
                  style: TextStyle(fontSize: 13.sp, color: Colors.red.shade400),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: accent),
                onPressed: () => context.read<LeadInsightsCubit>().load(),
                child: const Text('Retry'),
              ),
            ],
          );
        } else if (d == null) {
          body = Padding(
            padding: EdgeInsets.symmetric(vertical: 12.h),
            child: Center(
              child: CircularProgressIndicator(color: accent, strokeWidth: 2),
            ),
          );
        } else {
          final c = d.creation;
          // التعيينات المعروضة: لو hideOtherAssignments نشيل اللي اتنقلت لسيلز تاني
          final shownAssignments =
              hideOtherAssignments
                  ? d.assignments.where((a) => !a.movedOn).toList()
                  : d.assignments;
          body = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('CREATION DATE', dark),
              SizedBox(height: 4.h),
              Text(
                _dt(c.shown),
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: _text(dark),
                ),
              ),
              if (c.wasReset && !hideOtherAssignments)
                Padding(
                  padding: EdgeInsets.only(top: 2.h),
                  child: Text(
                    'Originally registered ${_dt(c.registeredAt)}'
                    '${c.resetCount > 0 ? ' · reset ${c.resetCount}×' : ''}',
                    style: TextStyle(fontSize: 11.sp, color: _muted(dark)),
                  ),
                ),
              if (d.canReset) ...[
                SizedBox(height: 12.h),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: _filledStyle(dark),
                        onPressed: () => _reset(context),
                        icon: Icon(Icons.restart_alt, size: 18.sp),
                        label: const Text('Reset date'),
                      ),
                    ),
                    if (c.wasReset) ...[
                      SizedBox(width: 10.w),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: _outlinedStyle(dark),
                          onPressed: () => _history(context, c),
                          icon: Icon(Icons.history, size: 18.sp),
                          label: const Text('History'),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
              Divider(height: 28.h, color: _muted(dark).withOpacity(0.25)),
              _label('ASSIGNMENTS', dark),
              SizedBox(height: 8.h),
              if (shownAssignments.isEmpty)
                Text(
                  'No assignments yet',
                  style: TextStyle(fontSize: 13.sp, color: _muted(dark)),
                )
              else
                // ✅ أول تعيين بس، والباقي في View more (من غير سكرول)
                _AssignmentsList(
                  items: shownAssignments,
                  itemBuilder: (a) => _assignment(a, dark),
                ),
            ],
          );
        }
        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(20.h),
          decoration: BoxDecoration(
            color: _card(dark),
            borderRadius: BorderRadius.circular(24.r),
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
              _head(Icons.timer_outlined, 'RESPONSE TIME', dark),
              SizedBox(height: 16.h),
              body,
            ],
          ),
        );
      },
    );
  }

  Widget _assignment(AssignmentResponse a, bool dark) {
    final received = a.receivedAt != null;
    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: _accent(dark).withOpacity(dark ? 0.10 : 0.06),
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  a.salesName.isEmpty ? '—' : a.salesName,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: _text(dark),
                  ),
                ),
              ),
              if (a.movedOn)
                _tag('Moved on', Colors.grey)
              else if (!received)
                _tag('Pending', Colors.orange),
            ],
          ),
          SizedBox(height: 6.h),
          _row('Assigned', _dt(a.assignedAt), dark),
          _row(
            'Received',
            received
                ? '${_dt(a.receivedAt)}  (${fmtMinutes(a.receiveMinutes)}${a.receiveSource == 'log-activity' ? ', estimated' : ''})'
                : 'Not received yet',
            dark,
          ),
          _row(
            'First comment',
            a.firstCommentAt != null
                ? '${_dt(a.firstCommentAt)}  (${fmtMinutes(a.firstCommentMinutes)})'
                : 'No comment yet',
            dark,
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v, bool dark) => Padding(
    padding: EdgeInsets.symmetric(vertical: 2.h),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 92.w,
          child: Text(
            k,
            style: TextStyle(fontSize: 11.sp, color: _muted(dark)),
          ),
        ),
        Expanded(
          child: Text(
            v,
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: _text(dark),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _tag(String t, Color c) => Container(
    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
    decoration: BoxDecoration(
      color: c.withOpacity(0.18),
      borderRadius: BorderRadius.circular(20.r),
    ),
    child: Text(
      t,
      style: TextStyle(fontSize: 10.sp, fontWeight: FontWeight.w700, color: c),
    ),
  );
}
