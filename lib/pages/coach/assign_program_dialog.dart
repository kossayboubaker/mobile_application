import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/coach_program_provider.dart';
import '../../providers/coach_team_provider.dart';
import '../../services/coach_service.dart';
import '../../models/utilisateur.dart';

class AssignProgramDialog extends StatelessWidget {
  final String programId;
  final String programName;
  const AssignProgramDialog({
    super.key,
    required this.programId,
    required this.programName,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CoachTeamProvider>(
      create: (_) => CoachTeamProvider()..loadAthletes(),
      child: Consumer<CoachTeamProvider>(
        builder: (context, teamProvider, _) {
          if (teamProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final athletes = teamProvider.athletes;
          final programProvider = Provider.of<CoachProgramProvider>(context, listen: false);

          // Load already assigned athletes for this program
          return FutureBuilder<List<Utilisateur>>(
            future: CoachService().getAssignedAthletesForProgram(programId),
            builder: (context, assignedSnap) {
              if (!assignedSnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final assignedIds = assignedSnap.data!.map((a) => a.idUtilisateur).toSet();

              return AlertDialog(
                title: Text('Assign "$programName"'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(labelText: 'Select Athlete'),
                        initialValue: teamProvider.selectedAthleteId,
                        items: athletes.map((Utilisateur athlete) {
                          final already = assignedIds.contains(athlete.idUtilisateur);
                          return DropdownMenuItem<String>(
                            value: athlete.idUtilisateur,
                            enabled: !already,
                            child: Text(
                              '${athlete.nom} ${athlete.prenom}${already ? ' (assigned)' : ''}',
                              style: TextStyle(color: already ? Colors.grey : null),
                            ),
                          );
                        }).toList(),
                        onChanged: (athleteId) {
                          if (athleteId != null) {
                            // Prevent selecting already assigned athlete
                            if (assignedIds.contains(athleteId)) return;
                            teamProvider.selectAthlete(athleteId);
                          }
                        },
                      ),
                      if (teamProvider.selectedAthlete != null)
                        Text(
                          'Selected: ${teamProvider.selectedAthlete!.nom} ${teamProvider.selectedAthlete!.prenom}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      final athleteId = teamProvider.selectedAthleteId;
                      if (athleteId == null) return;
                      if (assignedIds.contains(athleteId)) {
                        // already assigned, nothing to do
                        Navigator.of(context).pop();
                        return;
                      }
                      final success = await programProvider.assignProgram(programId, athleteId);
                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(success ? 'Assigned successfully' : 'Assignment failed')),
                      );
                    },
                    child: const Text('Assign'),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}