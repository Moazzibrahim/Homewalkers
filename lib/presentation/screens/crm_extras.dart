// lib/data/data_sources/crm/crm_extras.dart
// Small additions to existing endpoints (Section 7)
// ignore_for_file: unintended_html_in_doc_comment

import 'package:homewalkers_app/data/data_sources/Data/crm_client_api.dart';

/// GET /Campain/marketing-report  ->  every campaign now has  channels: [{id, name, leads}]
/// Parse it inside your existing campaign report model with:
///   channels: jList(j['channels'], CampaignChannelStat.fromJson)
/// To filter by channel send:  ?channel=<id1>,<id2>
/// (with the filter, only leads from those channels are counted and campaigns without leads are hidden)
class CampaignChannelStat {
  final String id, name;
  final int leads;
  const CampaignChannelStat(this.id, this.name, this.leads);
  factory CampaignChannelStat.fromJson(Map<String, dynamic> j) =>
      CampaignChannelStat(jStr(j['id']), jStr(j['name']), jInt(j['leads']));
}