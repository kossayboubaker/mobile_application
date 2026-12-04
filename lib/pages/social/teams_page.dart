import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class TeamsPage extends StatelessWidget {
  const TeamsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Communauté'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _showSearchDialog(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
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
                  colors: [SportEnergyColors.lime, SportEnergyColors.limeMuted],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Communauté Sport Energy',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: SportEnergyColors.onLime,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Rejoignez des équipes et motivez-vous ensemble',
                    style: TextStyle(
                      fontSize: 16,
                      color: SportEnergyColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Cartes de fonctionnalités
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildFeatureCard(
                  context,
                  'Équipes',
                  Icons.people,
                  const Color(0xFF4285F4),
                  'Rejoignez des groupes',
                      () => _showTeamsList(context),
                ),
                _buildFeatureCard(
                  context,
                  'Entraîneurs',
                  Icons.sports,
                  const Color(0xFFEA4335),
                  'Trouvez un coach',
                      () => Navigator.pushNamed(context, '/coaches'),
                ),
                _buildFeatureCard(
                  context,
                  'Nutritionnistes',
                  Icons.restaurant_menu,
                  const Color(0xFF34A853),
                  'Experts alimentaires',
                      () => Navigator.pushNamed(context, '/nutritionists'),
                ),
                _buildFeatureCard(
                  context,
                  'Chat',
                  Icons.chat,
                  const Color(0xFFFF9800),
                  'Discutez en direct',
                      () => Navigator.pushNamed(context, '/chat'),
                ),
                _buildFeatureCard(
                  context,
                  'Défis',
                  Icons.emoji_events,
                  const Color(0xFF9C27B0),
                  'Relevez des défis',
                      () => Navigator.pushNamed(context, '/challenges'),
                ),
                _buildFeatureCard(
                  context,
                  'Classement',
                  Icons.leaderboard,
                  const Color(0xFF607D8B),
                  'Voir les rankings',
                      () => _showLeaderboard(context),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Équipes récentes
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Vos Équipes',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Voir tout',
                  style: TextStyle(
                    color: SportEnergyColors.lime,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            SizedBox(
              height: 200,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _buildTeamCard(
                    'Fitness Squad',
                    '12 membres',
                    Icons.fitness_center,
                    'Groupe musculation',
                        () => _showTeamDetail(context, 'Fitness Squad'),
                  ),
                  _buildTeamCard(
                    'Running Club',
                    '8 membres',
                    Icons.directions_run,
                    'Course à pied',
                        () => _showTeamDetail(context, 'Running Club'),
                  ),
                  _buildTeamCard(
                    'Yoga Team',
                    '6 membres',
                    Icons.self_improvement,
                    'Yoga et méditation',
                        () => _showTeamDetail(context, 'Yoga Team'),
                  ),
                  _buildTeamCard(
                    'Nutrition Crew',
                    '10 membres',
                    Icons.restaurant,
                    'Alimentation saine',
                        () => _showTeamDetail(context, 'Nutrition Crew'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Statistiques
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: SportEnergyColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _CommunityStat(number: '150+', label: 'Membres'),
                  _CommunityStat(number: '25', label: 'Coachs'),
                  _CommunityStat(number: '15', label: 'Nutritionnistes'),
                  _CommunityStat(number: '8', label: 'Équipes'),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, '/create-team'),
        backgroundColor: SportEnergyColors.lime,
        child: const Icon(Icons.add, color: SportEnergyColors.onLime),
      ),
    );
  }

  // --- Feature Cards ---
  static Widget _buildFeatureCard(BuildContext context, String title, IconData icon, Color color, String subtitle, VoidCallback onTap) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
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
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(subtitle, style: TextStyle(fontSize: 12, color: SportEnergyColors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }

  // --- Team Cards ---
  static Widget _buildTeamCard(String name, String members, IconData icon, String description, VoidCallback onTap) {
    return Container(
      width: 180,
      margin: const EdgeInsets.only(right: 12),
      child: Card(
        elevation: 2,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: SportEnergyColors.lime.withValues(alpha: 0.1),
                      child: Icon(icon, color: SportEnergyColors.lime),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(members, style: const TextStyle(fontSize: 12, color: SportEnergyColors.lime)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(description, style: TextStyle(fontSize: 12, color: SportEnergyColors.textSecondary)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Bottom Sheet Teams List ---
  static void _showTeamsList(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(16),
          child: ListView(
            controller: scrollController,
            children: [
              const Center(
                child: Text('Toutes les Équipes',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 16),
              _buildTeamListItem('Fitness Squad', '12 membres', Icons.fitness_center),
              _buildTeamListItem('Running Club', '8 membres', Icons.directions_run),
              _buildTeamListItem('Yoga Team', '6 membres', Icons.self_improvement),
              _buildTeamListItem('Nutrition Crew', '10 membres', Icons.restaurant),
              _buildTeamListItem('Cardio Lovers', '7 membres', Icons.favorite),
              _buildTeamListItem('Weightlifters', '9 membres', Icons.fitness_center),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _buildTeamListItem(String name, String members, IconData icon) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: SportEnergyColors.lime.withValues(alpha: 0.1),
        child: Icon(icon, color: SportEnergyColors.lime),
      ),
      title: Text(name),
      subtitle: Text(members),
      trailing: ElevatedButton(
        onPressed: () {},
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(90, 35),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: SportEnergyColors.lime,
          foregroundColor: SportEnergyColors.onLime,
        ),
        child: const Text('Rejoindre', style: TextStyle(fontSize: 13)),
      ),
    );
  }

  // --- Classement ---
  static void _showLeaderboard(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Classement Communautaire'),
        content: ListView(
          shrinkWrap: true,
          children: [
            _buildLeaderboardItem(1, 'Fitness Squad', '1200 pts', Icons.emoji_events, Colors.amber),
            _buildLeaderboardItem(2, 'Running Club', '1150 pts', Icons.emoji_events, SportEnergyColors.textSecondary),
            _buildLeaderboardItem(3, 'Yoga Team', '980 pts', Icons.emoji_events, Colors.orange),
            _buildLeaderboardItem(4, 'Nutrition Crew', '850 pts', Icons.trending_up, Colors.green),
            _buildLeaderboardItem(5, 'Cardio Lovers', '720 pts', Icons.trending_up, Colors.blue),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  static Widget _buildLeaderboardItem(
      int rank, String name, String points, IconData icon, Color color) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.1),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text('$rank. $name'),
      trailing: Text(points,
          style: const TextStyle(fontWeight: FontWeight.bold, color: SportEnergyColors.lime)),
    );
  }

  // --- Détail équipe ---
  static void _showTeamDetail(BuildContext context, String teamName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(teamName),
        content: const Text('Détails et infos sur cette équipe à venir...'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  // --- Recherche ---
  static void _showSearchDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rechercher dans la communauté'),
        content: TextField(
          decoration: InputDecoration(
            hintText: 'Rechercher équipes, coachs...',
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: SportEnergyColors.lime,
              foregroundColor: SportEnergyColors.onLime,
            ),
            child: const Text('Rechercher'),
          ),
        ],
      ),
    );
  }
}

class _CommunityStat extends StatelessWidget {
  final String number;
  final String label;

  const _CommunityStat({required this.number, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(number,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: SportEnergyColors.lime)),
        Text(label, style: const TextStyle(fontSize: 12, color: SportEnergyColors.textSecondary)),
      ],
    );
  }
}