import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/athlete_measurement.dart';
import '../../services/athlete_profile_service.dart';
import '../../services/mongo_api_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';

/// Étape 2 Phase 3 — Suivi des mesures corporelles (saisie manuelle ou estimation).
class AddMeasurementPage extends StatefulWidget {
  const AddMeasurementPage({super.key});

  @override
  State<AddMeasurementPage> createState() => _AddMeasurementPageState();
}

class _AddMeasurementPageState extends State<AddMeasurementPage> {
  final _service = const AthleteProfileService();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _waistController = TextEditingController();
  final _chestController = TextEditingController();
  final _armsController = TextEditingController();
  final _thighsController = TextEditingController();
  final _bodyFatController = TextEditingController();
  final _muscleMassController = TextEditingController();
  final _notesController = TextEditingController();

  String _source = 'manual';
  DateTime _measuredDate = DateTime.now();
  bool _submitting = false;
  bool _loadingHistory = true;
  String? _historyError;
  List<AthleteMeasurement> _history = [];
  Map<String, dynamic>? _lastResult;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _weightController.dispose();
    _heightController.dispose();
    _waistController.dispose();
    _chestController.dispose();
    _armsController.dispose();
    _thighsController.dispose();
    _bodyFatController.dispose();
    _muscleMassController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  static String _isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static String _displayDate(String raw) {
    final date = DateTime.tryParse(raw);
    if (date == null) return raw;
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> _loadHistory() async {
    setState(() {
      _loadingHistory = true;
      _historyError = null;
    });
    if (!AthleteProfileService.isAvailable) {
      if (mounted) {
        setState(() {
          _history = [];
          _loadingHistory = false;
        });
      }
      return;
    }
    try {
      final items = await _service.listMeasurements(limit: 40);
      if (mounted) {
        setState(() {
          _history = items;
          _loadingHistory = false;
        });
      }
    } on MongoApiException catch (error) {
      if (mounted) {
        setState(() {
          _historyError = error.message;
          _loadingHistory = false;
        });
      }
    }
  }

  double? _parse(String raw) => double.tryParse(raw.trim().replaceAll(',', '.'));

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _measuredDate,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      helpText: 'Date de la mesure',
    );
    if (picked != null && mounted) {
      setState(() => _measuredDate = picked);
    }
  }

  Future<void> _submit() async {
    final values = <String, dynamic>{
      if (_parse(_weightController.text) != null)
        'weightKg': _parse(_weightController.text),
      if (_parse(_heightController.text) != null)
        'heightCm': _parse(_heightController.text),
      if (_parse(_waistController.text) != null)
        'waistCm': _parse(_waistController.text),
      if (_parse(_chestController.text) != null)
        'chestCm': _parse(_chestController.text),
      if (_parse(_armsController.text) != null)
        'armsCm': _parse(_armsController.text),
      if (_parse(_thighsController.text) != null)
        'thighsCm': _parse(_thighsController.text),
      if (_parse(_bodyFatController.text) != null)
        'bodyFatPercent': _parse(_bodyFatController.text),
      if (_parse(_muscleMassController.text) != null)
        'muscleMassKg': _parse(_muscleMassController.text),
    };
    if (values.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Renseignez au moins une mesure (poids, taille…).'),
        ),
      );
      return;
    }
    if (!AthleteProfileService.isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connexion au serveur requise pour enregistrer.'),
        ),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final result = await _service.submitMeasurementBatch(
        values: values,
        measuredDate: _isoDate(_measuredDate),
        source: _source,
        notes: _notesController.text,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _lastResult = result;
        _weightController.clear();
        _heightController.clear();
        _waistController.clear();
        _chestController.clear();
        _armsController.clear();
        _thighsController.clear();
        _bodyFatController.clear();
        _muscleMassController.clear();
        _notesController.clear();
      });
      final created = (result['measurements'] as List?)?.length ?? 0;
      final bmi = result['bmi'];
      final bmiValue = bmi is Map ? bmi['value'] : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$created mesure(s) enregistrée(s)'
            '${bmiValue != null ? ' • IMC calculé : $bmiValue' : ''}.',
          ),
        ),
      );
      await _loadHistory();
    } on MongoApiException catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _delete(AthleteMeasurement measurement) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la mesure'),
        content: Text(
          'Supprimer ${AthleteMeasurement.typeLabel(measurement.type)} '
          'du ${_displayDate(measurement.measuredDate)} ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Supprimer',
              style: TextStyle(color: SportEnergyColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.deleteMeasurement(measurement.id);
      if (!mounted) return;
      setState(() => _history.removeWhere((m) => m.id == measurement.id));
    } on MongoApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Widget _numberField(
    TextEditingController controller,
    String label,
    String unit,
  ) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(
        labelText: label,
        suffixText: unit,
        isDense: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEstimate = _source == 'camera_estimate';
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Mesures corporelles'),
        backgroundColor: SportEnergyColors.background,
      ),
      body: RefreshIndicator(
        onRefresh: _loadHistory,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SportEnergyCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Nouvelle mesure',
                    style: SportEnergyTextStyles.sectionTitle,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Saisie manuelle'),
                        selected: _source == 'manual',
                        selectedColor: SportEnergyColors.lime,
                        labelStyle: TextStyle(
                          color: _source == 'manual'
                              ? SportEnergyColors.onLime
                              : SportEnergyColors.textSecondary,
                        ),
                        onSelected: (_) => setState(() => _source = 'manual'),
                      ),
                      ChoiceChip(
                        label: const Text('Estimation caméra'),
                        selected: isEstimate,
                        selectedColor: SportEnergyColors.info,
                        labelStyle: TextStyle(
                          color: isEstimate
                              ? SportEnergyColors.onLime
                              : SportEnergyColors.textSecondary,
                        ),
                        onSelected: (_) =>
                            setState(() => _source = 'camera_estimate'),
                      ),
                    ],
                  ),
                  if (isEstimate) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: SportEnergyColors.info.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline,
                              size: 16, color: SportEnergyColors.info),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Une estimation est enregistrée « en attente » et n\'est jamais présentée comme une mesure validée.',
                              style: TextStyle(
                                fontSize: 12,
                                color: SportEnergyColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(10),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date de la mesure',
                        isDense: true,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_displayDate(_isoDate(_measuredDate))),
                          const Icon(Icons.calendar_today_outlined, size: 18),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _numberField(_weightController, 'Poids', 'kg')),
                      const SizedBox(width: 10),
                      Expanded(child: _numberField(_heightController, 'Taille', 'cm')),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _numberField(_waistController, 'Tour de taille', 'cm'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _numberField(
                            _chestController, 'Tour de poitrine', 'cm'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _numberField(_armsController, 'Bras', 'cm')),
                      const SizedBox(width: 10),
                      Expanded(child: _numberField(_thighsController, 'Cuisses', 'cm')),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _numberField(_bodyFatController, 'Masse grasse', '%'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _numberField(
                            _muscleMassController, 'Masse musculaire', 'kg'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _notesController,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optionnel)',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 14),
                  PrimaryActionButton(
                    label: 'Enregistrer les mesures',
                    icon: Icons.add_chart,
                    fullWidth: true,
                    isLoading: _submitting,
                    onPressed: _submitting ? null : _submit,
                  ),
                  if (_lastResult != null) ...[
                    const SizedBox(height: 10),
                    _buildLastResult(),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            const SectionHeader(title: 'Historique des mesures'),
            const SizedBox(height: 10),
            if (!AthleteProfileService.isAvailable)
              const Text(
                'Connectez-vous au serveur pour consulter votre historique.',
                style: SportEnergyTextStyles.bodyMuted,
              )
            else if (_loadingHistory)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_historyError != null)
              ErrorState(message: _historyError!, onRetry: _loadHistory)
            else if (_history.isEmpty)
              const EmptyState(
                icon: Icons.straighten_outlined,
                title: 'Aucune mesure enregistrée',
                subtitle: 'Ajoutez votre première mesure pour suivre votre évolution.',
              )
            else
              ..._history.map(_buildHistoryTile),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildLastResult() {
    final bmi = _lastResult?['bmi'];
    if (bmi is! Map) return const SizedBox.shrink();
    final value = (bmi['value'] as num?)?.toDouble();
    if (value == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: SportEnergyColors.emerald.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: SportEnergyColors.emerald.withValues(alpha: 0.4),
        ),
      ),
      child: Text(
        'IMC calculé : ${value.toStringAsFixed(1)} • ${bmi['category'] ?? '—'}'
        '${bmi['applicable'] == false ? ' (non interprété avant 18 ans)' : ''}',
        style: const TextStyle(
          fontSize: 13,
          color: SportEnergyColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildHistoryTile(AthleteMeasurement measurement) {
    final statusColor = measurement.isPending
        ? SportEnergyColors.warning
        : measurement.isValidated
            ? SportEnergyColors.success
            : SportEnergyColors.error;
    return SportEnergyCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      AthleteMeasurement.typeLabel(measurement.type),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: SportEnergyColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${_formatValue(measurement.value)} ${measurement.unit}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: SportEnergyColors.lime,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${_displayDate(measurement.measuredDate)} • ${AthleteMeasurement.sourceLabel(measurement.source)}',
                  style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    StatusBadge(
                      label: AthleteMeasurement.validationLabel(
                        measurement.validationStatus,
                      ),
                      color: statusColor,
                    ),
                    if (measurement.isEstimated)
                      const StatusBadge(
                        label: 'Estimation',
                        color: SportEnergyColors.info,
                      ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Supprimer',
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: () => _delete(measurement),
          ),
        ],
      ),
    );
  }

  static String _formatValue(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(1);
  }
}
