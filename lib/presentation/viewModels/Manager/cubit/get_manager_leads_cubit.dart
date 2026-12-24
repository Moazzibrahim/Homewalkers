// ignore_for_file: avoid_print, prefer_final_fields

import 'dart:developer';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:homewalkers_app/data/data_sources/leads_api_service.dart';
import 'package:homewalkers_app/data/models/leads_model.dart';
import 'package:homewalkers_app/data/models/manager_new/manager_dashboard_pagination_model.dart';
import 'package:homewalkers_app/data/models/manager_new/manager_leads_pagiantion_model.dart';
part 'get_manager_leads_state.dart';

class GetManagerLeadsCubit extends Cubit<GetManagerLeadsState> {
  final GetLeadsService _getLeadsService;
  LeadResponse? _originalLeadsResponse; // 🟡 حفظ البيانات الأصلية
  Map<String, int> _salesLeadCount = {};
  Map<String, int> get salesLeadCount => _salesLeadCount;
  List<String> salesNames = [];
  List<String> teamLeaderNames = [];
  List<LeadData> leads = [];
  CrmLeadsResponse? _crmLeadsResponse;
  CrmLeadsResponse? get crmLeadsResponse => _crmLeadsResponse;
  int _currentPage = 1;
  bool _hasNextPage = true;
  bool _isFetching = false;
  int? totalLeadsCount; // ✅ ضيف السطر ده
  String? linkedFilter; // another_deal | referral | trueh
  // ✅ حفظ آخر فلاتر متستخدمة عشان الـ pagination يفضل يحترمها
  bool? _lastData;
  String? _lastSearch;
  List<String>? _lastSalesIds;
  List<String>? _lastDeveloperIds;
  List<String>? _lastProjectIds;
  List<String>? _lastChannelIds;
  List<String>? _lastCampaignIds;
  List<String>? _lastCommunicationWayIds;
  List<String>? _lastStageIds;
  DateTime? _lastStageDateFrom;
  DateTime? _lastStageDateTo;
  DateTime? _lastCreationDateFrom;
  DateTime? _lastCreationDateTo;
  DateTime? _lastLastStageUpdateFrom;
  DateTime? _lastLastStageUpdateTo;
  DateTime? _lastLastCommentDateFrom;
  DateTime? _lastLastCommentDateTo;
  bool? _lastIgnoreDuplicate;
  bool? _lastTransferefromdata;
  String? _lastLinked;
  int _requestId = 0; // آخر طلب هو بس اللي يكسب

  List<LeadManager> _allLeads = [];
  List<LeadManager> get allLeads => _allLeads;
  bool _isFetchingMore = false; // ✅ جديد
  bool get isFetchingMore => _isFetchingMore;
  ManagerDashboardPaginationModel? dashboardData; // ✅ متغير جديد
  ManagerDashboardPaginationModel? get dashboardDataS => dashboardData;

  GetManagerLeadsCubit(this._getLeadsService) : super(GetManagerLeadsInitial());

  Future<void> getManagerDashboardCounts() async {
    emit(GetManagerLeadsLoading());

    try {
      log("📊 Fetching Manager Dashboard...");

      final dashboardResponse = await _getLeadsService.fetchManagerDashboard();

      if (dashboardResponse == null || dashboardResponse.data == null) {
        emit(const GetManagerLeadsFailure("No dashboard data"));
        return;
      }
      dashboardData = dashboardResponse;
      emit(GetManagerDashboardSuccess(dashboardResponse));
    } catch (e) {
      log("❌ Error in getManagerDashboardCounts: $e");
      emit(const GetManagerLeadsFailure("Dashboard error"));
    }
  }

  Future<void> getManagerDashboardDataCounts() async {
    emit(GetManagerLeadsLoading());

    try {
      log("📊 Fetching Manager Dashboard...");

      final dashboardResponse =
          await _getLeadsService.fetchManagerDashboardData();

      if (dashboardResponse == null || dashboardResponse.data == null) {
        emit(const GetManagerLeadsFailure("No dashboard data"));
        return;
      }

      emit(GetManagerDashboardSuccess(dashboardResponse));
    } catch (e) {
      log("❌ Error in getManagerDashboardCounts: $e");
      emit(const GetManagerLeadsFailure("Dashboard error"));
    }
  }

  Future<void> getManagerLeadsPagination({
    bool? data,
    int page = 1,
    int limit = 10,
    String? search,
    List<String>? salesIds,
    List<String>? developerIds,
    List<String>? projectIds,
    List<String>? channelIds,
    List<String>? campaignIds,
    List<String>? communicationWayIds,
    List<String>? stageIds,
    DateTime? stageDateFrom,
    DateTime? stageDateTo,
    DateTime? creationDateFrom,
    DateTime? creationDateTo,
    DateTime? lastStageUpdateFrom,
    DateTime? lastStageUpdateTo,
    DateTime? lastCommentDateFrom,
    DateTime? lastCommentDateTo,
    bool? ignoreDuplicate,
    bool? transferefromdata,
    String? linked,
  }) async {
    // منع التكرار للـ load more بس، أي طلب جديد (page 1) لازم يشتغل
    if (page > 1 && _isFetching) return;

    final requestId = ++_requestId;
    _isFetching = true;
    _isFetchingMore = page > 1;

    if (page == 1) {
      _lastData = data;
      _lastSearch = search;
      _lastSalesIds = salesIds;
      _lastDeveloperIds = developerIds;
      _lastProjectIds = projectIds;
      _lastChannelIds = channelIds;
      _lastCampaignIds = campaignIds;
      _lastCommunicationWayIds = communicationWayIds;
      _lastStageIds = stageIds;
      _lastStageDateFrom = stageDateFrom;
      _lastStageDateTo = stageDateTo;
      _lastCreationDateFrom = creationDateFrom;
      _lastCreationDateTo = creationDateTo;
      _lastLastStageUpdateFrom = lastStageUpdateFrom;
      _lastLastStageUpdateTo = lastStageUpdateTo;
      _lastLastCommentDateFrom = lastCommentDateFrom;
      _lastLastCommentDateTo = lastCommentDateTo;
      _lastIgnoreDuplicate = ignoreDuplicate;
      _lastTransferefromdata = transferefromdata;
      _lastLinked = linked;

      // امسح بواقي الشاشة اللي فاتت
      _allLeads = [];
      _crmLeadsResponse = null;
      _currentPage = 1;
      _hasNextPage = false;
      totalLeadsCount = null;
      emit(GetManagerLeadsLoading());
    }

    try {
      final response = await _getLeadsService.fetchManagerLeads(
        data: data,
        page: page,
        limit: limit,
        search: search,
        salesIds: salesIds,
        developerIds: developerIds,
        projectIds: projectIds,
        channelIds: channelIds,
        campaignIds: campaignIds,
        communicationWayIds: communicationWayIds,
        stageIds: stageIds,
        stageDateFrom: stageDateFrom,
        stageDateTo: stageDateTo,
        creationDateFrom: creationDateFrom,
        creationDateTo: creationDateTo,
        lastStageUpdateFrom: lastStageUpdateFrom,
        lastStageUpdateTo: lastStageUpdateTo,
        lastCommentDateFrom: lastCommentDateFrom,
        lastCommentDateTo: lastCommentDateTo,
        ignoreDuplicate: ignoreDuplicate,
        transferefromdata: transferefromdata,
        linked: linked ?? linkedFilter,
      );

      if (requestId != _requestId) return; // رد قديم، تجاهله

      if (response.data == null) {
        emit(const GetManagerLeadsFailure("No leads data found"));
        return;
      }

      _currentPage = response.data!.pagination?.currentPage?.toInt() ?? page;
      _hasNextPage = response.data!.pagination?.hasNextPage ?? false;
      totalLeadsCount = response.data!.pagination?.totalItems?.toInt();
      _allLeads.addAll(response.data!.leads ?? []);
      _crmLeadsResponse = response;
      emit(GetManagerCrmLeadsSuccess(response));
    } catch (e) {
      log("❌ Error in getManagerLeadsPagination: $e");
      // فشل الـ load more مش بيمسح الليستة
      if (requestId == _requestId && page == 1) {
        emit(const GetManagerLeadsFailure("Leads error"));
      }
    } finally {
      if (requestId == _requestId) {
        _isFetching = false;
        _isFetchingMore = false;
      }
    }
  }

  Future<void> reload({String? search}) => getManagerLeadsPagination(
    data: _lastData,
    search: search ?? _lastSearch,
    salesIds: _lastSalesIds,
    developerIds: _lastDeveloperIds,
    projectIds: _lastProjectIds,
    channelIds: _lastChannelIds,
    campaignIds: _lastCampaignIds,
    communicationWayIds: _lastCommunicationWayIds,
    stageIds: _lastStageIds,
    stageDateFrom: _lastStageDateFrom,
    stageDateTo: _lastStageDateTo,
    creationDateFrom: _lastCreationDateFrom,
    creationDateTo: _lastCreationDateTo,
    lastStageUpdateFrom: _lastLastStageUpdateFrom,
    lastStageUpdateTo: _lastLastStageUpdateTo,
    lastCommentDateFrom: _lastLastCommentDateFrom,
    lastCommentDateTo: _lastLastCommentDateTo,
    ignoreDuplicate: _lastIgnoreDuplicate,
    transferefromdata: _lastTransferefromdata,
    linked: _lastLinked,
  );
  void setLinkedFilter(String? value) {
    linkedFilter = value;
    _lastLinked = null; // عشان الاختيار الجديد هو اللي يمشي
  }

  // ✅ دالة تحميل المزيد
  // ✅ دالة تحميل المزيد - بتحترم آخر فلترة متعملة
  Future<void> loadMoreManagerLeads({required bool data}) async {
    // ✅ منع التكرار لو مفيش صفحات تاني أو بنجلب دلوقتي
    if (!_hasNextPage || _isFetching || _isFetchingMore) return;

    await getManagerLeadsPagination(
      data: _lastData ?? data,
      page: _currentPage + 1,
      search: _lastSearch,
      salesIds: _lastSalesIds,
      developerIds: _lastDeveloperIds,
      projectIds: _lastProjectIds,
      channelIds: _lastChannelIds,
      campaignIds: _lastCampaignIds,
      communicationWayIds: _lastCommunicationWayIds,
      stageIds: _lastStageIds,
      stageDateFrom: _lastStageDateFrom,
      stageDateTo: _lastStageDateTo,
      creationDateFrom: _lastCreationDateFrom,
      creationDateTo: _lastCreationDateTo,
      lastStageUpdateFrom: _lastLastStageUpdateFrom,
      lastStageUpdateTo: _lastLastStageUpdateTo,
      lastCommentDateFrom: _lastLastCommentDateFrom,
      lastCommentDateTo: _lastLastCommentDateTo,
      ignoreDuplicate: _lastIgnoreDuplicate,
      transferefromdata: _lastTransferefromdata,
      linked: _lastLinked,
    );
  }

  void filterLeadsByNameInManager(String query) {
    if (_originalLeadsResponse == null) return;

    final filtered =
        _originalLeadsResponse!.data!
            .where(
              (lead) =>
                  lead.name != null &&
                  lead.name!.toLowerCase().contains(query.toLowerCase()),
            )
            .toList();

    emit(GetManagerLeadsSuccess(LeadResponse(data: filtered)));
  }

  void filterLeadsByStageInManager(String query) {
    if (_originalLeadsResponse?.data == null) return;

    if (query.isEmpty) {
      emit(GetManagerLeadsSuccess(_originalLeadsResponse!));
      return;
    }

    final filtered =
        _originalLeadsResponse!.data!
            .where(
              (lead) =>
                  lead.stage?.name != null &&
                  lead.stage!.name!.toLowerCase().contains(query.toLowerCase()),
            )
            .toList();

    filtered.sort((a, b) {
      DateTime? dateA =
          a.stagedateupdated != null
              ? DateTime.parse(
                a.stagedateupdated!,
              ).toUtc().add(const Duration(hours: 4))
              : null;
      DateTime? dateB =
          b.stagedateupdated != null
              ? DateTime.parse(
                b.stagedateupdated!,
              ).toUtc().add(const Duration(hours: 4))
              : null;

      if (dateA == null && dateB == null) return 0;
      if (dateA == null) return 1;
      if (dateB == null) return -1;

      // ترتيب مباشر من الأقدم للأحدث
      return dateA.compareTo(dateB);
    });

    emit(GetManagerLeadsSuccess(LeadResponse(data: filtered)));
  }

  void filterLeadsManager({
    String? name,
    String? email,
    String? phone,
    String? country,
    String? developer,
    String? project,
    String? stage,
    String? channel,
    String? sales,
    String? query,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? lastStageUpdateStart,
    DateTime? lastStageUpdateEnd,
  }) {
    if (_originalLeadsResponse == null ||
        _originalLeadsResponse!.data == null) {
      emit(GetManagerLeadsFailure("لا توجد بيانات Leads لفلترتها."));
      return;
    }
    DateTime getDateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

    DateTime? parseNullableDate(String? dateStr) {
      if (dateStr == null) return null;
      final trimmed = dateStr.trim();
      if (trimmed.isEmpty || trimmed == '-') return null;
      DateTime? parsedDate = DateTime.tryParse(trimmed);
      if (parsedDate == null) {
        try {
          parsedDate = DateTime.parse(trimmed);
        } catch (e) {
          return null;
        }
      }
      return parsedDate;
    }

    final filtered =
        _originalLeadsResponse!.data!.where((lead) {
          final q = query?.toLowerCase() ?? '';
          final matchName = lead.name?.toLowerCase().contains(q) ?? false;
          final matchEmail = lead.email?.toLowerCase().contains(q) ?? false;
          final matchPhone = lead.phone?.contains(q) ?? false;
          // matchQuery يبحث في الـ 3 مع بعض
          final matchQuery = q.isEmpty || matchName || matchEmail || matchPhone;
          final leadPhoneCode =
              lead.phone != null ? getPhoneCodeFromPhone(lead.phone!) : null;
          final matchCountry =
              country == null || leadPhoneCode?.startsWith(country) == true;
          final matchDev =
              developer == null || lead.project?.developer?.name == developer;
          final matchProject = project == null || lead.project?.name == project;
          final matchChannel = channel == null || lead.chanel?.name == channel;
          final matchStage = stage == null || lead.stage?.name == stage;
          final matchSales = sales == null || lead.sales?.name == sales;
          final recordDate = parseNullableDate(lead.date);
          final recordDateOnly =
              recordDate != null ? getDateOnly(recordDate) : null;
          final startDateOnly =
              startDate != null ? getDateOnly(startDate) : null;
          final endDateOnly = endDate != null ? getDateOnly(endDate) : null;
          final matchDateRange =
              (startDate == null && endDate == null) ||
              (recordDateOnly != null &&
                  (startDateOnly == null ||
                      !recordDateOnly.isBefore(startDateOnly)) &&
                  (endDateOnly == null ||
                      !recordDateOnly.isAfter(endDateOnly)));
          final lastStageUpdated = parseNullableDate(lead.lastStageDateUpdated);
          final lastStageUpdatedOnly =
              lastStageUpdated != null ? getDateOnly(lastStageUpdated) : null;
          final lastStageUpdateStartOnly =
              lastStageUpdateStart != null
                  ? getDateOnly(lastStageUpdateStart)
                  : null;
          final lastStageUpdateEndOnly =
              lastStageUpdateEnd != null
                  ? getDateOnly(lastStageUpdateEnd)
                  : null;
          final matchLastStageUpdated =
              (lastStageUpdateStart == null && lastStageUpdateEnd == null) ||
              (lastStageUpdatedOnly != null &&
                  (lastStageUpdateStartOnly == null ||
                      !lastStageUpdatedOnly.isBefore(
                        lastStageUpdateStartOnly,
                      )) &&
                  (lastStageUpdateEndOnly == null ||
                      !lastStageUpdatedOnly.isAfter(lastStageUpdateEndOnly)));
          return matchQuery &&
              matchCountry &&
              matchDev &&
              matchProject &&
              matchStage &&
              matchChannel &&
              matchDateRange &&
              matchLastStageUpdated &&
              matchSales;
        }).toList();
    emit(GetManagerLeadsSuccess(LeadResponse(data: filtered)));
  }

  String? getPhoneCodeFromPhone(String phone) {
    String cleanedPhone = phone.replaceAll(RegExp(r'\D'), '');
    for (int i = 4; i >= 1; i--) {
      if (cleanedPhone.length >= i) {
        return cleanedPhone.substring(0, i);
      }
    }
    return null;
  }

  Map<String, List<LeadData>> getSalesGroupedByTeamLeader() {
    final Map<String, List<LeadData>> grouped = {};
    if (_originalLeadsResponse?.data == null) return {};
    for (final lead in _originalLeadsResponse!.data!) {
      final sales = lead.sales;
      final teamleader = lead.sales?.teamleader;
      final teamLeaderName = sales?.teamleader?.name;
      log(
        "👀 Lead: ${lead.name}, Sales: ${sales?.name}, TeamLeader: $teamLeaderName",
      );
      if (teamLeaderName != null &&
          sales?.name != null &&
          teamleader?.role?.toLowerCase() == "team leader") {
        grouped.putIfAbsent(teamLeaderName, () => []);
        grouped[teamLeaderName]!.add(lead);
      }
    }
    for (final entry in grouped.entries) {
      log('Team Leader: ${entry.key}, Leads Count: ${entry.value.length}');
      for (final lead in entry.value) {
        log('  → Lead: ${lead.name}, Sales: ${lead.sales?.name}');
      }
    }
    return grouped;
  }
}
