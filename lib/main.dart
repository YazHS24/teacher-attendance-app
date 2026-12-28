import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'firebase_options.dart';
import 'services/attendance_repository.dart';
import 'state/attendance_controller.dart';
import 'ui/screens/home_shell.dart';
import 'ui/widgets/status_badge.dart';
import 'utils/web_origin_guard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  normalizeLoopbackOriginIfWeb();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  final repository = FirebaseAttendanceRepository();
  final controller = AttendanceController(repository);
  runApp(TeacherAttendanceApp(controller: controller));
}

class TeacherAttendanceApp extends StatelessWidget {
  const TeacherAttendanceApp({
    super.key,
    required this.controller,
  });

  final AttendanceController controller;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.navyPrimary,
      primary: AppColors.navyPrimary,
      secondary: AppColors.tealAccent,
      surface: Colors.white,
    );

    return MaterialApp(
      title: 'Teacher Attendance Register',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: AppColors.surfaceBg,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.navyPrimary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          indicatorColor: AppColors.tealAccent.withValues(alpha: 0.16),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.navyPrimary : AppColors.textSecondary,
            );
          }),
        ),
      ),
      home: HomeShell(controller: controller),
    );
  }
}
