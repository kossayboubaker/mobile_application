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
import 'package:projetmobile/pages/social/team_detail_page.dart';
import 'package:projetmobile/services/connectivity_service.dart';
import 'package:projetmobile/services/sync_service.dart';
import 'package:projetmobile/services/supabase_service.dart';

// Pages d'authentification
import 'pages/auth/login_page.dart';
import 'pages/auth/register_page.dart';
import 'pages/auth/forgot_password_page.dart';

// Admin pages
import 'pages/admin/admin_dashboard_page.dart';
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
import 'pages/athlete/pain_report_page.dart';
import 'pages/athlete/rpe_feedback_page.dart';
import 'pages/athlete/recovery_score_page.dart';
// Diet extra pages
import 'pages/diet/meal_journal_page.dart';
import 'pages/diet/barcode_scan_page.dart';
import 'models/workout.dart';
// Nutritionist pages
import 'pages/nutritionist/nutritionist_dashboard_page.dart';
import 'pages/nutritionist/nutritionist_meals_page.dart';
import 'pages/nutritionist/nutritionist_athletes_page.dart';
// 3D Muscle Map
import 'pages/athlete/muscle_map_page.dart';
// Premium Subscription
import 'pages/subscription_page.dart';
import 'pages/admin/admin_backend_status_page.dart';
import 'routes/app_routes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SupabaseService.initialize();

  // Initialisation de sqflite pour desktop (Windows, Linux, macOS)
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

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
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E7D32),
          primary: const Color(0xFF2E7D32),
          secondary: const Color(0xFFFF9800),
          surface: const Color(0xFFF5F5F5),
        ),
        useMaterial3: true,
      ),
      home: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          return auth.isAuthenticated
              ? const MainNavigation()
              : const LoginPage();
        },
      ),
      routes: {
        '/register': (context) => const RegisterPage(),
        '/login': (context) => const LoginPage(),
        '/forgot-password': (context) => const ForgotPasswordPage(),
        '/home': (context) => const MainNavigation(),
        '/profile': (context) {
          final authProvider = Provider.of<AuthProvider>(context, listen: false);
          final isAthlete = authProvider.user?.role.toLowerCase().contains('athlete') ?? false;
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
          final id = ModalRoute.of(context)!.settings.arguments as String;
          return ExerciceDetailPage(exerciceId: id);
        },

        // === DIET & NUTRITION ===
        '/diet': (context) => const DietPage(),
        '/meal-plan': (context) => const MealPlanPage(),
        '/nutrition-tips': (context) => const NutritionTipsPage(),
        '/water-tracker': (context) => const WaterTrackerPage(),
        '/calories': (context) => const CaloriesPage(),
        '/diet/meal-journal': (context) => const MealJournalPage(),
        '/diet/barcode-scan': (context) => const BarcodeScanPage(),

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
          final nutritionist = ModalRoute.of(context)!.settings.arguments as Nutritionist;
          return NutritionistDetailPage(nutritionist: nutritionist);
        },

        // Coach Program routes
        '/coach/programs': (context) => CoachProgramsPage(),
        '/coach/create_program': (context) => CreateProgramPage(),
        '/coach/assign_program': (context) {
          final program = ModalRoute.of(context)!.settings.arguments as TrainingProgram;
          return AssignProgramPage(program: program);
        },
        '/coach/team': (context) => const CoachTeamPage(),

        // === ADMIN ROUTES ===
        '/admin/dashboard': (context) => const AdminDashboardPage(),
        '/admin/users': (context) => const AdminUserManagementPage(),
        '/admin/roles': (context) => const AdminRoleManagementPage(),
        '/admin/teams': (context) => const AdminTeamManagementPage(),
        '/admin/audit': (context) => const AdminAuditLogsPage(),
        '/admin/settings': (context) => const AdminSettingsPage(),
        '/admin/programs': (context) => const AdminProgramManagementPage(),

          // === AI FEATURES - ATHLETE ===
          '/athlete/calories-calculator': (context) => const CaloriesCalculatorPage(),
          '/athlete/ask-me-gym': (context) => const AskMeGymPage(),
          '/athlete/active_session': (context) {
            final workout = ModalRoute.of(context)!.settings.arguments as Workout;
            return ActiveSessionPage(workout: workout);
          },
          '/athlete/workout_summary': (context) => const WorkoutSummaryPage(),
          // Ramadan Mode
          '/ramadan-mode': (context) => const RamadanModePage(),
          // Pain Report
          '/athlete/pain-report': (context) => const PainReportPage(),
          // RPE Feedback
          '/athlete/rpe-feedback': (context) => const RpeFeedbackPage(),
          // Recovery Score
          '/athlete/recovery-score': (context) => const RecoveryScorePage(),
          // Nutritionist routes
          '/nutritionist/dashboard': (context) => const NutritionistDashboardPage(),
          '/nutritionist/meals': (context) => const NutritionistMealsPage(),
          '/nutritionist/athletes': (context) => const NutritionistAthletesPage(),
          // 3D Muscle Map (CDC §9 prototype)
          AppRoutes.muscleMap: (context) => const MuscleMapPage(),
          AppRoutes.adminBackendStatus: (context) => const AdminBackendStatusPage(),
          AppRoutes.subscription: (context) => const SubscriptionPage(),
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
    final isAdmin = authProvider.user?.role == 'Administrator' || authProvider.user?.role == 'Superuser';
    final isAthlete = authProvider.user?.role.toLowerCase().contains('athlete') ?? false;
    final isNutritionist = authProvider.user?.role == 'Nutritionniste';

    if (isNutritionist) {
      return [
        const NutritionistDashboardPage(),
        const ProfilePage(),
      ];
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
    final isAdmin = authProvider.user?.role == 'Administrator' || authProvider.user?.role == 'Superuser';
    final isNutritionist = authProvider.user?.role == 'Nutritionniste';

    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        child: BottomNavigationBar(
          items: isNutritionist
              ? [
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.dashboard),
                    label: 'Dashboard',
                  ),
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.person),
                    label: 'Profil',
                  ),
                ]
              : [
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.dashboard),
                    label: 'Dashboard',
                  ),
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.fitness_center),
                    label: 'Workouts',
                  ),
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.person),
                    label: 'Profil',
                  ),
                  if (isAdmin)
                    const BottomNavigationBarItem(
                      icon: Icon(Icons.admin_panel_settings),
                      label: 'Admin',
                    ),
                ],
          currentIndex: _selectedIndex,
          selectedItemColor: const Color(0xFF2E7D32),
          unselectedItemColor: Colors.grey,
          onTap: _onItemTapped,
          backgroundColor: Colors.white,
          elevation: 8,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          type: BottomNavigationBarType.fixed,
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
      appBar: AppBar(
        title: const Text('Communauté'),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2E7D32), Color(0xFF4CAF50)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Espace Communauté',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Connectez-vous avec des passionnés et des experts',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Grille des fonctionnalités sociales
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  // Équipes
                  _buildSocialFeatureCard(
                    context,
                    'Équipes',
                    Icons.people,
                    const Color(0xFF4285F4),
                    'Rejoignez des groupes',
                        () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const TeamsPage()),
                    ),
                  ),

                  // Entraîneurs
                  _buildSocialFeatureCard(
                    context,
                    'Entraîneurs',
                    Icons.sports,
                    const Color(0xFFEA4335),
                    'Trouvez un coach',
                        () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const CoachesPage()),
                    ),
                  ),

                  // Nutritionnistes
                  _buildSocialFeatureCard(
                    context,
                    'Nutritionnistes',
                    Icons.restaurant_menu,
                    const Color(0xFF34A853),
                    'Experts alimentaires',
                        () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const NutritionistsPage()),
                    ),
                  ),

                  // Chat
                  _buildSocialFeatureCard(
                    context,
                    'Chat',
                    Icons.chat,
                    const Color(0xFFFF9800),
                    'Discutez en direct',
                        () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const ChatPage()),
                    ),
                  ),

                  // Défis
                  _buildSocialFeatureCard(
                    context,
                    'Défis',
                    Icons.emoji_events,
                    const Color(0xFF9C27B0),
                    'Relevez des défis',
                        () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const ChallengesPage()),
                    ),
                  ),

                  // Créer équipe
                  _buildSocialFeatureCard(
                    context,
                    'Créer Équipe',
                    Icons.add_circle,
                    const Color(0xFF607D8B),
                    'Lancez votre groupe',
                        () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const CreateTeamPage()),
                    ),
                  ),
                ],
              ),
            ),

            // Statistiques communautaires
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _CommunityStat(number: '150+', label: 'Membres'),
                  _CommunityStat(number: '25', label: 'Coachs'),
                  _CommunityStat(number: '12', label: 'Nutritionnistes'),
                  _CommunityStat(number: '8', label: 'Équipes'),
                ],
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
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 30, color: color),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Widget pour les statistiques communautaires
class _CommunityStat extends StatelessWidget {
  final String number;
  final String label;

  const _CommunityStat({
    required this.number,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          number,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2E7D32),
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }
}

// NOTE: Assurez-vous que toutes ces pages existent dans votre projet :
// - CaloriesPage() dans pages/diet/calories_page.dart
// - CoachDetailPage() dans pages/social/coach_detail_page.dart
// - NutritionistDetailPage() dans pages/social/nutritionist_detail_page.dart