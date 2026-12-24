import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/athlete_profile.dart';
import '../../providers/auth_provider.dart';
import '../../services/athlete_profile_service.dart';
import '../../services/mongo_api_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';

/// Étape 1 Phase 3 — Profil sportif intelligent (données physiques privées).
class SmartAthleteProfilePage extends StatefulWidget {
  const SmartAthleteProfilePage({super.key});

  @override
  State<SmartAthleteProfilePage> createState() =>
      _SmartAthleteProfilePageState();
}

class _SmartAthleteProfilePageState extends State<SmartAthleteProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _service = const AthleteProfileService();

  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _experienceController = TextEditingController();
  final _sportsController = TextEditingController();
  final _trainingController = TextEditingController();
  final _equipmentController = TextEditingController();
  final _dietController = TextEditingController();
  final _restrictionsController = TextEditingController();
  final _minutesController = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  String? _error;
  AthleteProfile? _profile;

  DateTime? _birthDate;
  String? _gender;
  String? _sportLevel;
  final Set<String> _goals = {};
  int _daysPerWeek = 3;
  final Set<String> _preferredDays = {};
  final List<DeclaredInjury> _injuries = [];
  bool _shareWithCoach = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _experienceController.dispose();
    _sportsController.dispose();
    _trainingController.dispose();
    _equipmentController.dispose();
    _dietController.dispose();
    _restrictionsController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    if (!AthleteProfileService.isAvailable) {
      final user = Provider.of<AuthProvider>(context, listen: false).user;
      _applyProfile(
        AthleteProfile(
          userId: user?.idUtilisateur ?? '',
          nom: user?.nom ?? '',
          prenom: user?.prenom ?? '',
        ),
      );
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final profile = await _service.getProfile();
      _applyProfile(profile);
      if (mounted) setState(() => _loading = false);
    } on MongoApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    }
  }

  void _applyProfile(AthleteProfile profile) {
    _profile = profile;
    _nomController.text = profile.nom;
    _prenomController.text = profile.prenom;
    _heightController.text = profile.heightCm?.toStringAsFixed(1) ?? '';
    _weightController.text = profile.currentWeightKg?.toStringAsFixed(1) ?? '';
    _experienceController.text =
        profile.experienceYears?.toStringAsFixed(1) ?? '';
    _sportsController.text = profile.sportsPracticed.join(', ');
    _trainingController.text = profile.trainingPreferences.join(', ');
    _equipmentController.text = profile.availableEquipment.join(', ');
    _dietController.text = profile.dietaryPreferences.join(', ');
    _restrictionsController.text = profile.restrictions.join(', ');
    _birthDate = DateTime.tryParse(profile.birthDate ?? '');
    _gender = profile.gender;
    _sportLevel = profile.sportLevel;
    _goals
      ..clear()
      ..addAll(profile.personalGoals);
    _daysPerWeek = profile.weeklyAvailability?.daysPerWeek ?? 3;
    _preferredDays
      ..clear()
      ..addAll(profile.weeklyAvailability?.preferredDays ?? const []);
    _minutesController.text =
        (profile.weeklyAvailability?.minutesPerSession ?? 45).toString();
    _injuries
      ..clear()
      ..addAll(profile.declaredInjuries);
    _shareWithCoach = profile.shareWithCoach;
  }

  static String _isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static String _displayDate(DateTime? date) {
    if (date == null) return 'Non renseignée';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  static int? _ageFrom(DateTime? birth) {
    if (birth == null) return null;
    final now = DateTime.now();
    var age = now.year - birth.year;
    if (now.month < birth.month ||
        (now.month == birth.month && now.day < birth.day)) {
      age -= 1;
    }
    return age;
  }

  List<String> _splitList(String raw) {
    final seen = <String>{};
    final result = <String>[];
    for (final part in raw.split(',')) {
      final value = part.trim();
      if (value.isEmpty) continue;
      if (seen.add(value.toLowerCase())) result.add(value);
    }
    return result;
  }

  double? _parseNumber(String raw) =>
      double.tryParse(raw.trim().replaceAll(',', '.'));

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 25, now.month, now.day),
      firstDate: DateTime(now.year - 120),
      lastDate: DateTime(now.year - 5, now.month, now.day),
      helpText: 'Date de naissance',
    );
    if (picked != null && mounted) {
      setState(() => _birthDate = picked);
    }
  }

  Future<void> _addInjury() async {
    final injury = await showDialog<DeclaredInjury>(
      context: context,
      builder: (ctx) => const _InjuryDialog(),
    );
    if (injury != null) {
      setState(() => _injuries.add(injury));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!AthleteProfileService.isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Connexion au serveur requise pour enregistrer le profil sportif.',
          ),
        ),
      );
      return;
    }
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final profile = AthleteProfile(
      userId: _profile?.userId ?? auth.user?.idUtilisateur ?? '',
      nom: _nomController.text.trim(),
      prenom: _prenomController.text.trim(),
      birthDate: _birthDate == null ? null : _isoDate(_birthDate!),
      gender: _gender,
      heightCm: _parseNumber(_heightController.text),
      currentWeightKg: _parseNumber(_weightController.text),
      sportLevel: _sportLevel,
      experienceYears: _parseNumber(_experienceController.text),
      sportsPracticed: _splitList(_sportsController.text),
      personalGoals: _goals.toList(),
      weeklyAvailability: _minutesController.text.trim().isEmpty
          ? null
          : WeeklyAvailability(
              daysPerWeek: _daysPerWeek,
              minutesPerSession:
                  int.tryParse(_minutesController.text.trim()) ?? 45,
              preferredDays: _preferredDays.toList(),
            ),
      trainingPreferences: _splitList(_trainingController.text),
      availableEquipment: _splitList(_equipmentController.text),
      dietaryPreferences: _splitList(_dietController.text),
      restrictions: _splitList(_restrictionsController.text),
      declaredInjuries: List<DeclaredInjury>.from(_injuries),
      shareWithCoach: _shareWithCoach,
    );

    setState(() => _saving = true);
    try {
      final saved = await _service.saveProfile(profile);
      _applyProfile(saved);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Profil sportif enregistré (${saved.profileCompleteness} % complété).',
          ),
        ),
      );
    } on MongoApiException catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  String? _validateNumber(
    String? raw, {
    required double min,
    required double max,
  }) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return null;
    final value = _parseNumber(text);
    if (value == null) return 'Valeur numérique invalide';
    if (value < min || value > max) {
      return 'Entre $min et $max';
    }
    return null;
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text, style: SportEnergyTextStyles.sectionTitle),
      );

  InputDecoration _fieldDecoration(String label, {String? hint, String? suffix}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: suffix,
      isDense: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final age = _ageFrom(_birthDate);
    final bmi = _profile?.bmi;

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Profil Sportif Intelligent'),
        backgroundColor: SportEnergyColors.background,
      ),
      body: _loading
          ? const LoadingState(message: 'Chargement du profil sportif…')
          : _error != null
              ? ErrorState(message: _error!, onRetry: _load)
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildPrivacyBanner(),
                        const SizedBox(height: 12),
                        if (!AthleteProfileService.isAvailable) ...[
                          _buildOfflineBanner(),
                          const SizedBox(height: 12),
                        ],
                        if (_profile != null) ...[
                          _buildCompleteness(_profile!),
                          const SizedBox(height: 12),
                        ],
                        _buildIdentityCard(age, bmi),
                        const SizedBox(height: 14),
                        _buildSportCard(),
                        const SizedBox(height: 14),
                        _buildGoalsCard(),
                        const SizedBox(height: 14),
                        _buildAvailabilityCard(),
                        const SizedBox(height: 14),
                        _buildPreferencesCard(),
                        const SizedBox(height: 14),
                        _buildHealthCard(),
                        const SizedBox(height: 18),
                        PrimaryActionButton(
                          label: 'Enregistrer mon profil',
                          icon: Icons.save_outlined,
                          fullWidth: true,
                          isLoading: _saving,
                          onPressed: _saving ? null : _save,
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildPrivacyBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SportEnergyColors.emerald.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: SportEnergyColors.emerald.withValues(alpha: 0.5),
        ),
      ),
      child: const Row(
        children: [
          Icon(Icons.lock_outline, color: SportEnergyColors.emerald, size: 18),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Données physiques privées — visibles uniquement par vous.',
              style: TextStyle(
                fontSize: 12,
                color: SportEnergyColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SportEnergyColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: SportEnergyColors.warning.withValues(alpha: 0.5),
        ),
      ),
      child: const Row(
        children: [
          Icon(Icons.cloud_off, color: SportEnergyColors.warning, size: 18),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Serveur non connecté : le profil sportif ne peut pas être synchronisé.',
              style: TextStyle(fontSize: 12, color: SportEnergyColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompleteness(AthleteProfile profile) {
    final ratio = (profile.profileCompleteness / 100).clamp(0.0, 1.0);
    return SportEnergyCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Complétion du profil', style: SportEnergyTextStyles.label),
              Text(
                '${profile.profileCompleteness} %',
                style: const TextStyle(
                  color: SportEnergyColors.lime,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: SportEnergyColors.surfaceElevated,
              color: SportEnergyColors.lime,
            ),
          ),
          if (profile.age != null || profile.bmi != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (profile.age != null)
                  StatusBadge(
                    label: '${profile.age} ans',
                    color: SportEnergyColors.info,
                  ),
                if (profile.bmi != null)
                  StatusBadge(
                    label:
                        'IMC ${profile.bmi!.toStringAsFixed(1)} • ${profile.bmiCategory ?? '—'}',
                    color: SportEnergyColors.emerald,
                  ),
                if (profile.sportLevel != null)
                  StatusBadge(
                    label: AthleteProfile.sportLevelLabel(profile.sportLevel),
                    color: SportEnergyColors.lime,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIdentityCard(int? age, double? bmi) {
    return SportEnergyCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Identité et profil physique'),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _nomController,
                  decoration: _fieldDecoration('Nom'),
                  textInputAction: TextInputAction.next,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _prenomController,
                  decoration: _fieldDecoration('Prénom'),
                  textInputAction: TextInputAction.next,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickBirthDate,
            borderRadius: BorderRadius.circular(10),
            child: InputDecorator(
              decoration: _fieldDecoration('Date de naissance'),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_displayDate(_birthDate)),
                  Row(
                    children: [
                      if (age != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(
                            '$age ans',
                            style: const TextStyle(
                              color: SportEnergyColors.lime,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      const Icon(Icons.calendar_today_outlined, size: 18),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _gender,
            decoration: _fieldDecoration('Genre'),
            items: [
              ...AthleteProfile.genderOptions.map(
                (token) => DropdownMenuItem(
                  value: token,
                  child: Text(AthleteProfile.genderLabel(token)),
                ),
              ),
            ],
            onChanged: (value) => setState(() => _gender = value),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _heightController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: _fieldDecoration('Taille', suffix: 'cm'),
                  validator: (value) => _validateNumber(
                    value,
                    min: 50,
                    max: 280,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _weightController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: _fieldDecoration('Poids actuel', suffix: 'kg'),
                  validator: (value) => _validateNumber(
                    value,
                    min: 2,
                    max: 650,
                  ),
                ),
              ),
            ],
          ),
          if (bmi != null) ...[
            const SizedBox(height: 8),
            Text(
              'IMC calculé par le serveur : ${bmi.toStringAsFixed(1)} (${_profile?.bmiCategory ?? '—'})',
              style: SportEnergyTextStyles.bodyMuted,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSportCard() {
    return SportEnergyCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Niveau et expérience sportive'),
          DropdownButtonFormField<String>(
            initialValue: AthleteProfile.sportLevels.contains(_sportLevel)
                ? _sportLevel
                : null,
            decoration: _fieldDecoration('Niveau sportif'),
            items: [
              ...AthleteProfile.sportLevels.map(
                (token) => DropdownMenuItem(
                  value: token,
                  child: Text(AthleteProfile.sportLevelLabel(token)),
                ),
              ),
            ],
            onChanged: (value) => setState(() => _sportLevel = value),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _experienceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            decoration: _fieldDecoration(
              'Expérience sportive',
              suffix: 'années',
            ),
            validator: (value) => _validateNumber(value, min: 0, max: 70),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _sportsController,
            decoration: _fieldDecoration(
              'Sports pratiqués',
              hint: 'musculation, course, natation…',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _trainingController,
            decoration: _fieldDecoration(
              "Préférences d'entraînement",
              hint: 'gym, cardio, HIIT…',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _equipmentController,
            decoration: _fieldDecoration(
              'Équipement disponible',
              hint: 'haltères, barre, machines…',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalsCard() {
    return SportEnergyCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Objectifs personnels'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AthleteProfile.goalTypes.map((type) {
              final selected = _goals.contains(type);
              return FilterChip(
                label: Text(AthleteProfile.goalTypeLabel(type)),
                selected: selected,
                selectedColor: SportEnergyColors.lime.withValues(alpha: 0.25),
                checkmarkColor: SportEnergyColors.lime,
                side: BorderSide(
                  color: selected
                      ? SportEnergyColors.lime
                      : SportEnergyColors.outline,
                ),
                labelStyle: TextStyle(
                  fontSize: 12,
                  color: selected
                      ? SportEnergyColors.lime
                      : SportEnergyColors.textSecondary,
                ),
                onSelected: (value) {
                  setState(() {
                    if (value) {
                      _goals.add(type);
                    } else {
                      _goals.remove(type);
                    }
                  });
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailabilityCard() {
    return SportEnergyCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Disponibilité hebdomadaire'),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Jours par semaine', style: SportEnergyTextStyles.label),
              Text(
                '$_daysPerWeek j/sem.',
                style: const TextStyle(
                  color: SportEnergyColors.lime,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            value: _daysPerWeek.toDouble(),
            min: 0,
            max: 7,
            divisions: 7,
            activeColor: SportEnergyColors.lime,
            label: '$_daysPerWeek',
            onChanged: (value) => setState(() => _daysPerWeek = value.round()),
          ),
          const SizedBox(height: 4),
          TextFormField(
            controller: _minutesController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: _fieldDecoration(
              'Durée par séance',
              suffix: 'min',
            ),
            validator: (value) {
              final text = (value ?? '').trim();
              if (text.isEmpty) return null;
              final minutes = int.tryParse(text);
              if (minutes == null || minutes < 10 || minutes > 300) {
                return 'Entre 10 et 300 minutes';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          const Text('Jours préférés', style: SportEnergyTextStyles.label),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: AthleteProfile.dayKeys.map((day) {
              final selected = _preferredDays.contains(day);
              return FilterChip(
                label: Text(AthleteProfile.dayLabel(day)),
                selected: selected,
                showCheckmark: false,
                selectedColor: SportEnergyColors.lime,
                backgroundColor: SportEnergyColors.surfaceElevated,
                labelStyle: TextStyle(
                  fontSize: 12,
                  color: selected
                      ? SportEnergyColors.onLime
                      : SportEnergyColors.textSecondary,
                ),
                onSelected: (value) {
                  setState(() {
                    if (value) {
                      _preferredDays.add(day);
                    } else {
                      _preferredDays.remove(day);
                    }
                  });
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPreferencesCard() {
    return SportEnergyCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Alimentation et restrictions'),
          TextFormField(
            controller: _dietController,
            decoration: _fieldDecoration(
              'Préférences alimentaires',
              hint: 'végétarien, sans lactose…',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _restrictionsController,
            decoration: _fieldDecoration(
              'Restrictions alimentaires',
              hint: 'allergie aux fruits à coque…',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthCard() {
    return SportEnergyCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Blessures déclarées'),
          if (_injuries.isEmpty)
            const Text(
              'Aucune blessure déclarée.',
              style: SportEnergyTextStyles.bodyMuted,
            )
          else
            ..._injuries.asMap().entries.map((entry) {
              final injury = entry.value;
              return Material(
                color: Colors.transparent,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.healing_outlined,
                    color: SportEnergyColors.warning,
                  ),
                  title: Text(injury.zone),
                  subtitle: Text(
                    [
                      if (injury.description != null &&
                          injury.description!.isNotEmpty)
                        injury.description!,
                      if (injury.since != null && injury.since!.isNotEmpty)
                        'Depuis : ${injury.since}',
                    ].join(' • '),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () => setState(() => _injuries.removeAt(entry.key)),
                  ),
                ),
              );
            }),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _addInjury,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Ajouter une blessure'),
          ),
          const SizedBox(height: 12),
          Material(
            color: Colors.transparent,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _shareWithCoach,
              activeThumbColor: SportEnergyColors.lime,
              title: const Text('Partager avec mon coach'),
              subtitle: const Text(
                'Lecture seule, uniquement pour les coachs autorisés.',
                style: SportEnergyTextStyles.bodyMuted,
              ),
              onChanged: (value) => setState(() => _shareWithCoach = value),
            ),
          ),
        ],
      ),
    );
  }
}

class _InjuryDialog extends StatefulWidget {
  const _InjuryDialog();

  @override
  State<_InjuryDialog> createState() => _InjuryDialogState();
}

class _InjuryDialogState extends State<_InjuryDialog> {
  final _zoneController = TextEditingController();
  final _descController = TextEditingController();
  final _sinceController = TextEditingController();

  @override
  void dispose() {
    _zoneController.dispose();
    _descController.dispose();
    _sinceController.dispose();
    super.dispose();
  }

  void _submit() {
    final zone = _zoneController.text.trim();
    if (zone.isEmpty) {
      Navigator.pop(context);
      return;
    }
    final description = _descController.text.trim();
    final since = _sinceController.text.trim();
    Navigator.pop(
      context,
      DeclaredInjury(
        zone: zone,
        description: description.isEmpty ? null : description,
        since: since.isEmpty ? null : since,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Déclarer une blessure'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _zoneController,
              decoration: const InputDecoration(
                labelText: 'Zone (ex. genou, épaule)',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descController,
              decoration: const InputDecoration(
                labelText: 'Description (optionnel)',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _sinceController,
              decoration: const InputDecoration(
                labelText: 'Depuis (optionnel)',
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
          onPressed: _submit,
          child: const Text('Ajouter'),
        ),
      ],
    );
  }
}
