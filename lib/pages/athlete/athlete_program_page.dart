import 'package:material_ui/material_ui.dart';

import '../../models/athlete_program.dart';
import '../../services/athlete_program_service.dart';
import '../../services/mongo_api_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';

/// Phase 3 (§2) — Moteur de programme adaptatif : aperçu déterministe,
/// activation versionnée (validation humaine), historique et adaptation
/// indicative. Aucune écriture n'est déclenchée sans action explicite.
class AthleteProgramPage extends StatefulWidget {
  const AthleteProgramPage({super.key});

  @override
  State<AthleteProgramPage> createState() => _AthleteProgramPageState();
}

class _AthleteProgramPageState extends State<AthleteProgramPage> {
  final _service = const AthleteProgramService();

  bool _loading = true;
  String? _error;

  AthleteProgram? _current;
  ProgramHistory _history = const ProgramHistory();
  ProgramAdaptation? _adaptation;

  AthleteProgram? _preview;
  bool _generatingPreview = false;
  String? _previewError;
  bool _activating = false;

  String? _historyError;
  String? _adaptationError;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
      _historyError = null;
      _adaptationError = null;
    });
    if (!AthleteProgramService.isAvailable) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    await Future.wait<void>([_loadCurrent(), _loadHistory(), _loadAdaptation()]);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadCurrent() async {
    try {
      final current = await _service.getCurrent();
      if (mounted) setState(() => _current = current);
    } on MongoApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _loadHistory() async {
    try {
      final history = await _service.history(limit: 50);
      if (mounted) setState(() => _history = history);
    } on MongoApiException catch (error) {
      if (mounted) setState(() => _historyError = error.message);
    }
  }

  Future<void> _loadAdaptation() async {
    try {
      final adaptation = await _service.getAdaptation();
      if (mounted) setState(() => _adaptation = adaptation);
    } on MongoApiException catch (error) {
      if (mounted) setState(() => _adaptationError = error.message);
    }
  }

  Future<void> _generatePreview() async {
    setState(() {
      _generatingPreview = true;
      _previewError = null;
    });
    try {
      final preview = await _service.generatePreview();
      if (mounted) {
        setState(() {
          _preview = preview;
          _generatingPreview = false;
        });
      }
    } on MongoApiException catch (error) {
      if (mounted) {
        setState(() {
          _previewError = error.message;
          _generatingPreview = false;
        });
      }
    }
  }

  Future<void> _activate(AthleteProgram program) async {
    final data = await showDialog<_ActivationData>(
      context: context,
      builder: (_) => const _ActivateProgramDialog(),
    );
    if (data == null || !mounted) return;
    setState(() => _activating = true);
    try {
      final activated = await _service.activate(
        label: data.label,
        note: data.note,
      );
      if (!mounted) return;
      setState(() {
        _current = activated;
        _activating = false;
      });
      await Future.wait<void>([_loadHistory(), _loadAdaptation()]);
      if (mounted) {
        _showMessage(
          'Programme activé — version ${activated.version ?? 1}. '
          'Les versions précédentes sont conservées.',
        );
      }
    } on MongoApiException catch (error) {
      if (!mounted) return;
      setState(() => _activating = false);
      _showMessage(error.message);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _openVersion(ProgramVersionSummary summary) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _ProgramVersionPage(versionId: summary.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: SportEnergyColors.background,
        appBar: AppBar(
          title: const Text('Programme d\'entraînement'),
          backgroundColor: SportEnergyColors.background,
          actions: [
            IconButton(
              tooltip: 'Rafraîchir',
              onPressed: _loading ? null : _loadAll,
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Aperçu'),
              Tab(text: 'Programme actif'),
              Tab(text: 'Historique'),
              Tab(text: 'Adaptation'),
            ],
          ),
        ),
        body: !AthleteProgramService.isAvailable
            ? const EmptyState(
                icon: Icons.cloud_off,
                title: 'Serveur non connecté',
                subtitle:
                    'Le générateur de programme nécessite une connexion au serveur Sport Energy.',
              )
            : _loading
                ? const LoadingState(message: 'Chargement du programme…')
                : _error != null
                    ? ErrorState(message: _error!, onRetry: _loadAll)
                    : TabBarView(
                        children: [
                          _buildPreviewTab(),
                          _buildCurrentTab(),
                          _buildHistoryTab(),
                          _buildAdaptationTab(),
                        ],
                      ),
      ),
    );
  }

  // ---------- Onglet Aperçu ----------

  Widget _buildPreviewTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SportEnergyColors.info.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SportEnergyColors.info.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.visibility_outlined, size: 18, color: SportEnergyColors.info),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Aperçu : rien n\'est enregistré en base tant que vous n\'activez pas le programme.',
                  style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PrimaryActionButton(
          label: _preview == null ? 'Générer un programme' : 'Régénérer l\'aperçu',
          icon: Icons.auto_awesome_outlined,
          isLoading: _generatingPreview,
          onPressed: _generatingPreview ? null : _generatePreview,
        ),
        const SizedBox(height: 16),
        if (_generatingPreview)
          const LoadingState(message: 'Génération du programme…')
        else if (_previewError != null)
          ErrorState(message: _previewError!, onRetry: _generatePreview)
        else if (_preview == null)
          const EmptyState(
            icon: Icons.auto_awesome_outlined,
            title: 'Aucun aperçu généré',
            subtitle:
                'Générez un programme déterministe basé sur votre profil, vos objectifs et votre matériel.',
          )
        else ...[
          _ProgramBody(program: _preview!),
          const SizedBox(height: 16),
          PrimaryActionButton(
            label: 'Activer ce programme',
            icon: Icons.check_circle_outline,
            isLoading: _activating,
            onPressed: _activating ? null : () => _activate(_preview!),
          ),
          const SizedBox(height: 8),
          Text(
            'L\'activation crée une nouvelle version ; elle ne modifie jamais les versions précédentes.',
            style: SportEnergyTextStyles.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  // ---------- Onglet Programme actif ----------

  Widget _buildCurrentTab() {
    final current = _current;
    if (current == null) {
      return EmptyState(
        icon: Icons.fitness_center_outlined,
        title: 'Aucun programme actif',
        subtitle:
            'Générez un aperçu puis activez-le pour créer votre première version.',
        actionLabel: 'Aller à l\'aperçu',
        onAction: () => DefaultTabController.of(context).animateTo(0),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SportEnergyColors.lime.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SportEnergyColors.lime.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_outlined, size: 18, color: SportEnergyColors.lime),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Version active ${current.version ?? 1}'
                    '${current.label != null ? ' — ${current.label}' : ''}'
                    '${current.activatedAt != null ? ' · activée le ${_fmtDate(current.activatedAt)}' : ''}',
                    style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _ProgramBody(program: current),
        ],
      ),
    );
  }

  // ---------- Onglet Historique ----------

  Widget _buildHistoryTab() {
    if (_historyError != null) {
      return ErrorState(message: _historyError!, onRetry: _loadHistory);
    }
    if (_history.items.isEmpty) {
      return const EmptyState(
        icon: Icons.history,
        title: 'Aucune version enregistrée',
        subtitle: 'L\'historique apparaîtra après votre première activation.',
      );
    }
    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text(
            '${_history.total} version(s) conservée(s) — les anciennes versions ne sont jamais supprimées.',
            style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12),
          ),
          const SizedBox(height: 12),
          ..._history.items.map(
            (item) => SportEnergyCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              borderColor: (item.isActive
                      ? SportEnergyColors.lime
                      : SportEnergyColors.outline)
                  .withValues(alpha: 0.4),
              onTap: () => _openVersion(item),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'v${item.version} — ${item.label}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: SportEnergyColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            StatusBadge(
                              label: item.statusLabel,
                              color: item.isActive
                                  ? SportEnergyColors.lime
                                  : SportEnergyColors.textSecondary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Créée le ${_fmtDate(item.createdAt)}'
                          '${item.weeklySessions > 0 ? ' · ${item.weeklySessions} séance(s)/sem.' : ''}'
                          '${item.supersededAt != null ? ' · remplacée le ${_fmtDate(item.supersededAt)}' : ''}',
                          style: SportEnergyTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: SportEnergyColors.textSecondary),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Onglet Adaptation ----------

  Widget _buildAdaptationTab() {
    if (_adaptationError != null) {
      return ErrorState(message: _adaptationError!, onRetry: _loadAdaptation);
    }
    final adaptation = _adaptation;
    if (adaptation == null) {
      return const LoadingState(message: 'Chargement de l\'adaptation…');
    }
    if (!adaptation.available) {
      return EmptyState(
        icon: Icons.insights_outlined,
        title: 'Adaptation indisponible',
        subtitle: adaptation.reason.isNotEmpty
            ? adaptation.reason
            : 'Activez un programme et enregistrez quelques séances pour obtenir une recommandation.',
        actionLabel: 'Aller à l\'aperçu',
        onAction: () => DefaultTabController.of(context).animateTo(0),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadAdaptation,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          SportEnergyCard(
            padding: const EdgeInsets.all(16),
            borderColor: _recommendationColor(adaptation.recommendation)
                .withValues(alpha: 0.35),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        adaptation.recommendationLabel,
                        style: SportEnergyTextStyles.sectionTitle,
                      ),
                    ),
                    StatusBadge(
                      label: 'Non appliquée',
                      color: SportEnergyColors.warning,
                      icon: Icons.info_outline,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(adaptation.message, style: SportEnergyTextStyles.bodyMuted),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _Metric(
                      label: 'Adhérence',
                      value: '${adaptation.adherencePercent.toStringAsFixed(0)} %',
                      color: _recommendationColor(adaptation.recommendation),
                    ),
                    const SizedBox(width: 10),
                    _Metric(
                      label: 'Observé / sem.',
                      value: adaptation.observedSessionsPerWeek.toStringAsFixed(1),
                      color: SportEnergyColors.info,
                    ),
                    const SizedBox(width: 10),
                    _Metric(
                      label: 'Cible / sem.',
                      value: '${adaptation.plannedWeeklySessions}',
                      color: SportEnergyColors.emerald,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (adaptation.suggestedWeeklySessions > 0 &&
                    adaptation.suggestedWeeklySessions !=
                        adaptation.plannedWeeklySessions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      'Séances suggérées : ${adaptation.suggestedWeeklySessions} par semaine '
                      '(actuellement ${adaptation.plannedWeeklySessions}).',
                      style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12.5),
                    ),
                  ),
                const Text('Justification', style: SportEnergyTextStyles.label),
                const SizedBox(height: 6),
                ...adaptation.reasons.map(
                  (reason) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('•  ', style: SportEnergyTextStyles.bodyMuted),
                        Expanded(
                          child: Text(reason, style: SportEnergyTextStyles.bodyMuted),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: SportEnergyColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline, size: 16, color: SportEnergyColors.warning),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Aucune modification automatique (autoApplied = false). '
                          '${adaptation.disclaimer}',
                          style: SportEnergyTextStyles.caption,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _recommendationColor(String recommendation) {
    switch (recommendation) {
      case 'progress':
        return SportEnergyColors.success;
      case 'maintain':
        return SportEnergyColors.info;
      case 'deload':
        return SportEnergyColors.warning;
      default:
        return SportEnergyColors.textSecondary;
    }
  }

  static String _fmtDate(String? raw) {
    if (raw == null || raw.isEmpty) return '—';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return '${parsed.day.toString().padLeft(2, '0')}/'
        '${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  }
}

// --------------------------------------------------------------------------- //
// Rendu d'un programme (aperçu ou version active)
// --------------------------------------------------------------------------- //
class _ProgramBody extends StatelessWidget {
  final AthleteProgram program;

  const _ProgramBody({required this.program});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ProgramSummaryCard(program: program),
        const SizedBox(height: 14),
        if (program.rationale.isNotEmpty) ...[
          const Text('Pourquoi ce programme', style: SportEnergyTextStyles.sectionTitle),
          const SizedBox(height: 8),
          SportEnergyCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: program.rationale
                  .map(
                    (line) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle_outline,
                              size: 15, color: SportEnergyColors.lime),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(line, style: SportEnergyTextStyles.bodyMuted),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (program.avoidedMuscles.isNotEmpty || program.missingData.isNotEmpty) ...[
          const Text('Précautions', style: SportEnergyTextStyles.sectionTitle),
          const SizedBox(height: 8),
          SportEnergyCard(
            padding: const EdgeInsets.all(14),
            borderColor: SportEnergyColors.warning.withValues(alpha: 0.35),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (program.avoidedMuscles.isNotEmpty)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.healing_outlined, size: 16, color: SportEnergyColors.error),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Exercices exclus (blessures déclarées) : '
                          '${program.avoidedMuscles.map(_muscleLabel).join(', ')}',
                          style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                if (program.missingData.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline, size: 16, color: SportEnergyColors.warning),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Données de profil manquantes : '
                          '${program.missingData.map(_missingLabel).join(', ')}. '
                          'Complétez votre profil pour affiner le programme.',
                          style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        const Text('Séances de la semaine', style: SportEnergyTextStyles.sectionTitle),
        const SizedBox(height: 8),
        ...program.days.map((day) => _DayCard(day: day)),
        if (program.safetyNotes.isNotEmpty) ...[
          const SizedBox(height: 8),
          SportEnergyCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(Icons.health_and_safety_outlined,
                        size: 16, color: SportEnergyColors.info),
                    SizedBox(width: 6),
                    Text('Consignes de sécurité', style: SportEnergyTextStyles.label),
                  ],
                ),
                const SizedBox(height: 8),
                ...program.safetyNotes.map(
                  (note) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('•  $note', style: SportEnergyTextStyles.caption),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  static String _muscleLabel(String token) => token.replaceAll('_', ' ');

  static String _missingLabel(String key) {
    const labels = {
      'sportLevel': 'niveau sportif',
      'availableEquipment': 'matériel',
      'personalGoals': 'objectifs personnels',
      'birthDate': 'date de naissance',
      'currentWeightKg': 'poids',
      'heightCm': 'taille',
      'weeklyAvailability': 'disponibilité hebdomadaire',
    };
    return labels[key] ?? key;
  }
}

class _ProgramSummaryCard extends StatelessWidget {
  final AthleteProgram program;

  const _ProgramSummaryCard({required this.program});

  @override
  Widget build(BuildContext context) {
    return SportEnergyCard(
      padding: const EdgeInsets.all(16),
      borderColor: SportEnergyColors.lime.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              StatusBadge(
                label: program.isPreview ? 'Aperçu' : 'Actif',
                color: program.isPreview
                    ? SportEnergyColors.info
                    : SportEnergyColors.lime,
                icon: program.isPreview
                    ? Icons.visibility_outlined
                    : Icons.verified_outlined,
              ),
              StatusBadge(
                label: program.levelLabel.isNotEmpty
                    ? program.levelLabel
                    : program.level,
                color: SportEnergyColors.violet,
              ),
              StatusBadge(
                label: program.goalLabel.isNotEmpty ? program.goalLabel : program.goal,
                color: SportEnergyColors.emerald,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Metric(
                label: 'Séances / sem.',
                value: '${program.weeklySessions}',
                color: SportEnergyColors.lime,
              ),
              const SizedBox(width: 10),
              _Metric(
                label: 'Durée / séance',
                value: '${program.sessionMinutes} min',
                color: SportEnergyColors.info,
              ),
              const SizedBox(width: 10),
              _Metric(
                label: 'Volume / sem.',
                value: '${program.estimatedWeeklyMinutes} min',
                color: SportEnergyColors.emerald,
              ),
            ],
          ),
          if (program.equipment.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Matériel utilisé', style: SportEnergyTextStyles.label),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: program.equipment
                  .map((token) => StatusBadge(
                        label: ProgramLabels.equipmentLabel(token),
                        color: SportEnergyColors.textSecondary,
                      ))
                  .toList(),
            ),
          ],
          if (program.restDays.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Jours de repos : ${program.restDays.join(', ')}',
              style: SportEnergyTextStyles.caption,
            ),
          ],
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  final ProgramDay day;

  const _DayCard({required this.day});

  @override
  Widget build(BuildContext context) {
    return SportEnergyCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  day.title.isNotEmpty ? day.title : day.dayLabel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: SportEnergyColors.textPrimary,
                  ),
                ),
              ),
              StatusBadge(
                label: '≈ ${day.estimatedMinutes} min',
                color: SportEnergyColors.textSecondary,
              ),
            ],
          ),
          if (day.targetMuscles.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: day.targetMuscles
                  .map((m) => StatusBadge(
                        label: m.replaceAll('_', ' '),
                        color: SportEnergyColors.textSecondary,
                      ))
                  .toList(),
            ),
          ],
          const SizedBox(height: 10),
          if (day.warmup.isNotEmpty)
            _EntryGroup(title: 'Échauffement', entries: day.warmup),
          if (day.exercises.isNotEmpty)
            _EntryGroup(title: 'Exercices', entries: day.exercises),
          if (day.cooldown.isNotEmpty)
            _EntryGroup(title: 'Retour au calme', entries: day.cooldown),
        ],
      ),
    );
  }
}

class _EntryGroup extends StatelessWidget {
  final String title;
  final List<ProgramExerciseEntry> entries;

  const _EntryGroup({required this.title, required this.entries});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(title, style: SportEnergyTextStyles.label),
        ),
        ...entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 3),
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: SportEnergyColors.lime,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.displayName,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: SportEnergyColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.prescriptionLabel,
                        style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12),
                      ),
                      if (entry.guide.isNotEmpty)
                        Text(
                          entry.guide,
                          style: SportEnergyTextStyles.caption.copyWith(fontSize: 11),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _Metric({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: SportEnergyTextStyles.caption.copyWith(fontSize: 10.5),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------------------- //
// Détail d'une version archivée
// --------------------------------------------------------------------------- //
class _ProgramVersionPage extends StatefulWidget {
  final String versionId;

  const _ProgramVersionPage({required this.versionId});

  @override
  State<_ProgramVersionPage> createState() => _ProgramVersionPageState();
}

class _ProgramVersionPageState extends State<_ProgramVersionPage> {
  final _service = const AthleteProgramService();

  bool _loading = true;
  String? _error;
  AthleteProgram? _program;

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
    try {
      final program = await _service.getVersion(widget.versionId);
      if (mounted) {
        setState(() {
          _program = program;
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

  @override
  Widget build(BuildContext context) {
    final program = _program;
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: Text(program != null ? 'Version ${program.version ?? ''}' : 'Version'),
        backgroundColor: SportEnergyColors.background,
      ),
      body: _loading
          ? const LoadingState(message: 'Chargement de la version…')
          : _error != null
              ? ErrorState(message: _error!, onRetry: _load)
              : program == null
                  ? const EmptyState(
                      icon: Icons.search_off,
                      title: 'Version introuvable',
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                      children: [
                        Row(
                          children: [
                            StatusBadge(
                              label: program.status == 'superseded'
                                  ? 'Remplacée'
                                  : program.isActive
                                      ? 'Active'
                                      : 'Aperçu',
                              color: program.isActive
                                  ? SportEnergyColors.lime
                                  : SportEnergyColors.textSecondary,
                            ),
                            const SizedBox(width: 8),
                            if (program.label != null)
                              Expanded(
                                child: Text(
                                  program.label!,
                                  style: SportEnergyTextStyles.cardTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                        if (program.note != null && program.note!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(program.note!, style: SportEnergyTextStyles.bodyMuted),
                        ],
                        const SizedBox(height: 12),
                        _ProgramBody(program: program),
                      ],
                    ),
    );
  }
}

// --------------------------------------------------------------------------- //
// Dialogue d'activation (validation humaine)
// --------------------------------------------------------------------------- //
class _ActivationData {
  final String? label;
  final String? note;

  const _ActivationData({this.label, this.note});
}

class _ActivateProgramDialog extends StatefulWidget {
  const _ActivateProgramDialog();

  @override
  State<_ActivateProgramDialog> createState() => _ActivateProgramDialogState();
}

class _ActivateProgramDialogState extends State<_ActivateProgramDialog> {
  final _labelController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _labelController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Activer ce programme'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Une nouvelle version sera créée. Les versions précédentes sont conservées.',
            style: SportEnergyTextStyles.caption,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _labelController,
            decoration: const InputDecoration(
              labelText: 'Nom de la version (optionnel)',
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Note (optionnel)',
              isDense: true,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(
            context,
            _ActivationData(
              label: _labelController.text.trim().isEmpty
                  ? null
                  : _labelController.text.trim(),
              note: _noteController.text.trim().isEmpty
                  ? null
                  : _noteController.text.trim(),
            ),
          ),
          child: const Text('Activer'),
        ),
      ],
    );
  }
}
