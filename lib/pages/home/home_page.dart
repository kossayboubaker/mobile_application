import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/athlete_dashboard_provider.dart';
import '../../widgets/coach/coach_hub_card.dart';
import 'package:projetmobile/pages/athlete/athlete_home_dashboard_view.dart';
import '../../widgets/sport_category_card.dart';
import '../../widgets/action_button.dart';
import 'package:projetmobile/routes/app_routes.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/social_button.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  // UTILISEZ SportCategory DEPUIS LE FICHIER IMPORTÉ
  final List<SportCategory> categories = [
    SportCategory('Fitness', Icons.fitness_center, const Color(0xFF4285F4)),
    SportCategory('Running', Icons.directions_run, const Color(0xFFEA4335)),
    SportCategory('Yoga', Icons.self_improvement, const Color(0xFFFBBC05)),
    SportCategory('Cycling', Icons.directions_bike, const Color(0xFF34A853)),
    SportCategory('Swimming', Icons.pool, const Color(0xFF9B59B6)),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _animateButton() {
    _animationController.reset();
    _animationController.forward();
  }

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.user?.role.toLowerCase().contains('athlete') ?? false) {
      return ChangeNotifierProvider<AthleteDashboardProvider>(
        create: (_) => AthleteDashboardProvider(auth),
        child: const AthleteHomeDashboardView(),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('Sport Energy - Home'),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
        elevation: 8,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(16),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header avec animation
              ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2E7D32), Color(0xFF4CAF50)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Bienvenue à Sport Energy!',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Découvrez nos programmes d\'entraînement et défiez vos limites!',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (!(auth.user?.role.toLowerCase().contains('athlete') ?? false))
                        ElevatedButton(
                          onPressed: () {
                            _animateButton();
                            Navigator.pushNamed(context, '/workouts');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF9800),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 12),
                            elevation: 5,
                            shadowColor: Colors.orange.withOpacity(0.5),
                          ),
                          child: const Text(
                            'COMMENCER MAINTENANT',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (auth.user?.role.toLowerCase().contains('coach') ?? false)
                const CoachHubCard(),
  
              // Catégories de sport
              const Text(
                'Catégories',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 120,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    return SportCategoryCard(category: categories[index]);
                  },
                ),
              ),
              const SizedBox(height: 24),

              // Programme du jour
              const Text(
                'Programme du jour',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEA4335).withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.directions_run,
                        size: 40,
                        color: Color(0xFFEA4335),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Course à intervalle',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '30 minutes • Niveau Intermédiaire',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: 0.7,
                            backgroundColor: Colors.grey[300],
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFEA4335)),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Boutons d'action
              const Text(
                'Actions rapides',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  ActionButton(
                    icon: Icons.calendar_today,
                    label: 'Planning',
                    color: const Color(0xFF4285F4),
                    onPressed: _animateButton,
                  ),
                  ActionButton(
                    icon: Icons.bar_chart,
                    label: 'Progrès',
                    color: const Color(0xFF34A853),
                    onPressed: _animateButton,
                  ),
                  ActionButton(
                    icon: Icons.group,
                    label: 'Communauté',
                    color: const Color(0xFFFBBC05),
                    onPressed: _animateButton,
                  ),
                  ActionButton(
                    icon: Icons.settings,
                    label: 'Réglages',
                    color: const Color(0xFF9B59B6),
                    onPressed: _animateButton,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Statistiques
              const Text(
                'Mes Statistiques',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                children: [
                  StatCard(
                    title: 'Distance',
                    value: '156 km',
                    icon: Icons.directions_run,
                    color: const Color(0xFF4285F4),
                  ),
                  StatCard(
                    title: 'Calories',
                    value: '12,450',
                    icon: Icons.local_fire_department,
                    color: const Color(0xFFEA4335),
                  ),
                  StatCard(
                    title: 'Temps',
                    value: '42 h',
                    icon: Icons.timer,
                    color: const Color(0xFFFBBC05),
                  ),
                  StatCard(
                    title: 'Défi',
                    value: '8/10',
                    icon: Icons.emoji_events,
                    color: const Color(0xFF34A853),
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

// ⚠️ SUPPRIMEZ CETTE CLASSE - ELLE EST DÉJÀ DANS sport_category_card.dart
// class SportCategory {
//   final String name;
//   final IconData icon;
//   final Color color;
//
//   SportCategory(this.name, this.icon, this.color);
// }