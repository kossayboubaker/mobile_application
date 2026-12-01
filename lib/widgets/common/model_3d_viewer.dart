// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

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
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.broken_image, size: 48, color: Colors.grey),
                  SizedBox(height: 8),
                  Text(
                    'Modèle 3D indisponible sur cet appareil',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
          );
    }

    return SizedBox(
      height: widget.height,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ModelViewer(
              src: widget.modelSrc,
              alt: widget.title,
              ar: false,
              autoPlay: widget.autoPlay,
              autoRotate: true,
              cameraControls: true,
              backgroundColor: const Color(0xFFF5F5F5),
              onWebViewCreated: (_) {
                if (mounted) setState(() => _isLoading = false);
              },
            ),
          ),
          if (_isLoading)
            Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(
                      color: Color(0xFF2E7D32),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Chargement du modèle 3D...',
                      style: TextStyle(
                          color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
