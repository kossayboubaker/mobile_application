import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/coach_program_provider.dart';
import '../../providers/coach_team_provider.dart';
import '../../services/coach_service.dart';
import '../../models/training_program.dart';
import '../../models/utilisateur.dart';
import '../../theme/sport_energy_colors.dart';

class AssignProgramPage extends StatelessWidget {
  final TrainingProgram program;
  const AssignProgramPage({super.key, required this.program});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CoachTeamProvider>(
      create: (_) => CoachTeamProvider()..loadAthletes(),
      child: Consumer<CoachTeamProvider>(
        builder: (context, teamProvider, _) {
          if (teamProvider.isLoading) {
            return Scaffold(
              backgroundColor: SportEnergyColors.background,
              appBar: AppBar(
                title: Text('Assigner "${program.name}"'),
              ),
              body: const Center(child: CircularProgressIndicator()),
            );
          }
          final athletes = teamProvider.athletes;
          final programProvider = Provider.of<CoachProgramProvider>(context, listen: false);

          return FutureBuilder<List<Utilisateur>>(
            future: CoachService().getAssignedAthletesForProgram(program.id),
            builder: (context, assignedSnap) {
              if (!assignedSnap.hasData) {
                return Scaffold(
                  backgroundColor: SportEnergyColors.background,
                  appBar: AppBar(
                    title: Text('Assigner "${program.name}"'),
                  ),
                  body: const Center(child: CircularProgressIndicator()),
                );
              }
              final assignedIds = assignedSnap.data!.map((a) => a.idUtilisateur).toSet();

              return Scaffold(
                backgroundColor: SportEnergyColors.background,
                appBar: AppBar(
                  title: Text('Assigner "${program.name}"'),
                ),
                body: ListView(
                  padding: const EdgeInsets.all(16),
                  children: athletes.map((Utilisateur athlete) {
                    final already = assignedIds.contains(athlete.idUtilisateur);
                    final selected = teamProvider.selectedAthletes.contains(athlete.idUtilisateur);
                    return CheckboxListTile(
                      title: Text('${athlete.nom} ${athlete.prenom}'),
                      subtitle: already ? const Text('Déjà assigné') : null,
                      value: already ? true : selected,
                      onChanged: already ? null : (_) => teamProvider.toggleSelection(athlete.idUtilisateur),
                      controlAffinity: ListTileControlAffinity.leading,
                    );
                  }).toList(),
                ),
                bottomNavigationBar: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SportEnergyColors.lime,
                        foregroundColor: SportEnergyColors.onLime,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () async {
                        final toAssign = teamProvider.selectedAthletes.where((id) => !assignedIds.contains(id));
                        int successCount = 0;
                        for (var athleteId in toAssign) {
                          final ok = await programProvider.assignProgram(program.id, athleteId);
                          if (ok) successCount++;
                        }
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(successCount > 0 ? '$successCount athlète(s) assigné(s)' : 'Aucune assignation effectuée')),
                        );
                      },
                      child: const Text('Assigner le programme'),
                    ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}