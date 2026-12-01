import 'package:material_ui/material_ui.dart';
import '../../models/exercise.dart';
import '../../services/exercise_data.dart';

/// Full exercise library with search and category filtering — B5.
class ExerciceLibraryPage extends StatefulWidget {
  const ExerciceLibraryPage({super.key});

  @override
  State<ExerciceLibraryPage> createState() => _ExerciceLibraryPageState();
}

class _ExerciceLibraryPageState extends State<ExerciceLibraryPage> {
  static const Color _primary = Color(0xFF2E7D32);
  static const Color _accent = Color(0xFFFF9800);

  /// All available categories shown as filter chips.
  static const List<String> _allCategories = [
    'Tous',
    'Cardio',
    'Musculation',
    'Flexibilite',
    'Yoga',
    'HIIT',
    'Plein air',
  ];

  late List<Exercise> _exercises;
  String _searchQuery = '';
  String _selectedCategory = 'Tous';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _exercises = ExerciseDataService.getExercises();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ── Filtering ────────────────────────────────────────────────────────────

  List<Exercise> get _filtered {
    return _exercises.where((e) {
      final matchesSearch = _searchQuery.isEmpty ||
          e.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          e.category.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          e.description.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesCategory = _selectedCategory == 'Tous' ||
          _categoryMatchesExercise(e, _selectedCategory);

      return matchesSearch && matchesCategory;
    }).toList();
  }

  /// Maps spec category chips to exercise category strings from the data.
  bool _categoryMatchesExercise(Exercise e, String chip) {
    final cat = e.category.toLowerCase();
    switch (chip) {
      case 'Cardio':
        return cat.contains('cardio');
      case 'Musculation':
        return cat.contains('poitrine') ||
            cat.contains('dos') ||
            cat.contains('jambes') ||
            cat.contains('bras') ||
            cat.contains('épaule') ||
            cat.contains('pectoraux') ||
            cat.contains('musculat');
      case 'Flexibilite':
        return cat.contains('flexib') || cat.contains('étiremen');
      case 'Yoga':
        return cat.contains('yoga');
      case 'HIIT':
        return cat.contains('hiit') || cat.contains('burpees');
      case 'Plein air':
        return cat.contains('plein air') || cat.contains('outdoor');
      default:
        return false;
    }
  }

  // ── UI helpers ────────────────────────────────────────────────────────────

  Color _categoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'cardio':
        return Colors.red.shade400;
      case 'poitrine':
      case 'pectoraux':
        return Colors.blue.shade400;
      case 'dos':
        return Colors.indigo.shade400;
      case 'jambes':
        return Colors.purple.shade400;
      case 'yoga':
        return Colors.teal.shade400;
      case 'hiit':
        return Colors.orange.shade700;
      case 'plein air':
        return Colors.green.shade600;
      default:
        return _primary;
    }
  }

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'cardio':
        return Icons.directions_run;
      case 'poitrine':
      case 'pectoraux':
        return Icons.fitness_center;
      case 'dos':
        return Icons.accessibility_new;
      case 'jambes':
        return Icons.directions_walk;
      case 'yoga':
        return Icons.self_improvement;
      case 'hiit':
        return Icons.flash_on;
      case 'plein air':
        return Icons.park;
      default:
        return Icons.sports_gymnastics;
    }
  }

  Color _difficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'débutant':
        return Colors.green;
      case 'intermédiaire':
        return Colors.orange;
      case 'avancé':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _durationLabel(Exercise e) {
    final parts = <String>[];
    if (e.duration > 0) parts.add('${e.duration} min');
    if (e.sets > 0 && e.repetitions > 0) {
      parts.add('${e.sets}×${e.repetitions} rép.');
    }
    return parts.isNotEmpty ? parts.join(' · ') : e.category;
  }

  void _onTap(Exercise exercise) {
    Navigator.pushNamed(
      context,
      '/exercice/detail',
      arguments: exercise.id,
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bibliothèque d\'exercices'),
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildCategoryChips(),
          const Divider(height: 1),
          Expanded(
            child: filtered.isEmpty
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
          filled: true,
          fillColor: Colors.grey.shade100,
          contentPadding:
              const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _primary, width: 1.5),
          ),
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
                onSelected: (_) =>
                    setState(() => _selectedCategory = cat),
                selectedColor: _primary,
                checkmarkColor: Colors.white,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight:
                      isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                backgroundColor: Colors.grey.shade200,
                side: isSelected
                    ? const BorderSide(color: _primary)
                    : BorderSide(color: Colors.grey.shade300),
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
    final diffColor = _difficultyColor(exercise.difficulty);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 2,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: catColor.withValues(alpha: 0.15),
          child: Icon(
            _categoryIcon(exercise.category),
            color: catColor,
            size: 22,
          ),
        ),
        title: Text(
          exercise.name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              _durationLabel(exercise),
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: diffColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: diffColor.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    exercise.difficulty,
                    style: TextStyle(
                      fontSize: 11,
                      color: diffColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    exercise.category,
                    style: TextStyle(
                      fontSize: 11,
                      color: _accent,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: const Icon(
          Icons.chevron_right,
          color: _primary,
        ),
        onTap: () => _onTap(exercise),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'Aucun exercice trouvé',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Essayez un autre mot-clé ou catégorie',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}
