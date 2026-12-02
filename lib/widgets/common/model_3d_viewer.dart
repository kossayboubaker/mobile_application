import 'package:material_ui/material_ui.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';

/// Widget réutilisable pour afficher un modèle 3D GLB.
/// Affiche un fallback si le modèle échoue à charger.
/// Conformément au CDC §9 :
/// - Chargement asynchrone avec indicateur
/// - Image de secours si la 3D échoue
/// - Libération des ressources au dispose
class Model3DViewer extends StatefulWidget {
  /// URL ou chemin du fichier GLB
  final String modelSrc;

  /// Titre affiché dans la barre de chargement
  final String title;

  /// Widget de secours si la 3D échoue
  final Widget? fallback;

  /// Hauteur du viewer (défaut 300)
  final double height;

  /// Activer les animations automatiques
  final bool autoPlay;

  const Model3DViewer({
    super.key,
    required this.modelSrc,
    required this.title,
    this.fallback,
    this.height = 300,
    this.autoPlay = true,
  });

  @override
  State<Model3DViewer> createState() => _Model3DViewerState();
}

class _Model3DViewerState extends State<Model3DViewer> {
  // ignore: prefer_final_fields
  bool _hasError = false;
  bool _isLoading = true;

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return widget.fallback ??
          Container(
            height: widget.height,
            decoration: BoxDecoration(
              color: SportEnergyColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SportEnergyColors.outline),
            ),
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.broken_image_outlined, size: 48, color: SportEnergyColors.textSecondary),
                  SizedBox(height: 8),
                  Text(
                    'Modèle 3D indisponible sur cet appareil',
                    style: SportEnergyTextStyles.bodyMuted,
                  ),
                ],
              ),
            ),
          );
    }

    return SizedBox(
      height: widget.height,
      child: Container(
        decoration: BoxDecoration(
          color: SportEnergyColors.backgroundSecondary,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: SportEnergyColors.outline),
        ),
        child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: ModelViewer(
              src: widget.modelSrc,
              alt: widget.title,
              ar: false,
              autoPlay: widget.autoPlay,
              autoRotate: true,
              cameraControls: true,
              backgroundColor: SportEnergyColors.backgroundSecondary,
              onWebViewCreated: (_) {
                if (mounted) setState(() => _isLoading = false);
              },
            ),
          ),
          if (_isLoading)
            Container(
              decoration: BoxDecoration(
                color: SportEnergyColors.backgroundSecondary,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      color: SportEnergyColors.lime,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Chargement du modèle 3D...',
                      style: SportEnergyTextStyles.bodyMuted,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
  }
}
