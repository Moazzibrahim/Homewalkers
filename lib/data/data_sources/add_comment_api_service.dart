// ignore_for_file: avoid_print

import 'dart:convert';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/models/add_comment_model.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AddCommentApiService {
  static Future<CommentResponse?> addComment({
    required String sales,
    required String text1,
    required String text2,
    required String date,
    required String leed,
    required String userlog,
    required String usernamelog,
    String? stageId,
    List<String>? reasons, // null = كومنت من غير تغيير stage
  }) async {
    final Map<String, dynamic> body = {
      "sales": sales,
      "text1": text1,
      "text2": text2,
      "date": date,
      "leed": leed,
      "userlog": userlog,
      "usernamelog": usernamelog,
      if (stageId != null) "stage": stageId,
      if (reasons != null) "reasons": reasons,
    };

    final url = "${Constants.baseUrl}/Action";
    print("📤 URL: $url");
    print("📤 BODY: ${jsonEncode(body)}");

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      print("📥 STATUS CODE: ${response.statusCode}");
      print("📥 RESPONSE BODY: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        return CommentResponse.fromJson(jsonDecode(response.body));
      }
      print('❌ Failed: ${response.statusCode} => ${response.body}');
      return null;
    } catch (e) {
      print('⚠️ Error adding comment: $e');
      return null;
    }
  }
}
