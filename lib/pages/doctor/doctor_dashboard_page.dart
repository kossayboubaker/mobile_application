import 'package:material_ui/material_ui.dart';
import '../../models/utilisateur.dart';
import '../../services/database_helper.dart';
import '../../services/user_directory_repository.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';
import '../../widgets/charts/sport_bi_charts.dart';
import '../../widgets/common/sport_energy_ui.dart';

/// Médecin / santé : suivi des athlètes, signalements de douleur et charge RPE.
class DoctorDashboardPage extends StatefulWidget {
  const DoctorDashboardPage({super.key});

  @override
  State<DoctorDashboardPage> createState() => _DoctorDashboardPageState();
}

class _DoctorDashboardPageState extends State<DoctorDashboardPage> {
  final DatabaseHelper _db = DatabaseHelper();

  List<Utilisateur> _patients = const [];
  List<Map<String, Object?>> _painReports = const [];
  List<Map<String, Object?>> _rpeSessions = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      List<Utilisateur> patients;
      try {
        patients = await const UserDirectoryRepository().fetchByRole('Athlete');
      } catch (_) {
        try {
          final local = await _db.getAllUsers();
          patients = local
              .where((u) => u.role.toLowerCase().contains('athlete'))
              .toList();
        } catch (_) {
          patients = const [];
        }
      }
      final pain = await _db.getAllPainReports();
      final rpe = await _db.getAllRpeSessions();
      if (!mounted) return;
      setState(() {
        _patients = patients;
        _painReports = pain;
        _rpeSessions = rpe;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de charger le dossier médical.';
        _loading = false;
      });
    }
  }

  String _patientName(String? userId) {
    if (userId == null) return 'Athlète';
    for (final p in _patients) {
      if (p.idUtilisateur == userId) return '${p.prenom} ${p.nom}'.trim();
    }
    return 'Athlète ${userId.length > 6 ? userId.substring(0, 6) : userId}';
  }

  double? _imc(Utilisateur u) {
    if (u.weight == null || u.height == null || u.height! <= 0) return null;
    final h = u.height! / 100;
    return u.weight! / (h * h);
  }

  String _imcCategory(double? imc) {
    if (imc == null) return 'N/A';
    if (imc < 18.5) return 'Sous-poids';
    if (imc < 25) return 'Normal';
    if (imc < 30) return 'Surpoids';
    return 'Obésité';
  }

  Color _intensityColor(int intensity) {
    if (intensity >= 7) return SportEnergyColors.error;
    if (intensity >= 4) return SportEnergyColors.warning;
    return SportEnergyColors.emerald;
  }

  String _shortDate(Object? raw) {
    final text = raw?.toString() ?? '';
    return text.length >= 10 ? text.substring(0, 10) : text;
  }

  @override
  Widget build(BuildContext context) {
    final criticalCount = _painReports
        .where((r) => ((r['intensity'] as num?)?.toInt() ?? 0) >= 7)
        .length;
    final avgRpe = _rpeSessions.isEmpty
        ? null
        : _rpeSessions.fold<double>(
                0, (sum, s) => sum + ((s['rpe'] as num?)?.toDouble() ?? 0)) /
            _rpeSessions.length;

    final Map<String, int> zoneCounts = {};
    for (final report in _painReports) {
      final zone = (report['zone'] as String?)?.trim();
      final key = (zone == null || zone.isEmpty) ? 'Autre' : zone;
      zoneCounts[key] = (zoneCounts[key] ?? 0) + 1;
    }
    final zoneSlices = zoneCounts.entries.toList().asMap().entries.map((e) {
      return BiCategoryValue(
        label: e.value.key,
        value: e.value.value.toDouble(),
        color: SportEnergyColors
            .chartSeries[e.key % SportEnergyColors.chartSeries.length],
      );
    }).toList();

    final Map<String, List<double>> rpeByPatient = {};
    for (final session in _rpeSessions) {
      final id = session['userId']?.toString() ?? '';
      rpeByPatient.putIfAbsent(id, () => []).add(
            (session['rpe'] as num?)?.toDouble() ?? 0,
          );
    }
    final rpeBars = rpeByPatient.entries.take(6).toList().asMap().entries.map((e) {
      final values = e.value.value;
      final avg = values.isEmpty
          ? 0.0
          : values.reduce((a, b) => a + b) / values.length;
      final fullName = _patientName(e.value.key);
      return BiCategoryValue(
        label: fullName.length > 10 ? fullName.substring(0, 10) : fullName,
        value: double.parse(avg.toStringAsFixed(1)),
        color: SportEnergyColors
            .chartSeries[e.key % SportEnergyColors.chartSeries.length],
      );
    }).toList();

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Médecin BI'),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: SportEnergyColors.lime),
            tooltip: 'Actualiser',
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: _loading
          ? const LoadingState(message: 'Chargement du dossier médical...')
          : _error != null
              ? ErrorState(message: _error!, onRetry: _load)
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(SportEnergySpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Interactive3DTiltCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const StatusBadge(
                              label: 'SUIVI SANTÉ & RÉCUPÉRATION',
                              icon: Icons.medical_services_outlined,
                              color: SportEnergyColors.info,
                            ),
                            const SizedBox(height: SportEnergySpacing.md),
                            const Text(
                              'Espace Médecin',
                              style: SportEnergyTextStyles.displayLarge,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Surveillez les blessures, la charge d’effort (RPE) et la composition corporelle des athlètes.',
                              style: SportEnergyTextStyles.bodyMuted,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: BiKpiSparkCard(
                              icon: Icons.people_outline_rounded,
                              label: 'Athlètes',
                              value: '${_patients.length}',
                              accentColor: SportEnergyColors.lime,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: BiKpiSparkCard(
                              icon: Icons.healing_outlined,
                              label: 'Douleurs',
                              value: '${_painReports.length}',
                              accentColor: SportEnergyColors.warning,
                              badgeText:
                                  criticalCount > 0 ? '$criticalCount ⚠' : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: BiKpiSparkCard(
                              icon: Icons.monitor_heart_outlined,
                              label: 'RPE moyen',
                              value: avgRpe == null
                                  ? 'N/A'
                                  : avgRpe.toStringAsFixed(1),
                              accentColor: SportEnergyColors.emerald,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      BiChartCard(
                        title: 'Zones de douleur signalées',
                        subtitle: '${_painReports.length} signalement(s)',
                        child: BiDonutBreakdownChart(
                          slices: zoneSlices,
                          centerLabel: 'cas',
                          emptyMessage: 'Aucune douleur signalée.',
                        ),
                      ),
                      const SizedBox(height: 16),
                      BiChartCard(
                        title: 'Charge RPE moyenne par athlète',
                        subtitle: '${_rpeSessions.length} séance(s) évaluée(s)',
                        height: 185,
                        child: BiBarComparisonChart(
                          items: rpeBars,
                          unitSuffix: '',
                          emptyMessage: 'Aucune session RPE enregistrée.',
                        ),
                      ),
                      const SizedBox(height: 24),
                      const SectionHeader(title: 'Signalements récents'),
                      const SizedBox(height: 12),
                      if (_painReports.isEmpty)
                        const SportEnergyCard(
                          child: EmptyState(
                            icon: Icons.check_circle_outline,
                            title: 'Aucune douleur signalée',
                            subtitle: 'Les athlètes n’ont rien déclaré pour le moment.',
                          ),
                        )
                      else
                        ..._painReports.take(5).map(_buildPainTile),
                      const SizedBox(height: 20),
                      const SectionHeader(title: 'Dernières séances RPE'),
                      const SizedBox(height: 12),
                      if (_rpeSessions.isEmpty)
                        const SportEnergyCard(
                          child: EmptyState(
                            icon: Icons.speed_outlined,
                            title: 'Aucune session RPE',
                            subtitle: 'Les évaluations d’effort apparaîtront ici.',
                          ),
                        )
                      else
                        ..._rpeSessions.take(5).map(_buildRpeTile),
                      const SizedBox(height: 20),
                      const SectionHeader(title: 'Dossier athlètes'),
                      const SizedBox(height: 12),
                      if (_patients.isEmpty)
                        const SportEnergyCard(
                          child: EmptyState(
                            icon: Icons.person_search_outlined,
                            title: 'Aucun athlète',
                            subtitle: 'Les comptes athlètes apparaîtront ici.',
                          ),
                        )
                      else
                        ..._patients.take(10).map(_buildPatientTile),
                    ],
                  ),
                ),
    );
  }

  Widget _buildPainTile(Map<String, Object?> report) {
    final intensity = (report['intensity'] as num?)?.toInt() ?? 0;
    final color = _intensityColor(intensity);
    return SportEnergyCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$intensity',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_patientName(report['userId']?.toString())} · ${report['zone'] ?? 'Zone inconnue'}',
                  style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${report['type'] ?? 'Douleur'} · ${report['duration'] ?? 'durée n/a'} · ${_shortDate(report['reportedAt'])}',
                  style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (intensity >= 7) ...[
            const SizedBox(width: 8),
            const StatusBadge(
              label: 'Critique',
              color: SportEnergyColors.error,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRpeTile(Map<String, Object?> session) {
    final rpe = (session['rpe'] as num?)?.toInt() ?? 0;
    return SportEnergyCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _patientName(session['userId']?.toString()),
                  style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'Sommeil: ${session['sleep'] ?? 'n/a'} · Ressenti: ${session['feeling'] ?? 'n/a'} · ${_shortDate(session['recordedAt'])}',
                  style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge(
            label: 'RPE $rpe/10',
            color: _intensityColor(rpe),
          ),
        ],
      ),
    );
  }

  Widget _buildPatientTile(Utilisateur patient) {
    final imc = _imc(patient);
    return SportEnergyCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: SportEnergyColors.info.withValues(alpha: 0.18),
            child: Text(
              '${patient.prenom.isNotEmpty ? patient.prenom[0] : ''}${patient.nom.isNotEmpty ? patient.nom[0] : ''}'
                  .toUpperCase(),
              style: const TextStyle(
                color: SportEnergyColors.info,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${patient.prenom} ${patient.nom}'.trim(),
                  style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  imc == null
                      ? 'Taille/poids non renseignés'
                      : 'IMC ${imc.toStringAsFixed(1)} · ${patient.weight?.toStringAsFixed(1) ?? '?'} kg · ${patient.height?.toStringAsFixed(0) ?? '?'} cm',
                  style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge(
            label: _imcCategory(imc),
            color: imc == null
                ? SportEnergyColors.textSecondary
                : _imcCategory(imc) == 'Normal'
                    ? SportEnergyColors.lime
                    : SportEnergyColors.warning,
          ),
        ],
      ),
    );
  }
}
