import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../models/attendance_models.dart';
import '../../state/attendance_controller.dart';
import '../../utils/attendance_calculator.dart';
import '../widgets/dialogs.dart';
import '../widgets/status_badge.dart';

class TeacherYearlyDetailScreen extends StatelessWidget {
  const TeacherYearlyDetailScreen({
    super.key,
    required this.controller,
    required this.teacher,
  });

  final AttendanceController controller;
  final Teacher teacher;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final year = controller.activeYear;
        if (year == null) {
          return Scaffold(
            appBar: AppBar(title: Text(teacher.fullName)),
            body: const Center(child: Text('No active academic year selected.')),
          );
        }

        final summary = AttendanceCalculator.computeTeacherYearlySummary(
          teacher: teacher,
          year: year,
          records: controller.yearRecords,
          holidays: controller.yearHolidays,
        );
        final holidayDates = {
          for (final h in controller.yearHolidays) h.date: h,
        };
        final teacherRecordMap = <String, AttendanceRecord>{
          for (final r in controller.yearRecords)
            if (r.teacherId == teacher.id) r.date: r,
        };
        final notedRecords = teacherRecordMap.values
            .where((r) =>
                r.status != AttendanceStatus.present || r.remarks.isNotEmpty)
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));

        final months = year.monthsInYear();

        return Scaffold(
          backgroundColor: AppColors.surfaceBg,
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teacher.fullName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${teacher.employeeCode} · ${teacher.department} · AY ${year.label}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Edit Teacher',
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => TeacherFormSheet(
                    controller: controller,
                    existingTeacher: teacher,
                  ),
                ),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete Teacher',
                color: const Color(0xFFDC2626),
                onPressed: () async {
                  final confirmed = await showDeleteConfirmationDialog(
                    context: context,
                    title: 'Delete Teacher?',
                    message:
                        'Permanently delete ${teacher.fullName} (${teacher.employeeCode}) and all of their attendance records across every academic year? This action cannot be undone.',
                    confirmLabel: 'Delete Teacher',
                  );
                  if (!confirmed || !context.mounted) return;
                  try {
                    await controller.deleteTeacher(teacher);
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Deleted ${teacher.fullName}.'),
                        ),
                      );
                    }
                  } catch (err) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Could not delete teacher: $err'),
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final twoCol = constraints.maxWidth < 620;
                  final w = twoCol
                      ? (constraints.maxWidth - 10) / 2
                      : (constraints.maxWidth - 30) / 4;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      SizedBox(
                        width: w,
                        child: KpiMetricCard(
                          label: 'Attendance %',
                          value: summary.markedDays == 0
                              ? '—'
                              : '${summary.attendancePercentage.toStringAsFixed(1)}%',
                          color: AppColors.tealAccent,
                          subtitle:
                              '${summary.effectivePresentUnits.toStringAsFixed(1)} / ${summary.markedDays} marked',
                        ),
                      ),
                      SizedBox(
                        width: w,
                        child: KpiMetricCard(
                          label: 'Present + OD',
                          value: '${summary.presentDays + summary.onDutyDays}',
                          color: AttendanceStatus.present.color,
                          subtitle:
                              '${summary.lateDays} late · ${summary.halfDays} half-day',
                        ),
                      ),
                      SizedBox(
                        width: w,
                        child: KpiMetricCard(
                          label: 'Leaves Used',
                          value: '${summary.totalLeavesUsed}',
                          color: AttendanceStatus.casualLeave.color,
                          subtitle: 'of ${summary.totalLeaveQuota} annual quota',
                        ),
                      ),
                      SizedBox(
                        width: w,
                        child: KpiMetricCard(
                          label: 'Absences',
                          value: '${summary.absentDays}',
                          color: AttendanceStatus.absent.color,
                          subtitle:
                              '${summary.unmarkedElapsedWorkingDays} unmarked days',
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Annual Leave Balances',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    QuotaProgressBar(
                      code: 'CL',
                      label: 'Casual Leave',
                      used: summary.casualLeaveUsed,
                      quota: summary.casualLeaveQuota,
                      color: AttendanceStatus.casualLeave.color,
                    ),
                    const SizedBox(height: 10),
                    QuotaProgressBar(
                      code: 'ML',
                      label: 'Medical Leave',
                      used: summary.medicalLeaveUsed,
                      quota: summary.medicalLeaveQuota,
                      color: AttendanceStatus.medicalLeave.color,
                    ),
                    const SizedBox(height: 10),
                    QuotaProgressBar(
                      code: 'EL',
                      label: 'Earned Leave',
                      used: summary.earnedLeaveUsed,
                      quota: summary.earnedLeaveQuota,
                      color: AttendanceStatus.earnedLeave.color,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Full Academic Year Calendar (Tap any day to edit)',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 900
                      ? 3
                      : constraints.maxWidth >= 560
                          ? 2
                          : 1;
                  final cardWidth =
                      (constraints.maxWidth - (cols - 1) * 12) / cols;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: months.map((month) {
                      return SizedBox(
                        width: cardWidth,
                        child: _MiniMonthHeatmapCard(
                          controller: controller,
                          teacher: teacher,
                          year: year,
                          month: month,
                          recordMap: teacherRecordMap,
                          holidayMap: holidayDates,
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 18),
              const Text(
                'Exceptions, Late Arrivals & Leave Log',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              if (notedRecords.isEmpty)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: const Text(
                    'No leaves, late arrivals, or remarks recorded for this teacher yet.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else
                ...notedRecords.take(25).map(
                      (r) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Row(
                          children: [
                            StatusBadge(status: r.status, compact: true),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    DateFormat('EEE, d MMM yyyy').format(
                                      AttendanceCalculator.parseDateKey(r.date),
                                    ),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  if (r.remarks.isNotEmpty ||
                                      r.checkInTime.isNotEmpty)
                                    Text(
                                      [
                                        if (r.checkInTime.isNotEmpty)
                                          'In ${r.checkInTime}',
                                        if (r.remarks.isNotEmpty) r.remarks,
                                      ].join(' · '),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                builder: (_) => AttendanceDetailSheet(
                                  controller: controller,
                                  teacher: teacher,
                                  date: AttendanceCalculator.parseDateKey(
                                    r.date,
                                  ),
                                  existingRecord: r,
                                ),
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                            ),
                          ],
                        ),
                      ),
                    ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniMonthHeatmapCard extends StatelessWidget {
  const _MiniMonthHeatmapCard({
    required this.controller,
    required this.teacher,
    required this.year,
    required this.month,
    required this.recordMap,
    required this.holidayMap,
  });

  final AttendanceController controller;
  final Teacher teacher;
  final AcademicYear year;
  final DateTime month;
  final Map<String, AttendanceRecord> recordMap;
  final Map<String, Holiday> holidayMap;

  @override
  Widget build(BuildContext context) {
    final daysCount = AttendanceCalculator.daysInMonth(month.year, month.month);
    final leadingBlanks = (DateTime(month.year, month.month, 1).weekday - 1) % 7;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DateFormat('MMMM yyyy').format(month),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
          ),
          const SizedBox(height: 8),
          const Row(
            children: [
              _WeekdayHeader('M'),
              _WeekdayHeader('T'),
              _WeekdayHeader('W'),
              _WeekdayHeader('T'),
              _WeekdayHeader('F'),
              _WeekdayHeader('S'),
              _WeekdayHeader('S'),
            ],
          ),
          const SizedBox(height: 4),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: leadingBlanks + daysCount,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemBuilder: (context, idx) {
              if (idx < leadingBlanks) return const SizedBox.shrink();
              final day = idx - leadingBlanks + 1;
              final date = DateTime(month.year, month.month, day);
              final key = AttendanceCalculator.formatDateKey(date);
              final rec = recordMap[key];
              final isHoliday = holidayMap.containsKey(key);
              final isWorking = year.isWorkingWeekday(date);

              Color bg = const Color(0xFFF8FAFC);
              Color fg = AppColors.textPrimary;
              if (rec != null) {
                bg = rec.status.color;
                fg = Colors.white;
              } else if (isHoliday) {
                bg = const Color(0xFFE0F2FE);
                fg = const Color(0xFF0369A1);
              } else if (!isWorking) {
                bg = const Color(0xFFE2E8F0);
                fg = AppColors.textSecondary;
              }

              return InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => AttendanceDetailSheet(
                    controller: controller,
                    teacher: teacher,
                    date: date,
                    existingRecord: rec,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$day',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
