import 'dart:convert';

import 'package:atendease_app/models/user.dart';
import 'package:atendease_app/Services/api.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  User? _user;
  bool _isLoading = false;
  String? _error;
  String? _loggedInEmail;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;

  String get userName => _user?.name.isNotEmpty == true
      ? _user!.name
      : (_loggedInEmail?.split('@').first ?? 'User');
  String get userEmail =>
      _user?.email.isNotEmpty == true ? _user!.email : (_loggedInEmail ?? '');
  String get userPosition => _user?.position ?? '';
  String get userAvatar => _user?.avatarUrl ?? '';
  String get userPhone => _user?.phoneNumber ?? '';

  void clearToken() {
    _apiService.clearToken();
  }

  Future<void> loadCachedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString('user_profile_data');
    final cachedEmail = prefs.getString('logged_in_email');

    if (cachedEmail != null) {
      _loggedInEmail = cachedEmail;
    }

    if (cachedData != null) {
      try {
        final data = jsonDecode(cachedData);
        _user = User.fromJson(data);
        notifyListeners();
      } catch (e) {
        // Ignore errors, fetchProfile will handle the fresh data anyway
      }
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    _loggedInEmail = email;
    notifyListeners();

    try {
      await _apiService.login(email, password);
      await fetchProfile();

      // --- ADDED: Save Remember Me flag ---
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_logged_in', true);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }


    Future<void> logout() async {
      clearToken();
      _user = null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('is_logged_in');
      await prefs.remove('user_profile_data');
      notifyListeners();
    }


  Future<void> fetchProfile() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _apiService.getMyProfile();
      _user = User.fromJson(data);

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('user_profile_data', jsonEncode(data));

      if (_user?.email != null) {
        await prefs.setString('logged_in_email', _user!.email); 
      }
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({String? phoneNumber, String? filePath}) async {
    if (_user == null) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _apiService.updateProfile(
        phoneNumber: phoneNumber,
        filePath: filePath,
      );

      if (data.isNotEmpty) {
        if (data.containsKey('name')) {
          _user = User.fromJson(data);
        } else if (data.containsKey('avatar') ||
            data.containsKey('avatar_url')) {
          final newAvatar = data['avatar'] ?? data['avatar_url'] ?? '';
          _user = _user!.copyWith(avatarUrl: newAvatar);
        }
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void updateAvatarUrl(String url) {
    if (_user != null) {
      _user = _user!.copyWith(avatarUrl: url);
      notifyListeners();
    }
  }

  Future<List<dynamic>> getAttendanceHistory() async {
    return await _apiService.getAttendanceHistory();
  }

  Future<Map<String, dynamic>> checkIn({
    required String date,
    required String title,
    required String subtitle,
    required String status,
    required int minutesWorked,
  }) async {
    return await _apiService.checkIn(
      date: date,
      title: title,
      subtitle: subtitle,
      status: status,
      minutesWorked: minutesWorked,
    );
  }

  Future<Map<String, dynamic>> checkOut({
    required int itemId,
    required String endTime,
    required String status,
    required int minutesWorked,
  }) async {
    return await _apiService.checkOut(
      itemId: itemId,
      endTime: endTime,
      status: status,
      minutesWorked: minutesWorked,
    );
  }

  Future<void> deleteAttendance(int itemId) async {
    await _apiService.deleteAttendance(itemId);
  }

  Future<Map<String, dynamic>> getLeaveBalances() async {
    return await _apiService.getLeaveBalances();
  }

  Future<List<dynamic>> getLeaveHistory() async {
    return await _apiService.getLeaveHistory();
  }

  Future<Map<String, dynamic>> submitLeaveRequest({
    required String type,
    required String date,
    required String title,
    required String subtitle,
    required String status,
    required int minutesWorked,
  }) async {
    return await _apiService.submitLeaveRequest(
      type: type,
      date: date,
      title: title,
      subtitle: subtitle,
      status: status,
      minutesWorked: minutesWorked,
    );
  }

  Future<Map<String, dynamic>> updateLeaveStatus({
    required int itemId,
    required String status,
  }) async {
    return await _apiService.updateLeaveStatus(itemId: itemId, status: status);
  }

  Future<void> deleteLeave(int itemId) async {
    await _apiService.deleteLeave(itemId);
  }

  /*
  Future<List<dynamic>> getAllActivity({int limit = 10}) async {
    return await _apiService.getAllActivity(limit: limit);
  }
*/


  void updateUser(User user) {
    _user = user;
    notifyListeners();
  }
}
