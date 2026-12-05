// lib/data/data_sources/crm/audit_logs.dart
// Section 4 — Audit log (Admin only, read-only)
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/data/data_sources/Data/crm_client_api.dart';

// =============================== Models ===============================

class AuditActor {
  final String id, name, role, email;
  const AuditActor(this.id, this.name, this.role, this.email);
  factory AuditActor.fromJson(Map<String, dynamic> j) =>
      AuditActor(jStr(j['id']), jStr(j['name']), jStr(j['role']), jStr(j['email']));
}

/// action: create | update | delete
class AuditRow {
  final String id, action, model, entity, docId, docLabel;
  final DateTime? at;
  final AuditActor actor;
  final List<String> changedFields;
  final int changesCount;
  const AuditRow({
    required this.id,
    required this.at,
    required this.action,
    required this.model,
    required this.entity,
    required this.docId,
    required this.docLabel,
    required this.actor,
    required this.changedFields,
    required this.changesCount,
  });
  factory AuditRow.fromJson(Map<String, dynamic> j) => AuditRow(
        id: jStr(j['id']),
        at: jDate(j['at']),
        action: jStr(j['action']),
        model: jStr(j['model']),
        entity: jStr(j['entity']),
        docId: jStr(j['docId']),
        docLabel: jStr(j['docLabel']),
        actor: AuditActor.fromJson(jMap(j['actor'])),
        changedFields: jStrList(j['changedFields']),
        changesCount: jInt(j['changesCount']),
      );
}

class AuditPage {
  final List<AuditRow> rows;
  final int total, page, pages;
  const AuditPage(this.rows, this.total, this.page, this.pages);
  factory AuditPage.fromJson(Map<String, dynamic> j) => AuditPage(
        jList(j['rows'], AuditRow.fromJson),
        jInt(j['total']),
        jInt(j['page']),
        jInt(j['pages']),
      );
}

class AuditFacet {
  final String id, label, role; // role only for users
  final int n;
  const AuditFacet(this.id, this.label, this.role, this.n);
  factory AuditFacet.fromJson(Map<String, dynamic> j) =>
      AuditFacet(jStr(j['id']), jStr(j['label']), jStr(j['role']), jInt(j['n']));
}

class AuditFacets {
  final List<AuditFacet> models, users;
  const AuditFacets(this.models, this.users);
  factory AuditFacets.fromJson(Map<String, dynamic> j) => AuditFacets(
        jList(j['models'], AuditFacet.fromJson),
        jList(j['users'], AuditFacet.fromJson),
      );
}

class AuditChange {
  final String path;
  final dynamic from, to;
  const AuditChange(this.path, this.from, this.to);
  factory AuditChange.fromJson(Map<String, dynamic> j) =>
      AuditChange(jStr(j['path']), j['from'], j['to']);
}

class AuditRequestInfo {
  final String method, url, ip, userAgent;
  const AuditRequestInfo(this.method, this.url, this.ip, this.userAgent);
  factory AuditRequestInfo.fromJson(Map<String, dynamic> j) => AuditRequestInfo(
        jStr(j['method']),
        jStr(j['url']),
        jStr(j['ip']),
        jStr(j['userAgent']),
      );
}

class AuditHistoryItem {
  final String id, action, actor;
  final DateTime? at;
  final List<String> fields;
  const AuditHistoryItem(this.id, this.at, this.action, this.actor, this.fields);
  factory AuditHistoryItem.fromJson(Map<String, dynamic> j) => AuditHistoryItem(
        jStr(j['id']),
        jDate(j['at']),
        jStr(j['action']),
        jStr(j['actor']),
        jStrList(j['fields']),
      );
}

class AuditDetail {
  final String id, action, model, entity, docId, docLabel;
  final DateTime? at;
  final AuditActor actor;
  final List<AuditChange> changes;
  final Map<String, dynamic> before, after;
  final AuditRequestInfo request;
  final bool truncated;

  /// id -> display name (Project / Sales / Stage ...)
  final Map<String, String> names;

  /// last 30 logs of the same document
  final List<AuditHistoryItem> history;

  const AuditDetail({
    required this.id,
    required this.at,
    required this.action,
    required this.model,
    required this.entity,
    required this.docId,
    required this.docLabel,
    required this.actor,
    required this.changes,
    required this.before,
    required this.after,
    required this.request,
    required this.truncated,
    required this.names,
    required this.history,
  });

  /// Shows the name instead of the raw id when we know it
  String display(dynamic v) {
    if (v == null) return '—';
    final s = v.toString();
    return names[s] ?? s;
  }

  factory AuditDetail.fromJson(Map<String, dynamic> j) => AuditDetail(
        id: jStr(j['id'] ?? j['_id']),
        at: jDate(j['at']),
        action: jStr(j['action']),
        model: jStr(j['model']),
        entity: jStr(j['entity']),
        docId: jStr(j['docId']),
        docLabel: jStr(j['docLabel']),
        actor: AuditActor.fromJson(jMap(j['actor'])),
        changes: jList(j['changes'], AuditChange.fromJson),
        before: jMap(j['before']),
        after: jMap(j['after']),
        request: AuditRequestInfo.fromJson(jMap(j['request'])),
        truncated: j['truncated'] == true,
        names: jMap(j['names']).map((k, v) => MapEntry(k, jStr(v))),
        history: jList(j['history'], AuditHistoryItem.fromJson),
      );
}

class AuditFilters {
  final String? action, model, user, docId, q;
  final DateTime? from, to;
  const AuditFilters({
    this.action,
    this.model,
    this.user,
    this.docId,
    this.q,
    this.from,
    this.to,
  });
}

// =============================== Service ===============================

class AuditLogsService {
  final CrmApiClient _api;
  AuditLogsService({CrmApiClient? api}) : _api = api ?? CrmApiClient();

  Future<AuditPage> list({
    AuditFilters filters = const AuditFilters(),
    int page = 1,
    int limit = 30, // max 200
  }) async =>
      AuditPage.fromJson(jMap(await _api.get('/audit-logs', query: {
        'action': filters.action,
        'model': filters.model,
        'user': filters.user,
        'docId': filters.docId,
        'q': filters.q?.trim(),
        'from': filters.from == null ? null : CrmDate.q(filters.from!),
        'to': filters.to == null ? null : CrmDate.q(filters.to!),
        'page': page,
        'limit': limit,
      })));

  Future<AuditFacets> facets() async =>
      AuditFacets.fromJson(jMap(await _api.get('/audit-logs/facets')));

  Future<AuditDetail> detail(String id) async =>
      AuditDetail.fromJson(jMap(await _api.get('/audit-logs/$id')));
}

// =============================== Cubits ===============================

class AuditState {
  final LoadStatus status;
  final List<AuditRow> rows;
  final int page, pages, total;
  final bool loadingMore;
  final AuditFilters filters;
  final String? error;

  const AuditState({
    this.status = LoadStatus.initial,
    this.rows = const [],
    this.page = 1,
    this.pages = 1,
    this.total = 0,
    this.loadingMore = false,
    this.filters = const AuditFilters(),
    this.error,
  });

  bool get hasMore => page < pages;

  AuditState copyWith({
    LoadStatus? status,
    List<AuditRow>? rows,
    int? page,
    int? pages,
    int? total,
    bool? loadingMore,
    AuditFilters? filters,
    String? error,
    bool clearError = false,
  }) =>
      AuditState(
        status: status ?? this.status,
        rows: rows ?? this.rows,
        page: page ?? this.page,
        pages: pages ?? this.pages,
        total: total ?? this.total,
        loadingMore: loadingMore ?? this.loadingMore,
        filters: filters ?? this.filters,
        error: clearError ? null : (error ?? this.error),
      );
}

/// Activity log screen: BlocProvider(create: (_) => AuditLogsCubit()..load())
class AuditLogsCubit extends Cubit<AuditState> {
  final AuditLogsService _svc;
  int _req = 0; // ignore stale responses when filters change quickly
  AuditLogsCubit({AuditLogsService? service})
      : _svc = service ?? AuditLogsService(),
        super(const AuditState());

  Future<void> load() async {
    final id = ++_req;
    emit(state.copyWith(
        status: LoadStatus.loading, rows: const [], page: 1, clearError: true));
    try {
      final p = await _svc.list(filters: state.filters, page: 1);
      if (id != _req) return;
      emit(state.copyWith(
        status: LoadStatus.success,
        rows: p.rows,
        page: p.page,
        pages: p.pages,
        total: p.total,
      ));
    } on CrmApiException catch (e) {
      if (id == _req) emit(state.copyWith(status: LoadStatus.failure, error: e.message));
    } catch (e) {
      if (id == _req) emit(state.copyWith(status: LoadStatus.failure, error: 'Error: $e'));
    }
  }

  Future<void> loadMore() async {
    if (state.loadingMore || !state.hasMore || state.status != LoadStatus.success) {
      return;
    }
    final id = _req;
    emit(state.copyWith(loadingMore: true));
    try {
      final p = await _svc.list(filters: state.filters, page: state.page + 1);
      if (id != _req) return;
      emit(state.copyWith(
        rows: [...state.rows, ...p.rows],
        page: p.page,
        pages: p.pages,
        total: p.total,
        loadingMore: false,
      ));
    } on CrmApiException catch (e) {
      emit(state.copyWith(loadingMore: false, error: e.message));
    } catch (_) {
      emit(state.copyWith(loadingMore: false));
    }
  }

  Future<void> setFilters(AuditFilters f) {
    emit(state.copyWith(filters: f));
    return load();
  }
}

class AuditFacetsCubit extends Cubit<LoadState<AuditFacets>> {
  final AuditLogsService _svc;
  AuditFacetsCubit({AuditLogsService? service})
      : _svc = service ?? AuditLogsService(),
        super(const LoadState());

  Future<void> load() async {
    emit(const LoadState(status: LoadStatus.loading));
    try {
      emit(LoadState(status: LoadStatus.success, data: await _svc.facets()));
    } on CrmApiException catch (e) {
      emit(LoadState(status: LoadStatus.failure, error: e.message));
    } catch (e) {
      emit(LoadState(status: LoadStatus.failure, error: 'Error: $e'));
    }
  }
}

class AuditDetailCubit extends Cubit<LoadState<AuditDetail>> {
  final AuditLogsService _svc;
  final String logId;
  AuditDetailCubit(this.logId, {AuditLogsService? service})
      : _svc = service ?? AuditLogsService(),
        super(const LoadState());

  Future<void> load() async {
    emit(const LoadState(status: LoadStatus.loading));
    try {
      emit(LoadState(status: LoadStatus.success, data: await _svc.detail(logId)));
    } on CrmApiException catch (e) {
      emit(LoadState(status: LoadStatus.failure, error: e.message));
    } catch (e) {
      emit(LoadState(status: LoadStatus.failure, error: 'Error: $e'));
    }
  }
}