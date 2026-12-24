// ignore_for_file: avoid_print

import 'dart:convert';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AddMenuApiService {
  /// دالة عامة تقدر تبعتها لأي endpoint وتحدد الـ body

  Future<Map<String, String>> _authHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(
      'token',
    ); // ← use the key your login actually saves
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<http.Response> postData({
    required String url,
    required Map<String, dynamic> body,
    Map<String, String>? headers,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(url),
        headers: headers ?? await _authHeaders(),
        body: jsonEncode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('✅ Success: ${response.body}');
        return response;
      }

      print('❌ Error: ${response.statusCode} - ${response.body}');
      String msg = 'Request failed (${response.statusCode})';
      try {
        msg = jsonDecode(response.body)['message'] ?? msg;
      } catch (_) {}
      throw Exception(msg);
    } catch (e) {
      print('🔥 Exception: $e');
      rethrow;
    }
  }

  /// مثال مخصص للإضافة في communication way
  Future<void> addCommunicationWay(String name) async {
    String url = '${Constants.baseUrl}/communicationway';
    final body = {"name": name};
    await postData(url: url, body: body);
  }

  Future<void> addStage(String name, String stageType, String comment) async {
    String url = '${Constants.baseUrl}/stage';
    final body = {"name": name, "stagetype": stageType, "Comment": comment};
    await postData(url: url, body: body);
  }

  Future<void> addStageType(
    String name,
    String comment,
    List<String> reasons,
  ) async {
    String url = '${Constants.baseUrl}/stagetype';
    final body = {"name": name, "Comment": comment, "reasons": reasons};
    await postData(url: url, body: body);
  }

  Future<void> addUsers(
    String name,
    String email,
    String phone,
    String password,
    String confirmpassword,
    String role,
    String? image, {
    List<String>? channels,
  }) async {
    String url = '${Constants.baseUrl}/Signup';
    final body = {
      "name": name,
      "email": email,
      "phone": phone,
      "password": password,
      "passwordConfirm": confirmpassword,
      "role": role,
      if (image != null && image.isNotEmpty) "profileImg": image,
      if (role == 'Marketer' && channels != null && channels.isNotEmpty)
        "channels": channels, // ← match the backend's field name
    };
    await postData(url: url, body: body);
  }

  Future<void> addSales(
    String name,
    List<String> city,
    String userlogid,
    String teamleaderId,
    String managerId,
    bool isactive,
    String notes,
  ) async {
    String url = '${Constants.baseUrl}/Sales';
    final body = {
      "name": name,
      "city": city,
      "userlog": userlogid,
      "teamleader": teamleaderId,
      "Manager": managerId,
      "salesisactivate": isactive,
      "notes": notes,
    };
    await postData(url: url, body: body);
  }

  Future<void> addDeveloper(String name) async {
    String url = '${Constants.baseUrl}/Developers';
    final body = {"name": name};
    await postData(url: url, body: body);
  }

  Future<void> addDProject(
    String name,
    String developerId,
    String cityId,
    String area,
    num startprice,
  ) async {
    String url = '${Constants.baseUrl}/Projectss';
    final body = {
      "name": name,
      "developer": developerId,
      "city": cityId,
      "area": area,
      "startprice": startprice,
    };
    await postData(url: url, body: body);
  }

  Future<void> addChannel(String name, String code) async {
    String url = '${Constants.baseUrl}/channal';
    final body = {"name": name, "code": code};
    await postData(url: url, body: body);
  }

  Future<void> addCity(String name) async {
    String url = '${Constants.baseUrl}/Cities';
    final body = {"name": name};
    await postData(url: url, body: body);
  }

  Future<void> addCancelReasons(String cancelreason) async {
    String url = '${Constants.baseUrl}/cancelreason';
    final body = {"cancelreason": cancelreason};
    await postData(url: url, body: body);
  }

  Future<void> postCampaign(
    String campaignName,
    String date,
    String cost,
    bool isActivate,
    String addBy,
    String updatedBy,
  ) async {
    String url = '${Constants.baseUrl}/Campain';
    final body = {
      "CampainName": campaignName,
      "Date": date,
      "Cost": cost,
      "isactivate": isActivate,
      "addby": addBy,
      "updatedby": updatedBy,
    };
    await postData(url: url, body: body);
  }

  Future<void> addRegion(String region) async {
    String url = '${Constants.baseUrl}/regions';
    final body = {"name": region};
    await postData(url: url, body: body);
  }

  Future<void> addArea(String area, String region) async {
    String url = '${Constants.baseUrl}/Area';
    final body = {"Areaname": area, "Region": region};
    await postData(url: url, body: body);
  }
}
