class AttendanceRecord {
  final int id;
  final String type;
  final String date;
  final String title;
  final String subtitle;
  final String status;
  final int minutesWorked;

  AttendanceRecord({
    required this.id,
    required this.type,
    required this.date,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.minutesWorked,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: json['id'] is String
          ? int.tryParse(json['id'].toString()) ?? 0
          : json['id'] ?? 0,
      type: json['type'] ?? 'Attendance',
      date: json['date'] ?? '',
      title: json['title'] ?? '',
      subtitle: json['subtitle'] ?? '',
      status: json['status'] ?? '',
      minutesWorked: json['minutesWorked'] ?? json['minutes_worked'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type,
    'date': date,
    'title': title,
    'subtitle': subtitle,
    'status': status,
    'minutesWorked': minutesWorked,
  };

  AttendanceRecord copyWith({
    int? id,
    String? type,
    String? date,
    String? title,
    String? subtitle,
    String? status,
    int? minutesWorked,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      type: type ?? this.type,
      date: date ?? this.date,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      status: status ?? this.status,
      minutesWorked: minutesWorked ?? this.minutesWorked,
    );
  }
}

class LeaveRequest {
  final String type;
  final String duration;
  final DateTime fromDate;
  final DateTime toDate;
  final String reason;

  LeaveRequest({
    required this.type,
    required this.duration,
    required this.fromDate,
    required this.toDate,
    required this.reason,
  });

  double get calculatedDays {
    if (duration == 'Morning' || duration == 'Afternoon') {
      return 0.5;
    } else if (duration == 'Full Day') {
      return 1.0;
    }
    final diff = toDate.difference(fromDate).inDays;
    if (diff == 0) {
      return 1.0;
    }
    return diff + 1;
  }
}
