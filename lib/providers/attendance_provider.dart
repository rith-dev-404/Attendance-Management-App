import 'package:atendease_app/models/attendance_leave.dart';
import 'package:atendease_app/Services/api.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AttendanceProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  bool _isCheckedIn = false;
  DateTime? _checkInTime;
  DateTime? _checkOutTime;
  List<AttendanceRecord> _attendanceHistory = [];
  bool _isLoading = false;
  String? _error;
  int? _currentCheckInId;
  bool _isProcessing = false;

  bool get isCheckedIn => _isCheckedIn;
  DateTime? get checkInTime => _checkInTime;
  DateTime? get checkOutTime => _checkOutTime;
  List<AttendanceRecord> get attendanceHistory => _attendanceHistory;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isProcessing => _isProcessing;

  AttendanceProvider() {
    _loadCheckInState();
  }

  Future<void> _loadCheckInState() async {
    final prefs = await SharedPreferences.getInstance();
    final checkInTimeStr = prefs.getString('check_in_time');
    final checkInId = prefs.getInt('check_in_id');

    if (checkInTimeStr != null) {
      final savedDate = DateTime.parse(checkInTimeStr);
      final today = DateTime.now();

      if (savedDate.year == today.year &&
          savedDate.month == today.month &&
          savedDate.day == today.day) {
        _checkInTime = savedDate;
        _currentCheckInId = checkInId;
        _isCheckedIn = true;
        notifyListeners();
      } else {
        // It is a new day! Delete yesterday's local state.
        await prefs.remove('check_in_time');
        await prefs.remove('check_in_id');
      }
    }
  }

  Future<void> _saveCheckInState() async {
    final prefs = await SharedPreferences.getInstance();
    if (_checkInTime != null) {
      await prefs.setString('check_in_time', _checkInTime!.toIso8601String());
      if (_currentCheckInId != null) {
        await prefs.setInt('check_in_id', _currentCheckInId!);
      }
    } else {
      await prefs.remove('check_in_time');
      await prefs.remove('check_in_id');
    }
  }

  Future<void> loadAttendanceData() async {
    if (_isLoading) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final attendanceData = await _apiService.getAttendanceHistory();
      final leaveData = await _apiService.getLeaveHistory();

      final attendanceRecords = attendanceData
          .map((json) => AttendanceRecord.fromJson(json))
          .toList();
          
      final leaveRecords = leaveData
          .map((json) => AttendanceRecord.fromJson(json))
          .toList();

      final allRecords = [...attendanceRecords, ...leaveRecords];
      allRecords.sort((a, b) => b.date.compareTo(a.date));

      _attendanceHistory = allRecords;

      if (_isCheckedIn) {
        final today = DateTime.now().toIso8601String().split('T').first;
        final apiHasCheckIn = _attendanceHistory.any(
          (r) => r.type == 'Attendance' && r.date == today && r.title == 'Checked In'
        );

        if (!apiHasCheckIn) {
          _isCheckedIn = false;
          _checkInTime = null;
          _currentCheckInId = null;
          await _saveCheckInState(); // Wipes the local SharedPreferences memory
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

  // --- TECH LEAD LOGIC: Real-World Shift Calculation ---
  String _calculateCheckInStatus(DateTime checkInTime) {
    // Standard shift starts at 08:00 AM with a 15-minute grace period
    final standardStart = DateTime(checkInTime.year, checkInTime.month, checkInTime.day, 8, 15, 0);
    if (checkInTime.isAfter(standardStart)) {
      return 'Late';
    }
    return 'OnTime';
  }

  String _calculateCheckOutStatus(DateTime checkOutTime) {
    // Standard shift ends at 05:00 PM (17:00)
    final standardEnd = DateTime(checkOutTime.year, checkOutTime.month, checkOutTime.day, 17, 0, 0);
    if (checkOutTime.isBefore(standardEnd)) {
      return 'Early';
    }
    return 'Completed';
  }
  // -----------------------------------------------------

  Future<void> checkIn() async {
    if (_isProcessing) return;

    _isProcessing = true;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final now = DateTime.now();
      final date = now.toIso8601String().split('T').first;
      
      // Calculate if they arrived late or on time!
      final status = _calculateCheckInStatus(now);

      await _apiService.checkIn(
        date: date,
        title: 'Checked In',
        subtitle: DateFormat('hh:mm a').format(now),
        status: status, 
        minutesWorked: 0,
      );

      _isLoading = false;
      await loadAttendanceData();

      _isCheckedIn = true;
      _checkInTime = now;
      await _saveCheckInState();
      _isLoading = false;
      _isProcessing = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      _isProcessing = false;
      notifyListeners();
    }
  }

  int? get _currentCheckInRecordId {
    final today = DateTime.now().toIso8601String().split('T').first;
    final record = _attendanceHistory.cast<AttendanceRecord?>().firstWhere(
      (r) =>
          r != null &&
          r.type == 'Attendance' &&
          r.date == today &&
          r.title == 'Checked In',
      orElse: () => null,
    );
    return record?.id;
  }

  Future<void> checkOut() async {
    if (_checkInTime == null || _isProcessing) return;

    final checkInId = _currentCheckInRecordId;
    if (checkInId == null) {
      _error = 'No check-in record found';
      notifyListeners();
      return;
    }

    _isProcessing = true;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final now = DateTime.now();
      
      // Calculate if they left early or completed the shift!
      final status = _calculateCheckOutStatus(now);
      final minutesWorked = now.difference(_checkInTime!).inMinutes;

      await _apiService.checkOut(
        itemId: checkInId,
        endTime: now.toIso8601String(),
        status: status,
        minutesWorked: minutesWorked,
      );


      _isLoading = false; // <--- ADD THIS
      await loadAttendanceData();
      // _attendanceHistory.insert(0, record);

      _isCheckedIn = false;
      _checkOutTime = now;
      _checkInTime = null;
      _currentCheckInId = null;
      await _saveCheckInState();
      _isLoading = false;
      _isProcessing = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      _isProcessing = false;
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  String get workDuration {
    if (!_isCheckedIn || _checkInTime == null) return '0h 0m';

    final duration = DateTime.now().difference(_checkInTime!);
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    return '${hours}h ${minutes}m';
  }

  String get shiftStartTime {
    if (_checkInTime != null) {
      return DateFormat('hh:mm a').format(_checkInTime!);
    }
    return '08:00 AM';
  }

  bool get hasCheckedInToday {
    final today = DateTime.now().toIso8601String().split('T').first;
    return _attendanceHistory.any(
      (record) => record.type == 'Attendance' && record.date == today,
    );
  }

  Future<void> toggleCheckIn() async {
    if (_isProcessing) return;

    if (_isCheckedIn) {
      await checkOut();
    } else {
      if (hasCheckedInToday) {
        return;
      }
      await checkIn();
    }
  }

  Future<void> addLeaveRequest(LeaveRequest request) async {
    if (_isProcessing) return;

    _isProcessing = true;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final createDate = DateTime.now().toIso8601String().split('T').first; 
      final fromDateStr = DateFormat('MMM d, yyyy').format(request.fromDate);
      final toDateStr = DateFormat('MMM d, yyyy').format(request.toDate);
      final richSubtitle = '$fromDateStr - $toDateStr , ${request.reason} (${request.duration})';

      await _apiService.submitLeaveRequest(
        type: 'Leave',
        date: createDate, 
        toDate: request.toDate.toIso8601String().split('T').first,
        title: '${request.type} Leave',
        subtitle: richSubtitle, 
        status: 'Pending',
        minutesWorked: 0,
      );

      final record = AttendanceRecord(
        id: DateTime.now().millisecondsSinceEpoch,
        type: 'Leave',
        date: createDate, 
        title: '${request.type} Leave',
        subtitle: richSubtitle, 
        status: 'Pending',
        minutesWorked: 0,
      );

      _attendanceHistory.insert(0, record);

      _isLoading = false;
      _isProcessing = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      _isProcessing = false;
      notifyListeners();
    }
  }

  List<AttendanceRecord> getFilteredRecords(String filter) {
    switch (filter) {
      case 'Attendance':
        return _attendanceHistory
            .where((record) => record.type == 'Attendance')
            .toList();
      case 'Leaves':
        return _attendanceHistory
            .where((record) => record.type == 'Leave')
            .toList();
      default:
        return _attendanceHistory;
    }
  }

  int getTotalAttendanceDays() {
    return _attendanceHistory
        .where((record) => record.type == 'Attendance')
        .length;
  }

  Duration getTotalWorkHours() {
    Duration total = Duration.zero;
    for (final record in _attendanceHistory) {
      if (record.type == 'Attendance' && record.minutesWorked > 0) {
        total += Duration(minutes: record.minutesWorked);
      }
    }
    return total;
  }

  String getTotalHoursFormatted() {
    final total = getTotalWorkHours();
    final hours = total.inHours;
    final minutes = total.inMinutes % 60;
    return '${hours}h ${minutes}m';
  }
}