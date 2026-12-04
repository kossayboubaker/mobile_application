import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/coach_program_provider.dart';
import '../../routes/app_routes.dart';
import '../../theme/sport_energy_colors.dart';

class CoachProgramsPage extends StatelessWidget {
  static const routeName = AppRoutes.coachPrograms;

  const CoachProgramsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CoachProgramProvider()..loadPrograms(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mes Programmes'),
        ),
        body: Consumer<CoachProgramProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (provider.programs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.fitness_center, size: 56, color: SportEnergyColors.textSecondary),
                    const SizedBox(height: 12),
                    Text(
                      'Aucun programme créé pour le moment.',
                      style: TextStyle(fontSize: 15, color: SportEnergyColors.textSecondary),
                    ),
                  ],
                ),
              );
            }
            return ListView.builder(
              itemCount: provider.programs.length,
              itemBuilder: (ctx, i) {
                final program = provider.programs[i];
                return Card(
                  margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    title: Text(program.name),
                    subtitle: Text('Goal: ${program.goal}'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) async {
                        switch (action) {
                          case 'assign':
                            Navigator.pushNamed(
                              context,
                              AppRoutes.assignProgram,
                              arguments: program,
                            );
                            break;
                          case 'edit':
                            await Navigator.pushNamed(
                              context,
                              AppRoutes.createProgram,
                              arguments: program,
                            );
                            if (context.mounted) {
                              await provider.loadPrograms();
                            }
                            break;
                          case 'duplicate':
                            await provider.duplicateProgram(program);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Programme "${program.name}" dupliqué')),
                              );
                            }
                            break;
                          case 'delete':
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (dlgCtx) => AlertDialog(
                                title: const Text('Supprimer le programme'),
                                content: Text('Supprimer "${program.name}" ?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(dlgCtx, false),
                                    child: const Text('Annuler'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(dlgCtx, true),
                                    child: const Text(
                                      'Supprimer',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              await provider.deleteProgram(program.id);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Programme supprimé')),
                                );
                              }
                            }
                            break;
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'assign', child: Text('Assigner')),
                        const PopupMenuItem(value: 'edit', child: Text('Modifier')),
                        const PopupMenuItem(value: 'duplicate', child: Text('Dupliquer')),
                        const PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => Navigator.pushNamed(context, AppRoutes.createProgram),
          backgroundColor: SportEnergyColors.lime,
          foregroundColor: SportEnergyColors.onLime,
          tooltip: 'Nouveau programme',
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}