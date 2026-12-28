import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../models/workout.dart';
import '../models/exercise.dart';
import '../services/exercise_catalog_repository.dart';
import '../services/workout_service.dart';
import '../theme/sport_energy_colors.dart';
import '../theme/sport_energy_text_styles.dart';
import '../theme/sport_energy_tokens.dart';
import 'common/sport_energy_ui.dart';

class AddEditWorkoutDialog extends StatefulWidget {
  final Workout? workout;

  const AddEditWorkoutDialog({super.key, this.workout});

  @override
  State<AddEditWorkoutDialog> createState() => _AddEditWorkoutDialogState();
}

class _AddEditWorkoutDialogState extends State<AddEditWorkoutDialog> {
  final _formKey = GlobalKey<FormState>();
  final _workoutService = WorkoutService();

  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _imageUrlController;
  late TextEditingController _durationController;
  late TextEditingController _caloriesController;

  String _difficulty = 'Débutant';
  List<Exercise> _exercises = [];

  final List<String> _difficulties = ['Débutant', 'Intermédiaire', 'Avancé'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.workout?.name ?? '');
    _descriptionController = TextEditingController(text: widget.workout?.description ?? '');
    _imageUrlController = TextEditingController(text: widget.workout?.imageUrl ?? '');
    _durationController = TextEditingController(text: widget.workout?.totalDuration.toString() ?? '');
    _caloriesController = TextEditingController(text: widget.workout?.caloriesBurned.toString() ?? '');
    _difficulty = widget.workout?.difficulty ?? 'Débutant';
    _exercises = widget.workout?.exercises ?? [];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    _durationController.dispose();
    _caloriesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: SportEnergyColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: SportEnergyRadius.xlAll,
        side: const BorderSide(color: SportEnergyColors.outline),
      ),
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 520,
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Obsidian Header (no overflow, high-contrast close button)
            Container(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
              decoration: const BoxDecoration(
                color: SportEnergyColors.backgroundSecondary,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(SportEnergyRadius.xl),
                ),
                border: Border(
                  bottom: BorderSide(color: SportEnergyColors.outline),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: SportEnergyColors.lime.withValues(alpha: 0.14),
                      borderRadius: SportEnergyRadius.smAll,
                    ),
                    child: const Icon(
                      Icons.fitness_center_rounded,
                      size: 18,
                      color: SportEnergyColors.lime,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.workout == null
                          ? 'Ajouter un programme'
                          : 'Modifier le programme',
                      style: SportEnergyTextStyles.sectionTitle.copyWith(
                        fontSize: 17,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Fermer',
                    icon: const Icon(
                      Icons.close_rounded,
                      color: SportEnergyColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Basic Info
                      _buildTextField(
                        controller: _nameController,
                        label: 'Nom du programme',
                        validator: (value) => value?.isEmpty ?? true ? 'Champ requis' : null,
                      ),
                      const SizedBox(height: 16),

                      _buildTextField(
                        controller: _descriptionController,
                        label: 'Description',
                        maxLines: 3,
                        validator: (value) => value?.isEmpty ?? true ? 'Champ requis' : null,
                      ),
                      const SizedBox(height: 16),

                      _buildTextField(
                        controller: _imageUrlController,
                        label: 'URL de l\'image',
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _durationController,
                              label: 'Durée (min)',
                              keyboardType: TextInputType.number,
                              validator: (value) => value?.isEmpty ?? true ? 'Champ requis' : null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              controller: _caloriesController,
                              label: 'Calories',
                              keyboardType: TextInputType.number,
                              validator: (value) => value?.isEmpty ?? true ? 'Champ requis' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Difficulty Dropdown
                      DropdownButtonFormField<String>(
                        initialValue: _difficulty,
                        decoration: const InputDecoration(
                          labelText: 'Difficulté',
                          border: OutlineInputBorder(),
                        ),
                        items: _difficulties.map((difficulty) {
                          return DropdownMenuItem(
                            value: difficulty,
                            child: Text(difficulty),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _difficulty = value!;
                          });
                        },
                      ),
                      const SizedBox(height: 24),

                      // Exercises Section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Exercices',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: _addExercise,
                            icon: const Icon(Icons.add),
                            label: const Text('Ajouter'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: SportEnergyColors.lime,
                              foregroundColor: SportEnergyColors.onLime,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Exercises List
                      if (_exercises.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text(
                              'Aucun exercice ajouté',
                              style: TextStyle(color: SportEnergyColors.textSecondary),
                            ),
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _exercises.length,
                          itemBuilder: (context, index) {
                            final exercise = _exercises[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                title: Text(exercise.name),
                                subtitle: Text('${exercise.category} • ${exercise.difficulty}'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        color: SportEnergyColors.info,
                                      ),
                                      onPressed: () => _editExercise(index),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: SportEnergyColors.error,
                                      ),
                                      onPressed: () => _deleteExercise(index),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),

                      const SizedBox(height: 24),

                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Annuler'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GradientActionButton(
                              onPressed: _saveWorkout,
                              label: widget.workout == null ? 'Créer' : 'Modifier',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
    );
  }

  void _addExercise() {
    _showExerciseDialog();
  }

  void _editExercise(int index) {
    _showExerciseDialog(exercise: _exercises[index], index: index);
  }

  void _deleteExercise(int index) {
    setState(() {
      _exercises.removeAt(index);
    });
  }

  void _showExerciseDialog({Exercise? exercise, int? index}) {
    showDialog(
      context: context,
      builder: (context) => AddEditExerciseDialog(
        exercise: exercise,
        onSave: (newExercise) {
          setState(() {
            if (index != null) {
              _exercises[index] = newExercise;
            } else {
              _exercises.add(newExercise);
            }
          });
        },
      ),
    );
  }

  void _saveWorkout() async {
    if (!_formKey.currentState!.validate()) return;

    if (_exercises.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez ajouter au moins un exercice')),
      );
      return;
    }

    try {
      if (widget.workout == null) {
        // Add new workout
        await _workoutService.addWorkout(
          name: _nameController.text,
          description: _descriptionController.text,
          imageUrl: _imageUrlController.text,
          totalDuration: int.parse(_durationController.text),
          difficulty: _difficulty,
          caloriesBurned: int.parse(_caloriesController.text),
          exercises: _exercises,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Programme créé avec succès')),
        );
      } else {
        // Update existing workout
        await _workoutService.updateWorkout(
          id: widget.workout!.id,
          name: _nameController.text,
          description: _descriptionController.text,
          imageUrl: _imageUrlController.text,
          totalDuration: int.parse(_durationController.text),
          difficulty: _difficulty,
          caloriesBurned: int.parse(_caloriesController.text),
          exercises: _exercises,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Programme modifié avec succès')),
        );
      }

      Navigator.of(context).pop(true); // Return true to indicate success
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e')),
      );
    }
  }
}

class AddEditExerciseDialog extends StatefulWidget {
  final Exercise? exercise;
  final Function(Exercise) onSave;

  const AddEditExerciseDialog({
    super.key,
    this.exercise,
    required this.onSave,
  });

  @override
  State<AddEditExerciseDialog> createState() => _AddEditExerciseDialogState();
}

class _AddEditExerciseDialogState extends State<AddEditExerciseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _uuid = Uuid();

  late TextEditingController _nameController;
  late TextEditingController _categoryController;
  late TextEditingController _descriptionController;
  late TextEditingController _imageUrlController;
  late TextEditingController _videoUrlController;
  late TextEditingController _durationController;
  late TextEditingController _repetitionsController;
  late TextEditingController _setsController;
  late TextEditingController _instructionsController;

  String _difficulty = 'Débutant';
  final List<String> _difficulties = ['Débutant', 'Intermédiaire', 'Avancé'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.exercise?.name ?? '');
    _categoryController = TextEditingController(text: widget.exercise?.category ?? '');
    _descriptionController = TextEditingController(text: widget.exercise?.description ?? '');
    _imageUrlController = TextEditingController(text: widget.exercise?.imageUrl ?? '');
    _videoUrlController = TextEditingController(text: widget.exercise?.videoUrl ?? '');
    _durationController = TextEditingController(text: widget.exercise?.duration.toString() ?? '0');
    _repetitionsController = TextEditingController(text: widget.exercise?.repetitions.toString() ?? '10');
    _setsController = TextEditingController(text: widget.exercise?.sets.toString() ?? '3');
    _instructionsController = TextEditingController(text: widget.exercise?.instructions.join('\n') ?? '');
    _difficulty = widget.exercise?.difficulty ?? 'Débutant';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    _videoUrlController.dispose();
    _durationController.dispose();
    _repetitionsController.dispose();
    _setsController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: SportEnergyColors.lime,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  Text(
                    widget.exercise == null ? 'Ajouter un exercice' : 'Modifier l\'exercice',
                    style: const TextStyle(
                      color: SportEnergyColors.onLime,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: SportEnergyColors.textPrimary),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _pickFromLibrary,
                          icon: const Icon(Icons.video_library_outlined),
                          label: const Text('Choisir dans la bibliothèque'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(controller: _nameController, label: 'Nom', validator: (v) => v?.isEmpty ?? true ? 'Requis' : null),
                      const SizedBox(height: 16),
                      _buildTextField(controller: _categoryController, label: 'Catégorie', validator: (v) => v?.isEmpty ?? true ? 'Requis' : null),
                      const SizedBox(height: 16),
                      _buildTextField(controller: _descriptionController, label: 'Description', maxLines: 2),
                      const SizedBox(height: 16),
                      _buildTextField(controller: _imageUrlController, label: 'URL Image'),
                      const SizedBox(height: 16),
                      _buildTextField(controller: _videoUrlController, label: 'URL Vidéo'),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(child: _buildTextField(controller: _durationController, label: 'Durée (sec)', keyboardType: TextInputType.number)),
                          const SizedBox(width: 16),
                          Expanded(child: _buildTextField(controller: _repetitionsController, label: 'Répétitions', keyboardType: TextInputType.number)),
                          const SizedBox(width: 16),
                          Expanded(child: _buildTextField(controller: _setsController, label: 'Séries', keyboardType: TextInputType.number)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _difficulty,
                        decoration: const InputDecoration(labelText: 'Difficulté', border: OutlineInputBorder()),
                        items: _difficulties.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                        onChanged: (v) => setState(() => _difficulty = v!),
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(controller: _instructionsController, label: 'Instructions (une par ligne)', maxLines: 4),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Annuler'),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _saveExercise,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SportEnergyColors.lime,
                                foregroundColor: SportEnergyColors.onLime,
                              ),
                              child: Text(widget.exercise == null ? 'Ajouter' : 'Modifier'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
    );
  }

  Future<void> _pickFromLibrary() async {
    final selected = await showModalBottomSheet<Exercise>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SportEnergyColors.surface,
      builder: (_) => const _ExerciseCatalogPickerSheet(),
    );
    if (selected == null || !mounted) return;
    final diff = selected.difficulty.toLowerCase();
    setState(() {
      _nameController.text = selected.name;
      _categoryController.text = selected.category;
      _descriptionController.text = selected.description.isNotEmpty
          ? selected.description
          : selected.instructions.isNotEmpty
              ? selected.instructions.first
              : selected.name;
      _imageUrlController.text = selected.imageUrl;
      _videoUrlController.text = selected.videoUrl;
      _difficulty = diff.contains('avanc') || diff.contains('expert')
          ? 'Avancé'
          : diff.contains('inter')
              ? 'Intermédiaire'
              : 'Débutant';
      if (selected.duration > 0) {
        _durationController.text = selected.duration.toString();
      }
      if (selected.repetitions > 0) {
        _repetitionsController.text = selected.repetitions.toString();
      }
      if (selected.sets > 0) {
        _setsController.text = selected.sets.toString();
      }
      if (selected.instructions.isNotEmpty) {
        _instructionsController.text = selected.instructions.join('\n');
      }
    });
  }

  void _saveExercise() {
    if (!_formKey.currentState!.validate()) return;
    final exercise = Exercise(
      id: widget.exercise?.id ?? _uuid.v4(),
      name: _nameController.text,
      category: _categoryController.text,
      description: _descriptionController.text,
      imageUrl: _imageUrlController.text,
      videoUrl: _videoUrlController.text,
      difficulty: _difficulty,
      duration: int.tryParse(_durationController.text) ?? 0,
      repetitions: int.tryParse(_repetitionsController.text) ?? 10,
      sets: int.tryParse(_setsController.text) ?? 3,
      instructions: _instructionsController.text.split('\n').where((s) => s.trim().isNotEmpty).toList(),
    );

    widget.onSave(exercise);
    Navigator.of(context).pop();
  }
}

class _ExerciseCatalogPickerSheet extends StatefulWidget {
  const _ExerciseCatalogPickerSheet();

  @override
  State<_ExerciseCatalogPickerSheet> createState() =>
      _ExerciseCatalogPickerSheetState();
}

class _ExerciseCatalogPickerSheetState
    extends State<_ExerciseCatalogPickerSheet> {
  final _catalog = ExerciseCatalogRepository();
  late Future<List<Exercise>> _future;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _future = _catalog.loadExercises();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Bibliothèque d\'exercices',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: SportEnergyColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: SportEnergyColors.textSecondary),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: TextField(
                onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
                decoration: const InputDecoration(
                  hintText: 'Rechercher un exercice...',
                  prefixIcon: Icon(Icons.search, color: SportEnergyColors.lime),
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Exercise>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: SportEnergyColors.lime),
                    );
                  }
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Impossible de charger la bibliothèque.',
                        style: TextStyle(color: SportEnergyColors.textSecondary),
                      ),
                    );
                  }
                  final all = snapshot.data ?? const [];
                  final items = _query.isEmpty
                      ? all
                      : all
                          .where((e) =>
                              e.name.toLowerCase().contains(_query) ||
                              e.category.toLowerCase().contains(_query))
                          .toList();
                  if (items.isEmpty) {
                    return const Center(
                      child: Text(
                        'Aucun exercice trouvé.',
                        style: TextStyle(color: SportEnergyColors.textSecondary),
                      ),
                    );
                  }
                  return ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final e = items[index];
                      final hasVideo = e.videoUrl.isNotEmpty;
                      return ListTile(
                        leading: Icon(
                          hasVideo ? Icons.play_circle_outline : Icons.fitness_center,
                          color: hasVideo ? SportEnergyColors.lime : SportEnergyColors.textSecondary,
                        ),
                        title: Text(
                          e.name,
                          style: const TextStyle(color: SportEnergyColors.textPrimary),
                        ),
                        subtitle: Text(
                          '${e.category} • ${e.difficulty}${hasVideo ? ' • vidéo' : ''}',
                          style: const TextStyle(color: SportEnergyColors.textSecondary),
                        ),
                        onTap: () => Navigator.of(context).pop(e),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}