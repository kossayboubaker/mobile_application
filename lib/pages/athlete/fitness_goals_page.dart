import 'package:material_ui/material_ui.dart';

import '../../models/athlete_profile.dart';
import '../../models/fitness_goal.dart';
import '../../services/athlete_profile_service.dart';
import '../../services/mongo_api_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';

/// Étape 3 Phase 3 — Smart Goal Engine (création, suivi, évaluation d'objectifs).
class FitnessGoalsPage extends StatefulWidget {
  const FitnessGoalsPage({super.key});

  @override
  State<FitnessGoalsPage> createState() => _FitnessGoalsPageState();
}

class _FitnessGoalsPageState extends State<FitnessGoalsPage> {
  final _service = const AthleteProfileService();

  bool _loading = true;
  String? _error;
  List<FitnessGoal> _goals = [];
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    if (!AthleteProfileService.isAvailable) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final goals = await _service.listGoals();
      if (mounted) {
        setState(() {
          _goals = goals;
          _loading = false;
        });
      }
    } on MongoApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    }
  }

  static String _displayDate(String? raw) {
    final date = DateTime.tryParse(raw ?? '');
    if (date == null) return '—';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  List<FitnessGoal> get _filtered {
    if (_filter == 'all') return _goals;
    return _goals.where((goal) => goal.effectiveStatus == _filter).toList();
  }

  Future<void> _createGoal() async {
    if (!AthleteProfileService.isAvailable) {
      _showMessage('Connexion au serveur requise pour créer un objectif.');
      return;
    }
    final data = await showDialog<_GoalFormData>(
      context: context,
      builder: (_) => const _GoalFormDialog(),
    );
    if (data == null) return;
    try {
      final created = await _service.createGoal(
        type: data.type,
        title: data.title,
        description: data.description,
        targetDate: data.targetDate,
        startValue: data.startValue,
        targetValue: data.targetValue,
        unit: data.unit,
      );
      if (!mounted) return;
      setState(() => _goals = [created, ..._goals]);
      _showMessage(
        created.evaluation.realistic
            ? 'Objectif créé — évaluation : réaliste.'
            : 'Objectif créé — attention : ${created.evaluation.message}',
      );
    } on MongoApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _editGoal(FitnessGoal goal) async {
    final data = await showDialog<_GoalFormData>(
      context: context,
      builder: (_) => _GoalFormDialog(goal: goal),
    );
    if (data == null) return;
    try {
      final updated = await _service.updateGoal(goal.id, {
        'title': data.title,
        if (data.description != null) 'description': data.description,
        'targetDate': data.targetDate,
        if (data.targetValue != null) 'targetValue': data.targetValue,
        if (data.unit != null) 'unit': data.unit,
      });
      _replace(updated);
      _showMessage('Objectif mis à jour.');
    } on MongoApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _addProgress(FitnessGoal goal) async {
    final data = await showDialog<_ProgressData>(
      context: context,
      builder: (_) => _ProgressDialog(goal: goal),
    );
    if (data == null) return;
    try {
      final updated = await _service.addGoalProgress(
        goal.id,
        value: data.value,
        percent: data.percent,
        note: data.note,
      );
      _replace(updated);
      _showMessage(
        updated.isAchieved
            ? 'Objectif atteint ! Félicitations.'
            : 'Progression enregistrée (${updated.progressPercent.toStringAsFixed(0)} %).',
      );
    } on MongoApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _cancelGoal(FitnessGoal goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Annuler l\'objectif'),
        content: Text('Annuler « ${goal.title} » ? Cette action est définitive.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Retour'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Annuler l\'objectif',
              style: TextStyle(color: SportEnergyColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final updated = await _service.cancelGoal(goal.id);
      _replace(updated);
      _showMessage('Objectif annulé.');
    } on MongoApiException catch (error) {
      _showMessage(error.message);
    }
  }

  void _replace(FitnessGoal goal) {
    if (!mounted) return;
    setState(() {
      _goals = _goals.map((g) => g.id == goal.id ? goal : g).toList();
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Mes Objectifs'),
        backgroundColor: SportEnergyColors.background,
        actions: [
          IconButton(
            tooltip: 'Nouvel objectif',
            onPressed: _createGoal,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createGoal,
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
        icon: const Icon(Icons.flag_outlined),
        label: const Text('Nouvel objectif'),
      ),
      body: !AthleteProfileService.isAvailable
          ? const EmptyState(
              icon: Icons.cloud_off,
              title: 'Serveur non connecté',
              subtitle: 'Connectez-vous pour gérer vos objectifs sportifs.',
            )
          : _loading
              ? const LoadingState(message: 'Chargement des objectifs…')
              : _error != null
                  ? ErrorState(message: _error!, onRetry: _load)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                        children: [
                          _buildFilters(),
                          const SizedBox(height: 12),
                          if (_goals.isEmpty)
                            const EmptyState(
                              icon: Icons.flag_outlined,
                              title: 'Aucun objectif pour le moment',
                              subtitle:
                                  'Créez un objectif réaliste et suivez votre progression.',
                            )
                          else if (_filtered.isEmpty)
                            const EmptyState(
                              icon: Icons.filter_alt_off_outlined,
                              title: 'Aucun objectif dans ce filtre',
                            )
                          else
                            ..._filtered.map(_buildGoalCard),
                        ],
                      ),
                    ),
    );
  }

  Widget _buildFilters() {
    final filters = [
      ('all', 'Tous'),
      ('active', 'Actifs'),
      ('achieved', 'Atteints'),
      ('paused', 'En pause'),
      ('cancelled', 'Annulés'),
      ('expired', 'Expirés'),
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: filters.map((entry) {
        final selected = _filter == entry.$1;
        final count = entry.$1 == 'all'
            ? _goals.length
            : _goals.where((g) => g.effectiveStatus == entry.$1).length;
        return ChoiceChip(
          label: Text('${entry.$2} ($count)'),
          selected: selected,
          showCheckmark: false,
          selectedColor: SportEnergyColors.lime,
          backgroundColor: SportEnergyColors.surface,
          labelStyle: TextStyle(
            fontSize: 12,
            color: selected
                ? SportEnergyColors.onLime
                : SportEnergyColors.textSecondary,
          ),
          side: BorderSide(
            color: selected ? SportEnergyColors.lime : SportEnergyColors.outline,
          ),
          onSelected: (_) => setState(() => _filter = entry.$1),
        );
      }).toList(),
    );
  }

  Color _statusColor(FitnessGoal goal) {
    switch (goal.effectiveStatus) {
      case 'active':
        return SportEnergyColors.lime;
      case 'achieved':
        return SportEnergyColors.success;
      case 'paused':
        return SportEnergyColors.warning;
      case 'expired':
        return SportEnergyColors.info;
      default:
        return SportEnergyColors.textSecondary;
    }
  }

  Widget _buildGoalCard(FitnessGoal goal) {
    final canEdit = goal.isActive || goal.isPaused;
    final progress = (goal.progressPercent / 100).clamp(0.0, 1.0);
    return SportEnergyCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      borderColor: _statusColor(goal).withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  goal.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: SportEnergyColors.textPrimary,
                  ),
                ),
              ),
              StatusBadge(
                label: goal.statusLabel,
                color: _statusColor(goal),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              StatusBadge(
                label: goal.typeLabel,
                color: SportEnergyColors.violet,
              ),
              StatusBadge(
                label: 'Cible : ${_displayDate(goal.targetDate)}',
                color: SportEnergyColors.textSecondary,
              ),
            ],
          ),
          if (goal.description != null && goal.description!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(goal.description!, style: SportEnergyTextStyles.bodyMuted),
          ],
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: SportEnergyColors.surfaceElevated,
              color: _statusColor(goal),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${goal.progressPercent.toStringAsFixed(0)} %',
                style: TextStyle(
                  color: _statusColor(goal),
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (goal.startValue != null && goal.targetValue != null)
                Text(
                  '${_fmt(goal.startValue)} → ${_fmt(goal.currentValue ?? goal.startValue)} → ${_fmt(goal.targetValue)} ${goal.unit ?? ''}',
                  style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12),
                ),
            ],
          ),
          if (goal.evaluation.message.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: (goal.evaluation.realistic
                        ? SportEnergyColors.success
                        : SportEnergyColors.warning)
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        goal.evaluation.realistic
                            ? Icons.check_circle_outline
                            : Icons.warning_amber_rounded,
                        size: 16,
                        color: goal.evaluation.realistic
                            ? SportEnergyColors.success
                            : SportEnergyColors.warning,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          goal.evaluation.message,
                          style: const TextStyle(
                            fontSize: 12,
                            color: SportEnergyColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  ...goal.evaluation.warnings.map(
                    (warning) => Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '• $warning',
                        style: const TextStyle(
                          fontSize: 11,
                          color: SportEnergyColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (goal.progressHistory.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Dernière progression : ${_displayDate(goal.progressHistory.last.date)}'
              '${goal.progressHistory.last.note != null ? ' — ${goal.progressHistory.last.note}' : ''}',
              style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12),
            ),
          ],
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 4,
            children: [
              if (goal.isActive)
                TextButton.icon(
                  onPressed: () => _addProgress(goal),
                  icon: const Icon(Icons.trending_up, size: 16),
                  label: const Text('Progression'),
                ),
              if (canEdit)
                TextButton.icon(
                  onPressed: () => _editGoal(goal),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Modifier'),
                ),
              if (canEdit)
                TextButton.icon(
                  onPressed: () => _cancelGoal(goal),
                  icon: const Icon(Icons.close, size: 16),
                  label: const Text(
                    'Annuler',
                    style: TextStyle(color: SportEnergyColors.error),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static String _fmt(double? value) {
    if (value == null) return '—';
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(1);
  }
}

class _GoalFormData {
  final String type;
  final String title;
  final String? description;
  final String targetDate;
  final double? startValue;
  final double? targetValue;
  final String? unit;

  const _GoalFormData({
    required this.type,
    required this.title,
    this.description,
    required this.targetDate,
    this.startValue,
    this.targetValue,
    this.unit,
  });
}

class _GoalFormDialog extends StatefulWidget {
  final FitnessGoal? goal;

  const _GoalFormDialog({this.goal});

  @override
  State<_GoalFormDialog> createState() => _GoalFormDialogState();
}

class _GoalFormDialogState extends State<_GoalFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _startValueController;
  late final TextEditingController _targetValueController;
  late final TextEditingController _unitController;
  late String _type;
  late DateTime _targetDate;

  bool get _isEdit => widget.goal != null;
  bool get _isWeightType =>
      _type == 'weight_loss' || _type == 'muscle_gain' || _type == 'fat_loss';

  @override
  void initState() {
    super.initState();
    final goal = widget.goal;
    _titleController = TextEditingController(text: goal?.title ?? '');
    _descriptionController =
        TextEditingController(text: goal?.description ?? '');
    _startValueController = TextEditingController(
      text: goal?.startValue?.toString() ?? '',
    );
    _targetValueController = TextEditingController(
      text: goal?.targetValue?.toString() ?? '',
    );
    _unitController = TextEditingController(
      text: goal?.unit ?? (_isWeightLike(goal?.type) ? 'kg' : ''),
    );
    _type = goal?.type ?? 'weight_loss';
    final parsedTarget = DateTime.tryParse(goal?.targetDate ?? '');
    _targetDate = parsedTarget ??
        DateTime.now().add(const Duration(days: 56));
  }

  static bool _isWeightLike(String? type) =>
      type == 'weight_loss' || type == 'muscle_gain' || type == 'fat_loss';

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _startValueController.dispose();
    _targetValueController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  static String _isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  double? _parse(String raw) => double.tryParse(raw.trim().replaceAll(',', '.'));

  Future<void> _pickTargetDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate.isBefore(now) ? now : _targetDate,
      firstDate: now,
      lastDate: DateTime(now.year + 5),
      helpText: 'Date cible',
    );
    if (picked != null && mounted) {
      setState(() => _targetDate = picked);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final startValue = _parse(_startValueController.text);
    final targetValue = _parse(_targetValueController.text);
    if (!_isWeightType &&
        (startValue == null) != (targetValue == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Renseignez la valeur de départ et la valeur cible ensemble.',
          ),
        ),
      );
      return;
    }
    Navigator.pop(
      context,
      _GoalFormData(
        type: _type,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        targetDate: _isoDate(_targetDate),
        startValue: startValue,
        targetValue: targetValue,
        unit: _unitController.text.trim().isEmpty
            ? null
            : _unitController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEdit ? 'Modifier l\'objectif' : 'Nouvel objectif'),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!_isEdit)
                  DropdownButtonFormField<String>(
                    initialValue: _type,
                    decoration: const InputDecoration(
                      labelText: 'Type d\'objectif',
                      isDense: true,
                    ),
                    items: AthleteProfile.goalTypes
                        .map(
                          (type) => DropdownMenuItem(
                            value: type,
                            child: Text(AthleteProfile.goalTypeLabel(type)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _type = value;
                        if (_isWeightType) _unitController.text = 'kg';
                      });
                    },
                  ),
                if (!_isEdit) const SizedBox(height: 10),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Titre',
                    isDense: true,
                  ),
                  validator: (value) =>
                      (value ?? '').trim().isEmpty ? 'Titre requis' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description (optionnel)',
                    isDense: true,
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: _pickTargetDate,
                  borderRadius: BorderRadius.circular(10),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date cible',
                      isDense: true,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${_targetDate.day.toString().padLeft(2, '0')}/'
                          '${_targetDate.month.toString().padLeft(2, '0')}/'
                          '${_targetDate.year}',
                        ),
                        const Icon(Icons.calendar_today_outlined, size: 18),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _startValueController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Valeur de départ',
                          isDense: true,
                          suffixText: _unitController.text.isEmpty
                              ? null
                              : _unitController.text,
                        ),
                        validator: (value) {
                          final text = (value ?? '').trim();
                          if (_isWeightType && text.isEmpty) {
                            return 'Requise';
                          }
                          if (text.isNotEmpty && _parse(text) == null) {
                            return 'Invalide';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _targetValueController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Valeur cible',
                          isDense: true,
                          suffixText: _unitController.text.isEmpty
                              ? null
                              : _unitController.text,
                        ),
                        validator: (value) {
                          final text = (value ?? '').trim();
                          if (_isWeightType && text.isEmpty) {
                            return 'Requise';
                          }
                          if (text.isNotEmpty && _parse(text) == null) {
                            return 'Invalide';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _unitController,
                  decoration: const InputDecoration(
                    labelText: 'Unité (ex. kg)',
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                if (_isWeightType)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Le moteur vérifie automatiquement la direction et la vitesse du changement.',
                      style: TextStyle(
                        fontSize: 11,
                        color: SportEnergyColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(_isEdit ? 'Enregistrer' : 'Créer'),
        ),
      ],
    );
  }
}

class _ProgressData {
  final double? value;
  final double? percent;
  final String? note;

  const _ProgressData({this.value, this.percent, this.note});
}

class _ProgressDialog extends StatefulWidget {
  final FitnessGoal goal;

  const _ProgressDialog({required this.goal});

  @override
  State<_ProgressDialog> createState() => _ProgressDialogState();
}

class _ProgressDialogState extends State<_ProgressDialog> {
  late final TextEditingController _valueController;
  late final TextEditingController _percentController;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    final goal = widget.goal;
    _valueController = TextEditingController(
      text: goal.currentValue?.toString() ?? '',
    );
    _percentController = TextEditingController(
      text: goal.progressPercent > 0
          ? goal.progressPercent.toStringAsFixed(0)
          : '',
    );
    _noteController = TextEditingController();
  }

  @override
  void dispose() {
    _valueController.dispose();
    _percentController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final goal = widget.goal;
    final usesValue = goal.hasNumericTarget && goal.type != 'strength'
        ? true
        : false;
    final canUseValue = goal.targetValue != null;
    return AlertDialog(
      title: const Text('Mettre à jour la progression'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              goal.title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: SportEnergyColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              canUseValue
                  ? 'Valeur actuelle ${goal.currentValue ?? goal.startValue ?? '—'} ${goal.unit ?? ''} → cible ${goal.targetValue} ${goal.unit ?? ''}'
                  : 'Progression actuelle : ${goal.progressPercent.toStringAsFixed(0)} %',
              style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 12),
            if (canUseValue && usesValue) ...[
              TextField(
                controller: _valueController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Nouvelle valeur',
                  isDense: true,
                  suffixText: goal.unit,
                ),
              ),
            ] else ...[
              TextField(
                controller: _percentController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Pourcentage de progression (0-100)',
                  isDense: true,
                  suffixText: '%',
                ),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Note (optionnel)',
                isDense: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () {
            final note = _noteController.text.trim().isEmpty
                ? null
                : _noteController.text.trim();
            if (canUseValue && usesValue) {
              final value = double.tryParse(
                _valueController.text.trim().replaceAll(',', '.'),
              );
              if (value == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Valeur numérique invalide.')),
                );
                return;
              }
              Navigator.pop(
                context,
                _ProgressData(value: value, note: note),
              );
            } else {
              final percent = double.tryParse(_percentController.text.trim());
              if (percent == null || percent < 0 || percent > 100) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Pourcentage entre 0 et 100 requis.'),
                  ),
                );
                return;
              }
              Navigator.pop(
                context,
                _ProgressData(percent: percent, note: note),
              );
            }
          },
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}
