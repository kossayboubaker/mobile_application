import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/pages/social/nutritionist_detail_page.dart';
import '../../models/utilisateur.dart';
import '../../services/database_helper.dart';
import '../../services/user_directory_repository.dart';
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
  List<Nutritionist> _nutritionists = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadNutritionists();
  }

  Future<void> _loadNutritionists() async {
    List<Utilisateur> users;
    try {
      users =
          await const UserDirectoryRepository().fetchByRole('Nutritionniste');
    } catch (_) {
      try {
        users = await DatabaseHelper().getAllUsers();
      } catch (_) {
        users = const [];
      }
    }
    final list = users
        .where((u) =>
            u.role == 'Nutritionniste' ||
            u.role.toLowerCase().contains('nutrition'))
        .map(
          (u) => Nutritionist(
            id: u.idUtilisateur,
            name: '${u.prenom} ${u.nom}',
            specialty: 'Nutrition',
            experience: 0,
            rating: 0,
            price: 0,
            imageUrl: u.profileImage ?? '',
            description: u.bio ?? '',
            certifications: const [],
            languages: const [],
          ),
        )
        .toList();
    if (mounted) {
      setState(() {
        _nutritionists = list;
        _loading = false;
      });
    }
  }

  List<Nutritionist> get _filteredNutritionists {
    if (_selectedSpecialty == 'Tous') return _nutritionists;
    return _nutritionists
        .where((n) => n.specialty == _selectedSpecialty)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(title: const Text('Spécialistes Nutrition')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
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
                      const Text(
                        'Spécialité',
                        style: SportEnergyTextStyles.label,
                      ),
                      const SizedBox(height: 6),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: ['Tous', 'Nutrition', 'Performance']
                              .map((specialty) {
                            final selected = _selectedSpecialty == specialty;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(specialty),
                                selected: selected,
                                showCheckmark: false,
                                onSelected: (_) => setState(
                                  () => _selectedSpecialty = specialty,
                                ),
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
                          title: 'Aucun profil disponible',
                          subtitle:
                              'Aucun nutritionniste enregistré dans la base de données.',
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

  Widget _buildNutritionistCard(
      Nutritionist nutritionist, BuildContext context) {
    return SportEnergyCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                NutritionistDetailPage(nutritionist: nutritionist),
          ),
        );
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SportAvatar(
            imageUrl:
                nutritionist.imageUrl.isNotEmpty ? nutritionist.imageUrl : null,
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
                  style:
                      SportEnergyTextStyles.cardTitle.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 3),
                Text(
                  nutritionist.specialty,
                  style: SportEnergyTextStyles.bodyMuted,
                ),
                const SizedBox(height: 8),
                StatusBadge(
                  label: 'Nutritionniste',
                  color: SportEnergyColors.emerald,
                ),
                if (nutritionist.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    nutritionist.description,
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
