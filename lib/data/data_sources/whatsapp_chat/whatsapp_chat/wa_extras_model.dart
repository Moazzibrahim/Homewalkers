// lib/data/data_sources/whatsapp_chat/whatsapp_chat/wa_extras_models.dart
// Models for the new inbox endpoints (create-lead, numbers list, assign result ...)
import 'package:homewalkers_app/data/data_sources/Data/crm_client_api.dart'
    show jMap, jStr, jInt, jList, jStrList, jDate;

class WaOption {
  final String id, label;
  const WaOption(this.id, this.label);
  factory WaOption.fromJson(Map<String, dynamic> j) =>
      WaOption(jStr(j['id']), jStr(j['label']));
}

/// GET /conversations/:id/lead-options
class WaLeadOptions {
  /// keys: channel, project, communicationway, campaignId, stage, name
  final Map<String, String> defaults;

  /// none | webhook | last_campaign | campaign
  final String source, sourceName;

  /// keys: project, channel, campaignId, communicationway, stage, sales
  final Map<String, List<WaOption>> options;

  const WaLeadOptions(this.defaults, this.source, this.sourceName, this.options);

  List<WaOption> list(String key) => options[key] ?? const [];

  factory WaLeadOptions.fromJson(Map<String, dynamic> j) => WaLeadOptions(
        jMap(j['defaults']).map((k, v) => MapEntry(k, jStr(v))),
        jStr(j['source']),
        jStr(j['sourceName']),
        jMap(j['options'])
            .map((k, v) => MapEntry(k, jList(v, WaOption.fromJson))),
      );
}

/// Row of the Unsend / Blocked numbers list
class WaNumberRow {
  final String id, phone, name, note, source, addedByName;
  final DateTime? at;
  const WaNumberRow(this.id, this.phone, this.name, this.note, this.source,
      this.addedByName, this.at);
  factory WaNumberRow.fromJson(Map<String, dynamic> j) => WaNumberRow(
        jStr(j['id']),
        jStr(j['phone']),
        jStr(j['name']),
        jStr(j['note']),
        jStr(j['source']),
        jStr(j['addedByName']),
        jDate(j['at']),
      );
}

class WaNumbersPage {
  final List<WaNumberRow> rows;
  final int total, page, pages;
  const WaNumbersPage(this.rows, this.total, this.page, this.pages);
  factory WaNumbersPage.fromJson(Map<String, dynamic> j) => WaNumbersPage(
        jList(j['rows'], WaNumberRow.fromJson),
        jInt(j['total']),
        jInt(j['page']),
        jInt(j['pages']),
      );
}

/// POST /numbers/check-unsend
class WaUnsendCheck {
  final int count;
  final List<String> sample;
  const WaUnsendCheck(this.count, this.sample);
  factory WaUnsendCheck.fromJson(Map<String, dynamic> j) =>
      WaUnsendCheck(jInt(j['count']), jStrList(j['sample']));
}

/// POST /assign — now also creates a lead for conversations that have none
class WaAssignResult {
  final int created, assigned, already, noLead, notAllowed;
  final List<String> createErrors; // up to 5 messages
  final String salesName;
  const WaAssignResult({
    required this.created,
    required this.assigned,
    required this.already,
    required this.noLead,
    required this.notAllowed,
    required this.createErrors,
    required this.salesName,
  });
  factory WaAssignResult.fromJson(Map<String, dynamic> j) => WaAssignResult(
        created: jInt(j['created']),
        assigned: jInt(j['assigned']),
        already: jInt(j['already']),
        noLead: jInt(j['noLead']),
        notAllowed: jInt(j['notAllowed']),
        createErrors: jStrList(j['createErrors']),
        salesName: jStr(j['salesName']),
      );
}