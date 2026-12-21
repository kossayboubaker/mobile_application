import 'package:material_ui/material_ui.dart';
import '../models/feature_content.dart';
import '../theme/sport_energy_colors.dart';

class SportCategory {
  final String name;
  final IconData icon;
  final Color color;

  SportCategory(this.name, this.icon, this.color);

  factory SportCategory.fromContent(
    FeatureContentRecord record,
    int index,
  ) {
    final payload = record.payload;
    final name = payload['name'];
    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('Category field "name" is required.');
    }
    final icon = payload['icon'];
    if (icon != null && icon is! String) {
      throw const FormatException('Category field "icon" must be a string.');
    }

    return SportCategory(
      name.trim(),
      _iconFor(icon is String ? icon.trim() : null, index),
      _palette[index % _palette.length],
    );
  }

  static const List<Color> _palette = [
    SportEnergyColors.lime,
    SportEnergyColors.emerald,
    SportEnergyColors.warning,
    SportEnergyColors.info,
    SportEnergyColors.violet,
  ];

  static const Map<String, IconData> _knownIcons = {
    'accessibility_new': Icons.accessibility_new,
    'bar_chart': Icons.bar_chart,
    'bolt_rounded': Icons.bolt_rounded,
    'calendar_today': Icons.calendar_today,
    'directions_run': Icons.directions_run,
    'directions_walk': Icons.directions_walk,
    'eco_outlined': Icons.eco_outlined,
    'emoji_events_outlined': Icons.emoji_events_outlined,
    'favorite': Icons.favorite,
    'fitness_center': Icons.fitness_center,
    'flash_on': Icons.flash_on,
    'group': Icons.group,
    'insights_rounded': Icons.insights_rounded,
    'local_fire_department_rounded': Icons.local_fire_department_rounded,
    'monitor_heart': Icons.monitor_heart,
    'psychology_outlined': Icons.psychology_outlined,
    'restaurant': Icons.restaurant,
    'self_improvement': Icons.self_improvement,
    'sports_gymnastics': Icons.sports_gymnastics,
    'timer': Icons.timer,
  };

  static const List<IconData> _fallbackIcons = [
    Icons.fitness_center,
    Icons.directions_run,
    Icons.accessibility_new,
    Icons.directions_walk,
    Icons.self_improvement,
    Icons.flash_on,
  ];

  static IconData _iconFor(String? iconName, int index) {
    if (iconName != null) {
      final icon = _knownIcons[iconName];
      if (icon != null) return icon;
    }
    return _fallbackIcons[index % _fallbackIcons.length];
  }
}

class SportCategoryCard extends StatelessWidget {
  final SportCategory category;

  const SportCategoryCard({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: category.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: category.color.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            category.icon,
            size: 30,
            color: category.color,
          ),
          const SizedBox(height: 8),
          Text(
            category.name,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: category.color,
            ),
          ),
        ],
      ),
    );
  }
}