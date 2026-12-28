import 'package:material_ui/material_ui.dart';
import '../../models/attendance_models.dart';
import '../../state/attendance_controller.dart';
import '../widgets/status_badge.dart';
import 'academic_settings_tab.dart';
import 'daily_register_tab.dart';
import 'teachers_roster_tab.dart';
import 'yearly_matrix_reports_tab.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.controller,
  });

  final AttendanceController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final activeYear = ctrl.activeYear;
        final years = ctrl.academicYears;

        final pages = [
          DailyRegisterTab(controller: ctrl),
          YearlyMatrixReportsTab(controller: ctrl),
          TeachersRosterTab(controller: ctrl),
          AcademicSettingsTab(controller: ctrl),
        ];

        const destinations = [
          (Icons.fact_check_outlined, Icons.fact_check_rounded, 'Register'),
          (Icons.analytics_outlined, Icons.analytics_rounded, 'Yearly'),
          (Icons.groups_outlined, Icons.groups_rounded, 'Teachers'),
          (Icons.tune_outlined, Icons.tune_rounded, 'Settings'),
        ];

        final width = MediaQuery.sizeOf(context).width;
        final useRail = width >= 720;

        return Scaffold(
          backgroundColor: AppColors.surfaceBg,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: 0,
            titleSpacing: 16,
            title: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.navyPrimary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Teacher Attendance',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        activeYear != null
                            ? '${activeYear.schoolName} · ${activeYear.label}'
                            : 'Yearly Faculty Register',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              if (years.isNotEmpty && activeYear != null)
                PopupMenuButton<AcademicYear>(
                  tooltip: 'Switch Academic Year',
                  onSelected: ctrl.selectAcademicYear,
                  itemBuilder: (context) => years
                      .map(
                        (y) => PopupMenuItem<AcademicYear>(
                          value: y,
                          child: Row(
                            children: [
                              Icon(
                                y.id == activeYear.id
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                size: 17,
                                color: AppColors.tealAccent,
                              ),
                              const SizedBox(width: 8),
                              Text('${y.label} (${y.schoolName})'),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  child: Container(
                    margin: const EdgeInsets.only(right: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          activeYear.label,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                            color: AppColors.navyPrimary,
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: AppColors.navyPrimary,
                        ),
                      ],
                    ),
                  ),
                )
              else if (!ctrl.isSignedIn)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: TextButton.icon(
                    onPressed:
                        ctrl.isAuthBusy ? null : () => ctrl.signInWithGoogle(),
                    icon: const Icon(Icons.login_rounded, size: 18),
                    label: const Text('Sign In'),
                  ),
                ),
            ],
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(height: 1, color: AppColors.cardBorder),
            ),
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                if (ctrl.errorMessage != null)
                  MaterialBanner(
                    backgroundColor: const Color(0xFFFEE2E2),
                    content: Text(
                      ctrl.errorMessage!,
                      style: const TextStyle(
                        color: Color(0xFF991B1B),
                        fontSize: 12.5,
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: ctrl.clearError,
                        child: const Text('Dismiss'),
                      ),
                    ],
                  ),
                Expanded(
                  child: useRail
                      ? Row(
                          children: [
                            NavigationRail(
                              selectedIndex: _selectedIndex,
                              onDestinationSelected: (idx) =>
                                  setState(() => _selectedIndex = idx),
                              labelType: NavigationRailLabelType.all,
                              backgroundColor: Colors.white,
                              destinations: destinations
                                  .map(
                                    (d) => NavigationRailDestination(
                                      icon: Icon(d.$1),
                                      selectedIcon: Icon(d.$2),
                                      label: Text(d.$3),
                                    ),
                                  )
                                  .toList(),
                            ),
                            const VerticalDivider(
                              width: 1,
                              color: AppColors.cardBorder,
                            ),
                            Expanded(child: pages[_selectedIndex]),
                          ],
                        )
                      : IndexedStack(
                          index: _selectedIndex,
                          children: pages,
                        ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: useRail
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (idx) =>
                      setState(() => _selectedIndex = idx),
                  backgroundColor: Colors.white,
                  destinations: destinations
                      .map(
                        (d) => NavigationDestination(
                          icon: Icon(d.$1),
                          selectedIcon: Icon(d.$2),
                          label: d.$3,
                        ),
                      )
                      .toList(),
                ),
        );
      },
    );
  }
}
