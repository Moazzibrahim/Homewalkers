// lib/presentation/screens/Admin/audit_logs_screen.dart
// ignore_for_file: deprecated_member_use, use_build_context_synchronously
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/data_sources/Data/crm_client_api.dart';
import 'package:homewalkers_app/presentation/screens/activity/audit_logs.dart';
import 'package:homewalkers_app/presentation/widgets/custom_app_bar.dart';

bool _dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

String _dt(DateTime? d) {
  if (d == null) return '—';
  final x = d.toUtc().add(const Duration(hours: 4)); // Dubai
  String p(int v) => v.toString().padLeft(2, '0');
  return '${p(x.day)}/${p(x.month)}/${x.year} ${p(x.hour)}:${p(x.minute)}';
}

String _d(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

String _rangeText(DateTimeRange r) =>
    r.start == r.end ? _d(r.start) : '${_d(r.start)} → ${_d(r.end)}';

String _val(dynamic v) {
  if (v == null) return '—';
  final s = (v is Map || v is List) ? jsonEncode(v) : v.toString();
  return s.length > 140 ? '${s.substring(0, 140)}…' : (s.isEmpty ? '—' : s);
}

IconData _actionIcon(String a) =>
    a == 'create'
        ? Icons.add_circle_outline
        : a == 'delete'
        ? Icons.delete_outline
        : Icons.edit_outlined;

Color _actionColor(String a) =>
    a == 'create'
        ? Colors.green
        : a == 'delete'
        ? Colors.red
        : const Color(0xFF2563EB);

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
    List<AuditFacet> users,
    String? current,
  ) {
    String q = '';
    String role = 'All';
    final roles = <String>[
      'All',
      ...{...users.map((u) => u.role).where((r) => r.isNotEmpty)},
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
                            u.label.toLowerCase().contains(q.toLowerCase()),
                      )
                      .toList();
              return AlertDialog(
                title: const Text('Select user'),
                contentPadding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
                content: SizedBox(
                  width: double.maxFinite,
                  height: 380.h,
                  child: Column(
                    children: [
                      TextField(
                        decoration: const InputDecoration(
                          hintText: 'Search name',
                          prefixIcon: Icon(Icons.search),
                          isDense: true,
                          border: OutlineInputBorder(),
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
                                      title: Text(
                                        u.label,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      subtitle: Text(u.role),
                                      trailing: Text(
                                        '${u.n}',
                                        style: const TextStyle(
                                          color: Colors.grey,
                                        ),
                                      ),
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
    final facets = context.read<AuditFacetsCubit>().state.data;
    String? model = _model, user = _user;
    String? modelLabel = _modelLabel, userLabel = _userLabel;
    DateTimeRange? range = _range;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true, // يبعد عن النوتش من فوق
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder:
          (ctx) => StatefulBuilder(
            builder: (ctx, set) {
              DateTimeRange lastDays(int d) {
                final n = DateTime.now();
                final today = DateTime(n.year, n.month, n.day);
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

              final n = DateTime.now();
              final today = DateTime(n.year, n.month, n.day);
              final yesterday = today.subtract(const Duration(days: 1));

              return Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // المحتوى بيسكرول لو الشاشة صغيرة
                    Flexible(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Filters',
                              style: TextStyle(
                                fontSize: 18.sp,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 16.h),

                            // Section
                            DropdownButtonFormField<String?>(
                              value: model,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Section',
                                border: OutlineInputBorder(),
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
                              borderRadius: BorderRadius.circular(4.r),
                              onTap:
                                  facets == null
                                      ? null
                                      : () async {
                                        final id = await _pickUser(
                                          ctx,
                                          facets.users,
                                          user,
                                        );
                                        if (id == null) return;
                                        set(() {
                                          if (id.isEmpty) {
                                            user = null;
                                            userLabel = null;
                                          } else {
                                            user = id;
                                            userLabel =
                                                facets.users
                                                    .firstWhere(
                                                      (u) => u.id == id,
                                                    )
                                                    .label;
                                          }
                                        });
                                      },
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'User / Sales',
                                  border: OutlineInputBorder(),
                                  suffixIcon: Icon(Icons.arrow_drop_down),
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
                              'DATE',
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
                                  lastDate: DateTime.now(),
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

                    // الفوتر ثابت وبعيد عن الـ home indicator / النوتش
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(18.r)),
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
          // بادج بعدد الفلاتر الشغالة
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
          Padding(
            padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 4.h),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 450), _apply);
              },
              decoration: InputDecoration(
                hintText: 'Search item, user or field',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                isDense: true,
                filled: true,
                fillColor: dark ? const Color(0xff1e1e1e) : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 12.w),
            child: Row(
              children: [
                for (final a in const [
                  [null, 'All'],
                  ['create', 'Created'],
                  ['update', 'Updated'],
                  ['delete', 'Deleted'],
                ])
                  Padding(
                    padding: EdgeInsets.only(right: 6.w),
                    child: ChoiceChip(
                      label: Text(a[1]!, style: TextStyle(fontSize: 12.sp)),
                      selected: _action == a[0],
                      showCheckmark: false,
                      onSelected: (_) {
                        setState(() => _action = a[0]);
                        _apply();
                      },
                    ),
                  ),
                // الفلاتر الشغالة ظاهرة وتتشال بضغطة
                if (_model != null)
                  Padding(
                    padding: EdgeInsets.only(right: 6.w),
                    child: InputChip(
                      label: Text(
                        _modelLabel ?? _model!,
                        style: TextStyle(fontSize: 12.sp),
                      ),
                      onDeleted: () {
                        setState(() {
                          _model = null;
                          _modelLabel = null;
                        });
                        _apply();
                      },
                    ),
                  ),
                if (_user != null)
                  Padding(
                    padding: EdgeInsets.only(right: 6.w),
                    child: InputChip(
                      avatar: const Icon(Icons.person, size: 16),
                      label: Text(
                        _userLabel ?? 'User',
                        style: TextStyle(fontSize: 12.sp),
                      ),
                      onDeleted: () {
                        setState(() {
                          _user = null;
                          _userLabel = null;
                        });
                        _apply();
                      },
                    ),
                  ),
                if (_range != null)
                  Padding(
                    padding: EdgeInsets.only(right: 6.w),
                    child: InputChip(
                      avatar: const Icon(Icons.date_range, size: 16),
                      label: Text(
                        _rangeText(_range!),
                        style: TextStyle(fontSize: 12.sp),
                      ),
                      onDeleted: () {
                        setState(() => _range = null);
                        _apply();
                      },
                    ),
                  ),
                if (_docId != null)
                  InputChip(
                    label: Text(
                      'Item: ${_docLabel ?? _docId}',
                      style: TextStyle(fontSize: 12.sp),
                    ),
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
          ),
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
                if (s.rows.isEmpty)
                  return const Center(child: Text('No activity found'));
                return RefreshIndicator(
                  onRefresh: () => context.read<AuditLogsCubit>().load(),
                  child: ListView.builder(
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      12.r,
                      12.r,
                      12.r,
                      12.r + MediaQuery.of(context).padding.bottom,
                    ),
                    itemCount: s.rows.length + (s.loadingMore ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i >= s.rows.length) {
                        return Padding(
                          padding: EdgeInsets.all(12.r),
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }
                      final r = s.rows[i];
                      final c = _actionColor(r.action);
                      return InkWell(
                        onTap: () => _openDetail(r),
                        borderRadius: BorderRadius.circular(14.r),
                        child: Container(
                          margin: EdgeInsets.only(bottom: 8.h),
                          padding: EdgeInsets.all(12.r),
                          decoration: BoxDecoration(
                            color:
                                dark ? const Color(0xff1e1e1e) : Colors.white,
                            borderRadius: BorderRadius.circular(14.r),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: EdgeInsets.all(8.r),
                                decoration: BoxDecoration(
                                  color: c.withOpacity(0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  _actionIcon(r.action),
                                  color: c,
                                  size: 20.sp,
                                ),
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${r.entity.isEmpty ? r.model : r.entity} · ${r.docLabel.isEmpty ? r.docId : r.docLabel}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14.sp,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(height: 2.h),
                                    Text(
                                      '${r.actor.name}${r.actor.role.isEmpty ? '' : ' (${r.actor.role})'}',
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    if (r.changedFields.isNotEmpty)
                                      Text(
                                        r.changedFields.join(', '),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.sp,
                                          color: Colors.grey,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Text(
                                _dt(r.at),
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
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

class _DetailSheet extends StatelessWidget {
  final AuditRow row;
  final VoidCallback onFilterDoc;
  const _DetailSheet({required this.row, required this.onFilterDoc});

  Widget _kv(String k, String v) => Padding(
    padding: EdgeInsets.symmetric(vertical: 3.h),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 90.w,
          child: Text(k, style: TextStyle(fontSize: 12.sp, color: Colors.grey)),
        ),
        Expanded(
          child: SelectableText(
            v,
            style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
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
                  16.r,
                  16.r,
                  16.r + bottomInset,
                ),
                children: [
                  Row(
                    children: [
                      Icon(
                        _actionIcon(row.action),
                        color: _actionColor(row.action),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          '${row.action.toUpperCase()} · ${row.entity.isEmpty ? row.model : row.entity}',
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  _kv('Item', row.docLabel.isEmpty ? row.docId : row.docLabel),
                  _kv(
                    'By',
                    '${row.actor.name} · ${row.actor.role}\n${row.actor.email}',
                  ),
                  _kv('When', _dt(row.at)),
                  if (d == null && st.status != LoadStatus.failure)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  if (st.status == LoadStatus.failure)
                    Text(st.error ?? 'Could not load details'),
                  if (d != null) ...[
                    if (d.request.ip.isNotEmpty ||
                        d.request.url.isNotEmpty) ...[
                      _kv('Request', '${d.request.method} ${d.request.url}'),
                      _kv('IP', d.request.ip),
                      _kv('Device', d.request.userAgent),
                    ],
                    Divider(height: 24.h),
                    Text(
                      'CHANGES',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: Colors.grey,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    if (d.changes.isNotEmpty)
                      ...d.changes.map(
                        (c) => Padding(
                          padding: EdgeInsets.symmetric(vertical: 4.h),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.path,
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${_val(d.display(c.from))}  →  ${_val(d.display(c.to))}',
                                style: TextStyle(fontSize: 12.sp),
                              ),
                            ],
                          ),
                        ),
                      )
                    else ...[
                      ...(row.action == 'delete' ? d.before : d.after).entries
                          .map((e) => _kv(e.key, _val(d.display(e.value)))),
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
                    if (d.history.length > 1) ...[
                      Divider(height: 24.h),
                      Text(
                        'HISTORY OF THIS ITEM',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          color: Colors.grey,
                        ),
                      ),
                      ...d.history.map(
                        (h) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            _actionIcon(h.action),
                            size: 18,
                            color: _actionColor(h.action),
                          ),
                          title: Text(
                            '${h.actor} · ${h.action}',
                            style: TextStyle(fontSize: 12.sp),
                          ),
                          subtitle: Text(
                            h.fields.join(', '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.sp),
                          ),
                          trailing: Text(
                            _dt(h.at),
                            style: TextStyle(
                              fontSize: 10.sp,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ),
                    ],
                    SizedBox(height: 8.h),
                    if (row.docId.isNotEmpty)
                      OutlinedButton.icon(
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
