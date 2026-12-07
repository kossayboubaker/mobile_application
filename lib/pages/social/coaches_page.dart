import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/pages/social/coach_detail_page.dart';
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
  String _selectedSpecialty = 'Tous';
  final List<Coach> _coaches = [
    Coach(
      id: '1',
      name: 'Marc Dubois',
      specialty: 'Musculation',
      level: 'Débutant',
      experience: 5,
      rating: 4.8,
      price: 50,
      imageUrl: 'https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?ixlib=rb-4.0.3&auto=format&fit=crop&w=500&q=80',
      description: 'Spécialiste en transformation corporelle',
      certifications: ['NASM', 'CrossFit L2'],
    ),
    Coach(
      id: '2',
      name: 'Sophie Martin',
      specialty: 'Yoga',
      level: 'Intermédiaire',
      experience: 8,
      rating: 4.9,
      price: 60,
      imageUrl: 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?ixlib=rb-4.0.3&auto=format&fit=crop&w=500&q=80',
      description: 'Prof de yoga certifiée, approche holistique',
      certifications: ['RYT-500', 'Yoga Thérapie'],
    ),
    Coach(
      id: '3',
      name: 'Thomas Leroy',
      specialty: 'Cardio',
      level: 'Avancé',
      experience: 12,
      rating: 4.7,
      price: 70,
      imageUrl: 'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?ixlib=rb-4.0.3&auto=format&fit=crop&w=500&q=80',
      description: 'Coach marathon et entraînement fonctionnel',
      certifications: ['UESCA', 'TRX'],
    ),
    Coach(
      id: '4',
      name: 'Laura Petit',
      specialty: 'Perte de poids',
      level: 'Débutant',
      experience: 4,
      rating: 4.6,
      price: 45,
      imageUrl: 'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?ixlib=rb-4.0.3&auto=format&fit=crop&w=500&q=80',
      description: 'Spécialiste en rééquilibrage alimentaire et sportif',
      certifications: ['ISSA', 'Nutrition Sportive'],
    ),
  ];

  List<Coach> get _filteredCoaches {
    return _coaches.where((coach) {
      final levelMatch = _selectedLevel == 'Tous' || coach.level == _selectedLevel;
      final specialtyMatch = _selectedSpecialty == 'Tous' || coach.specialty == _selectedSpecialty;
      return levelMatch && specialtyMatch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Nos Entraîneurs'),
      ),
      body: Column(
        children: [
          // Filtres Obsidian Pills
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
                const SizedBox(height: 10),
                const Text('Spécialité', style: SportEnergyTextStyles.label),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      'Tous',
                      'Musculation',
                      'Yoga',
                      'Cardio',
                      'Perte de poids',
                    ].map((specialty) {
                      final selected = _selectedSpecialty == specialty;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(specialty),
                          selected: selected,
                          showCheckmark: false,
                          onSelected: (_) =>
                              setState(() => _selectedSpecialty = specialty),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          // Liste des entraîneurs
          Expanded(
            child: _filteredCoaches.isEmpty
                ? const EmptyState(
                    icon: Icons.person_search_rounded,
                    title: 'Aucun entraîneur trouvé',
                    subtitle: 'Essayez un autre filtre de niveau ou spécialité.',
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
    final levelColor = _getLevelColor(coach.level);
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
            imageUrl: coach.imageUrl,
            displayName: coach.name,
            radius: 34,
            accentColor: levelColor,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  coach.name,
                  style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 3),
                Text(
                  coach.specialty,
                  style: SportEnergyTextStyles.bodyMuted,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    StatusBadge(label: coach.level, color: levelColor),
                    const SizedBox(width: 10),
                    const Icon(
                      Icons.work_outline_rounded,
                      size: 15,
                      color: SportEnergyColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${coach.experience} ans',
                      style: SportEnergyTextStyles.caption,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 17,
                          color: SportEnergyColors.warning,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          coach.rating.toString(),
                          style: SportEnergyTextStyles.label.copyWith(
                            color: SportEnergyColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${coach.price}€/h',
                      style: SportEnergyTextStyles.metricMedium.copyWith(
                        fontSize: 16,
                        color: SportEnergyColors.lime,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getLevelColor(String level) {
    switch (level) {
      case 'Débutant':
        return Colors.green;
      case 'Intermédiaire':
        return Colors.orange;
      case 'Avancé':
        return Colors.red;
      default:
        return SportEnergyColors.textSecondary;
    }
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