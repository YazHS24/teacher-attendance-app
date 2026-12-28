import 'package:material_ui/material_ui.dart';

enum AttendanceStatus {
  present(
    code: 'present',
    shortCode: 'P',
    label: 'Present',
    weight: 1.0,
    color: Color(0xFF0F9D58),
    backgroundColor: Color(0xFFE6F4EA),
  ),
  late(
    code: 'late',
    shortCode: 'L',
    label: 'Late',
    weight: 1.0,
    color: Color(0xFFD97706),
    backgroundColor: Color(0xFFFEF3C7),
  ),
  halfDay(
    code: 'half_day',
    shortCode: 'HD',
    label: 'Half Day',
    weight: 0.5,
    color: Color(0xFF7C3AED),
    backgroundColor: Color(0xFFEDE9FE),
  ),
  onDuty(
    code: 'on_duty',
    shortCode: 'OD',
    label: 'On Duty',
    weight: 1.0,
    color: Color(0xFF0284C7),
    backgroundColor: Color(0xFFE0F2FE),
  ),
  casualLeave(
    code: 'casual_leave',
    shortCode: 'CL',
    label: 'Casual Leave',
    weight: 0.0,
    color: Color(0xFFEA580C),
    backgroundColor: Color(0xFFFFEDD5),
  ),
  medicalLeave(
    code: 'medical_leave',
    shortCode: 'ML',
    label: 'Medical Leave',
    weight: 0.0,
    color: Color(0xFFDB2777),
    backgroundColor: Color(0xFFFCE7F3),
  ),
  earnedLeave(
    code: 'earned_leave',
    shortCode: 'EL',
    label: 'Earned Leave',
    weight: 0.0,
    color: Color(0xFF4F46E5),
    backgroundColor: Color(0xFFE0E7FF),
  ),
  absent(
    code: 'absent',
    shortCode: 'A',
    label: 'Absent',
    weight: 0.0,
    color: Color(0xFFDC2626),
    backgroundColor: Color(0xFFFEE2E2),
  );

  const AttendanceStatus({
    required this.code,
    required this.shortCode,
    required this.label,
    required this.weight,
    required this.color,
    required this.backgroundColor,
  });

  final String code;
  final String shortCode;
  final String label;
  final double weight;
  final Color color;
  final Color backgroundColor;

  bool get isLeave =>
      this == AttendanceStatus.casualLeave ||
      this == AttendanceStatus.medicalLeave ||
      this == AttendanceStatus.earnedLeave;

  bool get countsAsPresence => weight > 0;

  static AttendanceStatus fromCode(String? code) {
    return AttendanceStatus.values.firstWhere(
      (s) => s.code == code,
      orElse: () => AttendanceStatus.present,
    );
  }
}

enum HolidayType {
  public(code: 'public', label: 'Public Holiday', color: Color(0xFF0369A1)),
  school(code: 'school', label: 'School Holiday', color: Color(0xFF7C3AED)),
  vacation(code: 'vacation', label: 'Term Break', color: Color(0xFFD97706));

  const HolidayType({
    required this.code,
    required this.label,
    required this.color,
  });

  final String code;
  final String label;
  final Color color;

  static HolidayType fromCode(String? code) {
    return HolidayType.values.firstWhere(
      (t) => t.code == code,
      orElse: () => HolidayType.public,
    );
  }
}

class AcademicYear {
  const AcademicYear({
    required this.id,
    required this.ownerId,
    required this.schoolName,
    required this.label,
    required this.startDate,
    required this.endDate,
    required this.workingDays,
    required this.casualLeaveQuota,
    required this.medicalLeaveQuota,
    required this.earnedLeaveQuota,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String schoolName;
  final String label;
  final String startDate; // YYYY-MM-DD
  final String endDate; // YYYY-MM-DD
  final List<int> workingDays; // ISO weekday 1..7
  final int casualLeaveQuota;
  final int medicalLeaveQuota;
  final int earnedLeaveQuota;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  DateTime get startDateTime => DateTime.parse(startDate);
  DateTime get endDateTime => DateTime.parse(endDate);

  bool isWorkingWeekday(DateTime date) => workingDays.contains(date.weekday);

  bool containsDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final start = startDateTime;
    final end = endDateTime;
    return !normalized.isBefore(DateTime(start.year, start.month, start.day)) &&
        !normalized.isAfter(DateTime(end.year, end.month, end.day));
  }

  List<DateTime> monthsInYear() {
    final start = startDateTime;
    final end = endDateTime;
    final months = <DateTime>[];
    var cursor = DateTime(start.year, start.month, 1);
    final endMonth = DateTime(end.year, end.month, 1);
    while (!cursor.isAfter(endMonth)) {
      months.add(cursor);
      cursor = DateTime(cursor.year, cursor.month + 1, 1);
    }
    return months;
  }

  AcademicYear copyWith({
    String? id,
    String? ownerId,
    String? schoolName,
    String? label,
    String? startDate,
    String? endDate,
    List<int>? workingDays,
    int? casualLeaveQuota,
    int? medicalLeaveQuota,
    int? earnedLeaveQuota,
    bool? isActive,
    String? createdAt,
    String? updatedAt,
  }) {
    return AcademicYear(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      schoolName: schoolName ?? this.schoolName,
      label: label ?? this.label,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      workingDays: workingDays ?? this.workingDays,
      casualLeaveQuota: casualLeaveQuota ?? this.casualLeaveQuota,
      medicalLeaveQuota: medicalLeaveQuota ?? this.medicalLeaveQuota,
      earnedLeaveQuota: earnedLeaveQuota ?? this.earnedLeaveQuota,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'schoolName': schoolName,
      'label': label,
      'startDate': startDate,
      'endDate': endDate,
      'workingDays': workingDays,
      'casualLeaveQuota': casualLeaveQuota,
      'medicalLeaveQuota': medicalLeaveQuota,
      'earnedLeaveQuota': earnedLeaveQuota,
      'isActive': isActive,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  factory AcademicYear.fromMap(String id, Map<String, dynamic> map) {
    final rawWorkingDays = map['workingDays'];
    final parsedWorkingDays = rawWorkingDays is List
        ? rawWorkingDays.map((e) => (e as num).toInt()).toList()
        : const [1, 2, 3, 4, 5, 6];

    return AcademicYear(
      id: id,
      ownerId: (map['ownerId'] as String?) ?? '',
      schoolName: (map['schoolName'] as String?) ?? 'School Register',
      label: (map['label'] as String?) ?? '',
      startDate: (map['startDate'] as String?) ?? '2026-04-01',
      endDate: (map['endDate'] as String?) ?? '2027-03-31',
      workingDays: parsedWorkingDays,
      casualLeaveQuota: ((map['casualLeaveQuota'] as num?) ?? 12).toInt(),
      medicalLeaveQuota: ((map['medicalLeaveQuota'] as num?) ?? 10).toInt(),
      earnedLeaveQuota: ((map['earnedLeaveQuota'] as num?) ?? 15).toInt(),
      isActive: (map['isActive'] as bool?) ?? false,
      createdAt: (map['createdAt'] as String?) ?? '',
      updatedAt: (map['updatedAt'] as String?) ?? '',
    );
  }
}

class Teacher {
  const Teacher({
    required this.id,
    required this.ownerId,
    required this.employeeCode,
    required this.fullName,
    required this.department,
    required this.designation,
    required this.email,
    required this.phone,
    required this.joiningDate,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String employeeCode;
  final String fullName;
  final String department;
  final String designation;
  final String email;
  final String phone;
  final String joiningDate; // YYYY-MM-DD
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'T';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Teacher copyWith({
    String? id,
    String? ownerId,
    String? employeeCode,
    String? fullName,
    String? department,
    String? designation,
    String? email,
    String? phone,
    String? joiningDate,
    bool? isActive,
    String? createdAt,
    String? updatedAt,
  }) {
    return Teacher(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      employeeCode: employeeCode ?? this.employeeCode,
      fullName: fullName ?? this.fullName,
      department: department ?? this.department,
      designation: designation ?? this.designation,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      joiningDate: joiningDate ?? this.joiningDate,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'employeeCode': employeeCode,
      'fullName': fullName,
      'department': department,
      'designation': designation,
      'email': email,
      'phone': phone,
      'joiningDate': joiningDate,
      'isActive': isActive,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  factory Teacher.fromMap(String id, Map<String, dynamic> map) {
    return Teacher(
      id: id,
      ownerId: (map['ownerId'] as String?) ?? '',
      employeeCode: (map['employeeCode'] as String?) ?? '',
      fullName: (map['fullName'] as String?) ?? '',
      department: (map['department'] as String?) ?? 'General',
      designation: (map['designation'] as String?) ?? 'Teacher',
      email: (map['email'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
      joiningDate: (map['joiningDate'] as String?) ?? '2026-04-01',
      isActive: (map['isActive'] as bool?) ?? true,
      createdAt: (map['createdAt'] as String?) ?? '',
      updatedAt: (map['updatedAt'] as String?) ?? '',
    );
  }
}

class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.ownerId,
    required this.academicYearId,
    required this.teacherId,
    required this.date,
    required this.monthKey,
    required this.status,
    required this.checkInTime,
    required this.checkOutTime,
    required this.remarks,
    required this.markedBy,
    required this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String academicYearId;
  final String teacherId;
  final String date; // YYYY-MM-DD
  final String monthKey; // YYYY-MM
  final AttendanceStatus status;
  final String checkInTime;
  final String checkOutTime;
  final String remarks;
  final String markedBy;
  final String updatedAt;

  static String buildId({
    required String ownerId,
    required String academicYearId,
    required String teacherId,
    required String date,
  }) {
    return '${ownerId}_${academicYearId}_${teacherId}_$date';
  }

  AttendanceRecord copyWith({
    String? id,
    String? ownerId,
    String? academicYearId,
    String? teacherId,
    String? date,
    String? monthKey,
    AttendanceStatus? status,
    String? checkInTime,
    String? checkOutTime,
    String? remarks,
    String? markedBy,
    String? updatedAt,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      academicYearId: academicYearId ?? this.academicYearId,
      teacherId: teacherId ?? this.teacherId,
      date: date ?? this.date,
      monthKey: monthKey ?? this.monthKey,
      status: status ?? this.status,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      remarks: remarks ?? this.remarks,
      markedBy: markedBy ?? this.markedBy,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'academicYearId': academicYearId,
      'teacherId': teacherId,
      'date': date,
      'monthKey': monthKey,
      'status': status.code,
      'checkInTime': checkInTime,
      'checkOutTime': checkOutTime,
      'remarks': remarks,
      'markedBy': markedBy,
      'updatedAt': updatedAt,
    };
  }

  factory AttendanceRecord.fromMap(String id, Map<String, dynamic> map) {
    final date = (map['date'] as String?) ?? '';
    final fallbackMonth = date.length >= 7 ? date.substring(0, 7) : '';
    return AttendanceRecord(
      id: id,
      ownerId: (map['ownerId'] as String?) ?? '',
      academicYearId: (map['academicYearId'] as String?) ?? '',
      teacherId: (map['teacherId'] as String?) ?? '',
      date: date,
      monthKey: (map['monthKey'] as String?) ?? fallbackMonth,
      status: AttendanceStatus.fromCode(map['status'] as String?),
      checkInTime: (map['checkInTime'] as String?) ?? '',
      checkOutTime: (map['checkOutTime'] as String?) ?? '',
      remarks: (map['remarks'] as String?) ?? '',
      markedBy: (map['markedBy'] as String?) ?? '',
      updatedAt: (map['updatedAt'] as String?) ?? '',
    );
  }
}

class Holiday {
  const Holiday({
    required this.id,
    required this.ownerId,
    required this.academicYearId,
    required this.date,
    required this.name,
    required this.type,
    required this.createdAt,
  });

  final String id;
  final String ownerId;
  final String academicYearId;
  final String date; // YYYY-MM-DD
  final String name;
  final HolidayType type;
  final String createdAt;

  static String buildId({
    required String ownerId,
    required String academicYearId,
    required String date,
  }) {
    return '${ownerId}_${academicYearId}_$date';
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'academicYearId': academicYearId,
      'date': date,
      'name': name,
      'type': type.code,
      'createdAt': createdAt,
    };
  }

  factory Holiday.fromMap(String id, Map<String, dynamic> map) {
    return Holiday(
      id: id,
      ownerId: (map['ownerId'] as String?) ?? '',
      academicYearId: (map['academicYearId'] as String?) ?? '',
      date: (map['date'] as String?) ?? '',
      name: (map['name'] as String?) ?? '',
      type: HolidayType.fromCode(map['type'] as String?),
      createdAt: (map['createdAt'] as String?) ?? '',
    );
  }
}

class MonthlyAttendanceStats {
  const MonthlyAttendanceStats({
    required this.monthKey,
    required this.markedCount,
    required this.presentUnits,
    required this.lateCount,
    required this.halfDayCount,
    required this.leaveCount,
    required this.absentCount,
  });

  final String monthKey;
  final int markedCount;
  final double presentUnits;
  final int lateCount;
  final int halfDayCount;
  final int leaveCount;
  final int absentCount;

  double get attendanceRate =>
      markedCount == 0 ? 0.0 : (presentUnits / markedCount) * 100.0;
}

class TeacherYearlySummary {
  const TeacherYearlySummary({
    required this.teacher,
    required this.totalScheduledWorkingDays,
    required this.elapsedWorkingDays,
    required this.markedDays,
    required this.presentDays,
    required this.lateDays,
    required this.halfDays,
    required this.onDutyDays,
    required this.absentDays,
    required this.casualLeaveUsed,
    required this.medicalLeaveUsed,
    required this.earnedLeaveUsed,
    required this.casualLeaveQuota,
    required this.medicalLeaveQuota,
    required this.earnedLeaveQuota,
    required this.effectivePresentUnits,
    required this.monthlyStats,
  });

  final Teacher teacher;
  final int totalScheduledWorkingDays;
  final int elapsedWorkingDays;
  final int markedDays;
  final int presentDays;
  final int lateDays;
  final int halfDays;
  final int onDutyDays;
  final int absentDays;
  final int casualLeaveUsed;
  final int medicalLeaveUsed;
  final int earnedLeaveUsed;
  final int casualLeaveQuota;
  final int medicalLeaveQuota;
  final int earnedLeaveQuota;
  final double effectivePresentUnits;
  final Map<String, MonthlyAttendanceStats> monthlyStats;

  int get totalLeavesUsed =>
      casualLeaveUsed + medicalLeaveUsed + earnedLeaveUsed;

  int get totalLeaveQuota =>
      casualLeaveQuota + medicalLeaveQuota + earnedLeaveQuota;

  int get casualLeaveRemaining => casualLeaveQuota - casualLeaveUsed;
  int get medicalLeaveRemaining => medicalLeaveQuota - medicalLeaveUsed;
  int get earnedLeaveRemaining => earnedLeaveQuota - earnedLeaveUsed;

  int get unmarkedElapsedWorkingDays {
    final diff = elapsedWorkingDays - markedDays;
    return diff > 0 ? diff : 0;
  }

  /// Attendance percentage over marked working days (0-100).
  double get attendancePercentage =>
      markedDays == 0 ? 0.0 : (effectivePresentUnits / markedDays) * 100.0;

  /// Attendance percentage against all elapsed working days in the year so far.
  double get yearlyWorkingDayPercentage => elapsedWorkingDays == 0
      ? 0.0
      : (effectivePresentUnits / elapsedWorkingDays) * 100.0;
}

class DailyAttendanceOverview {
  const DailyAttendanceOverview({
    required this.totalActiveTeachers,
    required this.presentCount,
    required this.lateCount,
    required this.halfDayCount,
    required this.onDutyCount,
    required this.leaveCount,
    required this.absentCount,
    required this.unmarkedCount,
  });

  final int totalActiveTeachers;
  final int presentCount;
  final int lateCount;
  final int halfDayCount;
  final int onDutyCount;
  final int leaveCount;
  final int absentCount;
  final int unmarkedCount;
}
