// lib/widgets/coach/coach_hub_card.dart

import 'package:material_ui/material_ui.dart';
import '../../routes/app_routes.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../common/sport_energy_ui.dart';

class CoachHubCard extends StatelessWidget {
  const CoachHubCard({super.key});

  @override
  Widget build(BuildContext context) {
    return SportEnergyCard(
      elevated: true,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Espace Coach',
            style: SportEnergyTextStyles.sectionTitle,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _HubButton(
                  icon: Icons.group_outlined,
                  label: 'Mon Équipe',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.coachTeam),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HubButton(
                  icon: Icons.list_alt_rounded,
                  label: 'Programmes',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.coachPrograms),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HubButton(
                  icon: Icons.bar_chart_rounded,
                  label: 'Statistiques',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.progressCharts),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HubButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HubButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SportEnergyCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      borderRadius: 12,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: SportEnergyColors.lime, size: 22),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: SportEnergyTextStyles.label.copyWith(
                color: SportEnergyColors.textPrimary,
              ),
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}