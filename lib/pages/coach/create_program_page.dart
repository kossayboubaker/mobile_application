import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../models/training_program.dart';
import '../../providers/coach_program_provider.dart';

class CreateProgramPage extends StatefulWidget {
  static const routeName = '/coach/create_program';

  const CreateProgramPage({super.key});

  @override
  State<CreateProgramPage> createState() => _CreateProgramPageState();
}

class _CreateProgramPageState extends State<CreateProgramPage> {
  int _currentStep = 0;
  final _formKey = GlobalKey<FormState>();
  String _name = '';
  String _goal = '';
  int _duration = 1;
  List<String> _selectedExercises = [];
  Map<String, List<String>> _schedule = {};

  TrainingProgram? get _existingProgram {
    final args = ModalRoute.of(context)?.settings.arguments;
    return args is TrainingProgram ? args : null;
  }

  @override
  void initState() {
    super.initState();
    if (_existingProgram != null) {
      final p = _existingProgram!;
      _name = p.name;
      _goal = p.goal;
      _duration = p.duration;
      _selectedExercises = p.exerciseIds;
      _schedule = p.schedule;
    }
  }

  List<Step> get _steps => [
        Step(
          title: Text('Details'),
          isActive: _currentStep >= 0,
          content: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  initialValue: _name,
                  decoration: InputDecoration(labelText: 'Program Name'),
                  validator: (v) => v?.isEmpty == true ? 'Required' : null,
                  onSaved: (v) => _name = v!.trim(),
                ),
                TextFormField(
                  initialValue: _goal,
                  decoration: InputDecoration(labelText: 'Goal'),
                  validator: (v) => v?.isEmpty == true ? 'Required' : null,
                  onSaved: (v) => _goal = v!.trim(),
                ),
                TextFormField(
                  initialValue: '$_duration',
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: 'Duration (weeks)'),
                  validator: (v) => int.tryParse(v ?? '') == null ? 'Enter number' : null,
                  onSaved: (v) => _duration = int.parse(v!),
                ),
              ],
            ),
          ),
        ),
        Step(
          title: Text('Exercises'),
          isActive: _currentStep >= 1,
          content: Column(
            children: [
              Text('Select exercises from library (TODO implement)'),
              // Placeholder: implement selection UI
              Wrap(
                children: _selectedExercises
                    .map((e) => Chip(label: Text(e)))
                    .toList(),
              ),
            ],
          ),
        ),
        Step(
          title: Text('Schedule'),
          isActive: _currentStep >= 2,
          content: Column(
            children: [
              Text('Schedule exercises into weekly calendar (TODO)'),
              // Placeholder for schedule UI
            ],
          ),
        ),
      ];

  void _onStepContinue() {
    if (_currentStep < _steps.length - 1) {
      setState(() => _currentStep++);
    } else {
      if (_formKey.currentState?.validate() == true) {
        _formKey.currentState?.save();
        final provider = Provider.of<CoachProgramProvider>(context, listen: false);
        final program = TrainingProgram(
          id: _existingProgram?.id ?? DateTime.now().toIso8601String(),
          name: _name,
          goal: _goal,
          duration: _duration,
          exerciseIds: _selectedExercises,
          schedule: _schedule,
        );
        if (_existingProgram != null) {
          provider.updateProgram(program);
        } else {
          provider.createProgram(program);
        }
        Navigator.of(context).pop();
      }
    }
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
    return ChangeNotifierProvider(
      create: (_) => CoachProgramProvider(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(_existingProgram != null ? 'Modifier le programme' : 'Nouveau programme'),
        ),
        body: Stepper(
          currentStep: _currentStep,
          steps: _steps,
          onStepContinue: _onStepContinue,
          onStepCancel: _onStepCancel,
        ),
      ),
    );
  }
}