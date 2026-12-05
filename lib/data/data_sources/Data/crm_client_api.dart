// lib/data/data_sources/crm/crm_api_client.dart
//
// Shared HTTP client for the new Realatix endpoints.
// - Adds the Bearer token, retries once on 401 via /Signup/refresh-token
// - Unwraps { status: "success", data } (use wrapped:false for the WhatsApp inbox endpoints)
// - Throws CrmApiException with the server message
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class CrmApiException implements Exception {
  final int status;
  final String message;
  final String? code;
  CrmApiException(this.status, this.message, [this.code]);

  bool get unauthorized => status == 401;
  bool get forbidden => status == 403;

  @override
  String toString() => message;
}

/// The PDF text says DD-MM-YYYY, but every curl example uses YYYY-MM-DD.
/// Flip [dayFirst] if the server rejects the dates.
class CrmDate {
  static const bool dayFirst = false;

  static String q(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return dayFirst ? '$dd-$mm-${d.year}' : '${d.year}-$mm-$dd';
  }
}

// ---------- JSON helpers ----------
int jInt(dynamic v) => (v as num?)?.toInt() ?? 0;
double jDouble(dynamic v) => (v as num?)?.toDouble() ?? 0;
double? jDoubleN(dynamic v) => (v as num?)?.toDouble();
String jStr(dynamic v) => v?.toString() ?? '';
DateTime? jDate(dynamic v) =>
    v == null ? null : DateTime.tryParse(v.toString())?.toLocal();
DateTime? jMs(dynamic v) =>
    v is num ? DateTime.fromMillisecondsSinceEpoch(v.toInt()) : null;
Map<String, dynamic> jMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<String> jStrList(dynamic v) =>
    v is List ? v.map((e) => e.toString()).toList() : <String>[];
List<T> jList<T>(dynamic v, T Function(Map<String, dynamic>) f) =>
    v is List
        ? v.whereType<Map>().map((e) => f(Map<String, dynamic>.from(e))).toList()
        : <T>[];

// ---------- Generic state ----------
enum LoadStatus { initial, loading, success, failure }

class LoadState<T> {
  final LoadStatus status;
  final T? data;
  final String? error;
  const LoadState({this.status = LoadStatus.initial, this.data, this.error});

  bool get isLoading => status == LoadStatus.loading;
}

/// { id, name, n } — used all over the dashboard / stage trend
class NameCount {
  final String id, name;
  final int n;
  const NameCount(this.id, this.name, this.n);
  factory NameCount.fromJson(Map<String, dynamic> j) =>
      NameCount(jStr(j['id']), jStr(j['name']), jInt(j['n']));
}

// ---------- Client ----------
class CrmApiClient {
  final http.Client _client;
  final String Function() _base;
  final Future<String?> Function() _token;
  final Future<void> Function(String) _save;

  /// By default uses Constants.baseUrl (the same base the login uses, e.g. https://x.com/api/v1)
  /// and the token saved in SharedPreferences under 'token'.
  CrmApiClient({
    http.Client? client,
    String Function()? baseUrl,
    Future<String?> Function()? token,
    Future<void> Function(String)? saveToken,
  }) : _client = client ?? http.Client(),
       _base = baseUrl ?? (() => Constants.baseUrl),
       _token = token ?? _prefsToken,
       _save = saveToken ?? _prefsSave;

  static Future<String?> _prefsToken() async =>
      (await SharedPreferences.getInstance()).getString('token');
  static Future<void> _prefsSave(String t) async {
    await (await SharedPreferences.getInstance()).setString('token', t);
  }

  Future<Map<String, String>> _headers() async {
    final t = await _token();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (t != null && t.isNotEmpty) 'Authorization': 'Bearer $t',
    };
  }

  Future<bool> _refresh() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final old = await _token();
      if (old == null || old.isEmpty) return false;
      final res = await _client.post(
        Uri.parse('${_base()}/Signup/refresh-token'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'old_token': old,
          'deviceId': prefs.getString('deviceId'),
        }),
      );
      if (res.statusCode != 200) return false;
      final j = jsonDecode(utf8.decode(res.bodyBytes));
      final nt = j['access_token']?.toString();
      if (nt == null || nt.isEmpty) return false;
      await _save(nt);
      return true;
    } catch (_) {
      return false;
    }
  }

  dynamic _decode(http.Response res) {
    if (res.bodyBytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      return null;
    }
  }

  dynamic _unwrap(http.Response res, bool wrapped) {
    final data = _decode(res);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (wrapped && data is Map && data['status'] == 'success') {
        return data['data'];
      }
      return data;
    }
    var msg = 'Something went wrong (${res.statusCode})';
    String? code;
    if (data is Map) {
      msg = (data['message'] ?? data['error'] ?? msg).toString();
      code = data['code']?.toString();
    }
    if (res.statusCode == 413) msg = 'File is too large for the server';
    throw CrmApiException(res.statusCode, msg, code);
  }

  /// [query] values: null / '' are skipped, List is joined with ','
  Future<dynamic> send(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? body,
    bool wrapped = true,
    Duration timeout = const Duration(seconds: 60),
    bool retried = false,
  }) async {
    var uri = Uri.parse('${_base()}$path');
    if (query != null) {
      final q = <String, String>{};
      query.forEach((k, v) {
        if (v == null) return;
        final s = v is Iterable ? v.join(',') : v.toString();
        if (s.isNotEmpty) q[k] = s;
      });
      if (q.isNotEmpty) uri = uri.replace(queryParameters: q);
    }
    final headers = await _headers();
    http.Response res;
    try {
      final Future<http.Response> req;
      switch (method) {
        case 'POST':
          req = _client.post(uri, headers: headers, body: jsonEncode(body ?? {}));
          break;
        case 'PUT':
          req = _client.put(uri, headers: headers, body: jsonEncode(body ?? {}));
          break;
        case 'DELETE':
          req = _client.delete(uri, headers: headers);
          break;
        default:
          req = _client.get(uri, headers: headers);
      }
      res = await req.timeout(timeout);
    } on SocketException {
      throw CrmApiException(0, 'No internet connection');
    } on TimeoutException {
      throw CrmApiException(0, 'The request took too long, try again');
    } on http.ClientException {
      throw CrmApiException(0, 'Could not reach the server');
    }
    if (res.statusCode == 401 && !retried && await _refresh()) {
      return send(
        method,
        path,
        query: query,
        body: body,
        wrapped: wrapped,
        timeout: timeout,
        retried: true,
      );
    }
    return _unwrap(res, wrapped);
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query, bool wrapped = true}) =>
      send('GET', path, query: query, wrapped: wrapped);

  Future<dynamic> post(String path,
          {Map<String, dynamic>? query,
          Object? body,
          bool wrapped = true,
          Duration timeout = const Duration(seconds: 60)}) =>
      send('POST', path, query: query, body: body, wrapped: wrapped, timeout: timeout);

  Future<dynamic> put(String path, {Object? body, bool wrapped = true}) =>
      send('PUT', path, body: body, wrapped: wrapped);
}