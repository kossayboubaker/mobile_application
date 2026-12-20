import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/pages/social/nutritionist_detail_page.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';

class NutritionistsPage extends StatefulWidget {
  const NutritionistsPage({super.key});

  @override
  State<NutritionistsPage> createState() => _NutritionistsPageState();
}

class _NutritionistsPageState extends State<NutritionistsPage> {
  String _selectedSpecialty = 'Tous';
  final List<Nutritionist> _nutritionists = [
    Nutritionist(
      id: '1',
      name: 'Dr. Marie Laurent',
      specialty: 'Nutrition Sportive',
      experience: 10,
      rating: 4.9,
      price: 80,
      imageUrl: 'https://images.unsplash.com/photo-1559839734-2b71ea197ec2?ixlib=rb-4.0.3&auto=format&fit=crop&w=500&q=80',
      description: 'Diététicienne spécialisée en nutrition du sportif',
      certifications: ['Diététicienne DE', 'Nutrition Sportive'],
      languages: ['Français', 'Anglais'],
    ),
    Nutritionist(
      id: '2',
      name: 'Pierre Moreau',
      specialty: 'Végétarisme',
      experience: 7,
      rating: 4.7,
      price: 65,
      imageUrl: 'https://images.unsplash.com/photo-1612349317150-e413f6a5b16d?ixlib=rb-4.0.3&auto=format&fit=crop&w=500&q=80',
      description: 'Expert en alimentation végétale et sport',
      certifications: ['Nutritionniste', 'Vegan Nutrition'],
      languages: ['Français'],
    ),
    Nutritionist(
      id: '3',
      name: 'Dr. Sarah Cohen',
      specialty: 'Perte de poids',
      experience: 12,
      rating: 4.8,
      price: 75,
      imageUrl: 'https://images.unsplash.com/photo-1594824947933-d0501ba2fe65?ixlib=rb-4.0.3&auto=format&fit=crop&w=500&q=80',
      description: 'Médecin nutritionniste, approche médicale',
      certifications: ['Médecin Nutritionniste', 'DNM'],
      languages: ['Français', 'Espagnol'],
    ),
    Nutritionist(
      id: '4',
      name: 'Alexandre Bernard',
      specialty: 'Performance',
      experience: 6,
      rating: 4.6,
      price: 60,
      imageUrl: 'https://images.unsplash.com/photo-1582750433449-648ed127bb54?ixlib=rb-4.0.3&auto=format&fit=crop&w=500&q=80',
      description: 'Coach en nutrition pour athlètes',
      certifications: ['Nutrition Sportive', 'ISSN'],
      languages: ['Français', 'Anglais'],
    ),
  ];

  List<Nutritionist> get _filteredNutritionists {
    if (_selectedSpecialty == 'Tous') return _nutritionists;
    return _nutritionists.where((nutri) => nutri.specialty == _selectedSpecialty).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Spécialistes Nutrition'),
      ),
      body: Column(
        children: [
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
                const Text('Spécialité', style: SportEnergyTextStyles.label),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      'Tous',
                      'Nutrition Sportive',
                      'Végétarisme',
                      'Perte de poids',
                      'Performance',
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

          Expanded(
            child: _filteredNutritionists.isEmpty
                ? const EmptyState(
                    icon: Icons.eco_outlined,
                    title: 'Aucun nutritionniste trouvé',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredNutritionists.length,
                    itemBuilder: (context, index) {
                      final nutritionist = _filteredNutritionists[index];
                      return _buildNutritionistCard(nutritionist, context);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionistCard(Nutritionist nutritionist, BuildContext context) {
    return SportEnergyCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => NutritionistDetailPage(nutritionist: nutritionist),
          ),
        );
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SportAvatar(
            imageUrl: nutritionist.imageUrl,
            displayName: nutritionist.name,
            radius: 34,
            accentColor: SportEnergyColors.emerald,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nutritionist.name,
                  style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 3),
                Text(
                  nutritionist.specialty,
                  style: SportEnergyTextStyles.bodyMuted,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.work_outline_rounded,
                      size: 15,
                      color: SportEnergyColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${nutritionist.experience} ans d\'expérience',
                      style: SportEnergyTextStyles.caption,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: nutritionist.languages
                      .map((language) => StatusBadge(
                            label: language,
                            color: SportEnergyColors.emerald,
                          ))
                      .toList(),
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
                          nutritionist.rating.toString(),
                          style: SportEnergyTextStyles.label.copyWith(
                            color: SportEnergyColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${nutritionist.price}€/consultation',
                      style: SportEnergyTextStyles.metricMedium.copyWith(
                        fontSize: 15,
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
}

class Nutritionist {
  final String id;
  final String name;
  final String specialty;
  final int experience;
  final double rating;
  final int price;
  final String imageUrl;
  final String description;
  final List<String> certifications;
  final List<String> languages;

  Nutritionist({
    required this.id,
    required this.name,
    required this.specialty,
    required this.experience,
    required this.rating,
    required this.price,
    required this.imageUrl,
    required this.description,
    required this.certifications,
    required this.languages,
  });
}