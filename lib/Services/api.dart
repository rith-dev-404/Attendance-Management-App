// ignore_for_file: unused_field

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'https://attendease-backend-oit9.onrender.com';
  static const String _tokenKey = 'access_token';
  static SharedPreferences? _prefs;

  static const Duration _timeout = Duration(seconds: 30);

  String? _accessToken;

  ApiService() {
    _loadToken();
  }

  Future<void> _loadToken() async {
    _prefs ??= await SharedPreferences.getInstance();
    _accessToken = _prefs?.getString(_tokenKey);
  }

  Future<String?> _getToken() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs?.getString(_tokenKey);
  }

  void setToken(String token) {
    _accessToken = token;
  }

  void clearToken() {
    _accessToken = null;
    _prefs?.remove(_tokenKey);
  }

  Future<Map<String, dynamic>> login(String username, String password) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/auth/login'),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body:
              'username=${Uri.encodeComponent(username)}&password=${Uri.encodeComponent(password)}',
        )
        .timeout(_timeout);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final token = data['access_token'];
      _accessToken = token;
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs?.setString(_tokenKey, token);
      return data;
    } else {
       throw ('Incorrect email or password!');
      
    }
  }

  Future<Map<String, dynamic>> getMyProfile() async {
    final token = await _getToken();
    final response = await http
        .get(
          Uri.parse('$baseUrl/auth/me'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(_timeout);

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to get profile: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> updateProfile({
    String? phoneNumber,
    String? filePath,
  }) async {
    final token = await _getToken();
    var request = http.MultipartRequest(
      'PUT',
      Uri.parse('$baseUrl/auth/profile'),
    );

    request.headers.addAll({
      if (token != null) 'Authorization': 'Bearer $token',
    });

    if (phoneNumber != null && phoneNumber.isNotEmpty) {
      request.fields['phone_number'] = phoneNumber;
    }

    if (filePath != null && filePath.isNotEmpty) {
      final file = File(filePath);
      if (await file.exists()) {
        final fileName = filePath.split('/').last;
        request.files.add(
          await http.MultipartFile.fromPath(
            'file',
            filePath,
            filename: fileName,
          ),
        );
      }
    }

    try {
      final streamedResponse = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (response.body.isNotEmpty) {
          return json.decode(response.body);
        }
        return {'success': true};
      } else {
        throw Exception(
          'Failed to update profile: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  Future<Map<String, dynamic>> checkIn({
    String? type,
    required String date,
    required String title,
    required String subtitle,
    required String status,
    required int minutesWorked,
  }) async {
    final token = await _getToken();

    final body = json.encode({
      'type': type ?? 'Attendance',
      'date': date,
      'title': title,
      'subtitle': subtitle,
      'status': status,
      'minutesWorked': minutesWorked,
    });

    final response = await http
        .post(
          Uri.parse('$baseUrl/attendance/check-in'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: body,
        )
        .timeout(_timeout);

    if (response.statusCode == 200 || response.statusCode == 201) {
      if (response.body.isEmpty) {
        return {'success': true};
      }
      return json.decode(response.body);
    } else {
      throw Exception(
        'Failed to check in: ${response.statusCode} - ${response.body}',
      );
    }
  }

  Future<List<dynamic>> getAttendanceHistory({
    int skip = 0,
    int limit = 20,
  }) async {
    final token = await _getToken();
    final response = await http
        .get(
          Uri.parse('$baseUrl/attendance/history'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(_timeout);

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to get attendance history: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> checkOut({
    required int itemId,
    required String endTime,
    required String status,
    required int minutesWorked,
  }) async {
    final token = await _getToken();

    final uri = Uri.parse('$baseUrl/attendance/check-out/$itemId').replace(
      queryParameters: {
        'end_time': endTime,
        'status': status,
        'minutes_worked': minutesWorked.toString(),
      },
    );

    final response = await http
        .patch(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(_timeout);

    if (response.statusCode == 200 || response.statusCode == 201) {
      if (response.body.isEmpty) {
        return {'success': true};
      }
      return json.decode(response.body);
    } else {
      throw Exception(
        'Failed to check out: ${response.statusCode} - ${response.body}',
      );
    }
  }

  Future<void> deleteAttendance(int itemId) async {
    final token = await _getToken();
    final response = await http
        .delete(
          Uri.parse('$baseUrl/attendance/$itemId'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception('Failed to delete attendance: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> getLeaveBalances() async {
    final token = await _getToken();
    final response = await http
        .get(
          Uri.parse('$baseUrl/leave/balances'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(_timeout);

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to get leave balances: ${response.body}');
    }
  }

  Future<List<dynamic>> getLeaveHistory({int skip = 0, int limit = 10}) async {
    final token = await _getToken();
    final response = await http
        .get(
          Uri.parse('$baseUrl/leave/history?skip=$skip&limit=$limit'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(_timeout);

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to get leave history: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> submitLeaveRequest({
    String? type,
    required String date,
    String? toDate,
    required String title,
    required String subtitle,
    required String status,
    required int minutesWorked,
  }) async {
    final token = await _getToken();
    final response = await http
        .post(
          Uri.parse('$baseUrl/leave/request'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: json.encode({
            'type': type,
            'date': date,
            'toDate': toDate,
            'title': title,
            'subtitle': subtitle,
            'status': status,
            'minutesWorked': minutesWorked,
          }),
        )
        .timeout(_timeout);

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to submit leave request: ${response.body}');
    }
  }

  Future<Map<String, dynamic>> updateLeaveStatus({
    required int itemId,
    required String status,
  }) async {
    final token = await _getToken();
    final response = await http
        .patch(
          Uri.parse('$baseUrl/leave/approve/$itemId?status=$status'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(_timeout);

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to update leave status: ${response.body}');
    }
  }

  Future<void> deleteLeave(int itemId) async {
    final token = await _getToken();
    final response = await http
        .delete(
          Uri.parse('$baseUrl/leave/$itemId'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception('Failed to delete leave: ${response.body}');
    }
  }

}
