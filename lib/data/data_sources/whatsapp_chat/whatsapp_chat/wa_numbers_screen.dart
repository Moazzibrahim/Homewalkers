import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_extras_model.dart';
import 'wa_api.dart';

const _green = Color(0xFF00A884);

/// "Unsend numbers" / "Blocked numbers" (Admin / Manager).
/// Usage: Navigator.push(context, MaterialPageRoute(builder: (_) => const WaNumbersScreen()));
class WaNumbersScreen extends StatefulWidget {
  /// 'unsend' | 'blocked'
  final String initialList;
  const WaNumbersScreen({super.key, this.initialList = 'unsend'});

  @override
  State<WaNumbersScreen> createState() => _WaNumbersScreenState();
}

class _WaNumbersScreenState extends State<WaNumbersScreen> {
  final _api = WaChatApi();
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;

  late String _list = widget.initialList;
  List<WaNumberRow> _rows = [];
  int _page = 1, _pages = 1, _total = 0;
  bool _loading = true, _loadingMore = false;
  String? _error;
  int _req = 0; // ignore stale responses

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.hasClients &&
          _scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
        _loadMore();
      }
    });
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final id = ++_req;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await _api.getNumbers(list: _list, q: _search.text, page: 1);
      if (id != _req || !mounted) return;
      setState(() {
        _rows = p.rows;
        _page = p.page;
        _pages = p.pages;
        _total = p.total;
        _loading = false;
      });
    } on WaApiException catch (e) {
      if (id != _req || !mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || _page >= _pages) return;
    final id = _req;
    setState(() => _loadingMore = true);
    try {
      final p = await _api.getNumbers(
        list: _list,
        q: _search.text,
        page: _page + 1,
      );
      if (id != _req || !mounted) return;
      final known = _rows.map((r) => r.id).toSet();
      setState(() {
        _rows = [..._rows, ...p.rows.where((r) => !known.contains(r.id))];
        _page = p.page;
        _pages = p.pages;
        _total = p.total;
        _loadingMore = false;
      });
    } on WaApiException catch (e) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      _snack(e.message);
    }
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), _load);
  }

  void _setList(String v) {
    if (v == _list) return;
    setState(() {
      _list = v;
      _rows = [];
      _total = 0;
    });
    _load();
  }

  Future<void> _remove(WaNumberRow r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Remove number'),
        content: Text('Remove +${r.phone} from the ${_label.toLowerCase()} list?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _api.removeNumbers(list: _list, ids: [r.id]);
      if (!mounted) return;
      setState(() {
        _rows = _rows.where((x) => x.id != r.id).toList();
        if (_total > 0) _total--;
      });
    } on WaApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _add() async {
    final res = await showDialog<_AddNumbersResult>(
      context: context,
      builder: (_) => _AddNumbersDialog(title: 'Add to $_label'),
    );
    if (res == null) return;
    final text = res.phones;
    final n = res.note;
    // split on new line / comma / semicolon (a "+971 50 ..." number keeps its spaces)
    final list = text
        .split(RegExp(r'[\n,;]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (list.isEmpty) {
      _snack('Enter at least one number');
      return;
    }
    try {
      final r = await _api.addNumbers(list: _list, phones: list, note: n);
      if (!mounted) return;
      _snack('Added ${r['added'] ?? 0}'
          '${(r['already'] ?? 0) != 0 ? ' · ${r['already']} already in the list' : ''}');
      _load();
    } on WaApiException catch (e) {
      _snack(e.message); // 400: no valid numbers
    }
  }

  String get _label => _list == 'blocked' ? 'Blocked' : 'Unsend';

  String _date(DateTime? d) {
    if (d == null) return '';
    final l = d.toLocal();
    return '${l.day}/${l.month}/${l.year}';
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: Text('$_label numbers${_loading ? '' : ' ($_total)'}'),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        onPressed: _add,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 4.h),
            child: Row(
              children: [
                for (final o in const [
                  ['unsend', 'Unsend'],
                  ['blocked', 'Blocked'],
                ]) ...[
                  ChoiceChip(
                    label: Text(o[1]),
                    selected: _list == o[0],
                    showCheckmark: false,
                    onSelected: (_) => _setList(o[0]),
                  ),
                  SizedBox(width: 6.w),
                ],
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(12.w, 4.h, 12.w, 4.h),
            child: TextField(
              controller: _search,
              onChanged: _onSearch,
              decoration: InputDecoration(
                hintText: 'Search by number or name',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                isDense: true,
                filled: true,
                fillColor: dark ? const Color(0xFF202C33) : const Color(0xFFF0F2F5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            SizedBox(height: 10.h),
            ElevatedButton(onPressed: _load, child: const Text('Try again')),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: _rows.isEmpty
          ? ListView(
              children: [
                SizedBox(height: 120.h),
                Center(
                  child: Text(
                    'No numbers',
                    style: TextStyle(fontSize: 14.sp, color: Colors.grey),
                  ),
                ),
              ],
            )
          : ListView.separated(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: _rows.length + (_loadingMore ? 1 : 0),
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                if (i >= _rows.length) {
                  return Padding(
                    padding: EdgeInsets.all(12.r),
                    child: const Center(child: CircularProgressIndicator()),
                  );
                }
                final r = _rows[i];
                final sub = [
                  if (r.note.isNotEmpty) r.note,
                  if (r.addedByName.isNotEmpty) 'by ${r.addedByName}',
                  if (r.at != null) _date(r.at),
                ].join(' · ');
                return ListTile(
                  title: Text(r.name.isEmpty ? '+${r.phone}' : r.name),
                  subtitle: Text(
                    r.name.isEmpty ? sub : '+${r.phone}${sub.isEmpty ? '' : '\n$sub'}',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: r.name.isNotEmpty && sub.isNotEmpty,
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _remove(r),
                  ),
                );
              },
            ),
    );
  }
}


class _AddNumbersResult {
  final String phones, note;
  const _AddNumbersResult(this.phones, this.note);
}

/// Owns its controllers, so they are disposed only after the dialog is fully gone
class _AddNumbersDialog extends StatefulWidget {
  final String title;
  const _AddNumbersDialog({required this.title});
  @override
  State<_AddNumbersDialog> createState() => _AddNumbersDialogState();
}

class _AddNumbersDialogState extends State<_AddNumbersDialog> {
  final _phones = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _phones.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _phones,
              autofocus: true,
              minLines: 3,
              maxLines: 6,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                labelText: 'Numbers (with country code)',
                hintText: '971509585812\n+971 50 123 4567',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
            ),
            SizedBox(height: 10.h),
            TextField(
              controller: _note,
              maxLength: 300,
              decoration: InputDecoration(
                labelText: 'Note (optional)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
            ),
          ],
        ),
      ),
      actionsPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 14.h),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: Size.fromHeight(46.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: Size.fromHeight(46.h),
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                onPressed:
                    () => Navigator.pop(
                      context,
                      _AddNumbersResult(_phones.text, _note.text),
                    ),
                child: const Text('Add'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}