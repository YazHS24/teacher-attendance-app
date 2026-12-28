import 'package:flutter_test/flutter_test.dart';
import 'package:teacher_attendance/models/attendance_models.dart';
import 'package:teacher_attendance/utils/attendance_calculator.dart';

void main() {
  group('AttendanceCalculator', () {
    final academicYear = AcademicYear(
      id: 'ay_2026_27',
      ownerId: 'uid_1',
      schoolName: 'Oakridge Academy',
      label: '2026-27',
      startDate: '2026-04-01',
      endDate: '2026-04-30',
      workingDays: const [1, 2, 3, 4, 5], // Mon-Fri
      casualLeaveQuota: 12,
      medicalLeaveQuota: 10,
      earnedLeaveQuota: 15,
      isActive: true,
      createdAt: '2026-04-01T00:00:00Z',
      updatedAt: '2026-04-01T00:00:00Z',
    );

    final teacher = Teacher(
      id: 'tch_1',
      ownerId: 'uid_1',
      employeeCode: 'TCH-101',
      fullName: 'Ananya Sharma',
      department: 'Mathematics',
      designation: 'Senior PGT',
      email: 'ananya@oakridge.edu',
      phone: '9999999999',
      joiningDate: '2026-04-01',
      isActive: true,
      createdAt: '2026-04-01T00:00:00Z',
      updatedAt: '2026-04-01T00:00:00Z',
    );

    test('computes working days excluding weekends and holidays', () {
      // April 2026 has 22 Mon-Fri days. With 1 weekday holiday (2026-04-14 Tue),
      // scheduled working days = 21.
      final holidays = {'2026-04-14'};
      final dates = AttendanceCalculator.computeWorkingDates(
        academicYear,
        holidays,
      );
      expect(dates.length, 21);
      expect(
        dates.any((d) => AttendanceCalculator.formatDateKey(d) == '2026-04-14'),
        isFalse,
      );
    });

    test('computes yearly summary weights, attendance %, and leave quotas', () {
      final holidays = [
        Holiday(
          id: 'h1',
          ownerId: 'uid_1',
          academicYearId: 'ay_2026_27',
          date: '2026-04-14',
          name: 'Ambedkar Jayanti',
          type: HolidayType.public,
          createdAt: '2026-04-01T00:00:00Z',
        ),
      ];

      AttendanceRecord rec(String date, AttendanceStatus status) {
        return AttendanceRecord(
          id: 'r_$date',
          ownerId: 'uid_1',
          academicYearId: 'ay_2026_27',
          teacherId: 'tch_1',
          date: date,
          monthKey: date.substring(0, 7),
          status: status,
          checkInTime: status.countsAsPresence ? '08:30' : '',
          checkOutTime: status.countsAsPresence ? '15:30' : '',
          remarks: '',
          markedBy: 'Admin',
          updatedAt: '2026-04-10T00:00:00Z',
        );
      }

      final records = [
        rec('2026-04-01', AttendanceStatus.present), // 1.0
        rec('2026-04-02', AttendanceStatus.late), // 1.0
        rec('2026-04-03', AttendanceStatus.halfDay), // 0.5
        rec('2026-04-06', AttendanceStatus.onDuty), // 1.0
        rec('2026-04-07', AttendanceStatus.casualLeave), // 0.0 (CL)
        rec('2026-04-08', AttendanceStatus.medicalLeave), // 0.0 (ML)
        rec('2026-04-09', AttendanceStatus.absent), // 0.0
      ];

      final summary = AttendanceCalculator.computeTeacherYearlySummary(
        teacher: teacher,
        year: academicYear,
        records: records,
        holidays: holidays,
        asOfDate: DateTime(2026, 4, 15),
      );

      expect(summary.markedDays, 7);
      expect(summary.presentDays, 1);
      expect(summary.lateDays, 1);
      expect(summary.halfDays, 1);
      expect(summary.onDutyDays, 1);
      expect(summary.casualLeaveUsed, 1);
      expect(summary.medicalLeaveUsed, 1);
      expect(summary.earnedLeaveUsed, 0);
      expect(summary.absentDays, 1);
      expect(summary.effectivePresentUnits, 3.5);
      // 3.5 / 7 = 50.0%
      expect(summary.attendancePercentage, closeTo(50.0, 0.01));
      expect(summary.casualLeaveRemaining, 11);
      expect(summary.medicalLeaveRemaining, 9);
      expect(summary.earnedLeaveRemaining, 15);
    });

    test('escapes commas and quotes cleanly in yearly CSV export', () {
      final commaTeacher = teacher.copyWith(fullName: 'Sharma, Ananya "Senior"');
      final summary = AttendanceCalculator.computeTeacherYearlySummary(
        teacher: commaTeacher,
        year: academicYear,
        records: const [],
        holidays: const [],
      );
      final csv = AttendanceCalculator.generateYearlySummaryCsv(
        year: academicYear,
        summaries: [summary],
      );
      expect(csv, contains('"Sharma, Ananya ""Senior"""'));
      expect(csv, contains('Academic Year'));
    });
  });
}
