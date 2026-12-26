import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:provider/provider.dart';
import 'package:projetmobile/providers/auth_provider.dart';
import 'package:projetmobile/providers/subscription_provider.dart';
import 'package:projetmobile/providers/admin_dashboard_provider.dart';
import 'package:projetmobile/providers/coach_team_provider.dart';
import 'package:projetmobile/providers/coach_program_provider.dart';
import 'package:projetmobile/utils/route_guard.dart';
import 'package:projetmobile/pages/social/team_detail_page.dart';
import 'package:projetmobile/services/auth_service.dart';
import 'package:projetmobile/services/connectivity_service.dart';
import 'package:projetmobile/services/sync_service.dart';
import 'package:projetmobile/services/mongo_api_service.dart';
import 'theme/sport_energy_colors.dart';
import 'theme/sport_energy_theme.dart';
import 'widgets/common/sport_splash_screen.dart';
import 'models/exercise.dart';

// Pages d'authentification
import 'pages/auth/login_page.dart';
import 'pages/auth/register_page.dart';
import 'pages/auth/forgot_password_page.dart';
import 'pages/auth/password_reset_page.dart';

// Admin pages
import 'pages/admin/admin_dashboard_page.dart';
import 'pages/admin/admin_media_page.dart';
import 'pages/admin/admin_user_management_page.dart';
import 'pages/admin/admin_role_management_page.dart';
import 'pages/admin/admin_audit_logs_page.dart';
import 'pages/admin/admin_settings_page.dart';
import 'pages/admin/admin_team_management_page.dart';
import 'pages/admin/admin_program_management_page.dart';
import 'pages/coach/coach_team_page.dart';

// Pages principales
import 'pages/home/home_page.dart';
import 'pages/workout/workout_page.dart';
import 'pages/profile/profile_page.dart';
import 'pages/profile/athlete_profile_page.dart';

// Pages Social
import 'pages/social/teams_page.dart';
import 'pages/social/coaches_page.dart';
import 'pages/social/nutritionists_page.dart';
import 'pages/social/coach_detail_page.dart';
import 'pages/social/nutritionist_detail_page.dart';
import 'pages/social/create_team_page.dart';
import 'pages/social/chat_page.dart';
import 'pages/social/challenges_page.dart';
import 'pages/social/publications_page.dart';

import 'pages/workout/workout_detail_page.dart';
import 'pages/workout/seance_detail_page.dart';
import 'pages/workout/exercice_library_page.dart';
import 'pages/workout/exercice_detail_page.dart';

// Coach pages
import 'pages/coach/coach_programs_page.dart';
import 'pages/coach/create_program_page.dart';
import 'models/training_program.dart';
import 'pages/coach/assign_program_page.dart';

// Pages Diet
import 'pages/diet/diet_page.dart';
import 'pages/diet/meal_plan_page.dart';
import 'pages/diet/nutrition_tips_page.dart';
import 'pages/diet/water_tracker_page.dart';
import 'pages/diet/calories_page.dart';
import 'pages/diet/ramadan_mode_page.dart';

// Pages Progress
import 'pages/progress/progress_page.dart';
import 'pages/progress/progress_charts_page.dart';
import 'pages/progress/body_metrics_page.dart';

// AI Features
import 'pages/ai/calories_calculator_page.dart';
import 'pages/ai/ask_me_gym_page.dart';
// Athlete pages
import 'pages/athlete/active_session_page.dart';
import 'pages/athlete/workout_summary_page.dart';
import 'pages/athlete/smart_athlete_profile_page.dart';
import 'pages/athlete/add_measurement_page.dart';
import 'pages/athlete/fitness_goals_page.dart';
import 'pages/athlete/athlete_dashboard_360_page.dart';
import 'pages/athlete/athlete_program_page.dart';
import 'pages/athlete/pain_report_page.dart';
import 'pages/athlete/rpe_feedback_page.dart';
import 'pages/athlete/recovery_score_page.dart';
// Diet extra pages
import 'pages/diet/meal_journal_page.dart';
import 'pages/diet/barcode_scan_page.dart';
import 'pages/diet/meal_photo_analysis_page.dart';
import 'models/workout.dart';
// Nutritionist pages
import 'pages/nutritionist/nutritionist_dashboard_page.dart';
import 'pages/nutritionist/nutritionist_meals_page.dart';
import 'pages/nutritionist/nutritionist_athletes_page.dart';
// Doctor pages
import 'pages/doctor/doctor_dashboard_page.dart';
// 3D Muscle Map
import 'pages/athlete/muscle_map_page.dart';
// Premium Subscription
import 'pages/subscription_page.dart';
import 'pages/admin/admin_backend_status_page.dart';
import 'pages/catalogue/catalogue_page.dart';
import 'routes/app_routes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await MongoApiService.initialize();
  await AuthService().restoreSession();

  // Initialisation de sqflite selon la plateforme
  if (!kIsWeb) {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      // Desktop : FFI natif requis
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    // Android/iOS : sqflite s'initialise automatiquement
  }
  // Web : pas de sqflite — l'app tourne sans persistance locale

  SyncService(); // initialize reconnect listener

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => SubscriptionProvider()),
        ChangeNotifierProvider(create: (_) => AdminDashboardProvider()),
        ChangeNotifierProvider(create: (_) => CoachTeamProvider()),
        ChangeNotifierProvider(create: (_) => CoachProgramProvider()),
        ChangeNotifierProvider(create: (_) => ConnectivityService()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sport Energy',
      theme: SportEnergyTheme.darkTheme(),
      home: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          final page = auth.isAuthenticated
              ? const MainNavigation()
              : const LoginPage();
          return SportSplashOverlay(child: page);
        },
      ),
      routes: {
        '/register': (context) => const RegisterPage(),
        '/login': (context) => const LoginPage(),
        '/forgot-password': (context) => const ForgotPasswordPage(),
        AppRoutes.passwordReset: (context) => const PasswordResetPage(),
        '/home': (context) => const MainNavigation(),
        '/profile': (context) {
          final authProvider = Provider.of<AuthProvider>(
            context,
            listen: false,
          );
          final isAthlete =
              authProvider.user?.role.toLowerCase().contains('athlete') ??
              false;
          return isAthlete ? const AthleteProfilePage() : const ProfilePage();
        },
        // Workout module
        '/workouts': (context) {
          final auth = Provider.of<AuthProvider>(context, listen: false);
          return auth.canManageWorkouts
              ? const WorkoutPage()
              : const HomePage();
        },
        '/workout/detail': (context) {
          final id = ModalRoute.of(context)!.settings.arguments as String;
          return WorkoutDetailPage(workoutId: id);
        },
        '/seance/detail': (context) {
          final id = ModalRoute.of(context)!.settings.arguments as String;
          return SeanceDetailPage(seanceId: id);
        },
        '/exercice/library': (context) => const ExerciceLibraryPage(),
        '/exercice/detail': (context) {
          final arg = ModalRoute.of(context)!.settings.arguments;
          if (arg is Exercise) {
            return ExerciceDetailPage(exerciceId: arg.id, initialExercise: arg);
          }
          return ExerciceDetailPage(exerciceId: arg as String);
        },

        // === DIET & NUTRITION ===
        '/diet': (context) => const DietPage(),
        '/meal-plan': (context) => const MealPlanPage(),
        '/nutrition-tips': (context) => const NutritionTipsPage(),
        '/water-tracker': (context) => const WaterTrackerPage(),
        '/calories': (context) => const CaloriesPage(),
        '/diet/meal-journal': (context) => const MealJournalPage(),
        '/diet/barcode-scan': (context) => const BarcodeScanPage(),
        '/diet/meal-photo-analysis': (context) {
          final auth = Provider.of<AuthProvider>(context, listen: false);
          return MealPhotoAnalysisPage(userId: auth.user?.idUtilisateur ?? '');
        },

        // === PROGRESS & STATISTIQUES ===
        '/progress': (context) => const ProgressPage(),
        '/progress-charts': (context) => const ProgressChartsPage(),
        '/performance/statistiques': (context) => const ProgressChartsPage(),
        '/body-metrics': (context) => const BodyMetricsPage(),

        // === SOCIAL & COMMUNAUTÉ ===
        '/teams': (context) => const TeamsPage(),
        '/team-detail': (context) => const TeamDetailPage(),
        '/create-team': (context) => const CreateTeamPage(),
        '/chat': (context) => const ChatPage(),
        '/challenges': (context) => const ChallengesPage(),

        // === NOUVELLES PAGES PROFESSIONNELS ===
        '/coaches': (context) => const CoachesPage(),
        '/nutritionists': (context) => const NutritionistsPage(),
        '/coach-detail': (context) {
          final coach = ModalRoute.of(context)!.settings.arguments as Coach;
          return CoachDetailPage(coach: coach);
        },
        '/nutritionist-detail': (context) {
          final nutritionist =
              ModalRoute.of(context)!.settings.arguments as Nutritionist;
          return NutritionistDetailPage(nutritionist: nutritionist);
        },

        // Coach Program routes
        '/coach/programs': (context) =>
            RouteGuard.coach(child: const CoachProgramsPage()),
        '/coach/create_program': (context) =>
            RouteGuard.coach(child: CreateProgramPage()),
        '/coach/assign_program': (context) {
          final program =
              ModalRoute.of(context)!.settings.arguments as TrainingProgram;
          return RouteGuard.coach(child: AssignProgramPage(program: program));
        },
        '/coach/team': (context) =>
            RouteGuard.coach(child: const CoachTeamPage()),

        // === ADMIN ROUTES ===
        '/admin/dashboard': (context) =>
            RouteGuard.admin(child: const AdminDashboardPage()),
        '/admin/users': (context) =>
            RouteGuard.admin(child: const AdminUserManagementPage()),
        '/admin/roles': (context) =>
            RouteGuard.admin(child: const AdminRoleManagementPage()),
        '/admin/teams': (context) =>
            RouteGuard.admin(child: const AdminTeamManagementPage()),
        '/admin/audit': (context) =>
            RouteGuard.admin(child: const AdminAuditLogsPage()),
        '/admin/settings': (context) =>
            RouteGuard.admin(child: const AdminSettingsPage()),
        '/admin/programs': (context) =>
            RouteGuard.admin(child: const AdminProgramManagementPage()),
        AppRoutes.adminMedia: (context) =>
            RouteGuard.admin(child: const AdminMediaPage()),

        // === AI FEATURES - ATHLETE ===
        '/athlete/calories-calculator': (context) =>
            const CaloriesCalculatorPage(),
        '/athlete/ask-me-gym': (context) => const AskMeGymPage(),
        '/athlete/active_session': (context) {
          final workout = ModalRoute.of(context)!.settings.arguments as Workout;
          return ActiveSessionPage(workout: workout);
        },
        '/athlete/workout_summary': (context) => const WorkoutSummaryPage(),
        // Phase 3 — Smart Athlete Profile
        AppRoutes.smartAthleteProfile: (context) =>
            const SmartAthleteProfilePage(),
        AppRoutes.addMeasurement: (context) => const AddMeasurementPage(),
        AppRoutes.fitnessGoals: (context) => const FitnessGoalsPage(),
        AppRoutes.athleteDashboard360: (context) =>
            const AthleteDashboard360Page(),
        // Phase 3 (§2) — Moteur de programme adaptatif par règles
        AppRoutes.athleteProgram: (context) => const AthleteProgramPage(),
        // Ramadan Mode
        '/ramadan-mode': (context) => const RamadanModePage(),
        // Pain Report
        '/athlete/pain-report': (context) => const PainReportPage(),
        // RPE Feedback
        '/athlete/rpe-feedback': (context) => const RpeFeedbackPage(),
        // Recovery Score
        '/athlete/recovery-score': (context) => const RecoveryScorePage(),
        // Nutritionist routes
        '/nutritionist/dashboard': (context) =>
            RouteGuard.nutritionist(child: const NutritionistDashboardPage()),
        '/nutritionist/meals': (context) =>
            RouteGuard.nutritionist(child: const NutritionistMealsPage()),
        '/nutritionist/athletes': (context) =>
            RouteGuard.nutritionist(child: const NutritionistAthletesPage()),
        // Doctor routes
        '/doctor/dashboard': (context) =>
            RouteGuard.doctor(child: const DoctorDashboardPage()),
        // 3D Muscle Map (CDC §9 prototype)
        AppRoutes.muscleMap: (context) => const MuscleMapPage(),
        AppRoutes.adminBackendStatus: (context) =>
            const AdminBackendStatusPage(),
        AppRoutes.subscription: (context) => const SubscriptionPage(),
        AppRoutes.publications: (context) => const PublicationsPage(),
        AppRoutes.catalogue: (context) => const CataloguePage(),
      },
      debugShowCheckedModeBanner: false,
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  // Liste des pages principales de navigation
  List<Widget> get _pages {
    final authProvider = Provider.of<AuthProvider>(context);
    final isAdmin = authProvider.isAdmin;
    final isAthlete =
        authProvider.user?.role.toLowerCase().contains('athlete') ?? false;
    final isNutritionist = authProvider.user?.role == 'Nutritionniste';

    if (isNutritionist) {
      return [const NutritionistDashboardPage(), const ProfilePage()];
    }
    if (authProvider.isDoctor) {
      return [const DoctorDashboardPage(), const ProfilePage()];
    }

    return [
      const HomePage(),
      const WorkoutPage(),
      isAthlete ? const AthleteProfilePage() : const ProfilePage(),
      if (isAdmin) const AdminDashboardPage(),
    ];
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isAdmin = authProvider.isAdmin;
    final isNutritionist = authProvider.user?.role == 'Nutritionniste';
    final isDoctor = authProvider.isDoctor;
    final items = (isNutritionist || isDoctor)
        ? const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard_rounded),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ]
        : [
            const BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard_rounded),
              label: 'Dashboard',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.fitness_center_outlined),
              activeIcon: Icon(Icons.fitness_center_rounded),
              label: 'Workouts',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
            if (isAdmin)
              const BottomNavigationBarItem(
                icon: Icon(Icons.admin_panel_settings_outlined),
                activeIcon: Icon(Icons.admin_panel_settings_rounded),
                label: 'Admin',
              ),
          ];

    final safeIndex = _selectedIndex >= items.length ? 0 : _selectedIndex;

    return Scaffold(
      extendBody: false,
      body: _pages[safeIndex],
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          decoration: BoxDecoration(
            color: SportEnergyColors.backgroundSecondary,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: SportEnergyColors.outline),
            boxShadow: const [
              BoxShadow(
                color: Color(0x88000000),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: BottomNavigationBar(
            items: items,
            currentIndex: safeIndex,
            selectedItemColor: SportEnergyColors.lime,
            unselectedItemColor: SportEnergyColors.textSecondary,
            selectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 11,
            ),
            onTap: _onItemTapped,
            backgroundColor: Colors.transparent,
            elevation: 0,
            showSelectedLabels: true,
            showUnselectedLabels: true,
            type: BottomNavigationBarType.fixed,
          ),
        ),
      ),
    );
  }
}

// NOUVELLE PAGE : Navigation Sociale
class SocialNavigationPage extends StatelessWidget {
  const SocialNavigationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(title: const Text('Communauté')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: SportEnergyColors.surfaceElevated,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: SportEnergyColors.lime.withValues(alpha: 0.35),
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Espace Communauté',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: SportEnergyColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Connectez-vous avec des passionnés et des experts',
                    style: TextStyle(
                      fontSize: 14,
                      color: SportEnergyColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                children: [
                  _buildSocialFeatureCard(
                    context,
                    'Équipes',
                    Icons.people,
                    SportEnergyColors.info,
                    'Rejoignez des groupes',
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TeamsPage(),
                      ),
                    ),
                  ),
                  _buildSocialFeatureCard(
                    context,
                    'Entraîneurs',
                    Icons.sports,
                    SportEnergyColors.error,
                    'Trouvez un coach',
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CoachesPage(),
                      ),
                    ),
                  ),
                  _buildSocialFeatureCard(
                    context,
                    'Nutritionnistes',
                    Icons.restaurant_menu,
                    SportEnergyColors.success,
                    'Experts alimentaires',
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const NutritionistsPage(),
                      ),
                    ),
                  ),
                  _buildSocialFeatureCard(
                    context,
                    'Chat',
                    Icons.chat,
                    SportEnergyColors.warning,
                    'Discutez en direct',
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const ChatPage()),
                    ),
                  ),
                  _buildSocialFeatureCard(
                    context,
                    'Défis',
                    Icons.emoji_events,
                    SportEnergyColors.lime,
                    'Relevez des défis',
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ChallengesPage(),
                      ),
                    ),
                  ),
                  _buildSocialFeatureCard(
                    context,
                    'Créer Équipe',
                    Icons.add_circle,
                    SportEnergyColors.limeMuted,
                    'Lancez votre groupe',
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CreateTeamPage(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: SportEnergyColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: SportEnergyColors.outline),
              ),
              child: const Center(
                child: Text(
                  'Rejoignez la communauté Sport Energy',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: SportEnergyColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialFeatureCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    String subtitle,
    VoidCallback onTap,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: SportEnergyColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SportEnergyColors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 28, color: color),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: SportEnergyColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: SportEnergyColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// NOTE: Assurez-vous que toutes ces pages existent dans votre projet :
// - CaloriesPage() dans pages/diet/calories_page.dart
// - CoachDetailPage() dans pages/social/coach_detail_page.dart
// - NutritionistDetailPage() dans pages/social/nutritionist_detail_page.dart
