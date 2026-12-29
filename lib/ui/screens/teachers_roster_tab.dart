import 'package:material_ui/material_ui.dart';
import '../../models/attendance_models.dart';
import '../../state/attendance_controller.dart';
import '../widgets/dialogs.dart';
import '../widgets/status_badge.dart';
import 'teacher_yearly_detail_screen.dart';

class TeachersRosterTab extends StatelessWidget {
  const TeachersRosterTab({
    super.key,
    required this.controller,
  });

  final AttendanceController controller;

  @override
  Widget build(BuildContext context) {
    if (!controller.isSignedIn) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.badge_outlined,
                size: 48,
                color: AppColors.navyPrimary,
              ),
              const SizedBox(height: 12),
              const Text(
                'Faculty Roster',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Sign in with Google to add and maintain your school faculty directory.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: controller.isAuthBusy
                    ? null
                    : () => controller.signInWithGoogle(),
                icon: const Icon(Icons.login_rounded),
                label: const Text('Sign in with Google'),
              ),
            ],
          ),
        ),
      );
    }

    final teachers = controller.filteredRosterTeachers;
    final summariesById = {
      for (final s in controller.yearlySummaries) s.teacher.id: s,
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (_) => TeacherFormSheet(controller: controller),
        ),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add Teacher'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: controller.setSearchQuery,
                  decoration: InputDecoration(
                    hintText: 'Search faculty by name, ID, subject...',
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
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Archived'),
                selected: controller.showArchivedTeachers,
                onSelected: controller.setShowArchivedTeachers,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (teachers.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.groups_outlined,
                    size: 42,
                    color: AppColors.tealAccent,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'No Teachers Found',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tap "Add Teacher" to register faculty members for yearly attendance tracking.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            )
          else
            ...teachers.map((teacher) {
              final summary = summariesById[teacher.id];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _TeacherRosterCard(
                  controller: controller,
                  teacher: teacher,
                  summary: summary,
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _TeacherRosterCard extends StatelessWidget {
  const _TeacherRosterCard({
    required this.controller,
    required this.teacher,
    this.summary,
  });

  final AttendanceController controller;
  final Teacher teacher;
  final TeacherYearlySummary? summary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TeacherYearlyDetailScreen(
              controller: controller,
              teacher: teacher,
            ),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: teacher.isActive
                    ? AppColors.navyPrimary.withValues(alpha: 0.1)
                    : const Color(0xFFE2E8F0),
                child: Text(
                  teacher.initials,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: teacher.isActive
                        ? AppColors.navyPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            teacher.fullName,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (!teacher.isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Archived',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${teacher.employeeCode} · ${teacher.department} · ${teacher.designation}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (summary != null)
                      Text(
                        'Yearly: ${summary!.markedDays == 0 ? '—' : '${summary!.attendancePercentage.toStringAsFixed(1)}%'} · Leaves used: ${summary!.totalLeavesUsed}/${summary!.totalLeaveQuota}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.tealAccent,
                        ),
                      )
                    else
                      Text(
                        'Joined ${teacher.joiningDate}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (action) async {
                  if (action == 'edit') {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => TeacherFormSheet(
                        controller: controller,
                        existingTeacher: teacher,
                      ),
                    );
                  } else if (action == 'archive') {
                    controller.toggleTeacherActive(teacher);
                  } else if (action == 'ledger') {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TeacherYearlyDetailScreen(
                          controller: controller,
                          teacher: teacher,
                        ),
                      ),
                    );
                  } else if (action == 'delete') {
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
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'ledger',
                    child: Text('View Yearly Ledger'),
                  ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit Details'),
                  ),
                  PopupMenuItem(
                    value: 'archive',
                    child: Text(
                      teacher.isActive ? 'Archive Teacher' : 'Restore Teacher',
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: Color(0xFFDC2626),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Delete Teacher',
                          style: TextStyle(
                            color: Color(0xFFDC2626),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
