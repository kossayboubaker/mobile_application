import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/pages/social/nutritionist_detail_page.dart';
import '../../theme/sport_energy_colors.dart';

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
      appBar: AppBar(
        title: const Text('Spécialistes Nutrition'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
      ),
      body: Column(
        children: [
          // Filtre
          Container(
            padding: const EdgeInsets.all(16),
            color: SportEnergyColors.surface,
            child: Row(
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
                    items: ['Tous', 'Nutrition Sportive', 'Végétarisme', 'Perte de poids', 'Performance']
                        .map((specialty) => DropdownMenuItem(
                      value: specialty,
                      child: Text(specialty),
                    ))
                        .toList(),
                  ),
                ),
              ],
            ),
          ),

          // Liste des nutritionnistes
          Expanded(
            child: ListView.builder(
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
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => NutritionistDetailPage(nutritionist: nutritionist),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photo
              CircleAvatar(
                radius: 40,
                backgroundImage: NetworkImage(nutritionist.imageUrl),
              ),
              const SizedBox(width: 16),
              // Informations
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nutritionist.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      nutritionist.specialty,
                      style: TextStyle(
                        color: SportEnergyColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Expérience
                    Row(
                      children: [
                        Icon(Icons.work, size: 16, color: SportEnergyColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          '${nutritionist.experience} ans d\'expérience',
                          style: TextStyle(fontSize: 12, color: SportEnergyColors.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Langues
                    Wrap(
                      spacing: 8,
                      children: nutritionist.languages.map((language) {
                        return Chip(
                          label: Text(language),
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          labelStyle: const TextStyle(fontSize: 10),
                        );
                      }).toList(),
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
                              nutritionist.rating.toString(),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        Text(
                          '${nutritionist.price}€/consultation',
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