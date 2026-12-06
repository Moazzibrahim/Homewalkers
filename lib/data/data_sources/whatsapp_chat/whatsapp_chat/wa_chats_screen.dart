// ignore_for_file: unused_local_variable

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'wa_api.dart';
import 'wa_chat_room_screen.dart';
import 'wa_inbox_cubit.dart';
import 'wa_models.dart';
import 'wa_numbers_screen.dart';

class WaColors {
  // Light
  static const bgLight = Color(0xFFEFEAE2);
  static const outLight = Color(0xFFD9FDD3);
  static const inLight = Colors.white;
  static const headerLight = Color(0xFF008069);
  // Dark
  static const bgDark = Color(0xFF0B141A);
  static const outDark = Color(0xFF005C4B);
  static const inDark = Color(0xFF202C33);
  static const headerDark = Color(0xFF202C33);
  // Shared
  static const green = Color(0xFF00A884);
  static const unread = Color(0xFF25D366);
  static const tickBlue = Color(0xFF53BDEB);

  static bool isDark(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark;
}

/// One page for all roles:
/// - Sales: own conversations only (no filter, no assign)
/// - Team Leader / Manager: their team + sales filter + assign
/// - Admin: everything + "Unassigned" + assign
/// - Any other role (Marketer): the server returns 403, so we show a "no access" message
/// Usage: Navigator.push(context, MaterialPageRoute(builder: (_) => const WhatsAppChatsScreen()));
class WhatsAppChatsScreen extends StatelessWidget {
  const WhatsAppChatsScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => WaInboxCubit(WaChatApi())..init(),
    child: const _ChatsView(),
  );
}

class _ChatsView extends StatefulWidget {
  const _ChatsView();
  @override
  State<_ChatsView> createState() => _ChatsViewState();
}

class _ChatsViewState extends State<_ChatsView> {
  final _scroll = ScrollController();
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String? _assignTo; // sales user selected for assignment

  /// Block / delete / unsend-list: Admin & Manager only (Team Leader can assign but not block/delete)
  bool _canManage(WaPermissions? p) {
    final r = (p?.role ?? '').toLowerCase();
    return r == 'admin' || r == 'manager';
  }

  Future<bool> _confirm(
    BuildContext ctx,
    String title,
    String text, {
    String action = 'Confirm',
    bool danger = false,
    IconData icon = Icons.help_outline,
  }) async {
    final dark = WaColors.isDark(ctx);
    final color = danger ? Colors.red : WaColors.green;
    final ok = await showDialog<bool>(
      context: ctx,
      builder:
          (d) => Dialog(
            backgroundColor: dark ? WaColors.headerDark : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(20.w, 22.h, 20.w, 16.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: EdgeInsets.all(12.r),
                    decoration: BoxDecoration(
                      color: color.withOpacity(.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 28.sp),
                  ),
                  SizedBox(height: 14.h),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.sp,
                      height: 1.35,
                      color: dark ? Colors.white70 : Colors.black54,
                    ),
                  ),
                  SizedBox(height: 20.h),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: Size.fromHeight(46.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            side: BorderSide(
                              color: dark ? Colors.white24 : Colors.black12,
                            ),
                            foregroundColor:
                                dark ? Colors.white70 : Colors.black87,
                          ),
                          onPressed: () => Navigator.pop(d, false),
                          child: const Text('Cancel'),
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: Size.fromHeight(46.h),
                            backgroundColor: color,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                          onPressed: () => Navigator.pop(d, true),
                          child: Text(action),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
    );
    return ok == true;
  }

  void _toast(BuildContext ctx, String m) =>
      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _archiveSelected(BuildContext ctx, WaInboxState s) async {
    final cubit = ctx.read<WaInboxCubit>();
    final un = s.view == 'archived';
    final n = await cubit.archiveSelected(archived: !un);
    if (n != null && ctx.mounted) {
      _toast(
        ctx,
        un ? 'Unarchived $n conversation(s)' : 'Archived $n conversation(s)',
      );
    }
  }

  Future<void> _blockSelected(BuildContext ctx, WaInboxState s) async {
    final cubit = ctx.read<WaInboxCubit>();
    final un = s.view == 'blocked';
    if (!un &&
        !await _confirm(
          ctx,
          'Block numbers',
          'Messages from ${s.selected.length} number(s) will be ignored: no new lead, no new conversation and no campaign questions.',
          action: 'Block',
          danger: true,
          icon: Icons.block,
        )) {
      return;
    }
    final n = await cubit.blockSelected(blocked: !un);
    if (n != null && ctx.mounted) {
      _toast(ctx, un ? 'Unblocked $n number(s)' : 'Blocked $n number(s)');
    }
  }

  Future<void> _deleteSelected(BuildContext ctx, WaInboxState s) async {
    final cubit = ctx.read<WaInboxCubit>();
    if (!await _confirm(
      ctx,
      'Delete conversations',
      'Permanently delete ${s.selected.length} conversation(s) and their messages? The leads are not deleted.',
      action: 'Delete',
      danger: true,
      icon: Icons.delete_outline,
    )) {
      return;
    }
    final n = await cubit.deleteSelected();
    if (n != null && ctx.mounted) _toast(ctx, 'Deleted $n conversation(s)');
  }

  Future<void> _addSelectedToUnsend(BuildContext ctx, WaInboxState s) async {
    final cubit = ctx.read<WaInboxCubit>();
    final r = await cubit.addSelectedToNumbers(list: 'unsend');
    if (r != null && ctx.mounted) {
      final already =
          (r['already'] ?? 0) != 0
              ? ' · ${r['already']} already in the list'
              : '';
      _toast(ctx, 'Added ${r['added'] ?? 0} to Unsend$already');
    }
  }

  /// Bottom sheet فيه سيرش للسيلز — بيرجّع القيمة المختارة ('' = all | 'none' | salesId)
  /// Bottom sheet فيه سيرش — بيرجّع id المختار أو null لو اتقفل من غير اختيار
  Future<String?> _showSalesSheet(
    BuildContext ctx, {
    required List<WaSalesOption> options,
    String? selectedId,
  }) {
    final dark = WaColors.isDark(ctx);

    return showModalBottomSheet<String>(
      context: ctx,
      isScrollControlled: true, // عشان الكيبورد ما يغطيش القايمة
      backgroundColor: dark ? WaColors.bgDark : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
      ),
      builder: (sheetCtx) {
        String q = '';
        return StatefulBuilder(
          builder: (_, setSheet) {
            // فلترة محلية بالاسم
            final list =
                options
                    .where(
                      (x) => x.label.toLowerCase().contains(q.toLowerCase()),
                    )
                    .toList();
            return Padding(
              // يرفع الشيت فوق الكيبورد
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
                          hintText: 'Search sales...',
                          prefixIcon: const Icon(
                            Icons.search,
                            color: Colors.grey,
                          ),
                          isDense: true,
                          filled: true,
                          fillColor:
                              dark ? WaColors.inDark : const Color(0xFFF0F2F5),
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
                                        x.id == selectedId
                                            ? const Icon(
                                              Icons.check,
                                              color: WaColors.green,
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

  /// فلتر السيلز في الهيدر ('' = all | 'none' | salesId)
  Future<void> _pickSales(BuildContext ctx, WaInboxState s) async {
    final cubit = ctx.read<WaInboxCubit>();
    final all = <WaSalesOption>[
      const WaSalesOption('', 'All sales'),
      if (s.permissions?.all == true) const WaSalesOption('none', 'Unassigned'),
      ...s.sales,
    ];
    final picked = await _showSalesSheet(
      ctx,
      options: all,
      selectedId: s.salesFilter,
    );
    // null = اتقفل من غير اختيار → منعملش حاجة
    if (picked != null) cubit.setSalesFilter(picked);
  }

  @override
  void initState() {
    super.initState();
    // pagination: near the end of the list -> fetch the next page
    _scroll.addListener(() {
      if (_scroll.hasClients &&
          _scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
        context.read<WaInboxCubit>().loadMore();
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

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 450),
      () => context.read<WaInboxCubit>().setQuery(v),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WaInboxCubit, WaInboxState>(
      listenWhen:
          (p, c) =>
              c.error != null &&
              p.error != c.error &&
              c.status == WaInboxStatus.ready,
      listener: (ctx, s) {
        ScaffoldMessenger.of(
          ctx,
        ).showSnackBar(SnackBar(content: Text(s.error!)));
        ctx.read<WaInboxCubit>().clearError();
      },
      builder: (ctx, s) {
        final dark = WaColors.isDark(ctx);
        return Scaffold(
          backgroundColor: dark ? WaColors.bgDark : Colors.white,
          appBar: _appBar(ctx, s),
          body: _body(ctx, s),
          bottomNavigationBar:
              (s.selecting && s.permissions?.canAssign == true)
                  ? _assignBar(ctx, s)
                  : null,
        );
      },
    );
  }

  // ---------------- AppBar ----------------
  PreferredSizeWidget _appBar(BuildContext ctx, WaInboxState s) {
    final cubit = ctx.read<WaInboxCubit>();
    final dark = WaColors.isDark(ctx);
    if (s.selecting) {
      return AppBar(
        backgroundColor: dark ? WaColors.headerDark : WaColors.headerLight,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: cubit.clearSelection,
        ),
        title: Text('${s.selected.length} selected'),
        actions: [
          TextButton(
            onPressed: cubit.selectAll,
            child: const Text(
              'Select all',
              style: TextStyle(color: Colors.white),
            ),
          ),
          if (s.view != 'blocked')
            IconButton(
              tooltip: s.view == 'archived' ? 'Unarchive' : 'Archive',
              icon: Icon(
                s.view == 'archived'
                    ? Icons.unarchive_outlined
                    : Icons.archive_outlined,
              ),
              onPressed: s.assigning ? null : () => _archiveSelected(ctx, s),
            ),
          if (_canManage(s.permissions))
            PopupMenuButton<String>(
              enabled: !s.assigning,
              onSelected: (v) {
                switch (v) {
                  case 'block':
                    _blockSelected(ctx, s);
                  case 'unsend':
                    _addSelectedToUnsend(ctx, s);
                  case 'delete':
                    _deleteSelected(ctx, s);
                }
              },
              itemBuilder:
                  (_) => [
                    PopupMenuItem(
                      value: 'block',
                      child: Text(s.view == 'blocked' ? 'Unblock' : 'Block'),
                    ),
                    const PopupMenuItem(
                      value: 'unsend',
                      child: Text('Add to Unsend list'),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
            ),
        ],
      );
    }
    return AppBar(
      title: Text(
        'WhatsApp Chats'
        '${s.status == WaInboxStatus.ready ? ' (${s.total})' : ''}',
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: () => cubit.load(silent: true),
        ),
        if (_canManage(s.permissions))
          PopupMenuButton<String>(
            onSelected: (v) {
              Navigator.push(
                ctx,
                MaterialPageRoute(
                  builder: (_) => WaNumbersScreen(initialList: v),
                ),
              );
            },
            itemBuilder:
                (_) => const [
                  PopupMenuItem(value: 'unsend', child: Text('Unsend numbers')),
                  PopupMenuItem(
                    value: 'blocked',
                    child: Text('Blocked numbers'),
                  ),
                ],
          ),
      ],
    );
  }

  // ---------------- Body ----------------
  Widget _body(BuildContext ctx, WaInboxState s) {
    final cubit = ctx.read<WaInboxCubit>();

    if (s.status == WaInboxStatus.loading && s.conversations.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (s.status == WaInboxStatus.forbidden) {
      return _Message(
        icon: Icons.lock_outline,
        text: 'You do not have access to WhatsApp chats',
      );
    }
    if (s.status == WaInboxStatus.error) {
      return _Message(
        icon: Icons.error_outline,
        text: s.error ?? 'Something went wrong',
        action: ElevatedButton(
          onPressed: cubit.init,
          child: const Text('Try again'),
        ),
      );
    }

    final perms = s.permissions;
    return Column(
      children: [
        // --- Search ---
        Padding(
          padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 4.h),
          child: TextField(
            controller: _searchCtrl,
            onChanged: _onSearch,
            decoration: InputDecoration(
              hintText: 'Search by name or number',
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              isDense: true,
              filled: true,
              fillColor:
                  WaColors.isDark(ctx)
                      ? WaColors.inDark
                      : const Color(0xFFF0F2F5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24.r),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        // --- View: Chats / Archived / Blocked ---
        Padding(
          padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 2.h),
          child: Row(
            children: [
              _chip(ctx, 'Chats', s.view == '', () => cubit.setView('')),
              SizedBox(width: 6.w),
              _chip(
                ctx,
                'Archived',
                s.view == 'archived',
                () => cubit.setView('archived'),
              ),
              if (_canManage(perms)) ...[
                SizedBox(width: 6.w),
                _chip(
                  ctx,
                  'Blocked',
                  s.view == 'blocked',
                  () => cubit.setView('blocked'),
                ),
              ],
            ],
          ),
        ),
        // --- All / Unread filter + sales filter (only for roles with canFilter) ---
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          child: Row(
            children: [
              _chip(
                ctx,
                'All',
                !s.unreadOnly,
                () => cubit.setUnreadOnly(false),
              ),
              SizedBox(width: 6.w),
              _chip(
                ctx,
                'Unread',
                s.unreadOnly,
                () => cubit.setUnreadOnly(true),
              ),
              if (perms?.canFilter == true) ...[
                SizedBox(width: 10.w),
                Expanded(
                  child: InkWell(
                    onTap: () => _pickSales(ctx, s),
                    borderRadius: BorderRadius.circular(10.r),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 10.h,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              // اسم السيلز المختار حاليًا
                              s.salesFilter.isEmpty
                                  ? 'All sales'
                                  : s.salesFilter == 'none'
                                  ? 'Unassigned'
                                  : s.sales
                                      .firstWhere(
                                        (x) => x.id == s.salesFilter,
                                        orElse:
                                            () => const WaSalesOption(
                                              '',
                                              'All sales',
                                            ),
                                      )
                                      .label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(12.w, 4.h, 12.w, 0),
          child: Wrap(
            spacing: 6.w,
            children: [
              for (final o in const [
                ['', 'Any'],
                ['interested', 'Interested'],
                ['not_interested', 'Not interested'],
              ])
                _chip(
                  ctx,
                  o[1],
                  s.interest == o[0],
                  () => cubit.setInterest(o[0]),
                ),
            ],
          ),
        ),
        SizedBox(height: 4.h),
        // --- List ---
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => cubit.load(silent: true),
            child:
                s.conversations.isEmpty
                    ? ListView(
                      children: [
                        SizedBox(height: 120.h),
                        Center(
                          child: Text(
                            s.view == 'archived'
                                ? 'No archived conversations'
                                : s.view == 'blocked'
                                ? 'No blocked conversations'
                                : 'No conversations',
                            style: TextStyle(
                              fontSize: 14.sp,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ],
                    )
                    : ListView.separated(
                      controller: _scroll,
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount:
                          s.conversations.length + (s.loadingMore ? 1 : 0),
                      separatorBuilder:
                          (_, __) => Divider(
                            height: 1,
                            indent: 72.w,
                            color:
                                WaColors.isDark(ctx)
                                    ? Colors.white10
                                    : Colors.black12,
                          ),
                      itemBuilder: (_, i) {
                        if (i >= s.conversations.length) {
                          return Padding(
                            padding: EdgeInsets.all(12.r),
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }
                        final c = s.conversations[i];
                        return _ConversationTile(
                          c: c,
                          selecting: s.selecting,
                          selected: s.selected.contains(c.id),
                          // multi-select: archive for everyone, assign / block / delete by role
                          onLongPress: () => cubit.toggleSelect(c.id),
                          onTap: () {
                            if (s.selecting) {
                              cubit.toggleSelect(c.id);
                            } else {
                              cubit.markReadLocal(c.id);
                              Navigator.push(
                                ctx,
                                MaterialPageRoute(
                                  builder:
                                      (_) => WhatsAppChatRoomScreen(
                                        conversation: c,
                                        canTemplate: perms?.canTemplate == true,
                                        // Admin / Manager / Team Leader
                                        canCreateLead: perms?.canAssign == true,
                                        onConversationChanged:
                                            cubit.patchConversation,
                                      ),
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
          ),
        ),
      ],
    );
  }

  Widget _chip(
    BuildContext ctx,
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    final dark = WaColors.isDark(ctx);
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: dark ? WaColors.outDark : const Color(0xFFD9FDD3),
      backgroundColor: dark ? WaColors.inDark : const Color(0xFFF0F2F5),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
      labelStyle: TextStyle(
        fontSize: 13.sp,
        color:
            selected
                ? (dark ? Colors.white : const Color(0xFF008069))
                : (dark ? Colors.white70 : Colors.black54),
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }

  // ---------------- Assign bar ----------------
  Widget _assignBar(BuildContext ctx, WaInboxState s) {
    final dark = WaColors.isDark(ctx);
    final chosen =
        _assignTo == null
            ? null
            : s.sales.where((x) => x.id == _assignTo).firstOrNull?.label;
    return Container(
      decoration: BoxDecoration(
        color: dark ? WaColors.headerDark : Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 12,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 12.h),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(14.r),
                  onTap: () async {
                    final picked = await _showSalesSheet(
                      ctx,
                      options: s.sales,
                      selectedId: _assignTo,
                    );
                    if (picked != null) setState(() => _assignTo = picked);
                  },
                  child: Container(
                    height: 48.h,
                    padding: EdgeInsets.symmetric(horizontal: 12.w),
                    decoration: BoxDecoration(
                      color: dark ? WaColors.inDark : const Color(0xFFF0F2F5),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.person_outline,
                          size: 20.sp,
                          color: chosen == null ? Colors.grey : WaColors.green,
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            chosen ?? 'Choose sales',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.sp,
                              color: chosen == null ? Colors.grey : null,
                              fontWeight:
                                  chosen == null
                                      ? FontWeight.normal
                                      : FontWeight.w500,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.keyboard_arrow_down,
                          color: Colors.grey,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: Size(0, 48.h),
                  padding: EdgeInsets.symmetric(horizontal: 18.w),
                  backgroundColor: WaColors.green,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                      dark ? Colors.white12 : Colors.black12,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                onPressed:
                    (_assignTo == null || s.assigning)
                        ? null
                        : () => _confirmAssign(ctx, s),
                icon:
                    s.assigning
                        ? SizedBox(
                          width: 16.r,
                          height: 16.r,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                        : const Icon(Icons.person_add_alt_1, size: 18),
                label: Text('Assign (${s.selected.length})'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmAssign(BuildContext ctx, WaInboxState s) async {
    final cubit = ctx.read<WaInboxCubit>();
    final name = s.sales.firstWhere((x) => x.id == _assignTo).label;
    final ok = await _confirm(
      ctx,
      'Assign conversations',
      'Assign ${s.selected.length} conversation(s) (their leads) to $name?',
      action: 'Assign',
      icon: Icons.person_add_alt_1,
    );
    if (!ok) return;
    final r = await cubit.assign(_assignTo!);
    if (r == null || !ctx.mounted) return;
    // assigned = moved · already = already theirs · noLead = no lead · notAllowed = out of scope
    final extra = [
      if ((r['created'] ?? 0) != 0) '${r['created']} new lead(s) created',
      if ((r['already'] ?? 0) != 0) '${r['already']} already assigned',
      if ((r['noLead'] ?? 0) != 0) '${r['noLead']} without a lead',
      if ((r['notAllowed'] ?? 0) != 0) '${r['notAllowed']} not allowed',
    ].join(' · ');
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(
        content: Text(
          'Assigned ${r['assigned']} conversation(s)${extra.isEmpty ? '' : ' ($extra)'}',
        ),
      ),
    );
    // up to 5 messages for numbers that could not get a lead (missing CRM defaults)
    final errs =
        (r['createErrors'] as List?)?.map((e) => e.toString()).toList() ?? [];
    if (errs.isNotEmpty) {
      await showDialog<void>(
        context: ctx,
        builder:
            (d) => AlertDialog(
              title: const Text('Some leads could not be created'),
              content: Text(errs.join('\n')),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(d),
                  child: const Text('OK'),
                ),
              ],
            ),
      );
    }
    if (mounted) setState(() => _assignTo = null);
  }
}

// ======================= Conversation tile =======================
class _ConversationTile extends StatelessWidget {
  final WaConversation c;
  final bool selecting, selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  const _ConversationTile({
    required this.c,
    required this.selecting,
    required this.selected,
    required this.onTap,
    this.onLongPress,
  });

  String _preview() {
    final m = c.lastMessage;
    if (m == null) return '';
    final t = m.text.trim();
    if (t.isNotEmpty) return t;
    switch (m.type) {
      case 'image':
        return '📷 Photo';
      case 'video':
        return '🎥 Video';
      case 'audio':
        return '🎤 Audio';
      case 'file':
        return '📄 File';
      case 'location':
        return '📍 Location';
      default:
        return '';
    }
  }

  String _time() {
    final d = c.lastMessage?.at;
    if (d == null) return '';
    return waSameDay(d, DateTime.now()) ? waHm(d) : '${d.day}/${d.month}';
  }

  @override
  Widget build(BuildContext context) {
    final dark = WaColors.isDark(context);
    final lead = c.lead;
    final m = c.lastMessage;
    final titleColor = dark ? Colors.white : Colors.black87;
    final subColor = dark ? Colors.white60 : Colors.black54;

    return Material(
      color: selected ? WaColors.green.withOpacity(.12) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (selecting)
                Padding(
                  padding: EdgeInsetsDirectional.only(end: 8.w, top: 10.h),
                  child: Icon(
                    selected ? Icons.check_circle : Icons.circle_outlined,
                    color: selected ? WaColors.green : Colors.grey,
                  ),
                ),
              CircleAvatar(
                radius: 24.r,
                backgroundColor:
                    dark ? const Color(0xFF2A3942) : const Color(0xFFDFE5E7),
                child: Text(
                  c.title.replaceAll('+', '').trim().isEmpty
                      ? '?'
                      : c.title.replaceAll('+', '').trim()[0].toUpperCase(),
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w600,
                    color: dark ? Colors.white70 : Colors.black54,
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
                        Expanded(
                          child: Text(
                            c.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16.sp,
                              color: titleColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Text(
                          _time(),
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: c.unread > 0 ? WaColors.unread : subColor,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 3.h),
                    Row(
                      children: [
                        if (m != null && m.direction == 'out')
                          Padding(
                            padding: EdgeInsetsDirectional.only(end: 3.w),
                            child: Icon(
                              m.status == 'sent' || m.status == 'accepted'
                                  ? Icons.check
                                  : Icons.done_all,
                              size: 16.sp,
                              color:
                                  m.status == 'read'
                                      ? WaColors.tickBlue
                                      : Colors.grey,
                            ),
                          ),
                        Expanded(
                          child: Text(
                            _preview(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 14.sp, color: subColor),
                          ),
                        ),
                        if (c.unread > 0)
                          Container(
                            margin: EdgeInsetsDirectional.only(start: 6.w),
                            constraints: BoxConstraints(
                              minWidth: 20.r,
                              minHeight: 20.r,
                            ),
                            padding: EdgeInsets.symmetric(horizontal: 5.w),
                            decoration: const BoxDecoration(
                              color: WaColors.unread,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${c.unread}',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (c.archived || c.blocked) ...[
                      SizedBox(height: 5.h),
                      Wrap(
                        spacing: 4.w,
                        children: [
                          if (c.archived) _Tag('Archived', Colors.orange),
                          if (c.blocked) _Tag('Blocked', Colors.red),
                        ],
                      ),
                    ],
                    if (lead != null) ...[
                      SizedBox(height: 5.h),
                      Wrap(
                        spacing: 4.w,
                        runSpacing: 4.h,
                        children: [
                          if (lead.salesName.isNotEmpty)
                            _Tag(lead.salesName, Colors.blue),
                          if (lead.project.isNotEmpty)
                            _Tag(lead.project, Colors.grey),
                          if (lead.stage.isNotEmpty)
                            _Tag(lead.stage, WaColors.green),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color color;
  const _Tag(this.text, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.h),
    decoration: BoxDecoration(
      color: color.withOpacity(.12),
      borderRadius: BorderRadius.circular(6.r),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 10.sp, color: color.withOpacity(.95)),
    ),
  );
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  final Widget? action;
  const _Message({required this.icon, required this.text, this.action});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: EdgeInsets.all(24.r),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48.sp, color: Colors.grey),
          SizedBox(height: 10.h),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.sp),
          ),
          if (action != null) ...[SizedBox(height: 12.h), action!],
        ],
      ),
    ),
  );
}
