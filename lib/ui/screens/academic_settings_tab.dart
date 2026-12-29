import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../state/attendance_controller.dart';
import '../../utils/attendance_calculator.dart';
import '../widgets/dialogs.dart';
import '../widgets/status_badge.dart';

class AcademicSettingsTab extends StatelessWidget {
  const AcademicSettingsTab({
    super.key,
    required this.controller,
  });

  final AttendanceController controller;

  @override
  Widget build(BuildContext context) {
    final user = controller.currentUser;
    final activeYear = controller.activeYear;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // Account & Sync Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: user == null
              ? Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Color(0xFFE2E8F0),
                      child: Icon(Icons.person_outline),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sign In to Sync Across Devices',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Your school attendance registers sync automatically across Android and iOS.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: controller.isAuthBusy
                          ? null
                          : () => controller.signInWithGoogle(),
                      child: const Text('Sign In'),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.navyPrimary,
                          child: Text(
                            user.displayName.substring(0, 1).toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                user.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Expanded(
                          child: Row(
                            children: [
                              Icon(
                                Icons.cloud_done_outlined,
                                size: 15,
                                color: AppColors.tealAccent,
                              ),
                              SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'Cloud Sync Active',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.tealAccent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () => controller.signOut(),
                          child: const Text('Sign Out'),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Academic Years & Quotas',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => AcademicYearFormSheet(controller: controller),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New Year'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (controller.academicYears.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'No Academic Years Configured',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Create an academic year (Apr–Mar or Jan–Dec) or load sample school data to begin.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: controller.isSaving
                      ? null
                      : () => controller.seedSampleSchool(),
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: const Text('Load Sample School (8 Teachers)'),
                ),
              ],
            ),
          )
        else
          ...controller.academicYears.map((year) {
            final isSelected = activeYear?.id == year.id;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? AppColors.tealAccent
                      : AppColors.cardBorder,
                  width: isSelected ? 1.6 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${year.schoolName} · ${year.label}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${year.startDate} to ${year.endDate}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Quotas: CL ${year.casualLeaveQuota} · ML ${year.medicalLeaveQuota} · EL ${year.earnedLeaveQuota} · ${year.workingDays.length} working days/week',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (isSelected)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.tealAccent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Active',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.tealAccent,
                            ),
                          ),
                        )
                      else
                        TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            minimumSize: const Size(0, 34),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () =>
                              controller.makeAcademicYearActive(year),
                          child: const Text('Switch Active'),
                        ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Edit Academic Year & Quotas',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => AcademicYearFormSheet(
                            controller: controller,
                            existingYear: year,
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 19),
                      ),
                      IconButton(
                        tooltip: 'Delete Academic Year & Quotas',
                        visualDensity: VisualDensity.compact,
                        color: const Color(0xFFDC2626),
                        onPressed: controller.isSaving
                            ? null
                            : () async {
                                final confirmed =
                                    await showDeleteConfirmationDialog(
                                  context: context,
                                  title: 'Delete Academic Year & Quotas?',
                                  message:
                                      'Permanently delete "${year.schoolName} · ${year.label}", its leave quotas (CL ${year.casualLeaveQuota}, ML ${year.medicalLeaveQuota}, EL ${year.earnedLeaveQuota}), holidays, and all attendance records for this year? This action cannot be undone.',
                                  confirmLabel: 'Delete Year',
                                );
                                if (!confirmed || !context.mounted) return;
                                try {
                                  await controller.deleteAcademicYear(year);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Deleted academic year ${year.label}.',
                                        ),
                                      ),
                                    );
                                  }
                                } catch (err) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Could not delete academic year: $err',
                                        ),
                                      ),
                                    );
                                  }
                                }
                              },
                        icon:
                            const Icon(Icons.delete_outline_rounded, size: 19),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        if (activeYear != null) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Holidays (${activeYear.label})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => HolidayFormSheet(controller: controller),
                ),
                icon: const Icon(Icons.event_available, size: 18),
                label: const Text('Add Holiday'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (controller.yearHolidays.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Text(
                'No holidays declared for this academic year yet.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            )
          else
            ...controller.yearHolidays.map(
              (h) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: h.type.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        DateFormat('dd MMM').format(
                          AttendanceCalculator.parseDateKey(h.date),
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: h.type.color,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            h.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            h.type.label,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => controller.deleteHoliday(h),
                      icon: const Icon(Icons.delete_outline, size: 19),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          if (controller.allTeachers.isEmpty)
            OutlinedButton.icon(
              onPressed: controller.isSaving
                  ? null
                  : () => controller.seedSampleSchool(),
              icon: const Icon(Icons.auto_awesome_outlined),
              label: const Text('Load Sample School Data'),
            ),
        ],
      ],
    );
  }
}
