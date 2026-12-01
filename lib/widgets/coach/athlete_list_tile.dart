// lib/widgets/coach/athlete_list_tile.dart

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../models/utilisateur.dart';
import '../../providers/coach_team_provider.dart';

class AthleteListTile extends StatelessWidget {
  final Utilisateur athlete;

  const AthleteListTile({super.key, required this.athlete});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<CoachTeamProvider>();
    return ListTile(
      leading: CircleAvatar(
        backgroundImage: athlete.profileImage != null
            ? NetworkImage(athlete.profileImage!)
            : null,
        child: athlete.profileImage == null
            ? Text(athlete.prenom[0] + athlete.nom[0])
            : null,
      ),
      title: Text('${athlete.prenom} ${athlete.nom}'),
      subtitle: Text(athlete.email),
      trailing: IconButton(
        icon: const Icon(Icons.remove_circle, color: Colors.red),
        onPressed: () {
          provider.removeAthlete(athlete.idUtilisateur);
        },
      ),
    );
  }
}