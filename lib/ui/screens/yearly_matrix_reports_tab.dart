import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../models/attendance_models.dart';
import '../../state/attendance_controller.dart';
import '../../utils/attendance_calculator.dart';
import '../../utils/csv_export_helper.dart';
import '../widgets/dialogs.dart';
import '../widgets/status_badge.dart';
import 'teacher_yearly_detail_screen.dart';

class YearlyMatrixReportsTab extends StatefulWidget {
  const YearlyMatrixReportsTab({
    super.key,
    required this.controller,
  });

  final AttendanceController controller;

  @override
  State<YearlyMatrixReportsTab> createState() => _YearlyMatrixReportsTabState();
}

class _YearlyMatrixReportsTabState extends State<YearlyMatrixReportsTab> {
  int _viewMode = 0; // 0 = Yearly Summary, 1 = Monthly Matrix

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final year = controller.activeYear;

    if (!controller.isSignedIn || year == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.analytics_outlined,
                size: 48,
                color: AppColors.navyPrimary,
              ),
              const SizedBox(height: 12),
              const Text(
                'Yearly Reports & Attendance Matrix',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                controller.isSignedIn
                    ? 'Configure an academic year in Settings or Daily Register to view yearly teacher summaries.'
                    : 'Sign in with Google on the Register tab to access multi-device yearly attendance analytics.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                value: 0,
                icon: Icon(Icons.bar_chart_rounded, size: 18),
                label: Text('Yearly Summary'),
              ),
              ButtonSegment(
                value: 1,
                icon: Icon(Icons.grid_on_rounded, size: 18),
                label: Text('Monthly Register'),
              ),
            ],
            selected: {_viewMode},
            onSelectionChanged: (sel) => setState(() => _viewMode = sel.first),
          ),
        ),
        Expanded(
          child: _viewMode == 0
              ? _YearlySummaryView(controller: controller, year: year)
              : _MonthlyMatrixView(controller: controller, year: year),
        ),
      ],
    );
  }
}

class _YearlySummaryView extends StatelessWidget {
  const _YearlySummaryView({
    required this.controller,
    required this.year,
  });

  final AttendanceController controller;
  final AcademicYear year;

  @override
  Widget build(BuildContext context) {
    final summaries = controller.yearlySummaries;
    final avgAttendance = controller.schoolYearlyAveragePercentage;
    final holidayCount = controller.yearHolidays.length;
    final scheduledDays = AttendanceCalculator.computeWorkingDates(
      year,
      controller.yearHolidays.map((h) => h.date).toSet(),
    ).length;
    final totalLeaves = summaries.fold<int>(
      0,
      (sum, s) => sum + s.totalLeavesUsed,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Academic Year ${year.label}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: summaries.isEmpty
                  ? null
                  : () {
                      final csv = AttendanceCalculator.generateYearlySummaryCsv(
                        year: year,
                        summaries: summaries,
                      );
                      CsvExportHelper.exportCsv(
                        context: context,
                        csvContent: csv,
                        fileName:
                            'teacher_yearly_attendance_${year.label}.csv',
                        shareTitle:
                            '${year.schoolName} Yearly Attendance (${year.label})',
                      );
                    },
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Export CSV'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCol = constraints.maxWidth < 680;
            final cardWidth = twoCol
                ? (constraints.maxWidth - 10) / 2
                : (constraints.maxWidth - 30) / 4;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: KpiMetricCard(
                    label: 'Yearly Avg Rate',
                    value: '${avgAttendance.toStringAsFixed(1)}%',
                    color: AppColors.tealAccent,
                    icon: Icons.verified_rounded,
                    subtitle: '${summaries.length} active teachers',
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: KpiMetricCard(
                    label: 'Working Days',
                    value: '$scheduledDays',
                    color: AppColors.navyPrimary,
                    icon: Icons.event_available_rounded,
                    subtitle: '$holidayCount holidays excluded',
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: KpiMetricCard(
                    label: 'Leaves Logged',
                    value: '$totalLeaves',
                    color: const Color(0xFFEA580C),
                    icon: Icons.beach_access_rounded,
                    subtitle: 'CL + ML + EL total',
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: KpiMetricCard(
                    label: 'Total Entries',
                    value: '${controller.yearRecords.length}',
                    color: const Color(0xFF4F46E5),
                    icon: Icons.fact_check_outlined,
                    subtitle: '${year.startDate} → ${year.endDate}',
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        _MonthlySchoolTrendChart(
          year: year,
          summaries: summaries,
        ),
        const SizedBox(height: 18),
        const Text(
          'Teacher-Wise Yearly Ledger',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        if (summaries.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                'Add active teachers to generate yearly attendance summaries.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          )
        else
          ...summaries.map(
            (summary) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _TeacherYearlySummaryCard(
                summary: summary,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TeacherYearlyDetailScreen(
                      controller: controller,
                      teacher: summary.teacher,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MonthlySchoolTrendChart extends StatelessWidget {
  const _MonthlySchoolTrendChart({
    required this.year,
    required this.summaries,
  });

  final AcademicYear year;
  final List<TeacherYearlySummary> summaries;

  @override
  Widget build(BuildContext context) {
    final months = year.monthsInYear();

    return Container(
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
            'Month-by-Month School Attendance Rate',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Effective presence across all marked faculty entries per month',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 154,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: months.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final month = months[index];
                final key = AttendanceCalculator.formatMonthKey(month);
                var marked = 0;
                var units = 0.0;
                for (final s in summaries) {
                  final ms = s.monthlyStats[key];
                  if (ms != null) {
                    marked += ms.markedCount;
                    units += ms.presentUnits;
                  }
                }
                final pct = marked == 0 ? 0.0 : (units / marked) * 100.0;
                final barHeight = marked == 0 ? 4.0 : (pct / 100.0) * 86.0;

                return SizedBox(
                  width: 44,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        marked == 0 ? '—' : '${pct.round()}%',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: marked == 0
                              ? AppColors.textSecondary
                              : AppColors.navyPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 24,
                        height: barHeight.clamp(4.0, 86.0),
                        decoration: BoxDecoration(
                          color: marked == 0
                              ? const Color(0xFFE2E8F0)
                              : (pct >= 90
                                  ? AppColors.tealAccent
                                  : pct >= 75
                                      ? const Color(0xFFD97706)
                                      : const Color(0xFFDC2626)),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        DateFormat('MMM').format(month),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TeacherYearlySummaryCard extends StatelessWidget {
  const _TeacherYearlySummaryCard({
    required this.summary,
    required this.onTap,
  });

  final TeacherYearlySummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pct = summary.attendancePercentage;
    final pctColor = summary.markedDays == 0
        ? AppColors.textSecondary
        : pct >= 90
            ? AttendanceStatus.present.color
            : pct >= 75
                ? AttendanceStatus.late.color
                : AttendanceStatus.absent.color;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor:
                        AppColors.navyPrimary.withValues(alpha: 0.1),
                    child: Text(
                      summary.teacher.initials,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          summary.teacher.fullName,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${summary.teacher.employeeCode} · ${summary.teacher.department}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: pctColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      summary.markedDays == 0
                          ? 'No data'
                          : '${pct.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: pctColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _MiniStatChip('Present', '${summary.presentDays}'),
                  _MiniStatChip('Late', '${summary.lateDays}'),
                  _MiniStatChip('Half', '${summary.halfDays}'),
                  _MiniStatChip('On Duty', '${summary.onDutyDays}'),
                  _MiniStatChip('Absent', '${summary.absentDays}'),
                  _MiniStatChip(
                    'Marked',
                    '${summary.markedDays}/${summary.elapsedWorkingDays}',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              QuotaProgressBar(
                code: 'CL',
                label: 'Casual Leave',
                used: summary.casualLeaveUsed,
                quota: summary.casualLeaveQuota,
                color: AttendanceStatus.casualLeave.color,
              ),
              const SizedBox(height: 8),
              QuotaProgressBar(
                code: 'ML',
                label: 'Medical Leave',
                used: summary.medicalLeaveUsed,
                quota: summary.medicalLeaveQuota,
                color: AttendanceStatus.medicalLeave.color,
              ),
              const SizedBox(height: 8),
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
      ),
    );
  }
}

class _MiniStatChip extends StatelessWidget {
  const _MiniStatChip(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _MonthlyMatrixView extends StatelessWidget {
  const _MonthlyMatrixView({
    required this.controller,
    required this.year,
  });

  final AttendanceController controller;
  final AcademicYear year;

  @override
  Widget build(BuildContext context) {
    final months = year.monthsInYear();
    final selectedMonth = controller.selectedMonth;
    final monthKey = AttendanceCalculator.formatMonthKey(selectedMonth);
    final totalDays =
        AttendanceCalculator.daysInMonth(selectedMonth.year, selectedMonth.month);
    final teachers = controller.activeTeachers;
    final holidayMap = {for (final h in controller.yearHolidays) h.date: h};
    final recordMap = <String, AttendanceRecord>{
      for (final r in controller.yearRecords.where((r) => r.monthKey == monthKey))
        '${r.teacherId}|${r.date}': r,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: months.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, idx) {
                    final m = months[idx];
                    final selected = m.year == selectedMonth.year &&
                        m.month == selectedMonth.month;
                    return ChoiceChip(
                      label: Text(DateFormat('MMM yy').format(m)),
                      selected: selected,
                      onSelected: (_) => controller.setSelectedMonth(m),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Export Monthly Register CSV',
              onPressed: teachers.isEmpty
                  ? null
                  : () {
                      final csv =
                          AttendanceCalculator.generateMonthlyRegisterCsv(
                        year: year,
                        month: selectedMonth,
                        teachers: teachers,
                        records: controller.yearRecords,
                        holidays: controller.yearHolidays,
                      );
                      CsvExportHelper.exportCsv(
                        context: context,
                        csvContent: csv,
                        fileName:
                            'monthly_register_${AttendanceCalculator.formatMonthKey(selectedMonth)}.csv',
                        shareTitle:
                            '${year.schoolName} Monthly Register (${DateFormat('MMMM yyyy').format(selectedMonth)})',
                      );
                    },
              icon: const Icon(Icons.download_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (teachers.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                'No active teachers to display in monthly register.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Sticky Teacher Column
                SizedBox(
                  width: 144,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        alignment: Alignment.centerLeft,
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceBg,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(13),
                          ),
                          border: Border(
                            bottom: BorderSide(color: AppColors.cardBorder),
                            right: BorderSide(color: AppColors.cardBorder),
                          ),
                        ),
                        child: Text(
                          DateFormat('MMMM yyyy').format(selectedMonth),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      ...teachers.map(
                        (teacher) => Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          alignment: Alignment.centerLeft,
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: AppColors.cardBorder),
                              right: BorderSide(color: AppColors.cardBorder),
                            ),
                          ),
                          child: InkWell(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => TeacherYearlyDetailScreen(
                                  controller: controller,
                                  teacher: teacher,
                                ),
                              ),
                            ),
                            child: Text(
                              teacher.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Horizontally Scrollable Days Grid
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: List.generate(totalDays, (idx) {
                            final dayNum = idx + 1;
                            final date = DateTime(
                              selectedMonth.year,
                              selectedMonth.month,
                              dayNum,
                            );
                            final dateKey =
                                AttendanceCalculator.formatDateKey(date);
                            final isHoliday = holidayMap.containsKey(dateKey);
                            final isWorking = year.isWorkingWeekday(date);
                            return Container(
                              width: 36,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isHoliday
                                    ? const Color(0xFFE0F2FE)
                                    : !isWorking
                                        ? const Color(0xFFF1F5F9)
                                        : AppColors.surfaceBg,
                                border: const Border(
                                  bottom:
                                      BorderSide(color: AppColors.cardBorder),
                                  right: BorderSide(color: AppColors.cardBorder),
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$dayNum',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    DateFormat('E')
                                        .format(date)
                                        .substring(0, 1),
                                    style: const TextStyle(
                                      fontSize: 9.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ),
                        ...teachers.map((teacher) {
                          return Row(
                            children: List.generate(totalDays, (idx) {
                              final dayNum = idx + 1;
                              final date = DateTime(
                                selectedMonth.year,
                                selectedMonth.month,
                                dayNum,
                              );
                              final dateKey =
                                  AttendanceCalculator.formatDateKey(date);
                              final rec = recordMap['${teacher.id}|$dateKey'];
                              final isHoliday = holidayMap.containsKey(dateKey);
                              final isWorking = year.isWorkingWeekday(date);

                              String label = '·';
                              Color bg = Colors.white;
                              Color fg = const Color(0xFF94A3B8);

                              if (rec != null) {
                                label = rec.status.shortCode;
                                bg = rec.status.backgroundColor;
                                fg = rec.status.color;
                              } else if (isHoliday) {
                                label = 'H';
                                bg = const Color(0xFFE0F2FE);
                                fg = const Color(0xFF0369A1);
                              } else if (!isWorking) {
                                label = 'W';
                                bg = const Color(0xFFF8FAFC);
                                fg = const Color(0xFF94A3B8);
                              }

                              return InkWell(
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
                                  width: 36,
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: bg,
                                    border: const Border(
                                      bottom: BorderSide(
                                          color: AppColors.cardBorder),
                                      right: BorderSide(
                                          color: AppColors.cardBorder),
                                    ),
                                  ),
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: fg,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ...AttendanceStatus.values.map(
              (s) => StatusBadge(status: s, compact: false),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2FE),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'H · Holiday',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0369A1),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'W · Weekly Off',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
