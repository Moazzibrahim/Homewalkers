import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'wa_api.dart';
import 'wa_socket.dart';

/// State = عدد المحادثات الغير مقروءة (للـ badge بتاع زرار الواتساب)
class WaUnreadCubit extends Cubit<int> {
  final WaChatApi _api;
  StreamSubscription? _upSub, _revSub, _reSub;
  Timer? _debounce;

  WaUnreadCubit(this._api) : super(0);

  /// نادي عليها مرة واحدة من initState
  Future<void> init() async {
    try {
      // الـ socket singleton، لو متوصل قبل كده connect() بترجع على طول
      await WaSocketService.instance.connect();
    } catch (_) {}

    final sock = WaSocketService.instance;
    // أي تحديث / سحب محادثة / إعادة اتصال => نعيد الحساب (debounced)
    _upSub = sock.updates.listen((_) => _scheduleRefresh());
    _revSub = sock.revokes.listen((_) => _scheduleRefresh());
    _reSub = sock.resyncs.listen((_) => _scheduleRefresh());

    await refresh();
  }

  void _scheduleRefresh() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), refresh);
  }

  /// بنطلب محادثات unread بس بـ limit=1 ونقرأ الـ total (طلب خفيف)
  Future<void> refresh() async {
    try {
      final p = await _api.getConversations(page: 1, limit: 1, unreadOnly: true);
      if (!isClosed) emit(p.total);
    } catch (_) {
      // فشل / Marketer (403) => نسيب الرقم زي ما هو
    }
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    _upSub?.cancel();
    _revSub?.cancel();
    _reSub?.cancel();
    return super.close();
  }
}