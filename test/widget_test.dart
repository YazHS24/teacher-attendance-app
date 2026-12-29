import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teacher_attendance/main.dart';
import 'package:teacher_attendance/models/attendance_models.dart';
import 'package:teacher_attendance/services/attendance_repository.dart';
import 'package:teacher_attendance/state/attendance_controller.dart';
import 'package:teacher_attendance/ui/widgets/status_badge.dart';

void main() {
  testWidgets('Signed-out view prompts Google Sign-In without error', (
    tester,
  ) async {
    final repo = InMemoryAttendanceRepository();
    final controller = AttendanceController(repo);
    addTearDown(controller.dispose);

    await tester.pumpWidget(TeacherAttendanceApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Yearly Teacher Attendance Register'), findsOneWidget);
    expect(find.text('Sign in with Google to Start'), findsOneWidget);
  });

  testWidgets('Signed-in admin can seed sample school, mark attendance, and inspect yearly report', (
    tester,
  ) async {
    const user = AuthSessionUser(
      uid: 'admin-1',
      email: 'principal@oakridge.edu',
      displayName: 'Principal Rao',
    );
    final repo = InMemoryAttendanceRepository(initialUser: user);
    await repo.seedSampleData(user.uid, user.displayName);

    final controller = AttendanceController(repo);
    addTearDown(controller.dispose);

    await tester.pumpWidget(TeacherAttendanceApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Ananya Sharma'), findsOneWidget);

    // Tap quick status 'CL' on first teacher card
    await tester.tap(find.widgetWithText(QuickStatusChip, 'CL').first);
    await tester.pumpAndSettle();

    // Scroll down to verify remaining faculty rows render smoothly
    await tester.scrollUntilVisible(
      find.text('Arjun Mehta'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Arjun Mehta'), findsOneWidget);

    // Switch to Yearly tab and confirm teacher yearly ledger + Monthly Register matrix work
    await tester.tap(find.text('Yearly'));
    await tester.pumpAndSettle();

    expect(find.text('Export CSV'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Teacher-Wise Yearly Ledger'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Teacher-Wise Yearly Ledger'), findsOneWidget);

    await tester.tap(find.text('Monthly Register'));
    await tester.pumpAndSettle();
    expect(find.text('Ananya Sharma'), findsOneWidget);

    // Switch to Teachers tab
    await tester.tap(find.text('Teachers'));
    await tester.pumpAndSettle();

    expect(find.text('Add Teacher'), findsOneWidget);
    expect(find.text('Ananya Sharma'), findsOneWidget);

    // Switch to Settings tab
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Academic Years & Quotas'), findsOneWidget);
    expect(find.text('Cloud Sync Active'), findsOneWidget);
  });

  testWidgets('Phone viewport uses bottom NavigationBar across all tabs without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    const user = AuthSessionUser(
      uid: 'admin-phone',
      email: 'principal@oakridge.edu',
      displayName: 'Principal Rao',
    );
    final repo = InMemoryAttendanceRepository(initialUser: user);
    await repo.seedSampleData(user.uid, user.displayName);

    final controller = AttendanceController(repo);
    addTearDown(controller.dispose);

    await tester.pumpWidget(TeacherAttendanceApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Ananya Sharma'), findsOneWidget);

    await tester.tap(find.text('Yearly'));
    await tester.pumpAndSettle();
    expect(find.text('Export CSV'), findsOneWidget);

    await tester.tap(find.text('Monthly Register'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Teachers'));
    await tester.pumpAndSettle();
    expect(find.text('Add Teacher'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Cloud Sync Active'), findsOneWidget);
  });

  testWidgets('Controller preserves holiday createdAt and navigates to TeacherYearlyDetailScreen', (
    tester,
  ) async {
    const user = AuthSessionUser(
      uid: 'admin-detail',
      email: 'principal@oakridge.edu',
      displayName: 'Principal Rao',
    );
    final repo = InMemoryAttendanceRepository(initialUser: user);
    await repo.seedSampleData(user.uid, user.displayName);

    final controller = AttendanceController(repo);
    addTearDown(controller.dispose);

    await tester.pumpWidget(TeacherAttendanceApp(controller: controller));
    await tester.pumpAndSettle();

    // Save a holiday twice on the same date and verify createdAt stays preserved
    final holidayDate = DateTime(2026, 6, 15);
    await controller.saveHoliday(
      date: holidayDate,
      name: 'Foundation Day',
      type: HolidayType.school,
    );
    final firstCreatedAt = controller.yearHolidays
        .firstWhere((h) => h.date == '2026-06-15')
        .createdAt;
    await tester.pump(const Duration(milliseconds: 5));
    await controller.saveHoliday(
      date: holidayDate,
      name: 'Annual Foundation Day',
      type: HolidayType.school,
    );
    final updatedHoliday = controller.yearHolidays
        .firstWhere((h) => h.date == '2026-06-15');
    expect(updatedHoliday.name, 'Annual Foundation Day');
    expect(updatedHoliday.createdAt, firstCreatedAt);

    // Navigate to Teachers tab and open Ananya Sharma's 12-month Yearly Ledger
    await tester.tap(find.text('Teachers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ananya Sharma'));
    await tester.pumpAndSettle();

    expect(find.text('Annual Leave Balances'), findsOneWidget);
    expect(
      find.text('Full Academic Year Calendar (Tap any day to edit)'),
      findsOneWidget,
    );
  });

  testWidgets('Deleting a teacher shows confirmation popup and cascades attendance records', (
    tester,
  ) async {
    const user = AuthSessionUser(
      uid: 'admin-del-teacher',
      email: 'principal@oakridge.edu',
      displayName: 'Principal Rao',
    );
    final repo = InMemoryAttendanceRepository(initialUser: user);
    await repo.seedSampleData(user.uid, user.displayName);

    final controller = AttendanceController(repo);
    addTearDown(controller.dispose);

    await tester.pumpWidget(TeacherAttendanceApp(controller: controller));
    await tester.pumpAndSettle();

    final targetTeacher =
        controller.allTeachers.firstWhere((t) => t.fullName == 'Ananya Sharma');
    expect(
      controller.yearRecords.any((r) => r.teacherId == targetTeacher.id),
      isTrue,
    );

    // Go to Teachers tab and open popup menu for Ananya Sharma
    await tester.tap(find.text('Teachers'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete Teacher'));
    await tester.pumpAndSettle();

    // Cancel preserves teacher and records
    expect(find.text('Delete Teacher?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(
      controller.allTeachers.any((t) => t.id == targetTeacher.id),
      isTrue,
    );

    // Confirm permanently deletes teacher and cascades attendance records
    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete Teacher'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete Teacher'));
    await tester.pumpAndSettle();

    expect(
      controller.allTeachers.any((t) => t.id == targetTeacher.id),
      isFalse,
    );
    expect(
      controller.yearRecords.any((r) => r.teacherId == targetTeacher.id),
      isFalse,
    );
  });

  testWidgets('Deleting an academic year & quotas shows confirmation popup and switches active year', (
    tester,
  ) async {
    const user = AuthSessionUser(
      uid: 'admin-del-year',
      email: 'principal@oakridge.edu',
      displayName: 'Principal Rao',
    );
    final repo = InMemoryAttendanceRepository(initialUser: user);
    await repo.seedSampleData(user.uid, user.displayName);

    final controller = AttendanceController(repo);
    addTearDown(controller.dispose);

    await tester.pumpWidget(TeacherAttendanceApp(controller: controller));
    await tester.pumpAndSettle();

    // Add a second academic year so we verify fallback switching
    await controller.saveAcademicYear(
      schoolName: 'Oakridge Senior Secondary School',
      label: '2025-26',
      startDate: '2025-04-01',
      endDate: '2026-03-31',
      workingDays: const [1, 2, 3, 4, 5],
      casualLeaveQuota: 10,
      medicalLeaveQuota: 8,
      earnedLeaveQuota: 12,
      setAsActive: false,
    );
    await tester.pumpAndSettle();
    expect(controller.academicYears.length, 2);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    // Tap delete icon on the first (active) academic year card
    final deleteYearBtn =
        find.byTooltip('Delete Academic Year & Quotas').first;
    await tester.tap(deleteYearBtn);
    await tester.pumpAndSettle();

    expect(find.text('Delete Academic Year & Quotas?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(controller.academicYears.length, 2);

    await tester.tap(deleteYearBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete Year'));
    await tester.pumpAndSettle();

    expect(controller.academicYears.length, 1);
    expect(controller.activeYear?.label, '2025-26');
    expect(controller.yearRecords, isEmpty);
    expect(controller.yearHolidays, isEmpty);
  });
}
