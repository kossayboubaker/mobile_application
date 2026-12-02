// lib/pages/coach/coach_team_page.dart

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/coach_team_provider.dart';
import '../../widgets/coach/athlete_list_tile.dart';

class CoachTeamPage extends StatefulWidget {
  const CoachTeamPage({super.key});

  @override
  State<CoachTeamPage> createState() => _CoachTeamPageState();
}

class _CoachTeamPageState extends State<CoachTeamPage> {
  late CoachTeamProvider _provider;
  final TextEditingController _athleteIdController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _provider = context.read<CoachTeamProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _provider.loadAthletes();
    });
  }

  @override
  void dispose() {
    _athleteIdController.dispose();
    super.dispose();
  }

  void _showAddAthleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Athlete'),
        content: TextField(
          controller: _athleteIdController,
          decoration: const InputDecoration(
            labelText: 'Athlete ID',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _athleteIdController.clear();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final id = _athleteIdController.text.trim();
              if (id.isNotEmpty) {
                _provider.addAthlete(id);
              }
              Navigator.of(context).pop();
              _athleteIdController.clear();
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _provider,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mon Équipe'),
        ),
        body: Consumer<CoachTeamProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (provider.error != null) {
              return Center(child: Text(provider.error!));
            }
            if (provider.athletes.isEmpty) {
              return const Center(child: Text('Aucun athlète assigné'));
            }
            return ListView.builder(
              itemCount: provider.athletes.length,
              itemBuilder: (context, index) {
                final athlete = provider.athletes[index];
                return AthleteListTile(athlete: athlete);
              },
            );
          },
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _showAddAthleteDialog,
          child: const Icon(Icons.person_add),
        ),
      ),
    );
  }
}