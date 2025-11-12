import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/coach_program_provider.dart';
import '../../providers/coach_team_provider.dart';
import '../../services/coach_service.dart';
import '../../models/training_program.dart';
import '../../models/utilisateur.dart';

class AssignProgramPage extends StatelessWidget {
  final TrainingProgram program;
  const AssignProgramPage({Key? key, required this.program}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final programProvider = Provider.of<CoachProgramProvider>(context, listen: false);
    return ChangeNotifierProvider<CoachTeamProvider>(
      create: (_) => CoachTeamProvider()..loadAthletes(),
      child: Consumer<CoachTeamProvider>(
        builder: (context, teamProvider, _) {
          if (teamProvider.isLoading) {
            return Scaffold(
              appBar: AppBar(title: Text('Assign "${program.name}"')),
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
                  appBar: AppBar(title: Text('Assign "${program.name}"')),
                  body: const Center(child: CircularProgressIndicator()),
                );
              }
              final assignedIds = assignedSnap.data!.map((a) => a.idUtilisateur).toSet();

              return Scaffold(
                appBar: AppBar(title: Text('Assign "${program.name}"')),
                body: ListView(
                  padding: const EdgeInsets.all(16),
                  children: athletes.map((Utilisateur athlete) {
                    final already = assignedIds.contains(athlete.idUtilisateur);
                    final selected = teamProvider.selectedAthletes.contains(athlete.idUtilisateur);
                    return CheckboxListTile(
                      title: Text('${athlete.nom} ${athlete.prenom}'),
                      subtitle: already ? const Text('Already assigned') : null,
                      value: already ? true : selected,
                      onChanged: already ? null : (_) => teamProvider.toggleSelection(athlete.idUtilisateur),
                      controlAffinity: ListTileControlAffinity.leading,
                    );
                  }).toList(),
                ),
                bottomNavigationBar: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton(
                      onPressed: () async {
                        final toAssign = teamProvider.selectedAthletes.where((id) => !assignedIds.contains(id));
                        int successCount = 0;
                        for (var athleteId in toAssign) {
                          final ok = await programProvider.assignProgram(program.id, athleteId);
                          if (ok) successCount++;
                        }
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(successCount > 0 ? 'Assigned $successCount athlete(s)' : 'No assignments made')),
                        );
                      },
                      child: const Text('Assign Program'),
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