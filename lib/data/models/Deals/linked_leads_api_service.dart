import 'dart:convert';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_model.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// رسالة الخطأ اللي جاية من السيرفر (400 / 403 / 404 / 409)
class LinkedLeadsException implements Exception {
  final String message;
  LinkedLeadsException(this.message);
  @override
  String toString() => message;
}

class LinkedLeadsApiService {
  // Constants.baseUrl آخره "/" فبنشيله لو موجود عشان مايتكررش
  Uri _uri(String path) {
    final base = Constants.baseUrl.replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base/linked-leads$path');
  }

  Future<dynamic> _send(String method, String path, [Map? body]) async {
    final prefs = await SharedPreferences.getInstance();
    final request = http.Request(method, _uri(path))
      ..headers.addAll({
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${prefs.getString('token') ?? ''}',
      });
    if (body != null) request.body = jsonEncode(body);

    final response = await http.Response.fromStream(
      await request.send().timeout(const Duration(seconds: 30)),
    );

    dynamic json;
    try {
      json = jsonDecode(response.body);
    } catch (_) {
      throw LinkedLeadsException('Server error (${response.statusCode})');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json['data'];
    }
    throw LinkedLeadsException(
      json['message']?.toString() ?? 'Error ${response.statusCode}',
    );
  }

  LinkedLeadsData _parse(dynamic data) =>
      LinkedLeadsData.fromJson(Map<String, dynamic>.from(data));

  // 3.1
  Future<LinkedLeadsData> fetch(String leadId) async =>
      _parse(await _send('GET', '/$leadId'));

  // 3.2 صفقة تانية لنفس العميل
  Future<LinkedLeadsData> addDeal(
    String leadId,
    Map<String, dynamic> body,
  ) async => _parse(await _send('POST', '/$leadId/deals', body));

  // 3.3 مسح صفقة إضافية (Admin)
  Future<LinkedLeadsData> removeDeal(String leadId, String dealId) async =>
      _parse(await _send('DELETE', '/$leadId/deals/$dealId'));

  // 3.4 ليد جديد referral (من غير reason: another_deal)
  Future<LinkedLeadsData> addReferral(
    String leadId,
    Map<String, dynamic> body,
  ) async => _parse(await _send('POST', '/$leadId', body));

  // 3.5 المشاريع لفورم الصفقة
  Future<List<DealProject>> fetchProjects() async {
    final data = await _send('GET', '/options/projects') as List;
    return [
      for (final p in data) DealProject.fromJson(Map<String, dynamic>.from(p)),
    ];
  }

  // 3.6 أرقام كروت الداشبورد
  Future<LinkedStats> fetchStats() async => LinkedStats.fromJson(
    Map<String, dynamic>.from(await _send('GET', '/stats/count')),
  );
}
