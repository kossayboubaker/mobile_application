import 'package:material_ui/material_ui.dart';
import '../../models/exercise.dart';
import '../../services/exercise_catalog_repository.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/charts/sport_bi_charts.dart';
import '../../widgets/common/sport_energy_ui.dart';
import '../media/cloud_media_library_page.dart';

/// Full exercise library with search and category filtering — B5.
class ExerciceLibraryPage extends StatefulWidget {
  const ExerciceLibraryPage({super.key});

  @override
  State<ExerciceLibraryPage> createState() => _ExerciceLibraryPageState();
}

class _ExerciceLibraryPageState extends State<ExerciceLibraryPage> {
  static const Color _primary = SportEnergyColors.lime;
  static const Color _accent = SportEnergyColors.warning;

  final ExerciseCatalogRepository _catalogRepository =
      ExerciseCatalogRepository();
  List<Exercise> _exercises = const [];
  String _searchQuery = '';
  String _selectedCategory = 'Tous';
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;
  String? _loadError;
  bool _showAnalytics = false;

  @override
  void initState() {
    super.initState();
    _loadExercises();
  }

  Future<void> _loadExercises() async {
    try {
      final exercises = await _catalogRepository.loadExercises();
      if (!mounted) return;
      setState(() {
        _exercises = exercises;
        _isLoading = false;
        _loadError = null;
      });
    } catch (error) {
      debugPrint('Failed to load exercise catalogue: $error');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Le catalogue d’exercices ne peut pas être chargé.';
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ── Filtering ────────────────────────────────────────────────────────────

  List<Exercise> get _filtered {
    return _exercises.where((e) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          e.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          e.category.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          e.description.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesCategory =
          _selectedCategory == 'Tous' || e.category == _selectedCategory;

      return matchesSearch && matchesCategory;
    }).toList();
  }

  List<String> get _allCategories {
    final categories = _exercises
        .map((exercise) => exercise.category)
        .toSet()
        .toList()
      ..sort();
    return ['Tous', ...categories];
  }

  // ── UI helpers ────────────────────────────────────────────────────────────

  Color _categoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'cardio':
        return Colors.red.shade400;
      case 'poitrine':
        return Colors.blue.shade400;
      case 'dos':
        return Colors.indigo.shade400;
      case 'jambes':
        return Colors.purple.shade400;
      case 'mobilité':
        return Colors.teal.shade400;
      case 'pliométrie':
        return Colors.orange.shade700;
      default:
        return _primary;
    }
  }

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'cardio':
        return Icons.directions_run;
      case 'poitrine':
        return Icons.fitness_center;
      case 'dos':
        return Icons.accessibility_new;
      case 'jambes':
        return Icons.directions_walk;
      case 'mobilité':
        return Icons.self_improvement;
      case 'pliométrie':
        return Icons.flash_on;
      default:
        return Icons.sports_gymnastics;
    }
  }

  String _durationLabel(Exercise e) {
    final parts = <String>[];
    if (e.duration > 0) parts.add('${e.duration} min');
    if (e.sets > 0 && e.repetitions > 0) {
      parts.add('${e.sets}×${e.repetitions} rép.');
    }
    final videoDuration = e.media?.video?.durationSeconds;
    if (videoDuration != null) {
      parts.add('Vidéo ${videoDuration.round()} s');
    }
    return parts.isNotEmpty ? parts.join(' · ') : e.category;
  }

  void _onTap(Exercise exercise) {
    Navigator.pushNamed(context, '/exercice/detail', arguments: exercise);
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Bibliothèque'),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.cloud_outlined,
              color: SportEnergyColors.lime,
            ),
            tooltip: 'Vidéos cloud approuvées',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const CloudMediaLibraryPage(),
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.insights_rounded,
              color: _showAnalytics
                  ? SportEnergyColors.lime
                  : SportEnergyColors.textSecondary,
            ),
            tooltip: 'Analytique Power BI',
            onPressed: () => setState(() => _showAnalytics = !_showAnalytics),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildCategoryChips(),
          if (_showAnalytics && filtered.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: BiChartCard(
                title: 'Corrélation Durée × Répétitions',
                subtitle: '${filtered.length} exercice(s) filtré(s)',
                height: 170,
                child: BiScatterPlotChart(
                  xUnit: 's',
                  yUnit: 'rép',
                  points: filtered
                      .map(
                        (e) => BiScatterPoint(
                          x: e.duration.toDouble(),
                          y: e.repetitions.toDouble(),
                          label: e.name,
                          color: _categoryColor(e.category),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
          const Divider(height: 1),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: _primary),
                  )
                : _loadError != null
                ? _buildErrorState()
                : filtered.isEmpty
                ? _buildEmptyState()
                : _buildList(filtered),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: SportEnergyColors.textPrimary),
        onChanged: (value) => setState(() => _searchQuery = value),
        decoration: InputDecoration(
          hintText: 'Rechercher un exercice...',
          prefixIcon: const Icon(Icons.search, color: _primary),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: _allCategories.map((cat) {
            final isSelected = _selectedCategory == cat;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(cat),
                selected: isSelected,
                onSelected: (_) => setState(() => _selectedCategory = cat),
                selectedColor: _primary,
                checkmarkColor: SportEnergyColors.onLime,
                labelStyle: TextStyle(
                  color: isSelected
                      ? SportEnergyColors.onLime
                      : SportEnergyColors.textPrimary,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                backgroundColor: SportEnergyColors.surface,
                side: BorderSide(
                  color: isSelected ? _primary : SportEnergyColors.outline,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildList(List<Exercise> exercises) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: exercises.length,
      itemBuilder: (context, index) => _buildItem(exercises[index]),
    );
  }

  Widget _buildItem(Exercise exercise) {
    final catColor = _categoryColor(exercise.category);
    final diffColor = SportEnergyColors.difficultyColor(exercise.difficulty);
    final image = exercise.media?.image;
    final video = exercise.media?.video;

    return SportEnergyCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () => _onTap(exercise),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 64,
              height: 64,
              child: image == null
                  ? _thumbnailFallback(exercise, catColor)
                  : ColoredBox(
                      color: const Color(0xFFE9EEE6),
                      child: Image.network(
                        image.url,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            _thumbnailFallback(exercise, catColor),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exercise.name,
                  style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  _durationLabel(exercise),
                  style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12),
                ),
                if (image != null || video != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (image != null)
                        image.author == null
                            ? 'Image • ${image.license}'
                            : 'Image : ${image.author} • ${image.license}',
                      if (video != null)
                        'Vidéo : ${video.author ?? video.license} • ${video.license}',
                    ].join('  ·  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SportEnergyTextStyles.bodyMuted.copyWith(
                      fontSize: 10,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    StatusBadge(
                      label: exercise.difficulty.isEmpty
                          ? 'Non spécifiée'
                          : exercise.difficulty,
                      color: diffColor,
                    ),
                    StatusBadge(label: exercise.category, color: _accent),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: _primary),
        ],
      ),
    );
  }

  Widget _thumbnailFallback(Exercise exercise, Color categoryColor) {
    return ColoredBox(
      color: categoryColor.withValues(alpha: 0.16),
      child: Center(
        child: Icon(
          exercise.media?.video != null
              ? Icons.play_circle_outline
              : _categoryIcon(exercise.category),
          color: categoryColor,
          size: 28,
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: SportEnergyColors.error),
            const SizedBox(height: 10),
            Text(
              _loadError!,
              textAlign: TextAlign.center,
              style: SportEnergyTextStyles.bodyMuted,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _loadError = null;
                });
                _loadExercises();
              },
              child: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const EmptyState(
      icon: Icons.search_off,
      title: 'Aucun exercice trouvé',
      subtitle: 'Essayez un autre mot-clé ou catégorie',
    );
  }
}
