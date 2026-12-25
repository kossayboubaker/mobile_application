import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../models/exercise.dart';
import '../../models/training_program.dart';
import '../../providers/coach_program_provider.dart';
import '../../services/exercise_catalog_repository.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';

class CreateProgramPage extends StatefulWidget {
  static const routeName = '/coach/create_program';

  /// Optional overrides used by tests to keep the page offline-friendly.
  final ExerciseCatalogRepository? catalogRepository;
  final CoachProgramProvider? programProvider;

  const CreateProgramPage({
    super.key,
    this.catalogRepository,
    this.programProvider,
  });

  @override
  State<CreateProgramPage> createState() => _CreateProgramPageState();
}

class _CreateProgramPageState extends State<CreateProgramPage> {
  static const List<String> _weekdays = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
    'Dimanche',
  ];

  int _currentStep = 0;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _searchController = TextEditingController();
  String _name = '';
  String _goal = '';
  int _duration = 1;
  List<String> _selectedExercises = [];
  final Map<String, String> _exerciseDays = {};

  late final ExerciseCatalogRepository _catalog;
  late final CoachProgramProvider _provider;
  List<Exercise> _catalogExercises = const [];
  final Map<String, String> _exerciseNames = {};
  bool _catalogLoading = true;
  String? _catalogError;
  String _searchQuery = '';

  TrainingProgram? get _existingProgram {
    final args = ModalRoute.of(context)?.settings.arguments;
    return args is TrainingProgram ? args : null;
  }

  @override
  void initState() {
    super.initState();
    _catalog = widget.catalogRepository ?? ExerciseCatalogRepository();
    _provider = widget.programProvider ?? CoachProgramProvider();
    _loadCatalog();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final program = _existingProgram;
    if (program != null && _name.isEmpty) {
      _name = program.name;
      _goal = program.goal;
      _duration = program.duration;
      _selectedExercises = List<String>.from(program.exerciseIds);
      program.schedule.forEach((day, ids) {
        for (final id in ids) {
          _exerciseDays[id] = day;
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    try {
      final exercises = await _catalog.loadExercises();
      if (!mounted) return;
      setState(() {
        _catalogExercises = exercises;
        for (final exercise in exercises) {
          _exerciseNames[exercise.id] = exercise.name;
        }
        _catalogLoading = false;
        _catalogError = null;
      });
    } catch (error) {
      debugPrint('Failed to load exercise catalogue: $error');
      if (!mounted) return;
      setState(() {
        _catalogLoading = false;
        _catalogError = 'La bibliothèque d’exercices ne peut pas être chargée.';
      });
    }
  }

  List<Exercise> get _filteredExercises {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _catalogExercises;
    return _catalogExercises.where((e) {
      return e.name.toLowerCase().contains(query) ||
          e.category.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  String _displayName(String exerciseId) =>
      _exerciseNames[exerciseId] ?? exerciseId;

  void _toggleExercise(String exerciseId) {
    setState(() {
      if (_selectedExercises.contains(exerciseId)) {
        _selectedExercises = List<String>.from(_selectedExercises)
          ..remove(exerciseId);
        _exerciseDays.remove(exerciseId);
      } else {
        _selectedExercises = [..._selectedExercises, exerciseId];
      }
    });
  }

  void _setDay(String exerciseId, String day) {
    setState(() {
      if (_exerciseDays[exerciseId] == day) {
        _exerciseDays.remove(exerciseId);
      } else {
        _exerciseDays[exerciseId] = day;
      }
    });
  }

  Map<String, List<String>> _buildSchedule() {
    final schedule = <String, List<String>>{};
    for (final exerciseId in _selectedExercises) {
      final day = _exerciseDays[exerciseId];
      if (day == null) continue;
      schedule.putIfAbsent(day, () => <String>[]).add(exerciseId);
    }
    return schedule;
  }

  List<Step> get _steps => [
        Step(
          title: const Text('Détails'),
          isActive: _currentStep >= 0,
          content: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  initialValue: _name,
                  decoration: const InputDecoration(labelText: 'Nom du programme'),
                  validator: (v) => v?.isEmpty == true ? 'Requis' : null,
                  onSaved: (v) => _name = v!.trim(),
                ),
                TextFormField(
                  initialValue: _goal,
                  decoration: const InputDecoration(labelText: 'Objectif'),
                  validator: (v) => v?.isEmpty == true ? 'Requis' : null,
                  onSaved: (v) => _goal = v!.trim(),
                ),
                TextFormField(
                  initialValue: '$_duration',
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Durée (semaines)',
                  ),
                  validator: (v) => int.tryParse(v ?? '') == null
                      ? 'Entrez un nombre'
                      : null,
                  onSaved: (v) => _duration = int.parse(v!),
                ),
              ],
            ),
          ),
        ),
        Step(
          title: const Text('Exercices'),
          isActive: _currentStep >= 1,
          content: _buildExercisesStep(),
        ),
        Step(
          title: const Text('Planning'),
          isActive: _currentStep >= 2,
          content: _buildScheduleStep(),
        ),
      ];

  Widget _buildExercisesStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _searchQuery = value),
          decoration: const InputDecoration(
            hintText: 'Rechercher un exercice...',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 8),
        if (_selectedExercises.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: _selectedExercises
                .map(
                  (id) => Chip(
                    label: Text(_displayName(id)),
                    onDeleted: () => _toggleExercise(id),
                  ),
                )
                .toList(),
          ),
        const SizedBox(height: 8),
        if (_catalogLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_catalogError != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              children: [
                Text(
                  _catalogError!,
                  style: SportEnergyTextStyles.bodyMuted,
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _catalogLoading = true;
                      _catalogError = null;
                    });
                    _loadCatalog();
                  },
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          )
        else if (_filteredExercises.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Aucun exercice trouvé.',
              style: SportEnergyTextStyles.bodyMuted,
            ),
          )
        else
          SizedBox(
            height: 240,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _filteredExercises.length,
              itemBuilder: (context, index) {
                final exercise = _filteredExercises[index];
                final selected = _selectedExercises.contains(exercise.id);
                return ListTile(
                  dense: true,
                  leading: Icon(
                    selected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: selected
                        ? SportEnergyColors.lime
                        : SportEnergyColors.textSecondary,
                  ),
                  title: Text(exercise.name),
                  subtitle: Text('${exercise.category} • ${exercise.difficulty}'),
                  onTap: () => _toggleExercise(exercise.id),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildScheduleStep() {
    if (_selectedExercises.isEmpty) {
      return Text(
        'Sélectionnez d’abord des exercices à l’étape précédente.',
        style: SportEnergyTextStyles.bodyMuted,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Associez chaque exercice à un jour de la semaine (optionnel).',
          style: SportEnergyTextStyles.bodyMuted,
        ),
        const SizedBox(height: 8),
        ..._selectedExercises.map((id) {
          final selectedDay = _exerciseDays[id];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _displayName(id),
                  style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: _weekdays.map((day) {
                    final isSelected = selectedDay == day;
                    return FilterChip(
                      label: Text(day),
                      selected: isSelected,
                      onSelected: (_) => _setDay(id, day),
                      selectedColor: SportEnergyColors.lime,
                      checkmarkColor: SportEnergyColors.onLime,
                      backgroundColor: SportEnergyColors.surface,
                    );
                  }).toList(),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  void _onStepContinue() {
    if (_currentStep < _steps.length - 1) {
      setState(() => _currentStep++);
      return;
    }
    if (_formKey.currentState?.validate() != true) return;
    _formKey.currentState?.save();
    final program = TrainingProgram(
      id: _existingProgram?.id ?? DateTime.now().toIso8601String(),
      name: _name,
      goal: _goal,
      duration: _duration,
      exerciseIds: List<String>.from(_selectedExercises),
      schedule: _buildSchedule(),
    );
    if (_existingProgram != null) {
      _provider.updateProgram(program);
    } else {
      _provider.createProgram(program);
    }
    Navigator.of(context).pop();
  }

  void _onStepCancel() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      appBar: AppBar(
        title: Text(
          _existingProgram != null ? 'Modifier le programme' : 'Nouveau programme',
        ),
      ),
      body: Stepper(
        currentStep: _currentStep,
        steps: _steps,
        onStepContinue: _onStepContinue,
        onStepCancel: _onStepCancel,
      ),
    );

    return ChangeNotifierProvider<CoachProgramProvider>.value(
      value: _provider,
      child: scaffold,
    );
  }
}
