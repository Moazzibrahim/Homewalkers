import 'dart:developer';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/data/data_sources/marketer/edit_lead_api_service.dart';

/// Cubit منفصل عن GetLeadsCubit عشان states الاستلام ماتمسحش القايمة
class LeadReceiveState {
  final int pending;
  final bool isReceiving;

  const LeadReceiveState({this.pending = 0, this.isReceiving = false});
}

class LeadReceiveCubit extends Cubit<LeadReceiveState> {
  final LeadReceiveApiService apiService;

  LeadReceiveCubit(this.apiService) : super(const LeadReceiveState());

  Future<void> loadPendingCount() async {
    try {
      final pending = await apiService.getPendingCount();
      if (!isClosed) emit(LeadReceiveState(pending: pending));
    } catch (e) {
      // 403 للأدوار غير المسموحة (أو endpoint مش موجود على Main): الزرار يختفي
      log("lead-receive count: $e");
      if (!isClosed) emit(const LeadReceiveState());
    }
  }

  Future<BulkReceiveResult> receiveAll() => _receive(all: true);

  Future<BulkReceiveResult> receiveSelected(List<String> ids) =>
      _receive(ids: ids);

  Future<BulkReceiveResult> _receive({
    List<String>? ids,
    bool all = false,
  }) async {
    final oldPending = state.pending;
    emit(LeadReceiveState(pending: oldPending, isReceiving: true));
    try {
      final result = await apiService.receive(ids: ids, all: all);
      if (!isClosed) emit(LeadReceiveState(pending: result.pending));
      return result;
    } catch (_) {
      if (!isClosed) emit(LeadReceiveState(pending: oldPending));
      rethrow;
    }
  }
}
