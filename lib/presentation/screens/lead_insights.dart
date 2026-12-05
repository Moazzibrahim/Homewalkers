// lib/data/data_sources/crm/lead_insights.dart
// Section 3 — Lead creation date resets + sales response speed
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/data/data_sources/Data/crm_client_api.dart';

int? _intN(dynamic v) => (v as num?)?.toInt();

/// يمنع الـ emit بعد close (طلبات لسه راجعة بعد ما الشاشة اتقفلت)
mixin SafeEmit<S> on Cubit<S> {
  @override
  void emit(S state) {
    if (isClosed) return;
    super.emit(state);
  }
}

/// 90 -> "1h 30m" | 1500 -> "1d 1h" | null -> "—"
String fmtMinutes(int? m) {
  if (m == null) return '—';
  if (m < 60) return '${m}m';
  if (m < 1440) {
    final h = m ~/ 60;
    final r = m % 60;
    return r == 0 ? '${h}h' : '${h}h ${r}m';
  }
  final d = m ~/ 1440;
  final h = (m % 1440) ~/ 60;
  return h == 0 ? '${d}d' : '${d}d ${h}h';
}

/// يتحط في body بتاع assign / bulk-assign (3.6).
/// السيرفر بيتجاهل الحقلين لو اليوزر مش Admin/Marketer.
Map<String, dynamic> resetCreationBody(bool reset, DateTime? at) => {
  if (reset) 'resetcreationdate': true,
  if (reset && at != null) 'resetcreationdateAt': at.toUtc().toIso8601String(),
};

// =============================== Models ===============================

class CreationReset {
  final DateTime? at;
  final String by, byName, byRole, source, salesId, salesName;
  const CreationReset(
    this.at,
    this.by,
    this.byName,
    this.byRole,
    this.source,
    this.salesId,
    this.salesName,
  );
  factory CreationReset.fromJson(Map<String, dynamic> j) => CreationReset(
    jDate(j['at']),
    jStr(j['by']),
    jStr(j['byName']),
    jStr(j['byRole']),
    jStr(j['source']),
    jStr(j['sales']),
    jStr(j['salesName']),
  );
}

/// registeredAt = original createdAt (never changes)
/// displayedAt  = what the user should see (lastResetCreationDate || createdAt)
class CreationInfo {
  final DateTime? registeredAt, displayedAt, lastResetAt;
  final int resetCount;

  /// Only returned for Admin / Marketer — empty list for everyone else
  final List<CreationReset> resets;
  const CreationInfo(
    this.registeredAt,
    this.displayedAt,
    this.lastResetAt,
    this.resetCount,
    this.resets,
  );

  bool get wasReset => lastResetAt != null;

  /// التاريخ اللي يتعرض في كل الشاشات
  DateTime? get shown => displayedAt ?? lastResetAt ?? registeredAt;

  factory CreationInfo.fromJson(Map<String, dynamic> j) {
    final resets = jList(j['resets'], CreationReset.fromJson);
    return CreationInfo(
      jDate(j['registeredAt']),
      jDate(j['displayedAt']),
      jDate(j['lastResetAt']),
      j['resetCount'] == null ? resets.length : jInt(j['resetCount']),
      resets,
    );
  }
}

class AssignmentResponse {
  final String assignId, leadId, salesId, salesName;
  final DateTime? assignedAt, receivedAt, firstCommentAt;

  /// tracked | log-activity | null (not received yet)
  final String? receiveSource;
  final int? receiveMinutes, firstCommentMinutes;

  /// the lead was moved to another sales after this assignment
  final bool movedOn;

  const AssignmentResponse({
    required this.assignId,
    required this.leadId,
    required this.salesId,
    required this.salesName,
    required this.assignedAt,
    required this.receivedAt,
    required this.firstCommentAt,
    required this.receiveSource,
    required this.receiveMinutes,
    required this.firstCommentMinutes,
    required this.movedOn,
  });

  bool get pending => receivedAt == null;

  factory AssignmentResponse.fromJson(Map<String, dynamic> j) =>
      AssignmentResponse(
        assignId: jStr(j['assignId']),
        leadId: jStr(j['leadId']),
        salesId: jStr(j['salesId']),
        salesName: jStr(j['salesName']),
        assignedAt: jDate(j['assignedAt']),
        receivedAt: jDate(j['receivedAt']),
        firstCommentAt: jDate(j['firstCommentAt']),
        receiveSource: j['receiveSource']?.toString(),
        receiveMinutes: _intN(j['receiveMinutes']),
        firstCommentMinutes: _intN(j['firstCommentMinutes']),
        movedOn: j['movedOn'] == true,
      );
}

class LeadResponseInfo {
  final CreationInfo creation;

  /// show the "Reset creation date" button only when true
  final bool canReset;
  final List<AssignmentResponse> assignments;
  const LeadResponseInfo(this.creation, this.canReset, this.assignments);

  factory LeadResponseInfo.fromJson(Map<String, dynamic> j) => LeadResponseInfo(
    CreationInfo.fromJson(jMap(j['creation'])),
    j['canReset'] == true,
    jList(j['assignments'], AssignmentResponse.fromJson),
  );
}

class ResponseStats {
  final int assigned, received, commented, pending;
  final int? avgReceiveMinutes,
      medianReceiveMinutes,
      avgFirstCommentMinutes,
      medianFirstCommentMinutes;
  const ResponseStats({
    required this.assigned,
    required this.received,
    required this.commented,
    required this.pending,
    required this.avgReceiveMinutes,
    required this.medianReceiveMinutes,
    required this.avgFirstCommentMinutes,
    required this.medianFirstCommentMinutes,
  });
  factory ResponseStats.fromJson(Map<String, dynamic> j) => ResponseStats(
    assigned: jInt(j['assigned']),
    received: jInt(j['received']),
    commented: jInt(j['commented']),
    pending: jInt(j['pending']),
    avgReceiveMinutes: _intN(j['avgReceiveMinutes']),
    medianReceiveMinutes: _intN(j['medianReceiveMinutes']),
    avgFirstCommentMinutes: _intN(j['avgFirstCommentMinutes']),
    medianFirstCommentMinutes: _intN(j['medianFirstCommentMinutes']),
  );
}

class SalesResponseRow {
  final String salesId, salesName;
  final ResponseStats stats;
  const SalesResponseRow(this.salesId, this.salesName, this.stats);
  factory SalesResponseRow.fromJson(Map<String, dynamic> j) => SalesResponseRow(
    jStr(j['salesId']),
    jStr(j['salesName']),
    ResponseStats.fromJson(j),
  );
}

class ResponseReport {
  final DateTime? from, to;
  final ResponseStats totals;
  final List<SalesResponseRow> sales; // fastest -> slowest

  /// true when the period has more than 50,000 assignments
  final bool truncated;
  const ResponseReport(
    this.from,
    this.to,
    this.totals,
    this.sales,
    this.truncated,
  );

  factory ResponseReport.fromJson(Map<String, dynamic> j) => ResponseReport(
    jDate(j['from']),
    jDate(j['to']),
    ResponseStats.fromJson(jMap(j['totals'])),
    jList(j['sales'], SalesResponseRow.fromJson),
    j['truncated'] == true,
  );
}

// =============================== Service ===============================

class LeadInsightsService {
  final CrmApiClient _api;
  LeadInsightsService({CrmApiClient? api}) : _api = api ?? CrmApiClient();

  /// 3.1 — Lead details -> "Response time" + creation date (all roles)
  Future<LeadResponseInfo> response(String leadId) async =>
      LeadResponseInfo.fromJson(
        jMap(await _api.get('/lead-insights/$leadId/response')),
      );

  /// 3.2 — Admin / Manager / Marketer. Period max = 1 year
  Future<ResponseReport> responseReport({
    DateTime? from,
    DateTime? to,
    List<String>? salesIds,
  }) async => ResponseReport.fromJson(
    jMap(
      await _api.get(
        '/lead-insights/response-report',
        query: {
          'from': from == null ? null : CrmDate.q(from),
          'to': to == null ? null : CrmDate.q(to),
          'sales': salesIds,
        },
      ),
    ),
  );

  /// 3.3 — Admin / Marketer
  Future<CreationInfo> creationResets(String leadId) async =>
      CreationInfo.fromJson(
        jMap(await _api.get('/lead-insights/$leadId/creation-resets')),
      );

  /// 3.4 — Admin / Marketer. [source] = 'merge' (default) | 'assign'.
  /// [at] empty or in the future = now. createdAt is never touched.
  Future<CreationInfo> resetCreationDate(
    String leadId, {
    String source = 'merge',
    DateTime? at,
    String? salesId,
  }) async => CreationInfo.fromJson(
    jMap(
      await _api.post(
        '/lead-insights/$leadId/reset-creation-date',
        body: {
          'source': source,
          if (at != null) 'at': at.toUtc().toIso8601String(),
          if (salesId != null && salesId.isNotEmpty) 'salesId': salesId,
        },
      ),
    ),
  );
}

// =============================== Cubits ===============================

/// Lead details screen: BlocProvider(create: (_) => LeadInsightsCubit(leadId)..load())
class LeadInsightsCubit extends Cubit<LoadState<LeadResponseInfo>>
    with SafeEmit<LoadState<LeadResponseInfo>> {
  final LeadInsightsService _svc;
  final String leadId;
  LeadInsightsCubit(this.leadId, {LeadInsightsService? service})
    : _svc = service ?? LeadInsightsService(),
      super(const LoadState());

  /// بيحتفظ بالداتا القديمة وقت الريفريش عشان الكارت ما يرجعش سبينر.
  Future<void> load() async {
    emit(LoadState(status: LoadStatus.loading, data: state.data));
    try {
      emit(
        LoadState(
          status: LoadStatus.success,
          data: await _svc.response(leadId),
        ),
      );
    } on CrmApiException catch (e) {
      emit(
        LoadState(
          status: LoadStatus.failure,
          data: state.data,
          error: e.message,
        ),
      );
    } catch (e) {
      emit(
        LoadState(
          status: LoadStatus.failure,
          data: state.data,
          error: 'Error: $e',
        ),
      );
    }
  }

  /// Returns null on success, or the server error message (403 / 404 ...)
  Future<String?> resetCreationDate({
    String source = 'merge',
    DateTime? at,
    String? salesId,
  }) async {
    try {
      await _svc.resetCreationDate(
        leadId,
        source: source,
        at: at,
        salesId: salesId,
      );
      await load();
      return null;
    } on CrmApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Error: $e';
    }
  }
}

class ResponseReportCubit extends Cubit<LoadState<ResponseReport>>
    with SafeEmit<LoadState<ResponseReport>> {
  final LeadInsightsService _svc;
  ResponseReportCubit({LeadInsightsService? service})
    : _svc = service ?? LeadInsightsService(),
      super(const LoadState());

  Future<void> load({
    DateTime? from,
    DateTime? to,
    List<String>? salesIds,
  }) async {
    emit(LoadState(status: LoadStatus.loading, data: state.data));
    try {
      final r = await _svc.responseReport(
        from: from,
        to: to,
        salesIds: salesIds,
      );
      emit(LoadState(status: LoadStatus.success, data: r));
    } on CrmApiException catch (e) {
      emit(LoadState(status: LoadStatus.failure, error: e.message));
    } catch (e) {
      emit(LoadState(status: LoadStatus.failure, error: 'Error: $e'));
    }
  }
}
