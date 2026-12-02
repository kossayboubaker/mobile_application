import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../services/connectivity_service.dart';
import '../../theme/sport_energy_colors.dart';

/// Bannière affichée en haut d'écran quand l'appareil est hors ligne.
class ConnectivityBanner extends StatelessWidget {
  const ConnectivityBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ConnectivityService>(
      builder: (context, connectivity, _) {
        if (connectivity.isOnline) return const SizedBox.shrink();
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: SportEnergyColors.warning.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: SportEnergyColors.warning.withValues(alpha: 0.45),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: const Row(
            children: [
              Icon(Icons.wifi_off, color: SportEnergyColors.warning, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mode hors ligne — Les séances sont disponibles. L\'assistant IA nécessite une connexion.',
                  style: TextStyle(
                    color: SportEnergyColors.textPrimary,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
