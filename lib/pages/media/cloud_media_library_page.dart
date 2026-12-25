import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../models/media_models.dart';
import '../../services/media_cache_service.dart';
import '../../services/media_playback_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';
import '../../widgets/media/cloud_video_player.dart';

/// Catalogue cloud public : uniquement les médias approuvés et autorisés par
/// l'API FastAPI. Aucun contrôle administrateur n'est exposé ici.
class CloudMediaLibraryPage extends StatefulWidget {
  const CloudMediaLibraryPage({super.key});

  @override
  State<CloudMediaLibraryPage> createState() => _CloudMediaLibraryPageState();
}

class _CloudMediaLibraryPageState extends State<CloudMediaLibraryPage> {
  final TextEditingController _searchController = TextEditingController();
  List<CloudMediaCatalogItem> _items = const [];
  bool _loading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final items = await MediaPlaybackService.listCatalog(q: _query);
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } on MediaApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Catalogue cloud indisponible.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(title: const Text('Vidéos approuvées')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: SportEnergyColors.textPrimary),
              textInputAction: TextInputAction.search,
              onSubmitted: (value) {
                setState(() => _query = value.trim());
                _load();
              },
              decoration: InputDecoration(
                hintText: 'Rechercher une vidéo approuvée...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: SportEnergyColors.lime,
                ),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _query = '');
                    _load();
                  },
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: SportEnergyColors.lime,
                    ),
                  )
                : _error != null
                    ? _ErrorState(message: _error!, onRetry: _load)
                    : _items.isEmpty
                        ? const EmptyState(
                            icon: Icons.video_library_outlined,
                            title: 'Aucune vidéo approuvée',
                            subtitle:
                                'Seuls les médias dont les droits sont vérifiés '
                                'et approuvés apparaissent ici.',
                          )
                        : RefreshIndicator(
                            color: SportEnergyColors.lime,
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                12,
                                16,
                                24,
                              ),
                              itemCount: _items.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) =>
                                  _CloudMediaTile(item: _items[index]),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _CloudMediaTile extends StatelessWidget {
  final CloudMediaCatalogItem item;

  const _CloudMediaTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return SportEnergyCard(
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CloudMediaDetailPage(item: item),
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 76,
              height: 64,
              child: item.thumbnailAvailable
                  ? CloudMediaThumbnail(item: item)
                  : ColoredBox(
                      color:
                          SportEnergyColors.lime.withValues(alpha: 0.12),
                      child: const Icon(
                        Icons.play_circle_outline,
                        color: SportEnergyColors.lime,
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
                  item.title.isEmpty ? 'Vidéo' : item.title,
                  style: SportEnergyTextStyles.cardTitle.copyWith(
                    fontSize: 15,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (item.category.isNotEmpty)
                      StatusBadge(
                        label: item.category,
                        icon: Icons.category_outlined,
                        color: SportEnergyColors.lime,
                      ),
                    if (item.difficulty.isNotEmpty)
                      StatusBadge(
                        label: item.difficulty,
                        color: SportEnergyColors.difficultyColor(
                          item.difficulty,
                        ),
                      ),
                    if (item.durationSeconds != null)
                      StatusBadge(
                        label: '${item.durationSeconds} s',
                        icon: Icons.timer_outlined,
                        color: SportEnergyColors.info,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: SportEnergyColors.lime),
        ],
      ),
    );
  }
}

class CloudMediaThumbnail extends StatefulWidget {
  final CloudMediaCatalogItem item;

  const CloudMediaThumbnail({super.key, required this.item});

  @override
  State<CloudMediaThumbnail> createState() => _CloudMediaThumbnailState();
}

class _CloudMediaThumbnailState extends State<CloudMediaThumbnail> {
  final MediaCacheService _cache = MediaCacheService.instance;
  Uint8List? _bytes;
  String? _path;
  bool _failed = false;

  String get _key => '${widget.item.mediaId}:v${widget.item.version}:thumb';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await _cache.initialize();
      final cached = await _cache.thumbnailFile(_key);
      if (cached != null) {
        if (!mounted) return;
        setState(() => _path = cached.path);
        return;
      }
      final bytes =
          await MediaPlaybackService.getThumbnailBytes(widget.item.mediaId);
      await _cache.saveThumbnailBytes(cacheKey: _key, bytes: bytes);
      if (!mounted) return;
      setState(() => _bytes = bytes);
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_path != null) {
      return Image.file(
        File(_path!),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }
    if (_bytes != null) {
      return Image.memory(_bytes!, fit: BoxFit.cover);
    }
    return _fallback();
  }

  Widget _fallback() {
    return ColoredBox(
      color: SportEnergyColors.lime.withValues(alpha: 0.12),
      child: Center(
        child: Icon(
          _failed ? Icons.image_not_supported_outlined : Icons.movie_outlined,
          color: SportEnergyColors.lime,
        ),
      ),
    );
  }
}

class CloudMediaDetailPage extends StatelessWidget {
  final CloudMediaCatalogItem item;

  const CloudMediaDetailPage({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(title: Text(item.title.isEmpty ? 'Vidéo' : item.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CloudVideoPlayer(
              exerciseId: item.exerciseId,
              mediaId: item.mediaId,
              textCues: const [],
            ),
            const SizedBox(height: 16),
            SportEnergyCard(
              elevated: true,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (item.category.isNotEmpty)
                        StatusBadge(
                          label: item.category,
                          icon: Icons.category_outlined,
                          color: SportEnergyColors.lime,
                        ),
                      if (item.difficulty.isNotEmpty)
                        StatusBadge(
                          label: item.difficulty,
                          color: SportEnergyColors.difficultyColor(
                            item.difficulty,
                          ),
                        ),
                      if (item.durationSeconds != null)
                        StatusBadge(
                          label: '${item.durationSeconds} s',
                          icon: Icons.timer_outlined,
                          color: SportEnergyColors.info,
                        ),
                      if (item.resolution != null)
                        StatusBadge(
                          label: item.resolution!,
                          icon: Icons.hd_outlined,
                          color: SportEnergyColors.warning,
                        ),
                    ],
                  ),
                  if (item.description.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(item.description, style: SportEnergyTextStyles.body),
                  ],
                  if (item.targetMuscles.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final muscle in item.targetMuscles)
                          StatusBadge(
                            label: muscle,
                            icon: Icons.accessibility_new,
                            color: SportEnergyColors.lime,
                          ),
                      ],
                    ),
                  ],
                  if (item.equipment.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final equip in item.equipment)
                          StatusBadge(
                            label: equip,
                            icon: Icons.construction,
                            color: SportEnergyColors.info,
                          ),
                      ],
                    ),
                  ],
                  if (item.offlineDownloadAllowed) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Téléchargement hors ligne autorisé par la licence, '
                      'en Wi-Fi uniquement.',
                      style: SportEnergyTextStyles.caption,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                color: SportEnergyColors.warning, size: 40),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: SportEnergyTextStyles.bodyMuted,
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ),
      ),
    );
  }
}
