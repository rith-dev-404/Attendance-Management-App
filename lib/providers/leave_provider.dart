import 'package:atendease_app/models/attendance_leave.dart';
import 'package:atendease_app/Services/api.dart';
import 'package:flutter/foundation.dart';

class LeaveProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  Map<String, num> _leaveBalances = {};
  final List<LeaveRequest> _leaveRequests = [];
  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  num getAvailableDays(String leaveType) => _leaveBalances[leaveType] ?? 0;
  List<LeaveRequest> get leaveRequests => _leaveRequests;

  Future<void> loadLeaveBalances() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _apiService.getLeaveBalances();
      _leaveBalances = {};
      for (var entry in data.entries) {
        final key = _capitalizeFirst(entry.key);
        final value = entry.value is num ? entry.value : 0;
        _leaveBalances[key] = value;
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _leaveBalances = {'Annual': 0, 'Sick': 0, 'Casual': 0, 'Special': 0};
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  Future<void> loadLeaveHistory() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _apiService.getLeaveHistory();
      _leaveRequests.clear();
      for (var json in data) {
        final record = AttendanceRecord.fromJson(json);
        if (record.type == 'Leave') {
          _leaveRequests.add(
            LeaveRequest(
              type: record.title.replaceAll(' Leave', ''),
              duration: 'Full Day',
              fromDate: DateTime.tryParse(record.date) ?? DateTime.now(),
              toDate: DateTime.tryParse(record.date) ?? DateTime.now(),
              reason: record.subtitle,
            ),
          );
        }
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> submitLeaveRequest({
    required String type,
    required String duration,
    required DateTime fromDate,
    required DateTime toDate,
    required String reason,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // --- TECH LEAD FIX: Get Today's Date for Creation Date ---
      final createDate = DateTime.now().toIso8601String().split('T').first;

      await _apiService.submitLeaveRequest(
        type: type,
        date: createDate, // <--- NOW SENDING TODAY'S DATE!
        toDate: toDate.toIso8601String().split('T').first,
        title: '$type Leave',
        subtitle: '$reason ($duration)', // This appends the duration to the rich string from LeaveScreen
        status: 'Pending',
        minutesWorked: 0,
      );

      final request = LeaveRequest(
        type: type,
        duration: duration,
        fromDate: fromDate,
        toDate: toDate,
        reason: reason,
      );

      _leaveRequests.add(request);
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

  num calculateRequestedDays(
    String duration,
    DateTime fromDate,
    DateTime toDate,
  ) {
    if (duration == 'Morning' || duration == 'Afternoon') {
      return 0.5;
    } else if (duration == 'Full Day') {
      return 1;
    } else {
      final difference = toDate.difference(fromDate).inDays;
      if (difference == 0) {
        return 1;
      }
      return difference + 1;
    }
  }

  bool canRequestLeave(String leaveType, num requestedDays) {
    final availableDays = _leaveBalances[leaveType] ?? 0;
    return availableDays >= requestedDays;
  }

  num getRemainingDays(String leaveType) {
    return _leaveBalances[leaveType] ?? 0;
  }
}