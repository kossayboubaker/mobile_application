import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/coach_program_provider.dart';
import '../../routes/app_routes.dart';

class CoachProgramsPage extends StatelessWidget {
  static const routeName = AppRoutes.coachPrograms;

  const CoachProgramsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CoachProgramProvider()..loadPrograms(),
      child: Scaffold(
        appBar: AppBar(title: Text('My Training Programs')),
        body: Consumer<CoachProgramProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading) {
              return Center(child: CircularProgressIndicator());
            }
            if (provider.programs.isEmpty) {
              return Center(child: Text('No programs created yet.'));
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
                      onSelected: (action) {
                        switch (action) {
                          case 'assign':
                            Navigator.pushNamed(
                              context,
                              AppRoutes.assignProgram,
                              arguments: program,
                            );
                            break;
                          case 'edit':
                            Navigator.pushNamed(
                              context,
                              AppRoutes.createProgram,
                              arguments: program,
                            );
                            break;
                          case 'duplicate':
                            // TODO: Implement duplication logic
                            break;
                          case 'delete':
                            // TODO: Implement deletion
                            break;
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(value: 'assign', child: Text('Assign')),
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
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
          tooltip: 'New Program',
          child: Icon(Icons.add),
        ),
      ),
    );
  }
}