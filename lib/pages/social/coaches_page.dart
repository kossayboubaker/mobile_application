import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/pages/social/coach_detail_page.dart';
import '../../theme/sport_energy_colors.dart';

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
      appBar: AppBar(
        title: const Text('Nos Entraîneurs'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
      ),
      body: Column(
        children: [
          // Filtres
          Container(
            padding: const EdgeInsets.all(16),
            color: SportEnergyColors.surface,
            child: Column(
              children: [
                // Filtre par niveau
                Row(
                  children: [
                    const Text('Niveau: ', style: TextStyle(fontWeight: FontWeight.bold)),
                    Expanded(
                      child: DropdownButton<String>(
                        value: _selectedLevel,
                        onChanged: (value) {
                          setState(() {
                            _selectedLevel = value!;
                          });
                        },
                        items: ['Tous', 'Débutant', 'Intermédiaire', 'Avancé']
                            .map((level) => DropdownMenuItem(
                          value: level,
                          child: Text(level),
                        ))
                            .toList(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Filtre par spécialité
                Row(
                  children: [
                    const Text('Spécialité: ', style: TextStyle(fontWeight: FontWeight.bold)),
                    Expanded(
                      child: DropdownButton<String>(
                        value: _selectedSpecialty,
                        onChanged: (value) {
                          setState(() {
                            _selectedSpecialty = value!;
                          });
                        },
                        items: ['Tous', 'Musculation', 'Yoga', 'Cardio', 'Perte de poids']
                            .map((specialty) => DropdownMenuItem(
                          value: specialty,
                          child: Text(specialty),
                        ))
                            .toList(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Liste des entraîneurs
          Expanded(
            child: ListView.builder(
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
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CoachDetailPage(coach: coach),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photo du coach
              CircleAvatar(
                radius: 40,
                backgroundImage: NetworkImage(coach.imageUrl),
              ),
              const SizedBox(width: 16),
              // Informations
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      coach.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      coach.specialty,
                      style: TextStyle(
                        color: SportEnergyColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        // Niveau
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getLevelColor(coach.level),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            coach.level,
                            style: const TextStyle(
                              color: SportEnergyColors.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Expérience
                        Icon(Icons.work, size: 16, color: SportEnergyColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          '${coach.experience} ans',
                          style: TextStyle(fontSize: 12, color: SportEnergyColors.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Rating et prix
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.star, size: 16, color: Colors.amber),
                            const SizedBox(width: 4),
                            Text(
                              coach.rating.toString(),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        Text(
                          '${coach.price}€/h',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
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
        ),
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