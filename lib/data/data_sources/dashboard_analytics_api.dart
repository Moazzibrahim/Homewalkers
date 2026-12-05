// lib/data/data_sources/crm/dashboard_analytics.dart
// Section 1 — Analytics Dashboard (Admin / Manager only)
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/data/data_sources/Data/crm_client_api.dart';
import 'package:homewalkers_app/presentation/screens/lead_insights.dart';

// =============================== Models ===============================

class DashRange {
  final String tz, from, to, prevFrom, prevTo;
  final int days;
  const DashRange(
    this.tz,
    this.from,
    this.to,
    this.days, {
    this.prevFrom = '',
    this.prevTo = '',
  });
  factory DashRange.fromJson(Map<String, dynamic> j) => DashRange(
    jStr(j['tz']),
    jStr(j['from']),
    jStr(j['to']),
    jInt(j['days']),
    prevFrom: jStr(j['prevFrom']),
    prevTo: jStr(j['prevTo']),
  );
}

/// { cur, prev, change% } — change can be null when the previous period is 0
class KpiCmp {
  final double cur, prev;
  final double? change;
  const KpiCmp(this.cur, this.prev, this.change);
  factory KpiCmp.fromJson(Map<String, dynamic> j) =>
      KpiCmp(jDouble(j['cur']), jDouble(j['prev']), jDoubleN(j['change']));
}

class DashKpis {
  final int total,
      unassigned,
      assigned,
      noComment,
      leadsTouched,
      delayed,
      threshold;
  final KpiCmp newLeads, doneDeals, conversion, comments;
  final double delayedPct, avgDaysInStage;

  const DashKpis({
    required this.total,
    required this.unassigned,
    required this.assigned,
    required this.noComment,
    required this.leadsTouched,
    required this.delayed,
    required this.threshold,
    required this.newLeads,
    required this.doneDeals,
    required this.conversion,
    required this.comments,
    required this.delayedPct,
    required this.avgDaysInStage,
  });

  factory DashKpis.fromJson(Map<String, dynamic> j) {
    final comments = jMap(j['comments']);
    final delayed = jMap(j['delayed']);
    return DashKpis(
      total: jInt(j['total']),
      unassigned: jInt(j['unassigned']),
      assigned: jInt(j['assigned']),
      noComment: jInt(j['noComment']),
      leadsTouched: jInt(comments['leadsTouched']),
      delayed: jInt(delayed['cur']),
      delayedPct: jDouble(delayed['pct']),
      threshold: jInt(delayed['threshold']),
      newLeads: KpiCmp.fromJson(jMap(j['newLeads'])),
      doneDeals: KpiCmp.fromJson(jMap(j['doneDeals'])),
      conversion: KpiCmp.fromJson(jMap(j['conversion'])),
      comments: KpiCmp.fromJson(comments),
      avgDaysInStage: jDouble(j['avgDaysInStage']),
    );
  }
}

class TrendDay {
  final String day;
  final int cur, prev;
  const TrendDay(this.day, this.cur, this.prev);
  factory TrendDay.fromJson(Map<String, dynamic> j) =>
      TrendDay(jStr(j['day']), jInt(j['cur']), jInt(j['prev']));
}

class StageCount {
  final String id, name;
  final int count, enteredInRange, delayed;
  final double pct, avgDays;
  const StageCount(
    this.id,
    this.name,
    this.count,
    this.pct,
    this.enteredInRange,
    this.delayed,
    this.avgDays,
  );
  factory StageCount.fromJson(Map<String, dynamic> j) => StageCount(
    jStr(j['id']),
    jStr(j['name']),
    jInt(j['count']),
    jDouble(j['pct']),
    jInt(j['enteredInRange']),
    jInt(j['delayed']),
    jDouble(j['avgDays']),
  );
}

/// d = day of week (0 = Sunday), h = hour 0..23, n = leads
class HeatCell {
  final int d, h, n;
  const HeatCell(this.d, this.h, this.n);
  factory HeatCell.fromJson(Map<String, dynamic> j) =>
      HeatCell(jInt(j['d']), jInt(j['h']), jInt(j['n']));
}

class DelayTotals {
  final int leads, delayed, noComment;
  final double delayedPct, avgDays, medianDays, avgIdle;
  const DelayTotals(
    this.leads,
    this.delayed,
    this.noComment,
    this.delayedPct,
    this.avgDays,
    this.medianDays,
    this.avgIdle,
  );
  factory DelayTotals.fromJson(Map<String, dynamic> j) => DelayTotals(
    jInt(j['leads']),
    jInt(j['delayed']),
    jInt(j['noComment']),
    jDouble(j['delayedPct']),
    jDouble(j['avgDays']),
    jDouble(j['medianDays']),
    jDouble(j['avgIdle']),
  );
}

class OldestLead {
  final String id, name, phone, sales;
  final double idleDays, daysInStage;
  final DateTime? lastComment; // null = no comment
  const OldestLead(
    this.id,
    this.name,
    this.phone,
    this.sales,
    this.idleDays,
    this.daysInStage,
    this.lastComment,
  );
  factory OldestLead.fromJson(Map<String, dynamic> j) => OldestLead(
    jStr(j['id']),
    jStr(j['name']),
    jStr(j['phone']),
    jStr(j['sales']),
    jDouble(j['idleDays']),
    jDouble(j['daysInStage']),
    jMs(j['lastComment']),
  );
}

class StageDelay {
  final String stageId, stageName;
  final bool stageActive;
  final int count, delayed, noComment;
  final double delayedPct, avgDays, medianDays, maxDays, avgIdle;

  /// same order as DelayReport.buckets: < 1d, 1–3d, 3–7d, 1–2w, 2–4w, 30d+
  final List<int> buckets;
  final List<OldestLead> oldest; // only in stage-delay / sales dashboard

  const StageDelay({
    required this.stageId,
    required this.stageName,
    required this.stageActive,
    required this.count,
    required this.delayed,
    required this.noComment,
    required this.delayedPct,
    required this.avgDays,
    required this.medianDays,
    required this.maxDays,
    required this.avgIdle,
    required this.buckets,
    required this.oldest,
  });

  factory StageDelay.fromJson(Map<String, dynamic> j) {
    final s = jMap(j['stage']);
    return StageDelay(
      stageId: jStr(s['id']),
      stageName: jStr(s['name']),
      stageActive: s['active'] != false,
      count: jInt(j['count']),
      delayed: jInt(j['delayed']),
      noComment: jInt(j['noComment']),
      delayedPct: jDouble(j['delayedPct']),
      avgDays: jDouble(j['avgDays']),
      medianDays: jDouble(j['medianDays']),
      maxDays: jDouble(j['maxDays']),
      avgIdle: jDouble(j['avgIdle']),
      buckets: (j['buckets'] as List? ?? []).map(jInt).toList(),
      oldest: jList(j['oldest'], OldestLead.fromJson),
    );
  }
}

class DelayReport {
  final int threshold;
  final List<String> buckets;
  final DelayTotals totals;
  final List<StageDelay> stages;
  const DelayReport(this.threshold, this.buckets, this.totals, this.stages);
  factory DelayReport.fromJson(Map<String, dynamic> j) => DelayReport(
    jInt(j['threshold']),
    jStrList(j['buckets']),
    DelayTotals.fromJson(jMap(j['totals'])),
    jList(j['stages'], StageDelay.fromJson),
  );
}

class DashOverview {
  final DashRange range;
  final DashKpis kpis;
  final List<TrendDay> trend;
  final List<StageCount> byStage;
  final List<NameCount> byChannel, byProject, byCampaign, byType;
  final List<HeatCell> heat;
  final DelayReport delay;

  const DashOverview({
    required this.range,
    required this.kpis,
    required this.trend,
    required this.byStage,
    required this.byChannel,
    required this.byProject,
    required this.byCampaign,
    required this.byType,
    required this.heat,
    required this.delay,
  });

  factory DashOverview.fromJson(Map<String, dynamic> j) => DashOverview(
    range: DashRange.fromJson(jMap(j['range'])),
    kpis: DashKpis.fromJson(jMap(j['kpis'])),
    trend: jList(j['trend'], TrendDay.fromJson),
    byStage: jList(j['byStage'], StageCount.fromJson),
    byChannel: jList(j['byChannel'], NameCount.fromJson),
    byProject: jList(j['byProject'], NameCount.fromJson),
    byCampaign: jList(j['byCampaign'], NameCount.fromJson),
    byType: jList(j['byType'], NameCount.fromJson),
    heat: jList(j['heat'], HeatCell.fromJson),
    delay: DelayReport.fromJson(jMap(j['delay'])),
  );
}

class SalesBoardRow {
  final String id, name;
  final bool active;
  final int leads, newLeads, delayed, noComment, done, comments, leadsTouched;
  final double delayedPct, avgIdle;
  final DateTime? lastActivity;

  const SalesBoardRow({
    required this.id,
    required this.name,
    required this.active,
    required this.leads,
    required this.newLeads,
    required this.delayed,
    required this.noComment,
    required this.done,
    required this.comments,
    required this.leadsTouched,
    required this.delayedPct,
    required this.avgIdle,
    required this.lastActivity,
  });

  factory SalesBoardRow.fromJson(Map<String, dynamic> j) => SalesBoardRow(
    id: jStr(j['id']),
    name: jStr(j['name']),
    active: j['active'] != false,
    leads: jInt(j['leads']),
    newLeads: jInt(j['newLeads']),
    delayed: jInt(j['delayed']),
    noComment: jInt(j['noComment']),
    done: jInt(j['done']),
    comments: jInt(j['comments']),
    leadsTouched: jInt(j['leadsTouched']),
    delayedPct: jDouble(j['delayedPct']),
    avgIdle: jDouble(j['avgIdle']),
    lastActivity: jMs(j['lastActivity']),
  );
}

class SalesBoard {
  final DashRange range;
  final int threshold;
  final List<SalesBoardRow> rows;
  const SalesBoard(this.range, this.threshold, this.rows);
  factory SalesBoard.fromJson(Map<String, dynamic> j) => SalesBoard(
    DashRange.fromJson(jMap(j['range'])),
    jInt(j['threshold']),
    jList(j['rows'], SalesBoardRow.fromJson),
  );
}

class SalesInfo {
  final String id, name, teamLeader, manager;
  final bool active;
  const SalesInfo(
    this.id,
    this.name,
    this.active,
    this.teamLeader,
    this.manager,
  );
  factory SalesInfo.fromJson(Map<String, dynamic> j) => SalesInfo(
    jStr(j['id']),
    jStr(j['name']),
    j['active'] != false,
    jStr(j['teamLeader']),
    jStr(j['manager']),
  );
}

class SalesKpis {
  final int leads,
      delayed,
      noComment,
      done,
      comments,
      leadsTouched,
      assignedInRange;
  final double delayedPct, avgIdle, avgDaysInStage;
  final DateTime? lastComment;
  const SalesKpis({
    required this.leads,
    required this.delayed,
    required this.noComment,
    required this.done,
    required this.comments,
    required this.leadsTouched,
    required this.assignedInRange,
    required this.delayedPct,
    required this.avgIdle,
    required this.avgDaysInStage,
    required this.lastComment,
  });
  factory SalesKpis.fromJson(Map<String, dynamic> j) => SalesKpis(
    leads: jInt(j['leads']),
    delayed: jInt(j['delayed']),
    noComment: jInt(j['noComment']),
    done: jInt(j['done']),
    comments: jInt(j['comments']),
    leadsTouched: jInt(j['leadsTouched']),
    assignedInRange: jInt(j['assignedInRange']),
    delayedPct: jDouble(j['delayedPct']),
    avgIdle: jDouble(j['avgIdle']),
    avgDaysInStage: jDouble(j['avgDaysInStage']),
    lastComment: jDate(j['lastComment']), // ISO string here
  );
}

class SalesDailyPoint {
  final String day;
  final int comments, assigned;
  const SalesDailyPoint(this.day, this.comments, this.assigned);
  factory SalesDailyPoint.fromJson(Map<String, dynamic> j) =>
      SalesDailyPoint(jStr(j['day']), jInt(j['comments']), jInt(j['assigned']));
}

class SalesDashboard {
  final DashRange range;
  final int threshold;
  final SalesInfo sales;
  final SalesKpis kpis;
  final List<SalesDailyPoint> daily;
  final DelayReport delay;
  const SalesDashboard(
    this.range,
    this.threshold,
    this.sales,
    this.kpis,
    this.daily,
    this.delay,
  );
  factory SalesDashboard.fromJson(Map<String, dynamic> j) => SalesDashboard(
    DashRange.fromJson(jMap(j['range'])),
    jInt(j['threshold']),
    SalesInfo.fromJson(jMap(j['sales'])),
    SalesKpis.fromJson(jMap(j['kpis'])),
    jList(j['daily'], SalesDailyPoint.fromJson),
    DelayReport.fromJson(jMap(j['delay'])),
  );
}

// =============================== Service ===============================

class DashboardAnalyticsService {
  final CrmApiClient _api;
  DashboardAnalyticsService({CrmApiClient? api}) : _api = api ?? CrmApiClient();

  Map<String, dynamic> _q(
    DateTime? from,
    DateTime? to,
    num? threshold,
    String? tz,
  ) => {
    'from': from == null ? null : CrmDate.q(from),
    'to': to == null ? null : CrmDate.q(to),
    'threshold': threshold,
    'tz': tz,
  };

  Future<DashOverview> overview({
    DateTime? from,
    DateTime? to,
    num? threshold,
    String? tz,
  }) async => DashOverview.fromJson(
    jMap(
      await _api.get(
        '/dashboard-analytics/overview',
        query: _q(from, to, threshold, tz),
      ),
    ),
  );

  Future<DelayReport> stageDelay({
    num? threshold,
    String? salesId,
    String? tz,
  }) async => DelayReport.fromJson(
    jMap(
      await _api.get(
        '/dashboard-analytics/stage-delay',
        query: {'threshold': threshold, 'sales': salesId, 'tz': tz},
      ),
    ),
  );

  Future<SalesBoard> salesBoard({
    DateTime? from,
    DateTime? to,
    num? threshold,
    String? tz,
  }) async => SalesBoard.fromJson(
    jMap(
      await _api.get(
        '/dashboard-analytics/sales-board',
        query: _q(from, to, threshold, tz),
      ),
    ),
  );

  /// [salesId] = id from the Sales collection (not the user id)
  Future<SalesDashboard> salesDashboard(
    String salesId, {
    DateTime? from,
    DateTime? to,
    num? threshold,
    String? tz,
  }) async => SalesDashboard.fromJson(
    jMap(
      await _api.get(
        '/dashboard-analytics/sales/$salesId',
        query: _q(from, to, threshold, tz),
      ),
    ),
  );
}

// =============================== Cubits ===============================

class DashboardState {
  final LoadStatus status;
  final DashOverview? overview;
  final SalesBoard? board;

  /// Stage-delay card: overview.delay by default, or the one filtered by a single sales
  final DelayReport? delay;
  final String? delaySalesId;
  final bool delayLoading;
  final DateTime? from, to;
  final num threshold;
  final String? error;

  const DashboardState({
    this.status = LoadStatus.initial,
    this.overview,
    this.board,
    this.delay,
    this.delaySalesId,
    this.delayLoading = false,
    this.from,
    this.to,
    this.threshold = 3,
    this.error,
  });

  DashboardState copyWith({
    LoadStatus? status,
    DashOverview? overview,
    SalesBoard? board,
    DelayReport? delay,
    String? delaySalesId,
    bool clearDelaySalesId = false,
    bool? delayLoading,
    DateTime? from,
    DateTime? to,
    num? threshold,
    String? error,
    bool clearError = false,
  }) => DashboardState(
    status: status ?? this.status,
    overview: overview ?? this.overview,
    board: board ?? this.board,
    delay: delay ?? this.delay,
    delaySalesId:
        clearDelaySalesId ? null : (delaySalesId ?? this.delaySalesId),
    delayLoading: delayLoading ?? this.delayLoading,
    from: from ?? this.from,
    to: to ?? this.to,
    threshold: threshold ?? this.threshold,
    error: clearError ? null : (error ?? this.error),
  );
}

/// Main dashboard screen: overview + sales board (loaded in parallel).
/// Usage: BlocProvider(create: (_) => DashboardCubit()..load())
class DashboardCubit extends Cubit<DashboardState>
    with SafeEmit<DashboardState> {
  final DashboardAnalyticsService _svc;
  DashboardCubit({DashboardAnalyticsService? service})
    : _svc = service ?? DashboardAnalyticsService(),
      super(const DashboardState());

  Future<void> load() async {
    emit(state.copyWith(status: LoadStatus.loading, clearError: true));
    try {
      final r = await Future.wait([
        _svc.overview(
          from: state.from,
          to: state.to,
          threshold: state.threshold,
        ),
        _svc.salesBoard(
          from: state.from,
          to: state.to,
          threshold: state.threshold,
        ),
      ]);
      final overview = r[0] as DashOverview;
      emit(
        state.copyWith(
          status: LoadStatus.success,
          overview: overview,
          board: r[1] as SalesBoard,
          delay: overview.delay,
          clearDelaySalesId: true,
        ),
      );
    } on CrmApiException catch (e) {
      emit(state.copyWith(status: LoadStatus.failure, error: e.message));
    } catch (e) {
      emit(state.copyWith(status: LoadStatus.failure, error: 'Error: $e'));
    }
  }

  Future<void> setRange(DateTime? from, DateTime? to) {
    emit(state.copyWith(from: from, to: to));
    return load();
  }

  Future<void> setThreshold(num days) {
    emit(state.copyWith(threshold: days));
    return load();
  }

  /// salesId == null → back to the overall numbers
  Future<void> filterDelayBySales(String? salesId) async {
    if (salesId == null) {
      emit(
        state.copyWith(delay: state.overview?.delay, clearDelaySalesId: true),
      );
      return;
    }
    emit(state.copyWith(delayLoading: true, delaySalesId: salesId));
    try {
      final d = await _svc.stageDelay(
        threshold: state.threshold,
        salesId: salesId,
      );
      emit(state.copyWith(delay: d, delayLoading: false));
    } on CrmApiException catch (e) {
      emit(state.copyWith(delayLoading: false, error: e.message));
    }
  }
}

/// Single sales dashboard (tap on a row in the sales board)
class SalesDashboardCubit extends Cubit<LoadState<SalesDashboard>>
    with SafeEmit<LoadState<SalesDashboard>> {
  final DashboardAnalyticsService _svc;
  final String salesId;
  SalesDashboardCubit(this.salesId, {DashboardAnalyticsService? service})
    : _svc = service ?? DashboardAnalyticsService(),
      super(const LoadState());

  Future<void> load({DateTime? from, DateTime? to, num? threshold}) async {
    emit(const LoadState(status: LoadStatus.loading));
    try {
      final d = await _svc.salesDashboard(
        salesId,
        from: from,
        to: to,
        threshold: threshold,
      );
      emit(LoadState(status: LoadStatus.success, data: d));
    } on CrmApiException catch (e) {
      emit(LoadState(status: LoadStatus.failure, error: e.message));
    }
  }
}
