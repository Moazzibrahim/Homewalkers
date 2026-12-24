import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_api_service.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_model.dart';

abstract class LinkedLeadsState {}

class LinkedLeadsLoading extends LinkedLeadsState {}

class LinkedLeadsLoaded extends LinkedLeadsState {
  final LinkedLeadsData data;
  LinkedLeadsLoaded(this.data);
}

class LinkedLeadsError extends LinkedLeadsState {
  final String message;
  LinkedLeadsError(this.message);
}

class LinkedLeadsCubit extends Cubit<LinkedLeadsState> {
  final String leadId;
  final LinkedLeadsApiService api;

  LinkedLeadsCubit(this.leadId, {LinkedLeadsApiService? service})
    : api = service ?? LinkedLeadsApiService(),
      super(LinkedLeadsLoading());

  Future<void> load() async {
    emit(LinkedLeadsLoading());
    try {
      final data = await api.fetch(leadId);
      if (!isClosed) emit(LinkedLeadsLoaded(data));
    } catch (e) {
      if (!isClosed) emit(LinkedLeadsError(e.toString()));
    }
  }

  // العمليات بترجع null لو نجحت، أو رسالة الخطأ عشان الفورم يعرضها
  Future<String?> _run(Future<LinkedLeadsData> Function() action) async {
    try {
      final data = await action();
      if (!isClosed) emit(LinkedLeadsLoaded(data));
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> addDeal(Map<String, dynamic> body) =>
      _run(() => api.addDeal(leadId, body));

  Future<String?> addReferral(Map<String, dynamic> body) =>
      _run(() => api.addReferral(leadId, body));

  Future<String?> removeDeal(String dealId) =>
      _run(() => api.removeDeal(leadId, dealId));
}
