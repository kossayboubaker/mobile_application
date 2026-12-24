import 'package:material_ui/material_ui.dart';
import '../../services/database_helper.dart';
import '../../models/utilisateur.dart';
import '../../services/nutrition_service.dart';
import '../../services/user_directory_repository.dart';
import '../../theme/sport_energy_colors.dart';

class NutritionistAthletesPage extends StatefulWidget {
  const NutritionistAthletesPage({super.key});

  @override
  State<NutritionistAthletesPage> createState() => _NutritionistAthletesPageState();
}

class _NutritionistAthletesPageState extends State<NutritionistAthletesPage> {
  final DatabaseHelper _db = DatabaseHelper();
  final NutritionService _nutritionService = NutritionService();
  List<Utilisateur> athletes = [];
  bool isLoading = true;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    _nutritionService.init().then((_) => _loadAthletes());
  }

  Future<void> _loadAthletes() async {
    setState(() => isLoading = true);
    List<Utilisateur> users;
    try {
      users = await const UserDirectoryRepository().fetchByRole('Athlete');
    } catch (_) {
      try {
        users = await _db.getAllUsers();
      } catch (_) {
        users = const [];
      }
    }
    final onlyAthletes = users
        .where((u) => u.role.toLowerCase().contains('athlete'))
        .toList();
    if (!mounted) return;
    setState(() {
      athletes = onlyAthletes;
      isLoading = false;
    });
  }

  double? _calculateIMC(Utilisateur athlete) {
    if (athlete.weight == null || athlete.height == null || athlete.height! <= 0) return null;
    return athlete.weight! / ((athlete.height! / 100) * (athlete.height! / 100));
  }

  Color _getIMCColor(double? imc) {
    if (imc == null) return SportEnergyColors.textSecondary;
    if (imc < 18.5) return Colors.blue;
    if (imc < 25) return Colors.green;
    if (imc < 30) return Colors.orange;
    return Colors.red;
  }

  String _getIMCStatus(double? imc) {
    if (imc == null) return 'N/A';
    if (imc < 18.5) return 'Sous-poids';
    if (imc < 25) return 'Normal';
    if (imc < 30) return 'Surpoids';
    return 'Obésité';
  }

  Future<void> _showAssignDialog(String athleteId, String athleteName) async {
    final meals = await _nutritionService.getAllMeals();
    String? selectedMealId;
    if (!mounted) return;

    await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Assigner un plat à $athleteName', style: const TextStyle(fontWeight: FontWeight.bold, color: SportEnergyColors.limeMuted)),
          content: SizedBox(
            width: double.maxFinite,
            child: meals.isEmpty
                ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.no_meals, size: 48, color: SportEnergyColors.textSecondary),
                  const SizedBox(height: 12),
                  const Text('Aucun plat disponible'),
                ]))
                : RadioGroup<String>(
                    groupValue: selectedMealId,
                    onChanged: (v) => setDialogState(() => selectedMealId = v),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: meals.length,
                      itemBuilder: (ctx, idx) {
                        final m = meals[idx];
                        final isSelected = selectedMealId == m.id;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            border: Border.all(color: isSelected ? SportEnergyColors.limeMuted : SportEnergyColors.textSecondary, width: isSelected ? 2 : 1),
                            borderRadius: BorderRadius.circular(8),
                            color: isSelected ? SportEnergyColors.limeMuted.withValues(alpha: 0.1) : SportEnergyColors.onLime,
                          ),
                          child: InkWell(
                            onTap: () => setDialogState(() => selectedMealId = m.id),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Radio<String>(
                                    value: m.id,
                                    activeColor: SportEnergyColors.limeMuted,
                                  ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(m.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(4)),
                                            child: Text('${m.calories} kcal', style: const TextStyle(fontSize: 11, color: Colors.orange, fontWeight: FontWeight.bold)),
                                          ),
                                          const SizedBox(width: 6),
                                          Text('P: ${m.protein.toStringAsFixed(1)}g', style: const TextStyle(fontSize: 10, color: Colors.blue)),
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
                    },
                  ),
                ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            ElevatedButton(
              onPressed: selectedMealId != null ? () => Navigator.pop(ctx, true) : null,
              style: ElevatedButton.styleFrom(backgroundColor: SportEnergyColors.limeMuted),
              child: const Text('Assigner', style: TextStyle(color: SportEnergyColors.onLime)),
            ),
          ],
        ),
      ),
    ).then((ok) async {
      if (ok == true && selectedMealId != null) {
        await _nutritionService.assignMealToAthlete(mealId: selectedMealId!, athleteId: athleteId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Plat assigné avec succès'), backgroundColor: SportEnergyColors.limeMuted));
        }
      }
    });
  }

  List<Utilisateur> get filteredAthletes => athletes
      .where((a) =>
          a.prenom.toLowerCase().contains(searchQuery.toLowerCase()) ||
          a.nom.toLowerCase().contains(searchQuery.toLowerCase()))
      .toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(title: const Text('Liste des athlètes')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Search bar
            TextField(
              style: const TextStyle(color: SportEnergyColors.textPrimary),
              onChanged: (v) => setState(() => searchQuery = v),
              decoration: const InputDecoration(
                hintText: 'Rechercher un athlète...',
                prefixIcon: Icon(Icons.search, color: SportEnergyColors.lime),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(SportEnergyColors.limeMuted)))
                  : filteredAthletes.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.people_outline, size: 64, color: SportEnergyColors.textSecondary),
                              const SizedBox(height: 12),
                              Text('Aucun athlète trouvé', style: TextStyle(color: SportEnergyColors.textSecondary, fontSize: 16)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: filteredAthletes.length,
                          itemBuilder: (context, index) {
                            final a = filteredAthletes[index];
                            final imc = _calculateIMC(a);
                            final imcColor = _getIMCColor(imc);
                            final imcStatus = _getIMCStatus(imc);
                            return Card(
                              elevation: 2,
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              child: ListTile(
                                contentPadding: const EdgeInsets.all(12),
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: imcColor.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(Icons.person, color: imcColor, size: 24),
                                ),
                                title: Text('${a.prenom} ${a.nom}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: imcColor.withValues(alpha: 0.2),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'IMC: ${imc != null ? imc.toStringAsFixed(1) : "N/A"} ($imcStatus)',
                                            style: TextStyle(color: imcColor, fontWeight: FontWeight.bold, fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (a.height != null && a.weight != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text('${a.height?.toStringAsFixed(0)}cm • ${a.weight?.toStringAsFixed(1)}kg', style: const TextStyle(fontSize: 11, color: SportEnergyColors.textSecondary)),
                                      ),
                                  ],
                                ),
                                trailing: ElevatedButton.icon(
                                  onPressed: () => _showAssignDialog(a.idUtilisateur, '${a.prenom} ${a.nom}'),
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text('Assigner', style: TextStyle(fontSize: 12)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: SportEnergyColors.limeMuted,
                                    foregroundColor: SportEnergyColors.onLime,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}