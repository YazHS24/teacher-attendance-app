import 'package:intl/intl.dart';
import '../models/attendance_models.dart';

class AttendanceCalculator {
  static final DateFormat _dateKeyFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _monthKeyFormat = DateFormat('yyyy-MM');

  static String formatDateKey(DateTime date) {
    return _dateKeyFormat.format(DateTime(date.year, date.month, date.day));
  }

  static String formatMonthKey(DateTime date) {
    return _monthKeyFormat.format(DateTime(date.year, date.month, 1));
  }

  static DateTime parseDateKey(String dateKey) {
    final parsed = DateTime.parse(dateKey);
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  static int daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  /// Counts scheduled working days between [year.startDate] and [year.endDate]
  /// (optionally capped at [upToDate] and starting after [minStartDate]),
  /// excluding configured non-working weekdays and declared holidays.
  static List<DateTime> computeWorkingDates(
    AcademicYear year,
    Set<String> holidayDates, {
    DateTime? upToDate,
    DateTime? minStartDate,
  }) {
    var start = year.startDateTime;
    if (minStartDate != null) {
      final normMin =
          DateTime(minStartDate.year, minStartDate.month, minStartDate.day);
      if (normMin.isAfter(start)) {
        start = normMin;
      }
    }

    var end = year.endDateTime;
    if (upToDate != null) {
      final normCap = DateTime(upToDate.year, upToDate.month, upToDate.day);
      if (normCap.isBefore(end)) {
        end = normCap;
      }
    }

    if (end.isBefore(start)) {
      return const [];
    }

    final result = <DateTime>[];
    var cursor = DateTime(start.year, start.month, start.day);
    final finalDay = DateTime(end.year, end.month, end.day);

    while (!cursor.isAfter(finalDay)) {
      final key = formatDateKey(cursor);
      if (year.isWorkingWeekday(cursor) && !holidayDates.contains(key)) {
        result.add(cursor);
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    return result;
  }

  static DailyAttendanceOverview computeDailyOverview({
    required List<Teacher> teachers,
    required Map<String, AttendanceRecord> recordsByTeacherId,
  }) {
    var present = 0;
    var late = 0;
    var halfDay = 0;
    var onDuty = 0;
    var leave = 0;
    var absent = 0;
    var unmarked = 0;

    for (final teacher in teachers) {
      final record = recordsByTeacherId[teacher.id];
      if (record == null) {
        unmarked++;
        continue;
      }
      switch (record.status) {
        case AttendanceStatus.present:
          present++;
        case AttendanceStatus.late:
          late++;
        case AttendanceStatus.halfDay:
          halfDay++;
        case AttendanceStatus.onDuty:
          onDuty++;
        case AttendanceStatus.casualLeave:
        case AttendanceStatus.medicalLeave:
        case AttendanceStatus.earnedLeave:
          leave++;
        case AttendanceStatus.absent:
          absent++;
      }
    }

    return DailyAttendanceOverview(
      totalActiveTeachers: teachers.length,
      presentCount: present,
      lateCount: late,
      halfDayCount: halfDay,
      onDutyCount: onDuty,
      leaveCount: leave,
      absentCount: absent,
      unmarkedCount: unmarked,
    );
  }

  static TeacherYearlySummary computeTeacherYearlySummary({
    required Teacher teacher,
    required AcademicYear year,
    required List<AttendanceRecord> records,
    required List<Holiday> holidays,
    DateTime? asOfDate,
  }) {
    final holidayDates = holidays.map((h) => h.date).toSet();
    final joinDate = parseDateKey(teacher.joiningDate);
    final referenceToday = asOfDate ?? DateTime.now();

    final totalScheduledWorkingDays = computeWorkingDates(
      year,
      holidayDates,
      minStartDate: joinDate,
    ).length;

    final elapsedWorkingDays = computeWorkingDates(
      year,
      holidayDates,
      upToDate: referenceToday,
      minStartDate: joinDate,
    ).length;

    var presentDays = 0;
    var lateDays = 0;
    var halfDays = 0;
    var onDutyDays = 0;
    var absentDays = 0;
    var casualLeaveUsed = 0;
    var medicalLeaveUsed = 0;
    var earnedLeaveUsed = 0;
    var effectiveUnits = 0.0;

    final monthlyBuckets = <String, List<AttendanceRecord>>{};
    for (final month in year.monthsInYear()) {
      monthlyBuckets[formatMonthKey(month)] = [];
    }

    final teacherYearRecords = records.where(
      (r) => r.teacherId == teacher.id && r.academicYearId == year.id,
    );

    for (final record in teacherYearRecords) {
      effectiveUnits += record.status.weight;
      monthlyBuckets.putIfAbsent(record.monthKey, () => []).add(record);
      switch (record.status) {
        case AttendanceStatus.present:
          presentDays++;
        case AttendanceStatus.late:
          lateDays++;
        case AttendanceStatus.halfDay:
          halfDays++;
        case AttendanceStatus.onDuty:
          onDutyDays++;
        case AttendanceStatus.absent:
          absentDays++;
        case AttendanceStatus.casualLeave:
          casualLeaveUsed++;
        case AttendanceStatus.medicalLeave:
          medicalLeaveUsed++;
        case AttendanceStatus.earnedLeave:
          earnedLeaveUsed++;
      }
    }

    final monthlyStats = <String, MonthlyAttendanceStats>{};
    for (final entry in monthlyBuckets.entries) {
      var mUnits = 0.0;
      var mLate = 0;
      var mHalf = 0;
      var mLeave = 0;
      var mAbsent = 0;
      for (final r in entry.value) {
        mUnits += r.status.weight;
        if (r.status == AttendanceStatus.late) mLate++;
        if (r.status == AttendanceStatus.halfDay) mHalf++;
        if (r.status.isLeave) mLeave++;
        if (r.status == AttendanceStatus.absent) mAbsent++;
      }
      monthlyStats[entry.key] = MonthlyAttendanceStats(
        monthKey: entry.key,
        markedCount: entry.value.length,
        presentUnits: mUnits,
        lateCount: mLate,
        halfDayCount: mHalf,
        leaveCount: mLeave,
        absentCount: mAbsent,
      );
    }

    final markedDays = presentDays +
        lateDays +
        halfDays +
        onDutyDays +
        absentDays +
        casualLeaveUsed +
        medicalLeaveUsed +
        earnedLeaveUsed;

    return TeacherYearlySummary(
      teacher: teacher,
      totalScheduledWorkingDays: totalScheduledWorkingDays,
      elapsedWorkingDays: elapsedWorkingDays,
      markedDays: markedDays,
      presentDays: presentDays,
      lateDays: lateDays,
      halfDays: halfDays,
      onDutyDays: onDutyDays,
      absentDays: absentDays,
      casualLeaveUsed: casualLeaveUsed,
      medicalLeaveUsed: medicalLeaveUsed,
      earnedLeaveUsed: earnedLeaveUsed,
      casualLeaveQuota: year.casualLeaveQuota,
      medicalLeaveQuota: year.medicalLeaveQuota,
      earnedLeaveQuota: year.earnedLeaveQuota,
      effectivePresentUnits: effectiveUnits,
      monthlyStats: monthlyStats,
    );
  }

  static String escapeCsvField(String value) {
    if (value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r')) {
      final escaped = value.replaceAll('"', '""');
      return '"$escaped"';
    }
    return value;
  }

  static String generateYearlySummaryCsv({
    required AcademicYear year,
    required List<TeacherYearlySummary> summaries,
  }) {
    final buffer = StringBuffer();
    buffer.writeln([
      'School',
      'Academic Year',
      'Employee Code',
      'Teacher Name',
      'Department',
      'Designation',
      'Scheduled Working Days',
      'Elapsed Working Days',
      'Marked Days',
      'Present',
      'Late',
      'Half Day',
      'On Duty',
      'Absent',
      'CL Used',
      'CL Quota',
      'ML Used',
      'ML Quota',
      'EL Used',
      'EL Quota',
      'Effective Present Units',
      'Attendance %',
    ].map(escapeCsvField).join(','));

    for (final s in summaries) {
      buffer.writeln([
        year.schoolName,
        year.label,
        s.teacher.employeeCode,
        s.teacher.fullName,
        s.teacher.department,
        s.teacher.designation,
        '${s.totalScheduledWorkingDays}',
        '${s.elapsedWorkingDays}',
        '${s.markedDays}',
        '${s.presentDays}',
        '${s.lateDays}',
        '${s.halfDays}',
        '${s.onDutyDays}',
        '${s.absentDays}',
        '${s.casualLeaveUsed}',
        '${s.casualLeaveQuota}',
        '${s.medicalLeaveUsed}',
        '${s.medicalLeaveQuota}',
        '${s.earnedLeaveUsed}',
        '${s.earnedLeaveQuota}',
        s.effectivePresentUnits.toStringAsFixed(1),
        '${s.attendancePercentage.toStringAsFixed(1)}%',
      ].map(escapeCsvField).join(','));
    }
    return buffer.toString();
  }

  static String generateMonthlyRegisterCsv({
    required AcademicYear year,
    required DateTime month,
    required List<Teacher> teachers,
    required List<AttendanceRecord> records,
    required List<Holiday> holidays,
  }) {
    final totalDays = daysInMonth(month.year, month.month);
    final holidayMap = {for (final h in holidays) h.date: h};
    final recordMap = <String, AttendanceRecord>{
      for (final r in records) '${r.teacherId}|${r.date}': r,
    };

    final buffer = StringBuffer();
    final header = <String>[
      'Employee Code',
      'Teacher Name',
      'Department',
      for (var day = 1; day <= totalDays; day++)
        DateFormat('dd MMM').format(DateTime(month.year, month.month, day)),
      'Present Units',
      'Leaves + Absent',
    ];
    buffer.writeln(header.map(escapeCsvField).join(','));

    for (final teacher in teachers) {
      var units = 0.0;
      var nonWorkingOrAbsent = 0;
      final row = <String>[
        teacher.employeeCode,
        teacher.fullName,
        teacher.department,
      ];
      for (var day = 1; day <= totalDays; day++) {
        final date = DateTime(month.year, month.month, day);
        final dateKey = formatDateKey(date);
        final rec = recordMap['${teacher.id}|$dateKey'];
        if (rec != null) {
          row.add(rec.status.shortCode);
          units += rec.status.weight;
          if (!rec.status.countsAsPresence) {
            nonWorkingOrAbsent++;
          }
        } else if (holidayMap.containsKey(dateKey)) {
          row.add('H');
        } else if (!year.isWorkingWeekday(date)) {
          row.add('W');
        } else {
          row.add('-');
        }
      }
      row.add(units.toStringAsFixed(1));
      row.add('$nonWorkingOrAbsent');
      buffer.writeln(row.map(escapeCsvField).join(','));
    }
    return buffer.toString();
  }
}
