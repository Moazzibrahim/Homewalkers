// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Channel that brought leads to a campaign (new field `channels` in the report)
class MarketingChannelStat {
  final String id, name;
  final int leads;
  const MarketingChannelStat(this.id, this.name, this.leads);

  factory MarketingChannelStat.fromJson(Map<String, dynamic> j) =>
      MarketingChannelStat(
        j['id']?.toString() ?? '',
        j['name']?.toString() ?? '',
        (j['leads'] as num?)?.toInt() ?? 0,
      );
}

/// One row of GET /api/v1/Campain/marketing-report
/// If you already have a model for this report, just add the `channels` field to it
/// (see the `channels` lines below).
class MarketingReportItem {
  final String campaignId, campaignName;
  final int totalLeads, totalDeals;
  final num totalRevenue, totalCost;

  /// Strings with two decimals (or "0"); ROI ends with "%" — e.g. "263.16", "47900.00%"
  final String cpl, cpa, roi;
  final bool isActive;
  final DateTime? startDate, endDate;

  /// NEW: the channels the leads came from (+ leads count per channel)
  final List<MarketingChannelStat> channels;

  const MarketingReportItem({
    required this.campaignId,
    required this.campaignName,
    required this.totalLeads,
    required this.totalDeals,
    required this.totalRevenue,
    required this.totalCost,
    required this.cpl,
    required this.cpa,
    required this.roi,
    required this.isActive,
    required this.startDate,
    required this.endDate,
    required this.channels,
  });

  factory MarketingReportItem.fromJson(Map<String, dynamic> j) =>
      MarketingReportItem(
        campaignId: j['campaignId']?.toString() ?? '',
        campaignName: j['campaignName']?.toString() ?? '',
        totalLeads: (j['totalLeads'] as num?)?.toInt() ?? 0,
        totalDeals: (j['totalDeals'] as num?)?.toInt() ?? 0,
        totalRevenue: (j['totalRevenue'] as num?) ?? 0,
        totalCost: (j['totalCost'] as num?) ?? 0,
        cpl: j['CPL']?.toString() ?? '0',
        cpa: j['CPA']?.toString() ?? '0',
        roi: j['ROI']?.toString() ?? '0%',
        isActive: j['isactivate']?.toString() == 'true',
        startDate: DateTime.tryParse(j['startdate']?.toString() ?? ''),
        endDate: DateTime.tryParse(j['enddate']?.toString() ?? ''),
        channels:
            (j['channels'] as List? ?? [])
                .map(
                  (e) => MarketingChannelStat.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList(),
      );
}

class MarketingReportApi {
  /// [channelIds]: with the filter, the numbers come from the leads of these channels only,
  /// and campaigns without leads in them are not returned.
  /// The response is a plain array (no status / data wrapper).
  Future<List<MarketingReportItem>?> getMarketingReport({
    List<String>? channelIds,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      if (token.isEmpty) return null;

      var uri = Uri.parse('${Constants.baseUrl}/Campain/marketing-report');
      if (channelIds != null && channelIds.isNotEmpty) {
        uri = uri.replace(queryParameters: {'channel': channelIds.join(',')});
      }

      final res = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (res.statusCode != 200) {
        print('marketing-report failed: ${res.statusCode} ${res.body}');
        return null;
      }
      final data = json.decode(utf8.decode(res.bodyBytes));
      if (data is! List) return null;
      return data
          .map((e) => MarketingReportItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      print('Error fetching marketing report: $e');
      return null;
    }
  }
}