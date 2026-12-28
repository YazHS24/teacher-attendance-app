import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../models/attendance_models.dart';
import '../../state/attendance_controller.dart';
import '../widgets/dialogs.dart';
import '../widgets/status_badge.dart';
import 'teacher_yearly_detail_screen.dart';

class DailyRegisterTab extends StatelessWidget {
  const DailyRegisterTab({
    super.key,
    required this.controller,
  });

  final AttendanceController controller;

  @override
  Widget build(BuildContext context) {
    final year = controller.activeYear;
    if (!controller.isSignedIn) {
      return _SignedOutWelcomeView(controller: controller);
    }

    if (year == null) {
      return _EmptySchoolOnboardingView(controller: controller);
    }

    final selectedDate = controller.selectedDate;
    final holiday = controller.holidayForSelectedDate;
    final isWorkingDay = year.isWorkingWeekday(selectedDate);
    final inYearRange = year.containsDate(selectedDate);
    final overview = controller.dailyOverview;
    final recordsMap = controller.recordsForSelectedDate;
    final filteredTeachers = controller.filteredActiveTeachers;
    final departments = controller.departments;

    return RefreshIndicator(
      onRefresh: () async {
        // Real-time stream keeps data live; brief feedback for pull-to-refresh gesture.
        await Future<void>.delayed(const Duration(milliseconds: 300));
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          _DateHeaderBar(
            controller: controller,
            year: year,
            selectedDate: selectedDate,
          ),
          const SizedBox(height: 12),
          if (!inYearRange)
            _NoticeBanner(
              icon: Icons.info_outline,
              color: const Color(0xFFD97706),
              title: 'Outside ${year.label} Date Range',
              subtitle:
                  'Selected date falls outside ${year.startDate} to ${year.endDate}. Switch year or pick a date within the academic year.',
            ),
          if (holiday != null) ...[
            _NoticeBanner(
              icon: Icons.celebration_outlined,
              color: holiday.type.color,
              title: '${holiday.name} (${holiday.type.label})',
              subtitle:
                  'Declared holiday — excluded from scheduled working days. You can still record On-Duty or override entries if needed.',
              actionLabel: 'Remove',
              onAction: () => controller.deleteHoliday(holiday),
            ),
            const SizedBox(height: 10),
          ] else if (!isWorkingDay) ...[
            _NoticeBanner(
              icon: Icons.weekend_outlined,
              color: const Color(0xFF64748B),
              title:
                  'Non-Working Day (${DateFormat('EEEE').format(selectedDate)})',
              subtitle:
                  'Configured as a weekly off-day for ${year.label}. Special duty attendance can still be recorded manually.',
              actionLabel: 'Add Holiday',
              onAction: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => HolidayFormSheet(
                  controller: controller,
                  initialDate: selectedDate,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          _DailyStatsRow(overview: overview),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: controller.setSearchQuery,
                  decoration: InputDecoration(
                    hintText: 'Search teacher, ID, department...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                ),
              ),
              if (overview.unmarkedCount > 0 &&
                  controller.activeTeachers.isNotEmpty) ...[
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: controller.isSaving
                      ? null
                      : () async {
                          final count = await controller
                              .markAllUnmarkedPresent(selectedDate);
                          if (context.mounted && count > 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Marked $count remaining teacher${count == 1 ? '' : 's'} Present.',
                                ),
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.done_all_rounded, size: 18),
                  label: Text('Mark ${overview.unmarkedCount} Present'),
                ),
              ],
            ],
          ),
          if (departments.length > 1) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: departments.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final dept = departments[index];
                  final selected = controller.selectedDepartment == dept;
                  return ChoiceChip(
                    label: Text(dept),
                    selected: selected,
                    onSelected: (_) => controller.setSelectedDepartment(dept),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (controller.activeTeachers.isEmpty)
            _EmptyTeachersPrompt(controller: controller)
          else if (filteredTeachers.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'No teachers match the current search or department filter.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...filteredTeachers.map(
              (teacher) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _DailyTeacherRowCard(
                  controller: controller,
                  teacher: teacher,
                  record: recordsMap[teacher.id],
                  selectedDate: selectedDate,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DateHeaderBar extends StatelessWidget {
  const _DateHeaderBar({
    required this.controller,
    required this.year,
    required this.selectedDate,
  });

  final AttendanceController controller;
  final AcademicYear year;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday = selectedDate.year == now.year &&
        selectedDate.month == now.month &&
        selectedDate.day == now.day;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous Day',
            onPressed: () => controller.shiftSelectedDate(-1),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: selectedDate,
                  firstDate: DateTime(2015),
                  lastDate: DateTime(2045),
                );
                if (picked != null) {
                  controller.setSelectedDate(picked);
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            DateFormat('EEE, d MMM yyyy').format(selectedDate),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Icon(
                          Icons.calendar_month_outlined,
                          size: 16,
                          color: AppColors.tealAccent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${year.schoolName} · AY ${year.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!isToday)
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => controller.setSelectedDate(DateTime.now()),
              child: const Text('Today'),
            ),
          IconButton(
            tooltip: 'Next Day',
            onPressed: () => controller.shiftSelectedDate(1),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _DailyStatsRow extends StatelessWidget {
  const _DailyStatsRow({required this.overview});

  final DailyAttendanceOverview overview;

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Present', '${overview.presentCount}', AttendanceStatus.present.color),
      ('Late', '${overview.lateCount}', AttendanceStatus.late.color),
      ('On Leave', '${overview.leaveCount}', AttendanceStatus.casualLeave.color),
      ('Absent', '${overview.absentCount}', AttendanceStatus.absent.color),
      ('Unmarked', '${overview.unmarkedCount}', const Color(0xFF64748B)),
    ];

    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final item = items[idx];
          return Container(
            width: 96,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  item.$2,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: item.$3,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  item.$1,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DailyTeacherRowCard extends StatelessWidget {
  const _DailyTeacherRowCard({
    required this.controller,
    required this.teacher,
    required this.record,
    required this.selectedDate,
  });

  final AttendanceController controller;
  final Teacher teacher;
  final AttendanceRecord? record;
  final DateTime selectedDate;

  void _openDetail(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AttendanceDetailSheet(
        controller: controller,
        teacher: teacher,
        date: selectedDate,
        existingRecord: record,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const quickStatuses = [
      AttendanceStatus.present,
      AttendanceStatus.late,
      AttendanceStatus.halfDay,
      AttendanceStatus.casualLeave,
      AttendanceStatus.absent,
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: record == null
              ? AppColors.cardBorder
              : record!.status.color.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TeacherYearlyDetailScreen(
                      controller: controller,
                      teacher: teacher,
                    ),
                  ),
                ),
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.navyPrimary.withValues(alpha: 0.1),
                  child: Text(
                    teacher.initials,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: () => _openDetail(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        teacher.fullName,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${teacher.employeeCode} · ${teacher.department} · ${teacher.designation}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (record != null)
                StatusBadge(status: record!.status, compact: true)
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'UNMARKED',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              IconButton(
                tooltip: 'Edit time, leave type, or remarks',
                onPressed: () => _openDetail(context),
                icon: const Icon(Icons.more_horiz_rounded),
              ),
            ],
          ),
          if (record != null &&
              (record!.checkInTime.isNotEmpty ||
                  record!.remarks.isNotEmpty)) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                if (record!.checkInTime.isNotEmpty)
                  Text(
                    'In: ${record!.checkInTime}${record!.checkOutTime.isNotEmpty ? ' · Out: ${record!.checkOutTime}' : ''}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                if (record!.remarks.isNotEmpty)
                  Text(
                    'Note: ${record!.remarks}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  children: quickStatuses.map((st) {
                    return QuickStatusChip(
                      status: st,
                      selected: record?.status == st,
                      onTap: () => controller.markAttendance(
                        teacher: teacher,
                        date: selectedDate,
                        status: st,
                      ),
                    );
                  }).toList(),
                ),
              ),
              TextButton.icon(
                onPressed: () => _openDetail(context),
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: const Text('More'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: color,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

class _SignedOutWelcomeView extends StatelessWidget {
  const _SignedOutWelcomeView({required this.controller});

  final AttendanceController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.navyPrimary, Color(0xFF0E4D64)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'ANDROID · iOS · CLOUD SYNCED',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Yearly Teacher Attendance Register',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Record daily faculty roll calls, manage Casual / Medical / Earned leave quotas across the academic year, exclude holidays, and export yearly compliance reports.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.navyPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                ),
                onPressed: controller.isAuthBusy
                    ? null
                    : () => controller.signInWithGoogle(),
                icon: controller.isAuthBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login_rounded),
                label: const Text(
                  'Sign in with Google to Start',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const _FeaturePreviewTile(
          icon: Icons.fact_check_outlined,
          title: 'Daily Faculty Roll-Call & Bulk Marking',
          subtitle:
              'Track Present, Late, Half-Day, On-Duty, Casual/Medical/Earned Leaves, and Absences with check-in/out times.',
        ),
        const SizedBox(height: 10),
        const _FeaturePreviewTile(
          icon: Icons.calendar_view_month_rounded,
          title: '12-Month Matrix & Yearly Attendance Ledger',
          subtitle:
              'Inspect every teacher\'s full-year calendar heatmap, monthly attendance %, and remaining CL/ML/EL leave balances.',
        ),
        const SizedBox(height: 10),
        const _FeaturePreviewTile(
          icon: Icons.download_rounded,
          title: 'Configurable Academic Year & CSV Reports',
          subtitle:
              'Supports Apr–Mar, Jan–Dec, or custom school calendars, working weekdays, holidays, and instant CSV export.',
        ),
      ],
    );
  }
}

class _FeaturePreviewTile extends StatelessWidget {
  const _FeaturePreviewTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppColors.tealAccent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.tealAccent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySchoolOnboardingView extends StatelessWidget {
  const _EmptySchoolOnboardingView({required this.controller});

  final AttendanceController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.school_rounded,
                size: 40,
                color: AppColors.navyPrimary,
              ),
              const SizedBox(height: 12),
              const Text(
                'Set Up Your School Academic Year',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Create your first academic year (such as 2026-27) with working weekdays and annual CL/ML/EL leave quotas, or load a ready-to-explore sample school with 8 teachers.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) =>
                          AcademicYearFormSheet(controller: controller),
                    ),
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text('Configure Academic Year'),
                  ),
                  OutlinedButton.icon(
                    onPressed: controller.isSaving
                        ? null
                        : () => controller.seedSampleSchool(),
                    icon: const Icon(Icons.auto_awesome_outlined),
                    label: const Text('Load Sample School'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyTeachersPrompt extends StatelessWidget {
  const _EmptyTeachersPrompt({required this.controller});

  final AttendanceController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.people_outline_rounded,
            size: 38,
            color: AppColors.tealAccent,
          ),
          const SizedBox(height: 10),
          const Text(
            'No Active Teachers Registered Yet',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Add teachers to your faculty roster to start recording daily and yearly attendance.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => TeacherFormSheet(controller: controller),
                ),
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: const Text('Add Teacher'),
              ),
              OutlinedButton.icon(
                onPressed: controller.isSaving
                    ? null
                    : () => controller.seedSampleSchool(),
                icon: const Icon(Icons.auto_awesome_outlined),
                label: const Text('Load Sample Data'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
