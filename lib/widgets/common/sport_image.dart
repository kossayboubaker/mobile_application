import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

/// Displays a network image safely or a Sport Energy placeholder when the URI
/// is empty, local without bundled assets, or fails to load.
class SportImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final IconData fallbackIcon;
  final double iconSize;

  const SportImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.fallbackIcon = Icons.fitness_center,
    this.iconSize = 40,
  });

  bool _isValidNetworkUrl(String url) {
    final uri = Uri.tryParse(url);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  Widget _buildPlaceholder() {
    return Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            SportEnergyColors.backgroundSecondary,
            SportEnergyColors.surfaceElevated,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SportEnergyColors.lime.withValues(alpha: 0.12),
            shape: BoxShape.circle,
            border: Border.all(
              color: SportEnergyColors.lime.withValues(alpha: 0.3),
            ),
          ),
          child: Icon(
            fallbackIcon,
            size: iconSize * 0.78,
            color: SportEnergyColors.lime,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl.trim();
    final content = _isValidNetworkUrl(trimmed)
        ? Image.network(
            trimmed,
            width: width,
            height: height,
            fit: fit,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                width: width,
                height: height,
                color: SportEnergyColors.surfaceElevated,
                child: const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: SportEnergyColors.lime,
                    ),
                  ),
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
          )
        : _buildPlaceholder();

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: content,
      );
    }
    return content;
  }
}
