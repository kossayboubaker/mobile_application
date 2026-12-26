class AppRoutes {
  // Authentication
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String profile = '/profile';

  // Admin routes
  static const String adminDashboard = '/admin/dashboard';
  static const String adminUserManagement = '/admin/users';
  static const String adminRoleManagement = '/admin/roles';
  static const String adminTeamManagement = '/admin/teams';
  static const String adminAuditLogs = '/admin/audit';
  static const String adminSettings = '/admin/settings';
  static const String adminBackendStatus = '/admin/backend-status';
  static const String adminMedia = '/admin/media';

  // Coach routes
  static const String coachPrograms = '/coach/programs';
  static const String createProgram = '/coach/create_program';
  static const String assignProgram = '/coach/assign_program';
  // Coach team management
  static const String coachTeam = '/coach/team';

  // Workout routes
  static const String workouts = '/workouts';
  static const String workoutDetail = '/workout/detail';
  static const String seanceDetail = '/seance/detail';
  static const String exerciceLibrary = '/exercice/library';
  static const String exerciceDetail = '/exercice/detail';

  // Diet & Nutrition
  static const String diet = '/diet';
  static const String mealPlan = '/meal-plan';
  static const String nutritionTips = '/nutrition-tips';
  static const String waterTracker = '/water-tracker';
  static const String calories = '/calories';

  // Progress
  static const String progress = '/progress';
  static const String progressCharts = '/progress-charts';
  static const String bodyMetrics = '/body-metrics';

  // Social
  static const String teams = '/teams';
  static const String teamDetail = '/team-detail';
  static const String createTeam = '/create-team';
  static const String chat = '/chat';
  static const String challenges = '/challenges';
  static const String publications = '/publications';

  // Professionals
  static const String coaches = '/coaches';
  static const String coachDetail = '/coach-detail';
  static const String nutritionists = '/nutritionists';
  static const String nutritionistDetail = '/nutritionist-detail';
  static const String adminProgramManagement = '/admin/programs';

  // Nutritionist routes
  static const String nutritionistDashboard = '/nutritionist/dashboard';
  static const String nutritionistMeals = '/nutritionist/meals';
  static const String nutritionistAthletes = '/nutritionist/athletes';

  // Athlete routes
  static const String activeSession = '/athlete/active_session';
  static const String workoutSummary = '/athlete/workout_summary';

  // Phase 3 — Smart Athlete Profile
  static const String smartAthleteProfile = '/athlete/smart-profile';
  static const String addMeasurement = '/athlete/measurements/add';
  static const String fitnessGoals = '/athlete/goals';
  static const String athleteDashboard360 = '/athlete/dashboard-360';

  // Phase 3 (§2) — Moteur de programme adaptatif par règles
  static const String athleteProgram = '/athlete/program';

  // AI Features - Athlete
  static const String caloriesCalculator = '/athlete/calories-calculator';
  static const String askMeGym = '/athlete/ask-me-gym';

  // Auth extras
  static const String forgotPassword = '/forgot-password';
  static const String passwordReset = '/reset-password';

  // Performance
  static const String performanceStats = '/performance/statistiques';

  // Ramadan Mode
  static const String ramadanMode = '/ramadan-mode';

  // Pain Report
  static const String painReport = '/athlete/pain-report';

  // RPE Feedback
  static const String rpeFeedback = '/athlete/rpe-feedback';

  // Recovery Score
  static const String recoveryScore = '/athlete/recovery-score';

  // Meal Journal
  static const String mealJournal = '/diet/meal-journal';

  // Meal Photo Analysis
  static const String mealPhotoAnalysis = '/diet/meal-photo-analysis';

  // Barcode Scan
  static const String barcodeScan = '/diet/barcode-scan';

  // Muscle Map 3D (CDC §9 prototype)
  static const String muscleMap = '/athlete/muscle-map';

  // Subscription / Premium
  static const String subscription = '/subscription';

  // Catalogue produit SPORT ENERGY
  static const String catalogue = '/catalogue';
}
