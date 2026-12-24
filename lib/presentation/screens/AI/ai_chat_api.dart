// lib/data/data_sources/ai_chat/ai_chat_api.dart
import 'dart:convert';

import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/presentation/widgets/http_interceptor.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AiChatException implements Exception {
  final String message;
  final String? code; // daily_limit | not_configured | busy | quota ...
  AiChatException(this.message, [this.code]);

  @override
  String toString() => message;
}

class AiUsage {
  final int used, limit, remaining;
  final bool enabled;
  const AiUsage(this.used, this.limit, this.remaining, this.enabled);

  factory AiUsage.fromJson(Map<String, dynamic> j, {bool enabled = true}) =>
      AiUsage(
        (j['used'] as num?)?.toInt() ?? 0,
        (j['limit'] as num?)?.toInt() ?? 50,
        (j['remaining'] as num?)?.toInt() ?? 0,
        j['enabled'] as bool? ?? enabled,
      );
}

class AiChatApi {
  // نفس المفتاح اللي LoginApiService بيحفظ بيه التوكن
  static const tokenKey = 'token';

  // بيشتغل سواء baseUrl فيه /api/v1 أو لأ
  Uri _uri(String path) {
    final base = Constants.baseUrl
        .replaceAll(RegExp(r'/+$'), '')
        .replaceAll(RegExp(r'/api/v1$'), '');
    return Uri.parse('$base/api/v1/ai/$path');
  }

  Future<Map<String, String>> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'Authorization': 'Bearer ${prefs.getString(tokenKey) ?? ''}',
      'Content-Type': 'application/json',
    };
  }

  Map<String, dynamic> _data(http.Response res) {
    Map<String, dynamic> body;
    try {
      body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw AiChatException('Something went wrong (${res.statusCode}).');
    }
    if (res.statusCode == 200 && body['status'] == 'success') {
      return body['data'] as Map<String, dynamic>;
    }
    throw AiChatException(
      body['message']?.toString() ?? 'Something went wrong.',
      body['code']?.toString(),
    );
  }

  Future<AiUsage> usage() async {
    final res = await HttpClient.get(
      _uri('usage'),
      headers: await _headers(),
    ).timeout(const Duration(seconds: 30));
    return AiUsage.fromJson(_data(res));
  }

  Future<(String, AiUsage)> send(
    String message,
    List<Map<String, String>> history,
  ) async {
    final res = await HttpClient.post(
      _uri('chat'),
      headers: await _headers(),
      body: jsonEncode({'message': message, 'history': history}),
    ).timeout(const Duration(seconds: 60));
    final data = _data(res);
    return (
      data['reply']?.toString() ?? '',
      AiUsage.fromJson(data['usage'] as Map<String, dynamic>),
    );
  }
}
