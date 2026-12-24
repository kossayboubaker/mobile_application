import 'package:material_ui/material_ui.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/utilisateur.dart';
import '../../services/workout_service.dart';
import '../../services/database_helper.dart';
import '../../services/athlete_profile_service.dart';
import '../../widgets/imc_card.dart';
import '../../routes/app_routes.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';

class AthleteProfilePage extends StatefulWidget {
  const AthleteProfilePage({super.key});

  @override
  State<AthleteProfilePage> createState() => _AthleteProfilePageState();
}

class _AthleteProfilePageState extends State<AthleteProfilePage> {
  // Historique IMC : le Future est mis en cache pour ne pas relancer une
  // requête DB à chaque rebuild (notifyListeners d'AuthProvider).
  String? _historyUserId;
  Future<List<Map<String, Object?>>>? _historyFuture;
  int _sessionCount = 0;
  bool _statsLoaded = false;

  Future<List<Map<String, Object?>>> _imcHistory(String userId) {
    if (_historyFuture == null || _historyUserId != userId) {
      _historyUserId = userId;
      _historyFuture = DatabaseHelper().getBodyMeasurementsForUser(userId);
    }
    return _historyFuture!;
  }

  void _reloadHistory(String userId) {
    if (!mounted) return;
    _historyUserId = userId;
    _historyFuture = DatabaseHelper().getBodyMeasurementsForUser(userId);
    setState(() {});
  }

  Future<void> _loadStats(String userId) async {
    if (_statsLoaded) return;
    final count = await DatabaseHelper().countCompletedSessionsForAthlete(
      userId,
    );
    if (mounted) {
      setState(() {
        _sessionCount = count;
        _statsLoaded = true;
      });
    }
  }

  void _showAssignedWorkouts(BuildContext context, String athleteId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mes entraînements assignés'),
        content: SizedBox(
          width: double.maxFinite,
          child: FutureBuilder(
            future: WorkoutService().getProgramsForAthlete(athleteId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Erreur: ${snapshot.error}'));
              }
              final workouts = snapshot.data ?? [];
              if (workouts.isEmpty) {
                return const Center(child: Text('Aucun entraînement assigné'));
              }
              return ListView.builder(
                shrinkWrap: true,
                itemCount: workouts.length,
                itemBuilder: (context, index) {
                  final workout = workouts[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      title: Text(workout.name),
                      subtitle: Text(workout.description),
                      trailing: Text('${workout.totalDuration} min'),
                      onTap: () {
                        Navigator.pop(ctx);
                        Navigator.pushNamed(
                          context,
                          '/workout/detail',
                          arguments: workout.id,
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    await Provider.of<AuthProvider>(context, listen: false).logout();
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Êtes-vous sûr de vouloir vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _logout(context);
            },
            child: const Text(
              'Déconnexion',
              style: TextStyle(color: Color(0xFFEA4335)),
            ),
          ),
        ],
      ),
    );
  }

  void _showIMCDialog(BuildContext context, String userId, Utilisateur user) {
    showDialog(
      context: context,
      builder: (context) => IMCCard(
        initialHeight: user.height,
        initialWeight: user.weight,
        initialAge: user.age,
        initialGender: user.gender,
        onSave: (imcData) async {
          await DatabaseHelper().updateUserIMCData(
            userId: userId,
            height: imcData.height,
            weight: imcData.weight,
            age: imcData.age,
            gender: imcData.gender,
          );
          // Record a history row for every IMC save
          final height = imcData.height ?? 0;
          final weight = imcData.weight ?? 0;
          if (height > 0 && weight > 0) {
            final heightInMeters = height / 100;
            final imc = weight / (heightInMeters * heightInMeters);
            await DatabaseHelper().insertBodyMeasurement(
              userId: userId,
              height: height,
              weight: weight,
              imc: imc,
            );
            if (AthleteProfileService.isAvailable) {
              try {
                await const AthleteProfileService().submitMeasurementBatch(
                  values: {'weightKg': weight, 'heightCm': height},
                  source: 'manual',
                );
              } catch (_) {
                // Synchronisation serveur optionnelle : la copie locale reste la référence hors ligne.
              }
            }
          }
          // Refresh the provider (user fields), then reload the cached IMC
          // history future so the chart picks up the new measurement.
          if (context.mounted) {
            Provider.of<AuthProvider>(context, listen: false).refreshUser();
          }
          _reloadHistory(userId);
        },
      ),
    );
  }

  Widget _buildIMCDisplay(Utilisateur user) {
    final height = user.height!;
    final weight = user.weight!;
    double heightInMeters = height / 100;
    double imc = weight / (heightInMeters * heightInMeters);

    String category;
    Color categoryColor;

    if (imc < 18.5) {
      category = 'Sous-poids';
      categoryColor = SportEnergyColors.info;
    } else if (imc < 25) {
      category = 'Normal';
      categoryColor = SportEnergyColors.success;
    } else if (imc < 30) {
      category = 'Surpoids';
      categoryColor = SportEnergyColors.warning;
    } else {
      category = 'Obésité';
      categoryColor = SportEnergyColors.error;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: categoryColor.withValues(alpha: 0.1),
        border: Border.all(color: categoryColor.withValues(alpha: 0.55)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Taille : ${height.toStringAsFixed(0)} cm',
                  style: SportEnergyTextStyles.bodyMuted,
                ),
                const SizedBox(height: 4),
                Text(
                  'Poids : ${weight.toStringAsFixed(1)} kg',
                  style: SportEnergyTextStyles.bodyMuted,
                ),
                if (user.age != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Âge : ${user.age} ans',
                    style: SportEnergyTextStyles.bodyMuted,
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('IMC', style: SportEnergyTextStyles.label),
              const SizedBox(height: 2),
              Text(
                imc.toStringAsFixed(1),
                style: SportEnergyTextStyles.metricLarge.copyWith(
                  color: categoryColor,
                ),
              ),
              const SizedBox(height: 6),
              StatusBadge(label: category, color: categoryColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIMCHistory(String userId) {
    return FutureBuilder<List<Map<String, Object?>>>(
      future: _imcHistory(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Text(
            'Erreur de chargement de l\'historique IMC.',
            style: SportEnergyTextStyles.bodyMuted,
          );
        }
        final measurements = snapshot.data ?? [];
        if (measurements.length < 2) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Historique indisponible — enregistrez au moins deux mesures IMC.',
              style: SportEnergyTextStyles.bodyMuted,
              textAlign: TextAlign.center,
            ),
          );
        }

        final spots = <FlSpot>[];
        final dates = <DateTime>[];
        for (var i = 0; i < measurements.length; i++) {
          spots.add(
            FlSpot(i.toDouble(), (measurements[i]['imc'] as num).toDouble()),
          );
          dates.add(
            DateTime.tryParse(measurements[i]['recordedAt'] as String? ?? '') ??
                DateTime.now(),
          );
        }
        final firstLabel = DateFormat('dd/MM').format(dates.first);
        final lastLabel = DateFormat('dd/MM').format(dates.last);

        return SizedBox(
          height: 180,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: (measurements.length - 1).toDouble(),
              minY: 10,
              maxY: 40,
              gridData: FlGridData(
                show: true,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: SportEnergyColors.outline.withValues(alpha: 0.4),
                  strokeWidth: 1,
                ),
                getDrawingVerticalLine: (value) => FlLine(
                  color: SportEnergyColors.outline.withValues(alpha: 0.4),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(
                show: true,
                border: Border.all(color: SportEnergyColors.outline),
              ),
              lineTouchData: const LineTouchData(enabled: true),
              titlesData: FlTitlesData(
                leftTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    interval: 1,
                    getTitlesWidget: (value, meta) {
                      final x = value.toInt();
                      final label = (x == 0 || x == measurements.length - 1)
                          ? (x == 0 ? firstLabel : lastLabel)
                          : '';
                      return SideTitleWidget(
                        axisSide: meta.axisSide,
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontSize: 10,
                            color: SportEnergyColors.textSecondary,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: SportEnergyColors.lime,
                  barWidth: 2.5,
                  dotData: const FlDotData(show: true),
                  belowBarData: BarAreaData(
                    show: true,
                    color: SportEnergyColors.lime.withValues(alpha: 0.15),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;

    if (user == null) {
      return const LoadingState();
    }

    // Load session stats asynchronously (non-blocking)
    _loadStats(user.idUtilisateur);

    return Container(
      color: SportEnergyColors.background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile header
            SportEnergyCard(
              elevated: true,
              borderColor: SportEnergyColors.lime.withValues(alpha: 0.35),
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 44,
                      backgroundColor: SportEnergyColors.surface,
                      backgroundImage: user.profileImage != null
                          ? NetworkImage(user.profileImage!)
                          : null,
                      child: user.profileImage == null
                          ? const Icon(
                              Icons.person_outline,
                              size: 44,
                              color: SportEnergyColors.lime,
                            )
                          : null,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${user.nom} ${user.prenom}',
                      style: SportEnergyTextStyles.headline,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(user.email, style: SportEnergyTextStyles.bodyMuted),
                    const SizedBox(height: 10),
                    StatusBadge(
                      label: 'Athlète • Membre depuis ${user.createdAt.year}',
                      color: SportEnergyColors.lime,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Assigned workouts button
            PrimaryActionButton(
              icon: Icons.assignment_outlined,
              label: 'Mes entraînements assignés',
              onPressed: () =>
                  _showAssignedWorkouts(context, user.idUtilisateur),
            ),
            const SizedBox(height: 18),

            // Session stats (real data from DB)
            SportEnergyCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Mes Statistiques',
                    style: SportEnergyTextStyles.sectionTitle,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatChip(
                        value: '$_sessionCount',
                        label: 'Séances\ncomplétées',
                        icon: Icons.check_circle_outline,
                        color: SportEnergyColors.lime,
                      ),
                      _StatChip(
                        value: (user.height != null && user.weight != null)
                            ? () {
                                final h = user.height! / 100;
                                return (user.weight! / (h * h)).toStringAsFixed(
                                  1,
                                );
                              }()
                            : '—',
                        label: 'IMC\nactuel',
                        icon: Icons.monitor_weight_outlined,
                        color: SportEnergyColors.info,
                      ),
                      _StatChip(
                        value: '${user.createdAt.year}',
                        label: 'Membre\ndepuis',
                        icon: Icons.calendar_today_outlined,
                        color: SportEnergyColors.emerald,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // IMC/BMI Section
            SportEnergyCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Mon IMC',
                        style: SportEnergyTextStyles.sectionTitle,
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            _showIMCDialog(context, user.idUtilisateur, user),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Éditer'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (user.height != null && user.weight != null) ...[
                    _buildIMCDisplay(user),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: SportEnergyColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: SportEnergyColors.outline),
                      ),
                      child: const Center(
                        child: Text(
                          'Aucune donnée IMC. Cliquez sur "Éditer" pour ajouter votre taille et poids.',
                          textAlign: TextAlign.center,
                          style: SportEnergyTextStyles.bodyMuted,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  // IMC history chart (real body_measurements rows)
                  const SectionHeader(title: 'Historique IMC'),
                  const SizedBox(height: 8),
                  _buildIMCHistory(user.idUtilisateur),
                  const SizedBox(height: 14),
                  SecondaryActionButton(
                    label: 'Mettre à jour IMC',
                    icon: Icons.monitor_weight_outlined,
                    fullWidth: true,
                    onPressed: () =>
                        _showIMCDialog(context, user.idUtilisateur, user),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Quick links section
            const SectionHeader(title: 'Liens Utiles'),
            const SizedBox(height: 12),
            SportEnergyCard(
              padding: EdgeInsets.zero,
              child: Material(
                color: Colors.transparent,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.insights_outlined,
                        color: SportEnergyColors.lime,
                      ),
                      title: const Text('Dashboard Athlète 360°'),
                      subtitle: const Text(
                        'Niveau, objectifs, activité et graphiques',
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.athleteDashboard360,
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.self_improvement_outlined,
                        color: SportEnergyColors.lime,
                      ),
                      title: const Text('Profil Sportif Intelligent'),
                      subtitle: const Text(
                        'Niveau, disponibilité, équipement, blessures',
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.smartAthleteProfile,
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.straighten_outlined,
                        color: SportEnergyColors.emerald,
                      ),
                      title: const Text('Suivi des mesures corporelles'),
                      subtitle: const Text(
                        'Poids, tour de taille, masse grasse…',
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.addMeasurement,
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.flag_outlined,
                        color: SportEnergyColors.violet,
                      ),
                      title: const Text('Mes Objectifs'),
                      subtitle: const Text(
                        'Objectifs réalistes et progression',
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.fitnessGoals),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.fitness_center,
                        color: SportEnergyColors.lime,
                      ),
                      title: const Text('Mes Entraînements'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.workouts),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.bar_chart,
                        color: SportEnergyColors.lime,
                      ),
                      title: const Text('Mes Statistiques'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.performanceStats,
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.info_outline,
                        color: SportEnergyColors.lime,
                      ),
                      title: const Text('À propos'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('À propos'),
                            content: const Text(
                              'Sport Energy v1.0.0\n\nApplication de gestion d\'entraînement',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('OK'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.favorite_outline,
                        color: SportEnergyColors.success,
                      ),
                      title: const Text('Score de récupération'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.recoveryScore),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.rate_review_outlined,
                        color: SportEnergyColors.info,
                      ),
                      title: const Text('Évaluer ma dernière séance'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.rpeFeedback),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.star_outline,
                        color: SportEnergyColors.warning,
                      ),
                      title: const Text('Sport Energy Premium'),
                      subtitle: const Text('Passez au Premium'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.subscription),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),

            // Logout button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showLogoutDialog(context),
                icon: const Icon(Icons.logout, color: SportEnergyColors.error),
                label: const Text(
                  'Déconnexion',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: SportEnergyColors.error,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: SportEnergyColors.error.withValues(alpha: 0.6),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const _StatChip({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 22, color: color),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: SportEnergyColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
