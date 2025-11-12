import 'package:flutter/material.dart';
import '../../models/training_program.dart';
import '../../services/coach_service.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common/loading_indicator.dart';

class AdminProgramManagementPage extends StatefulWidget {
  const AdminProgramManagementPage({Key? key}) : super(key: key);

  @override
  State<AdminProgramManagementPage> createState() =>
      _AdminProgramManagementPageState();
}

class _AdminProgramManagementPageState
    extends State<AdminProgramManagementPage> {
  final CoachService _service = CoachService();
  late Future<List<TrainingProgram>> _programsFuture;

  @override
  void initState() {
    super.initState();
    // TODO: Replace with AdminService.getAllPrograms()
    _programsFuture = _service.getMyPrograms();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Programmes d'Entraînement"),
        backgroundColor: const Color(0xFF2E7D32),
      ),
      body: FutureBuilder<List<TrainingProgram>>(
        future: _programsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingIndicator();
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Erreur : ${snapshot.error}'),
            );
          }
          final programs = snapshot.data ?? [];
          return ListView.builder(
            itemCount: programs.length,
            itemBuilder: (context, index) {
              final program = programs[index];
              return ListTile(
                title: Text(program.name),
                subtitle: Text(program.goal),
                trailing: IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.createProgram,
                    arguments: program,
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF2E7D32),
        onPressed: () =>
            Navigator.pushNamed(context, AppRoutes.createProgram),
        child: const Icon(Icons.add),
      ),
    );
  }
}