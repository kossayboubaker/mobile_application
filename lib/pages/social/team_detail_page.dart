import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class TeamDetailPage extends StatelessWidget {
  const TeamDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Détails de l\'Équipe'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
      ),
      body: Column(
        children: [
          // En-tête de l'équipe
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [SportEnergyColors.lime, SportEnergyColors.limeMuted],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 40,
                  backgroundColor: SportEnergyColors.surface,
                  child: Icon(
                    Icons.people,
                    size: 50,
                    color: SportEnergyColors.lime,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Fitness Squad',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: SportEnergyColors.onLime,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '12 membres • Créée le 15 Jan 2024',
                  style: TextStyle(
                    color: SportEnergyColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildTeamStat('12', 'Membres'),
                    _buildTeamStat('5', 'Défis'),
                    _buildTeamStat('1', 'Trophée'),
                  ],
                ),
              ],
            ),
          ),

          // Contenu
          Expanded(
            child: DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  const TabBar(
                    labelColor: SportEnergyColors.lime,
                    unselectedLabelColor: SportEnergyColors.textSecondary,
                    tabs: [
                      Tab(text: 'Membres'),
                      Tab(text: 'Activité'),
                      Tab(text: 'Défis'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        // Tab Membres
                        ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: 12,
                          itemBuilder: (context, index) {
                            return ListTile(
                              leading: const CircleAvatar(
                                backgroundImage: NetworkImage(
                                    'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?ixlib=rb-4.0.3&ixid=MnwxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8&auto=format&fit=crop&w=500&q=80'),
                              ),
                              title: Text('Membre ${index + 1}'),
                              subtitle: const Text('12 séances cette semaine'),
                              trailing: index == 0
                                  ? Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: SportEnergyColors.lime,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Admin',
                                  style: TextStyle(
                                    color: SportEnergyColors.onLime,
                                    fontSize: 12,
                                  ),
                                ),
                              )
                                  : null,
                            );
                          },
                        ),

                        // Tab Activité
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Activité Récente',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 16),
                              // Ici vous ajouteriez la liste des activités
                              Text('Aucune activité récente'),
                            ],
                          ),
                        ),

                        // Tab Défis
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Défis en Cours',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 16),
                              // Ici vous ajouteriez la liste des défis
                              Text('Aucun défi en cours'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamStat(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: SportEnergyColors.textPrimary,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: SportEnergyColors.textSecondary,
          ),
        ),
      ],
    );
  }
}