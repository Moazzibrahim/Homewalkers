// lib/presentation/screens/Admin/audit_logs_screen.dart
// ignore_for_file: deprecated_member_use, use_build_context_synchronously
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/data_sources/Data/crm_client_api.dart';
import 'package:homewalkers_app/data/data_sources/get_all_users_for_signup_api_service.dart';
import 'package:homewalkers_app/data/models/all_users_model_for_add_users.dart';
import 'package:homewalkers_app/presentation/screens/activity/audit_logs.dart';
import 'package:homewalkers_app/presentation/widgets/custom_app_bar.dart';

// ═══════════════════════════════════════════════════════════════════════
// Helpers
// ═══════════════════════════════════════════════════════════════════════

bool _dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _p2(int v) => v.toString().padLeft(2, '0');

/// أي وقت بيتحول لتوقيت دبي (UTC+4) بغض النظر عن توقيت الموبايل
DateTime _dubai(DateTime d) => d.toUtc().add(const Duration(hours: 4));

/// تاريخ النهارده بتوقيت دبي (من غير وقت)
DateTime _dubaiToday() {
  final n = _dubai(DateTime.now());
  return DateTime(n.year, n.month, n.day);
}

/// 02:30 PM
String _time12(DateTime d) {
  final x = _dubai(d);
  final h = x.hour % 12 == 0 ? 12 : x.hour % 12;
  final ap = x.hour >= 12 ? 'PM' : 'AM';
  return '${_p2(h)}:${_p2(x.minute)} $ap';
}

/// 4 Dec 2026, 02:30 PM
String _dt(DateTime? d) {
  if (d == null) return '—';
  final x = _dubai(d);
  return '${x.day} ${_months[x.month - 1]} ${x.year}, ${_time12(d)}';
}

/// 4 Dec · 02:30 PM
String _dtShort(DateTime? d) {
  if (d == null) return '—';
  final x = _dubai(d);
  return '${x.day} ${_months[x.month - 1]} · ${_time12(d)}';
}

String _d(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

String _rangeText(DateTimeRange r) =>
    r.start == r.end ? _d(r.start) : '${_d(r.start)} → ${_d(r.end)}';

String _dayKey(DateTime? d) {
  if (d == null) return 'unknown';
  final x = _dubai(d);
  return '${x.year}-${x.month}-${x.day}';
}

String _dayLabel(DateTime? d) {
  if (d == null) return 'Unknown date';
  final x = _dubai(d);
  final t = _dubaiToday();
  final diff =
      DateTime.utc(
        t.year,
        t.month,
        t.day,
      ).difference(DateTime.utc(x.year, x.month, x.day)).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return '${_weekdays[x.weekday - 1]}, ${x.day} ${_months[x.month - 1]} ${x.year}';
}

final _isoRe = RegExp(r'^\d{4}-\d{2}-\d{2}T');

String _val(dynamic v, {int max = 300}) {
  if (v == null) return '—';
  final s = (v is Map || v is List) ? jsonEncode(v) : v.toString();
  if (s.isEmpty) return '—';
  return s.length > max ? '${s.substring(0, max)}…' : s;
}

/// قيمة جاهزة للعرض: اسم بدل الـ id، ووقت دبي AM/PM لو التاريخ ISO
String _pretty(AuditDetail d, dynamic v) {
  if (v == null) return '—';
  if (v is Map || v is List) return _val(v);
  final s = d.display(v);
  if (_isoRe.hasMatch(s)) {
    final dt = DateTime.tryParse(s);
    if (dt != null) return _dt(dt);
  }
  return _val(s);
}

IconData _actionIcon(String a) =>
    a == 'create'
        ? Icons.add_circle_outline
        : a == 'delete'
        ? Icons.delete_outline
        : Icons.edit_outlined;

Color _actionColor(String a) =>
    a == 'create'
        ? const Color(0xFF16A34A)
        : a == 'delete'
        ? const Color(0xFFDC2626)
        : const Color(0xFF2563EB);

String _actionLabel(String a) =>
    a == 'create'
        ? 'Created'
        : a == 'delete'
        ? 'Deleted'
        : 'Updated';

String _initials(String n) {
  final p = n.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (p.isEmpty) return '?';
  if (p.length == 1) return p[0][0].toUpperCase();
  return (p[0][0] + p[1][0]).toUpperCase();
}

Widget _pill(String text, Color c, {IconData? icon, double? size}) => Container(
  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
  decoration: BoxDecoration(
    color: c.withOpacity(0.12),
    borderRadius: BorderRadius.circular(20.r),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (icon != null) ...[
        Icon(icon, size: 12.sp, color: c),
        SizedBox(width: 4.w),
      ],
      Flexible(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: size ?? 11.sp,
            fontWeight: FontWeight.w700,
            color: c,
          ),
        ),
      ),
    ],
  ),
);

// ═══════════════════════════════════════════════════════════════════════
// Screen
// ═══════════════════════════════════════════════════════════════════════

class AuditLogsScreen extends StatelessWidget {
  const AuditLogsScreen({super.key});
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => AuditLogsCubit()..load()),
      BlocProvider(create: (_) => AuditFacetsCubit()..load()),
    ],
    child: const _AuditView(),
  );
}

class _AuditView extends StatefulWidget {
  const _AuditView();
  @override
  State<_AuditView> createState() => _AuditViewState();
}

class _AuditViewState extends State<_AuditView> {
  final _scroll = ScrollController();
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String? _action, _model, _user, _docId, _docLabel;
  String? _modelLabel, _userLabel;
  DateTimeRange? _range;
  List<UserData>? _activeUsers;

  Future<List<UserData>> _loadActiveUsers() async {
    if (_activeUsers != null && _activeUsers!.isNotEmpty) return _activeUsers!;
    try {
      final res = await GetAllUsersForSignupApiService().getUsers();
      final list =
          (res?.data ?? [])
              .where((u) => (u.active ?? false) && (u.id ?? '').isNotEmpty)
              .toList()
            ..sort(
              (a, b) => (a.name ?? '').toLowerCase().compareTo(
                (b.name ?? '').toLowerCase(),
              ),
            );
      _activeUsers = list;
      return list;
    } catch (_) {
      return [];
    }
  }

  int get _activeFilters =>
      (_model != null ? 1 : 0) +
      (_user != null ? 1 : 0) +
      (_range != null ? 1 : 0);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.hasClients &&
          _scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
        context.read<AuditLogsCubit>().loadMore();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _apply() {
    context.read<AuditLogsCubit>().setFilters(
      AuditFilters(
        action: _action,
        model: _model,
        user: _user,
        docId: _docId,
        q: _searchCtrl.text.trim().isEmpty ? null : _searchCtrl.text.trim(),
        from: _range?.start,
        to: _range?.end,
      ),
    );
  }

  // ───────────── اختيار يوزر (بحث + فلتر بالدور) ─────────────
  Future<String?> _pickUser(
    BuildContext ctx,
    List<UserData> users,
    String? current,
  ) {
    String q = '';
    String role = 'All';
    final roles = <String>[
      'All',
      ...{...users.map((u) => u.role ?? '').where((r) => r.isNotEmpty)},
    ];
    return showDialog<String>(
      context: ctx,
      builder:
          (dctx) => StatefulBuilder(
            builder: (dctx, set) {
              final list =
                  users
                      .where(
                        (u) =>
                            (role == 'All' || u.role == role) &&
                            (u.name ?? '').toLowerCase().contains(
                              q.toLowerCase(),
                            ),
                      )
                      .toList();
              return AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20.r),
                ),
                title: const Text('Select user'),
                contentPadding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
                content: SizedBox(
                  width: double.maxFinite,
                  height: 380.h,
                  child: Column(
                    children: [
                      TextField(
                        decoration: InputDecoration(
                          hintText: 'Search name',
                          prefixIcon: const Icon(Icons.search),
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        onChanged: (v) => set(() => q = v),
                      ),
                      SizedBox(height: 8.h),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children:
                              roles
                                  .map(
                                    (r) => Padding(
                                      padding: EdgeInsets.only(right: 6.w),
                                      child: ChoiceChip(
                                        label: Text(
                                          r,
                                          style: TextStyle(fontSize: 12.sp),
                                        ),
                                        selected: role == r,
                                        showCheckmark: false,
                                        onSelected: (_) => set(() => role = r),
                                      ),
                                    ),
                                  )
                                  .toList(),
                        ),
                      ),
                      Expanded(
                        child:
                            list.isEmpty
                                ? const Center(child: Text('No users'))
                                : ListView.builder(
                                  itemCount: list.length,
                                  itemBuilder: (_, i) {
                                    final u = list[i];
                                    return ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      selected: u.id == current,
                                      leading: CircleAvatar(
                                        radius: 16.r,
                                        backgroundColor: Constants
                                            .mainlightmodecolor
                                            .withOpacity(0.12),
                                        child: Text(
                                          _initials(u.name ?? ''),
                                          style: TextStyle(
                                            fontSize: 11.sp,
                                            fontWeight: FontWeight.w700,
                                            color: Constants.mainlightmodecolor,
                                          ),
                                        ),
                                      ),
                                      title: Text(
                                        u.name ?? 'No name',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      subtitle: Text(u.role ?? ''),
                                      onTap: () => Navigator.pop(dctx, u.id),
                                    );
                                  },
                                ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dctx, ''), // '' = كل اليوزرز
                    child: const Text('All users'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(dctx),
                    child: const Text('Cancel'),
                  ),
                ],
              );
            },
          ),
    );
  }

  // ───────────── شيت الفلاتر ─────────────
  Future<void> _openFilters() async {
    final facetsCubit = context.read<AuditFacetsCubit>();
    if (facetsCubit.state.data == null)
      await facetsCubit.load(); // لو فشلت قبل كده
    final users = await _loadActiveUsers();
    if (!mounted) return;
    final facets = facetsCubit.state.data; // لسه محتاجينها لقايمة الـ Section
    String? model = _model, user = _user;
    String? modelLabel = _modelLabel, userLabel = _userLabel;
    DateTimeRange? range = _range;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder:
          (ctx) => StatefulBuilder(
            builder: (ctx, set) {
              // التواريخ بتتحسب على توقيت دبي مش توقيت الموبايل
              DateTimeRange lastDays(int d) {
                final today = _dubaiToday();
                return DateTimeRange(
                  start: today.subtract(Duration(days: d - 1)),
                  end: today,
                );
              }

              Widget presetChip(String label, DateTimeRange r) => Padding(
                padding: EdgeInsets.only(right: 6.w),
                child: ChoiceChip(
                  label: Text(label, style: TextStyle(fontSize: 12.sp)),
                  selected: range == r,
                  showCheckmark: false,
                  onSelected: (_) => set(() => range = r),
                ),
              );

              final today = _dubaiToday();
              final yesterday = today.subtract(const Duration(days: 1));

              return Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  color: Constants.mainlightmodecolor,
                                  size: 22.sp,
                                ),
                                SizedBox(width: 8.w),
                                Text(
                                  'Filters',
                                  style: TextStyle(
                                    fontSize: 18.sp,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 16.h),

                            // Section
                            DropdownButtonFormField<String?>(
                              value: model,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Section',
                                prefixIcon: const Icon(Icons.category_outlined),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: null,
                                  child: Text('All'),
                                ),
                                ...?facets?.models.map(
                                  (m) => DropdownMenuItem(
                                    value: m.id,
                                    child: Text('${m.label} (${m.n})'),
                                  ),
                                ),
                              ],
                              onChanged:
                                  (v) => set(() {
                                    model = v;
                                    modelLabel =
                                        facets?.models
                                            .where((m) => m.id == v)
                                            .map((m) => m.label)
                                            .firstOrNull;
                                  }),
                            ),
                            SizedBox(height: 14.h),

                            // User / Sales
                            InkWell(
                              borderRadius: BorderRadius.circular(12.r),
                              onTap: () async {
                                if (users.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Could not load users'),
                                    ),
                                  );
                                  return;
                                }
                                final id = await _pickUser(ctx, users, user);
                                if (id == null) return;
                                set(() {
                                  if (id.isEmpty) {
                                    user = null;
                                    userLabel = null;
                                  } else {
                                    user = id;
                                    userLabel =
                                        users
                                            .firstWhere((u) => u.id == id)
                                            .name ??
                                        'User';
                                  }
                                });
                              },
                              child: InputDecorator(
                                decoration: InputDecoration(
                                  labelText: 'User / Sales',
                                  prefixIcon: const Icon(Icons.person_outline),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                  suffixIcon: const Icon(Icons.arrow_drop_down),
                                ),
                                child: Text(
                                  userLabel ?? 'All users',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            SizedBox(height: 18.h),

                            // Dates
                            Text(
                              'DATE  ·  Dubai time',
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: Colors.grey,
                              ),
                            ),
                            SizedBox(height: 6.h),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  presetChip('Today', lastDays(1)),
                                  presetChip(
                                    'Yesterday',
                                    DateTimeRange(
                                      start: yesterday,
                                      end: yesterday,
                                    ),
                                  ),
                                  presetChip('7 days', lastDays(7)),
                                  presetChip('30 days', lastDays(30)),
                                ],
                              ),
                            ),
                            SizedBox(height: 8.h),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                              ),
                              icon: const Icon(Icons.date_range),
                              label: Text(
                                range == null
                                    ? 'Pick custom range'
                                    : _rangeText(range!),
                              ),
                              onPressed: () async {
                                final r = await showDateRangePicker(
                                  context: ctx,
                                  firstDate: DateTime(2024),
                                  lastDate: _dubaiToday(),
                                  initialDateRange: range,
                                );
                                if (r != null) set(() => range = r);
                              },
                            ),
                            if (range != null)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton(
                                  onPressed: () => set(() => range = null),
                                  child: const Text('Clear dates'),
                                ),
                              ),
                            SizedBox(height: 12.h),
                          ],
                        ),
                      ),
                    ),

                    // الفوتر ثابت وبعيد عن الـ home indicator
                    Container(
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Colors.grey.withOpacity(0.25)),
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 10.h),
                          child: Row(
                            children: [
                              TextButton(
                                onPressed:
                                    () => set(() {
                                      model = null;
                                      modelLabel = null;
                                      user = null;
                                      userLabel = null;
                                      range = null;
                                    }),
                                child: const Text('Clear all'),
                              ),
                              const Spacer(),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Constants.mainlightmodecolor,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 28.w,
                                    vertical: 12.h,
                                  ),
                                ),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text(
                                  'Apply',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
    );

    if (ok == true) {
      setState(() {
        _model = model;
        _modelLabel = modelLabel;
        _user = user;
        _userLabel = userLabel;
        _range = range;
      });
      _apply();
    }
  }

  void _openDetail(AuditRow r) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder:
          (_) => BlocProvider(
            create: (_) => AuditDetailCubit(r.id)..load(),
            child: _DetailSheet(
              row: r,
              onFilterDoc: () {
                Navigator.pop(context);
                setState(() {
                  _docId = r.docId;
                  _docLabel = r.docLabel;
                });
                _apply();
              },
            ),
          ),
    );
  }

  // ───────────── UI pieces ─────────────

  Widget _searchBar(bool dark) => Padding(
    padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 6.h),
    child: Container(
      decoration: BoxDecoration(
        color: dark ? const Color(0xff1e1e1e) : Colors.white,
        borderRadius: BorderRadius.circular(26.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (_) {
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 450), _apply);
          setState(() {}); // عشان زرار المسح
        },
        decoration: InputDecoration(
          hintText: 'Search item, user or field',
          hintStyle: TextStyle(fontSize: 14.sp, color: Colors.grey),
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          suffixIcon:
              _searchCtrl.text.isEmpty
                  ? null
                  : IconButton(
                    icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() {});
                      _apply();
                    },
                  ),
          isDense: true,
          contentPadding: EdgeInsets.symmetric(vertical: 14.h),
          border: InputBorder.none,
        ),
      ),
    ),
  );

  Widget _actionChip(String? value, String label, bool dark) {
    final selected = _action == value;
    final c =
        value == null ? Constants.mainlightmodecolor : _actionColor(value);
    return Padding(
      padding: EdgeInsets.only(right: 6.w),
      child: GestureDetector(
        onTap: () {
          setState(() => _action = value);
          _apply();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
          decoration: BoxDecoration(
            color:
                selected
                    ? c
                    : (dark ? const Color(0xff2a2a2a) : Colors.grey.shade100),
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (value != null) ...[
                Icon(
                  _actionIcon(value),
                  size: 14.sp,
                  color: selected ? Colors.white : c,
                ),
                SizedBox(width: 4.w),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color:
                      selected
                          ? Colors.white
                          : (dark
                              ? Colors.grey.shade400
                              : Colors.grey.shade700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inputChip({
    required String label,
    IconData? icon,
    required VoidCallback onDeleted,
  }) => Padding(
    padding: EdgeInsets.only(right: 6.w),
    child: InputChip(
      avatar: icon == null ? null : Icon(icon, size: 16),
      label: Text(label, style: TextStyle(fontSize: 12.sp)),
      onDeleted: onDeleted,
      visualDensity: VisualDensity.compact,
    ),
  );

  Widget _chipsRow(bool dark) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.symmetric(horizontal: 12.w),
    child: Row(
      children: [
        _actionChip(null, 'All', dark),
        _actionChip('create', 'Created', dark),
        _actionChip('update', 'Updated', dark),
        _actionChip('delete', 'Deleted', dark),
        if (_model != null)
          _inputChip(
            label: _modelLabel ?? _model!,
            icon: Icons.category_outlined,
            onDeleted: () {
              setState(() {
                _model = null;
                _modelLabel = null;
              });
              _apply();
            },
          ),
        if (_user != null)
          _inputChip(
            label: _userLabel ?? 'User',
            icon: Icons.person,
            onDeleted: () {
              setState(() {
                _user = null;
                _userLabel = null;
              });
              _apply();
            },
          ),
        if (_range != null)
          _inputChip(
            label: _rangeText(_range!),
            icon: Icons.date_range,
            onDeleted: () {
              setState(() => _range = null);
              _apply();
            },
          ),
        if (_docId != null)
          _inputChip(
            label: 'Item: ${_docLabel ?? _docId}',
            icon: Icons.link,
            onDeleted: () {
              setState(() {
                _docId = null;
                _docLabel = null;
              });
              _apply();
            },
          ),
      ],
    ),
  );

  Widget _dayHeader(String label) => Padding(
    padding: EdgeInsets.fromLTRB(4.w, 10.h, 4.w, 8.h),
    child: Row(
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
            color: Colors.grey,
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(child: Divider(color: Colors.grey.withOpacity(0.3))),
      ],
    ),
  );

  Widget _emptyState() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: EdgeInsets.all(18.r),
          decoration: BoxDecoration(
            color: Colors.grey.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.history_toggle_off,
            size: 34.sp,
            color: Colors.grey,
          ),
        ),
        SizedBox(height: 12.h),
        Text(
          'No activity found',
          style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 4.h),
        Text(
          'Try changing the filters or the search',
          style: TextStyle(fontSize: 12.sp, color: Colors.grey),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final dark = _dark(context);
    return Scaffold(
      backgroundColor:
          dark ? Constants.backgroundDarkmode : Constants.backgroundlightmode,
      appBar: CustomAppBar(
        title: 'Activity Log',
        onBack: () => Navigator.pop(context),
        extraActions: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                icon: const Icon(Icons.filter_list),
                onPressed: _openFilters,
              ),
              if (_activeFilters > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$_activeFilters',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          _searchBar(dark),
          _chipsRow(dark),
          SizedBox(height: 4.h),
          Expanded(
            child: BlocBuilder<AuditLogsCubit, AuditState>(
              builder: (context, s) {
                if (s.status == LoadStatus.loading && s.rows.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (s.status == LoadStatus.failure) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 36,
                        ),
                        SizedBox(height: 8.h),
                        Text(s.error ?? 'Something went wrong'),
                        TextButton(
                          onPressed:
                              () => context.read<AuditLogsCubit>().load(),
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  );
                }
                if (s.rows.isEmpty) return _emptyState();

                // نجمّع بالأيام (بتوقيت دبي)
                final items = <Object>[];
                String? lastKey;
                for (final r in s.rows) {
                  final k = _dayKey(r.at);
                  if (k != lastKey) {
                    items.add(_dayLabel(r.at));
                    lastKey = k;
                  }
                  items.add(r);
                }

                return RefreshIndicator(
                  onRefresh: () => context.read<AuditLogsCubit>().load(),
                  child: ListView.builder(
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      12.r,
                      0,
                      12.r,
                      12.r + MediaQuery.of(context).padding.bottom,
                    ),
                    itemCount: items.length + 1 + (s.loadingMore ? 1 : 0),
                    itemBuilder: (_, i) {
                      // أول عنصر: العدد الإجمالي
                      if (i == 0) {
                        return Padding(
                          padding: EdgeInsets.only(top: 6.h, left: 4.w),
                          child: Text(
                            '${s.total} activities',
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: Colors.grey,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }
                      final idx = i - 1;
                      if (idx >= items.length) {
                        return Padding(
                          padding: EdgeInsets.all(12.r),
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }
                      final it = items[idx];
                      if (it is String) return _dayHeader(it);
                      final r = it as AuditRow;
                      return _AuditCard(
                        row: r,
                        dark: dark,
                        onTap: () => _openDetail(r),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Card
// ═══════════════════════════════════════════════════════════════════════

class _AuditCard extends StatelessWidget {
  final AuditRow row;
  final bool dark;
  final VoidCallback onTap;
  const _AuditCard({
    required this.row,
    required this.dark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final r = row;
    final c = _actionColor(r.action);
    final title = r.docLabel.isEmpty ? r.docId : r.docLabel;
    final entity = r.entity.isEmpty ? r.model : r.entity;
    final shown = r.changedFields.take(3).toList();
    final more = r.changedFields.length - shown.length;

    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Material(
        color: dark ? const Color(0xff1e1e1e) : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        elevation: 0,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16.r),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(dark ? 0.3 : 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // شريط اللون على الجنب حسب نوع العملية
                  Container(
                    width: 4.w,
                    decoration: BoxDecoration(
                      color: c,
                      borderRadius: BorderRadius.horizontal(
                        left: Radius.circular(16.r),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.all(12.r),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    _pill(
                                      _actionLabel(r.action),
                                      c,
                                      icon: _actionIcon(r.action),
                                    ),
                                    SizedBox(width: 6.w),
                                    Flexible(
                                      child: _pill(entity, Colors.blueGrey),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Icon(
                                Icons.access_time,
                                size: 12.sp,
                                color: Colors.grey,
                              ),
                              SizedBox(width: 3.w),
                              Text(
                                r.at == null ? '—' : _time12(r.at!),
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 8.h),
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 11.r,
                                backgroundColor: c.withOpacity(0.12),
                                child: Text(
                                  _initials(r.actor.name),
                                  style: TextStyle(
                                    fontSize: 9.sp,
                                    fontWeight: FontWeight.w800,
                                    color: c,
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: Text(
                                  '${r.actor.name}${r.actor.role.isEmpty ? '' : '  ·  ${r.actor.role}'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (shown.isNotEmpty) ...[
                            SizedBox(height: 8.h),
                            Wrap(
                              spacing: 4.w,
                              runSpacing: 4.h,
                              children: [
                                for (final f in shown)
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 7.w,
                                      vertical: 2.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.withOpacity(0.14),
                                      borderRadius: BorderRadius.circular(6.r),
                                    ),
                                    child: Text(
                                      f,
                                      style: TextStyle(
                                        fontSize: 10.5.sp,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                                if (more > 0)
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 7.w,
                                      vertical: 2.h,
                                    ),
                                    child: Text(
                                      '+$more more',
                                      style: TextStyle(
                                        fontSize: 10.5.sp,
                                        fontWeight: FontWeight.w700,
                                        color: c,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(right: 6.w),
                    child: Icon(
                      Icons.chevron_right,
                      color: Colors.grey.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Detail sheet
// ═══════════════════════════════════════════════════════════════════════

class _DetailSheet extends StatelessWidget {
  final AuditRow row;
  final VoidCallback onFilterDoc;
  const _DetailSheet({required this.row, required this.onFilterDoc});

  Widget _section(String t, Color c) => Padding(
    padding: EdgeInsets.only(top: 18.h, bottom: 8.h),
    child: Row(
      children: [
        Container(
          width: 4.w,
          height: 14.h,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(2.r),
          ),
        ),
        SizedBox(width: 8.w),
        Text(
          t,
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
            color: Colors.grey,
          ),
        ),
      ],
    ),
  );

  Widget _infoRow(IconData icon, String k, String v) => Padding(
    padding: EdgeInsets.symmetric(vertical: 5.h),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16.sp, color: Colors.grey),
        SizedBox(width: 8.w),
        SizedBox(
          width: 62.w,
          child: Text(k, style: TextStyle(fontSize: 12.sp, color: Colors.grey)),
        ),
        Expanded(
          child: SelectableText(
            v,
            style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  Widget _valueBox(String label, String text, Color c) => Container(
    width: double.infinity,
    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
    decoration: BoxDecoration(
      color: c.withOpacity(0.08),
      borderRadius: BorderRadius.circular(10.r),
      border: Border.all(color: c.withOpacity(0.25)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
            color: c,
          ),
        ),
        SizedBox(height: 2.h),
        SelectableText(
          text,
          style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );

  Widget _kvBox(String k, String v, Color c) => Container(
    margin: EdgeInsets.only(bottom: 6.h),
    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
    decoration: BoxDecoration(
      color: c.withOpacity(0.07),
      borderRadius: BorderRadius.circular(10.r),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          k,
          style: TextStyle(
            fontSize: 11.sp,
            fontWeight: FontWeight.w800,
            color: c,
          ),
        ),
        SizedBox(height: 2.h),
        SelectableText(v, style: TextStyle(fontSize: 12.5.sp)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final dark = _dark(context);
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final ac = _actionColor(row.action);
    final title = row.docLabel.isEmpty ? row.docId : row.docLabel;
    final entity = row.entity.isEmpty ? row.model : row.entity;
    final cardColor =
        dark ? const Color(0xff1e1e1e) : Colors.grey.withOpacity(0.07);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder:
          (
            ctx,
            controller,
          ) => BlocBuilder<AuditDetailCubit, LoadState<AuditDetail>>(
            builder: (ctx, st) {
              final d = st.data;
              return ListView(
                controller: controller,
                padding: EdgeInsets.fromLTRB(
                  16.r,
                  10.r,
                  16.r,
                  16.r + bottomInset,
                ),
                children: [
                  Center(
                    child: Container(
                      width: 40.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(2.r),
                      ),
                    ),
                  ),
                  SizedBox(height: 14.h),

                  // Header
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(10.r),
                        decoration: BoxDecoration(
                          color: ac.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _actionIcon(row.action),
                          color: ac,
                          size: 22.sp,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 4.h),
                            Row(
                              children: [
                                _pill(_actionLabel(row.action), ac),
                                SizedBox(width: 6.w),
                                _pill(entity, Colors.blueGrey),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  // Info card
                  Container(
                    padding: EdgeInsets.all(12.r),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Column(
                      children: [
                        _infoRow(
                          Icons.person_outline,
                          'By',
                          '${row.actor.name}${row.actor.role.isEmpty ? '' : ' · ${row.actor.role}'}'
                              '${row.actor.email.isEmpty ? '' : '\n${row.actor.email}'}',
                        ),
                        _infoRow(
                          Icons.schedule,
                          'When',
                          '${_dt(row.at)}  (Dubai)',
                        ),
                      ],
                    ),
                  ),
                  if (d == null && st.status != LoadStatus.failure)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  if (st.status == LoadStatus.failure)
                    Padding(
                      padding: EdgeInsets.only(top: 16.h),
                      child: Text(st.error ?? 'Could not load details'),
                    ),
                  if (d != null) ...[
                    // Request details (collapsed)
                    if (d.request.ip.isNotEmpty || d.request.url.isNotEmpty)
                      Theme(
                        data: Theme.of(
                          context,
                        ).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          childrenPadding: EdgeInsets.only(bottom: 8.h),
                          title: Text(
                            'Request details',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.grey,
                            ),
                          ),
                          children: [
                            _infoRow(
                              Icons.http,
                              'Request',
                              '${d.request.method} ${d.request.url}',
                            ),
                            _infoRow(Icons.public, 'IP', d.request.ip),
                            _infoRow(
                              Icons.phone_android,
                              'Device',
                              d.request.userAgent,
                            ),
                          ],
                        ),
                      ),
                    // Changes
                    _section(
                      row.action == 'create'
                          ? 'CREATED WITH'
                          : row.action == 'delete'
                          ? 'DELETED DATA'
                          : 'CHANGES',
                      ac,
                    ),
                    if (d.changes.isNotEmpty)
                      ...d.changes.map(
                        (c) => Container(
                          margin: EdgeInsets.only(bottom: 8.h),
                          padding: EdgeInsets.all(12.r),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.path,
                                style: TextStyle(
                                  fontSize: 12.5.sp,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              _valueBox(
                                'BEFORE',
                                _pretty(d, c.from),
                                const Color(0xFFDC2626),
                              ),
                              Center(
                                child: Icon(
                                  Icons.arrow_downward_rounded,
                                  size: 16.sp,
                                  color: Colors.grey,
                                ),
                              ),
                              _valueBox(
                                'AFTER',
                                _pretty(d, c.to),
                                const Color(0xFF16A34A),
                              ),
                            ],
                          ),
                        ),
                      )
                    else ...[
                      ...(row.action == 'delete' ? d.before : d.after).entries
                          .map(
                            (e) => _kvBox(
                              e.key,
                              _pretty(d, e.value),
                              row.action == 'delete'
                                  ? const Color(0xFFDC2626)
                                  : const Color(0xFF16A34A),
                            ),
                          ),
                      if ((row.action == 'delete' ? d.before : d.after).isEmpty)
                        Text(
                          'No field details',
                          style: TextStyle(fontSize: 12.sp, color: Colors.grey),
                        ),
                    ],
                    if (d.truncated)
                      Text(
                        '(details were truncated)',
                        style: TextStyle(fontSize: 11.sp, color: Colors.grey),
                      ),
                    // History timeline
                    if (d.history.length > 1) ...[
                      _section('HISTORY OF THIS ITEM', Colors.blueGrey),
                      ...List.generate(d.history.length, (i) {
                        final h = d.history[i];
                        final hc = _actionColor(h.action);
                        final isCurrent = h.id == row.id;
                        final last = i == d.history.length - 1;
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                width: 28.w,
                                child: Column(
                                  children: [
                                    Container(
                                      padding: EdgeInsets.all(4.r),
                                      decoration: BoxDecoration(
                                        color: hc.withOpacity(0.15),
                                        shape: BoxShape.circle,
                                        border:
                                            isCurrent
                                                ? Border.all(
                                                  color: hc,
                                                  width: 1.5,
                                                )
                                                : null,
                                      ),
                                      child: Icon(
                                        _actionIcon(h.action),
                                        size: 12.sp,
                                        color: hc,
                                      ),
                                    ),
                                    if (!last)
                                      Expanded(
                                        child: Container(
                                          width: 1.5,
                                          color: Colors.grey.withOpacity(0.3),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(bottom: 12.h),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${h.actor} · ${_actionLabel(h.action)}',
                                              style: TextStyle(
                                                fontSize: 12.sp,
                                                fontWeight:
                                                    isCurrent
                                                        ? FontWeight.w800
                                                        : FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          if (isCurrent)
                                            _pill('This one', hc, size: 9.5.sp),
                                        ],
                                      ),
                                      Text(
                                        _dtShort(h.at),
                                        style: TextStyle(
                                          fontSize: 10.5.sp,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      if (h.fields.isNotEmpty)
                                        Text(
                                          h.fields.join(', '),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.sp,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],

                    SizedBox(height: 8.h),
                    if (row.docId.isNotEmpty)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        onPressed: onFilterDoc,
                        icon: const Icon(Icons.history),
                        label: const Text('Show all activity for this item'),
                      ),
                  ],
                ],
              );
            },
          ),
    );
  }
}
