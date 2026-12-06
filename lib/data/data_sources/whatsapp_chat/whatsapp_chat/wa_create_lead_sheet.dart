import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_extras_model.dart';

import 'wa_models.dart';
import 'wa_room_cubit.dart';

const _green = Color(0xFF00A884);

/// Opens the "Create lead" sheet for the conversation of [WaRoomCubit] found in [context].
/// Returns the conversation after linking (has leadId + lead) or null if cancelled / failed.
///
/// Admin / Manager / Team Leader only (the server answers 403 for anyone else).
Future<WaConversation?> showWaCreateLeadSheet(BuildContext context) {
  final cubit = context.read<WaRoomCubit>();
  return showModalBottomSheet<WaConversation>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
    ),
    builder:
        (_) =>
            BlocProvider.value(value: cubit, child: const _CreateLeadSheet()),
  );
}

class _CreateLeadSheet extends StatefulWidget {
  const _CreateLeadSheet();
  @override
  State<_CreateLeadSheet> createState() => _CreateLeadSheetState();
}

class _CreateLeadSheetState extends State<_CreateLeadSheet> {
  final _name = TextEditingController();
  WaLeadOptions? _opt;
  bool _loading = true, _saving = false;

  // selected ids ('' / null = not chosen -> the server default is used)
  String? _project, _channel, _campaign, _way, _stage, _sales;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final o = await context.read<WaRoomCubit>().loadLeadOptions();
    if (!mounted) return;
    if (o == null) {
      Navigator.pop(context); // the error is shown by the room's snackbar
      return;
    }
    String? pick(String key) {
      final id = o.defaults[key] ?? '';
      return o.list(key).any((x) => x.id == id) ? id : null;
    }

    setState(() {
      _opt = o;
      _name.text = o.defaults['name'] ?? '';
      _project = pick('project');
      _channel = pick('channel');
      _campaign = pick('campaignId');
      _way = pick('communicationway');
      _stage = pick('stage');
      _loading = false;
    });
  }

  // The 4 required fields (when the server has no default for them)
  bool get _valid =>
      _project != null && _channel != null && _campaign != null && _way != null;

  Future<void> _save() async {
    setState(() => _saving = true);
    final c = await context.read<WaRoomCubit>().createLead(
      name: _name.text.trim(),
      project: _project,
      channel: _channel,
      campaignId: _campaign,
      communicationway: _way,
      stage: _stage,
      sales: _sales,
    );
    if (!mounted) return;
    if (c == null) {
      setState(() => _saving = false); // stay open so the user can fix it
    } else {
      Navigator.pop(context, c);
    }
  }

  /// Searchable picker (bottom sheet with a search field). Returns the id ('' = Default) or null if dismissed.
  Future<String?> _pick(
    String title,
    List<WaOption> items, {
    String? selected,
    bool allowDefault = false,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final all = <WaOption>[
      if (allowDefault) const WaOption('', 'Default'),
      ...items,
    ];
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
      ),
      builder: (sheetCtx) {
        String q = '';
        return StatefulBuilder(
          builder: (_, setSheet) {
            final list =
                all
                    .where(
                      (x) => x.label.toLowerCase().contains(q.toLowerCase()),
                    )
                    .toList();
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
              ),
              child: SizedBox(
                height: MediaQuery.of(sheetCtx).size.height * 0.6,
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 6.h),
                      child: TextField(
                        autofocus: true,
                        onChanged: (v) => setSheet(() => q = v),
                        decoration: InputDecoration(
                          hintText: 'Search $title...',
                          prefixIcon: const Icon(
                            Icons.search,
                            color: Colors.grey,
                          ),
                          isDense: true,
                          filled: true,
                          fillColor:
                              dark
                                  ? const Color(0xFF202C33)
                                  : const Color(0xFFF0F2F5),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24.r),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child:
                          list.isEmpty
                              ? Center(
                                child: Text(
                                  'No results',
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    color: Colors.grey,
                                  ),
                                ),
                              )
                              : ListView.builder(
                                itemCount: list.length,
                                itemBuilder: (_, i) {
                                  final x = list[i];
                                  return ListTile(
                                    title: Text(
                                      x.label,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    trailing:
                                        x.id == (selected ?? '')
                                            ? const Icon(
                                              Icons.check,
                                              color: _green,
                                            )
                                            : null,
                                    onTap: () => Navigator.pop(sheetCtx, x.id),
                                  );
                                },
                              ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _drop(
    String label,
    String key,
    String? value,
    ValueChanged<String?> onChanged, {
    bool required = false,
  }) {
    final items = _opt!.list(key);
    final cur = items.where((x) => x.id == value).firstOrNull;
    final text = cur?.label ?? (required ? '' : 'Default');
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: InkWell(
        borderRadius: BorderRadius.circular(10.r),
        onTap:
            _saving
                ? null
                : () async {
                  final id = await _pick(
                    label,
                    items,
                    selected: value,
                    allowDefault: !required,
                  );
                  if (id != null) onChanged(id);
                },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: required ? '$label *' : label,
            isDense: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10.r),
            ),
          ),
          child: Row(
            children: [
              Expanded(child: Text(text, overflow: TextOverflow.ellipsis)),
              const Icon(Icons.arrow_drop_down),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = _opt;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child:
          _loading || o == null
              ? SizedBox(
                height: 200.h,
                child: const Center(child: CircularProgressIndicator()),
              )
              : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(16.r, 16.r, 16.r, 8.r),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              width: 40.w,
                              height: 4.h,
                              margin: EdgeInsets.only(bottom: 12.h),
                              decoration: BoxDecoration(
                                color: Colors.grey.withOpacity(.4),
                                borderRadius: BorderRadius.circular(2.r),
                              ),
                            ),
                          ),
                          Text(
                            'Create lead',
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (o.source != 'none' && o.sourceName.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.only(top: 4.h),
                              child: Text(
                                'Defaults taken from: ${o.sourceName}',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          SizedBox(height: 12.h),
                          TextField(
                            controller: _name,
                            enabled: !_saving,
                            decoration: InputDecoration(
                              labelText: 'Name',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                            ),
                          ),
                          SizedBox(height: 10.h),
                          _drop(
                            'Project',
                            'project',
                            _project,
                            (v) => setState(() => _project = v),
                            required: true,
                          ),
                          _drop(
                            'Channel',
                            'channel',
                            _channel,
                            (v) => setState(() => _channel = v),
                            required: true,
                          ),
                          _drop(
                            'Campaign',
                            'campaignId',
                            _campaign,
                            (v) => setState(() => _campaign = v),
                            required: true,
                          ),
                          _drop(
                            'Communication way',
                            'communicationway',
                            _way,
                            (v) => setState(() => _way = v),
                            required: true,
                          ),
                          _drop(
                            'Stage',
                            'stage',
                            _stage ?? '',
                            (v) => setState(() => _stage = v),
                          ),
                          _drop(
                            'Sales',
                            'sales',
                            _sales ?? '',
                            (v) => setState(() => _sales = v),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Pinned button, kept clear of the notch / home indicator / nav bar
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16.r, 4.r, 16.r, 12.r),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: Size.fromHeight(48.h),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14.r),
                                ),
                              ),
                              onPressed:
                                  _saving ? null : () => Navigator.pop(context),
                              child: const Text('Cancel'),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            flex: 2,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                minimumSize: Size.fromHeight(48.h),
                                backgroundColor: _green,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14.r),
                                ),
                              ),
                              onPressed: (_valid && !_saving) ? _save : null,
                              icon:
                                  _saving
                                      ? SizedBox(
                                        width: 18.r,
                                        height: 18.r,
                                        child: const CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                      : const Icon(
                                        Icons.person_add_alt_1,
                                        size: 18,
                                      ),
                              label: const Text('Create lead'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
    );
  }
}
