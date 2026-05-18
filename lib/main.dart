import 'package:flutter/material.dart';

import 'models/announcement.dart';
import 'models/schedule.dart';
import 'models/user.dart';
import 'screens/choir_assignment_detail_screen.dart';
import 'screens/choir_assignments_screen.dart';
import 'screens/add_member_screen.dart';
import 'screens/admin_dashboard.dart';
import 'screens/announcements_management_screen.dart';
import 'screens/create_announcement_screen.dart';
import 'screens/create_choir_assignment_screen.dart';
import 'screens/create_schedule_screen.dart';
import 'screens/edit_announcement_screen.dart';
import 'screens/edit_member_screen.dart';
import 'screens/edit_schedule_screen.dart';
import 'screens/login_screen.dart';
import 'screens/members_management_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/schedule_management_screen.dart';
import 'screens/song_bank_screen.dart';
import 'services/database_service.dart';
import 'utils/app_theme.dart';
import 'widgets/app_logo_app_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseService.instance.initialize();
  runApp(const MyApp());
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 600), _goToLogin);
  }

  void _goToLogin() {
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Image.asset(
          'lib/images/logo.jpg',
          width: 200,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'St. Michael The Archangel Parish Youth Ministry',
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(),
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/login':
            return MaterialPageRoute(builder: (_) => const LoginScreen());
          case '/admin_dashboard':
          case '/choir_dashboard':
          case '/youth_dashboard':
            return MaterialPageRoute(builder: (_) => const DashboardScreen());
          case '/members_management':
            return MaterialPageRoute(
              builder: (_) => const MembersManagementScreen(),
            );
          case '/add_member':
            return MaterialPageRoute(builder: (_) => const AddMemberScreen());
          case '/edit_member':
            return MaterialPageRoute(
              builder: (_) =>
                  EditMemberScreen(user: settings.arguments as User),
            );
          case '/schedule_management':
            return MaterialPageRoute(
              builder: (_) => const ScheduleManagementScreen(),
            );
          case '/choir_assignments':
            return MaterialPageRoute(
              builder: (_) => const ChoirAssignmentsScreen(),
            );
          case '/song_bank':
            return MaterialPageRoute(builder: (_) => const SongBankScreen());
          case '/create_choir_assignment':
            return MaterialPageRoute(
              builder: (_) => const CreateChoirAssignmentScreen(),
            );
          case '/choir_assignment_detail':
            return MaterialPageRoute(
              builder: (_) => ChoirAssignmentDetailScreen(
                assignmentId: settings.arguments as int,
              ),
            );
          case '/create_schedule':
            return MaterialPageRoute(
              builder: (_) => const CreateScheduleScreen(),
            );
          case '/edit_schedule':
            return MaterialPageRoute(
              builder: (_) =>
                  EditScheduleScreen(schedule: settings.arguments as Schedule),
            );
          case '/announcements_management':
            return MaterialPageRoute(
              builder: (_) => const AnnouncementsManagementScreen(),
            );
          case '/create_announcement':
            return MaterialPageRoute(
              builder: (_) => const CreateAnnouncementScreen(),
            );
          case '/edit_announcement':
            return MaterialPageRoute(
              builder: (_) => EditAnnouncementScreen(
                announcement: settings.arguments as Announcement,
              ),
            );
          case '/reports':
            return MaterialPageRoute(builder: (_) => const ReportsScreen());
          case '/profile':
            return MaterialPageRoute(builder: (_) => const ProfileScreen());
          default:
            return MaterialPageRoute(
              builder: (_) => Scaffold(
                appBar: buildLogoAppBar(title: 'Route Error'),
                body: Center(child: Text('Unknown route: ${settings.name}')),
              ),
            );
        }
      },
    );
  }
}
