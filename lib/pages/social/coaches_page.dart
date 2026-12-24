import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/pages/social/coach_detail_page.dart';
import '../../models/utilisateur.dart';
import '../../services/database_helper.dart';
import '../../services/user_directory_repository.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';

class CoachesPage extends StatefulWidget {
  const CoachesPage({super.key});

  @override
  State<CoachesPage> createState() => _CoachesPageState();
}

class _CoachesPageState extends State<CoachesPage> {
  String _selectedLevel = 'Tous';
  final String _selectedSpecialty = 'Tous';
  List<Coach> _coaches = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCoaches();
  }

  Future<void> _loadCoaches() async {
    if (mounted) setState(() => _loading = true);
    List<Utilisateur> users;
    try {
      users = await const UserDirectoryRepository().fetchByRole('Coach');
    } catch (_) {
      try {
        users = await DatabaseHelper().getAllUsers();
      } catch (_) {
        users = const [];
      }
    }
    final coaches = users
        .where((u) => u.role == 'Coach' || u.role.toLowerCase().contains('coach'))
        .map(
          (u) => Coach(
            id: u.idUtilisateur,
            name: '${u.prenom} ${u.nom}',
            specialty: 'Entraînement',
            level: 'Intermédiaire',
            experience: 0,
            rating: 0,
            price: 0,
            imageUrl: u.profileImage ?? '',
            description: u.bio ?? '',
            certifications: const [],
          ),
        )
        .toList();
    if (mounted) {
      setState(() {
        _coaches = coaches;
        _loading = false;
      });
    }
  }

  List<Coach> get _filteredCoaches {
    return _coaches.where((coach) {
      final levelMatch =
          _selectedLevel == 'Tous' || coach.level == _selectedLevel;
      final specialtyMatch =
          _selectedSpecialty == 'Tous' || coach.specialty == _selectedSpecialty;
      return levelMatch && specialtyMatch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(title: const Text('Nos Entraîneurs')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Filter bar
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  decoration: const BoxDecoration(
                    color: SportEnergyColors.backgroundSecondary,
                    border: Border(
                      bottom: BorderSide(color: SportEnergyColors.outline),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Niveau', style: SportEnergyTextStyles.label),
                      const SizedBox(height: 6),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: ['Tous', 'Débutant', 'Intermédiaire', 'Avancé']
                              .map((level) {
                            final selected = _selectedLevel == level;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(level),
                                selected: selected,
                                showCheckmark: false,
                                onSelected: (_) =>
                                    setState(() => _selectedLevel = level),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),

                // List
                Expanded(
                  child: _filteredCoaches.isEmpty
                      ? const EmptyState(
                          icon: Icons.person_search_rounded,
                          title: 'Aucun profil disponible',
                          subtitle:
                              'Aucun entraîneur enregistré dans la base de données.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _filteredCoaches.length,
                          itemBuilder: (context, index) {
                            final coach = _filteredCoaches[index];
                            return _buildCoachCard(coach, context);
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildCoachCard(Coach coach, BuildContext context) {
    return SportEnergyCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CoachDetailPage(coach: coach),
          ),
        );
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SportAvatar(
            imageUrl: coach.imageUrl.isNotEmpty ? coach.imageUrl : null,
            displayName: coach.name,
            radius: 34,
            accentColor: SportEnergyColors.lime,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  coach.name,
                  style:
                      SportEnergyTextStyles.cardTitle.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 3),
                Text(
                  coach.specialty,
                  style: SportEnergyTextStyles.bodyMuted,
                ),
                const SizedBox(height: 10),
                StatusBadge(
                  label: 'Coach',
                  color: SportEnergyColors.lime,
                ),
                if (coach.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    coach.description,
                    style: SportEnergyTextStyles.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class Coach {
  final String id;
  final String name;
  final String specialty;
  final String level;
  final int experience;
  final double rating;
  final int price;
  final String imageUrl;
  final String description;
  final List<String> certifications;

  Coach({
    required this.id,
    required this.name,
    required this.specialty,
    required this.level,
    required this.experience,
    required this.rating,
    required this.price,
    required this.imageUrl,
    required this.description,
    required this.certifications,
  });
}
