import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../models/media_models.dart';
import '../../services/connectivity_service.dart';
import '../../services/media_cache_service.dart';
import '../../services/media_playback_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../common/video_player_widget.dart';

enum _PlaybackSource { streaming, partial, offline }

/// Lecture cloud sécurisée réutilisant [VideoPlayerWidget].
///
/// Le lecteur ne reçoit jamais d'identifiants Backblaze : uniquement une URL
/// opaque FastAPI à durée de vie courte. En mode hors ligne, seul un fichier
/// complet vérifié par SHA-256 et autorisé par la licence est lu localement.
class CloudVideoPlayer extends StatefulWidget {
  final String exerciseId;
  final String? mediaId;
  final List<String> textCues;
  final double aspectRatio;
  final String quality;

  const CloudVideoPlayer({
    super.key,
    required this.exerciseId,
    this.mediaId,
    this.textCues = const [],
    this.aspectRatio = 16 / 9,
    this.quality = 'auto',
  });

  @override
  State<CloudVideoPlayer> createState() => _CloudVideoPlayerState();
}

class _CloudVideoPlayerState extends State<CloudVideoPlayer> {
  final ConnectivityService _connectivity = ConnectivityService();
  final MediaCacheService _cache = MediaCacheService.instance;

  bool _loading = true;
  bool _downloading = false;
  double _downloadProgress = 0;
  String? _error;
  CloudMediaPlayback? _playback;
  String? _localPath;
  String? _networkUrl;
  String? _offlineCacheKey;
  _PlaybackSource _source = _PlaybackSource.streaming;
  int _reloadToken = 0;
  bool _wasOnline = true;

  String get _resumeKey => widget.mediaId ?? widget.exerciseId;

  @override
  void initState() {
    super.initState();
    _wasOnline = _connectivity.isOnline;
    _connectivity.addListener(_onConnectivityChanged);
    _resolve();
  }

  @override
  void dispose() {
    _connectivity.removeListener(_onConnectivityChanged);
    super.dispose();
  }

  void _onConnectivityChanged() {
    final online = _connectivity.isOnline;
    if (_wasOnline && !online) {
      setState(() {});
    } else if (!_wasOnline && online && _error != null && _localPath == null) {
      _resolve();
    }
    _wasOnline = online;
  }

  Future<void> _resolve({bool forceRefresh = false}) async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
        _networkUrl = null;
        _localPath = null;
        _offlineCacheKey = null;
      });
    }
    try {
      await _cache.initialize();

      MediaCacheEntry? offlineEntry;
      File? offlineFile;
      if (!forceRefresh && widget.mediaId != null) {
        final offline = _findOfflineEntry(widget.mediaId!);
        if (offline != null) {
          final file = await _cache.verifiedLocalFile(offline.cacheKey);
          if (file != null) {
            offlineEntry = offline;
            offlineFile = file;
          }
        }
      }

      if (!_connectivity.isOnline) {
        if (offlineEntry != null && offlineFile != null) {
          if (!mounted) return;
          setState(() {
            _playback = null;
            _localPath = offlineFile!.path;
            _offlineCacheKey = offlineEntry!.cacheKey;
            _source = _PlaybackSource.offline;
            _loading = false;
            _reloadToken++;
          });
          return;
        }
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = 'Connexion indisponible. Cette vidéo n’est pas téléchargée '
              'pour une lecture hors ligne.';
        });
        return;
      }

      final playback = await MediaPlaybackService.getPlayback(
        widget.exerciseId,
        quality: widget.quality,
        network: _connectivity.kind.name,
      );
      if (offlineEntry != null && offlineFile != null) {
        if (playback.offlineDownloadAllowed) {
          if (!mounted) return;
          setState(() {
            _playback = playback;
            _localPath = offlineFile!.path;
            _offlineCacheKey = offlineEntry!.cacheKey;
            _source = _PlaybackSource.offline;
            _loading = false;
            _error = null;
            _reloadToken++;
          });
          return;
        }
        // Permission revoked: ignore the local copy and continue online.
      }
      final cacheKey = MediaCacheService.cacheKeyFor(
        playback.mediaId,
        playback.version,
        playback.quality,
      );
      final localAllowed = offlineEntry == null ||
          offlineEntry.cacheKey != cacheKey ||
          playback.offlineDownloadAllowed;
      final cached =
          localAllowed ? await _cache.verifiedLocalFile(cacheKey) : null;
      if (!mounted) return;
      if (cached != null) {
        setState(() {
          _playback = playback;
          _localPath = cached.path;
          _offlineCacheKey = cacheKey;
          _source = _PlaybackSource.offline;
          _loading = false;
          _error = null;
          _reloadToken++;
        });
        return;
      }
      if (playback.playbackUrl.isEmpty) {
        throw const MediaApiException('Lecteur cloud indisponible.');
      }
      final partial = _cache.entryForMedia(
        playback.mediaId,
        playback.version,
        playback.quality,
      );
      setState(() {
        _playback = playback;
        _networkUrl = MediaPlaybackService.absoluteUrl(playback.playbackUrl);
        _offlineCacheKey = null;
        _source = partial != null && !partial.complete
            ? _PlaybackSource.partial
            : _PlaybackSource.streaming;
        _loading = false;
        _error = null;
        _reloadToken++;
      });
    } on MediaCacheException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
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
        _error = 'Lecture cloud indisponible. Réessayez plus tard.';
      });
    }
  }

  MediaCacheEntry? _findOfflineEntry(String mediaId) {
    for (final entry in _cache.offlineEntries()) {
      if (entry.mediaId == mediaId) return entry;
    }
    return null;
  }

  Future<void> _downloadOffline() async {
    final playback = _playback;
    if (playback == null || _downloading) return;
    if (!playback.offlineDownloadAllowed) {
      _showMessage('Téléchargement hors ligne non autorisé pour ce média.');
      return;
    }
    if (!_connectivity.isUnmetered) {
      _showMessage('Connectez-vous en Wi-Fi pour télécharger la vidéo.');
      return;
    }
    setState(() {
      _downloading = true;
      _downloadProgress = 0;
    });
    try {
      final entry = await _cache.downloadOffline(
        playback,
        connectivity: _connectivity,
        wifiOnly: true,
        pin: true,
        onProgress: (received, total) {
          if (!mounted || total <= 0) return;
          setState(() {
            _downloadProgress = (received / total).clamp(0.0, 1.0);
          });
        },
      );
      final file = await _cache.verifiedLocalFile(entry.cacheKey);
      if (!mounted) return;
      if (file != null) {
        setState(() {
          _localPath = file.path;
          _offlineCacheKey = entry.cacheKey;
          _source = _PlaybackSource.offline;
          _downloading = false;
          _downloadProgress = 1;
          _reloadToken++;
        });
        _showMessage('Vidéo disponible hors ligne.');
      } else {
        setState(() => _downloading = false);
      }
    } on MediaCacheException catch (error) {
      if (!mounted) return;
      setState(() => _downloading = false);
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _downloading = false);
      _showMessage('Téléchargement interrompu. Vous pourrez reprendre en Wi-Fi.');
    }
  }

  Future<void> _removeOffline() async {
    final playback = _playback;
    final key = _offlineCacheKey ??
        (playback == null
            ? null
            : MediaCacheService.cacheKeyFor(
                playback.mediaId,
                playback.version,
                playback.quality,
              ));
    if (key == null) return;
    await _cache.removeEntry(key);
    if (!mounted) return;
    setState(() {
      _localPath = null;
      _offlineCacheKey = null;
      _source = _PlaybackSource.streaming;
    });
    _resolve(forceRefresh: true);
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 44),
        decoration: BoxDecoration(
          color: SportEnergyColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: SportEnergyColors.outline),
        ),
        child: const Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: SportEnergyColors.lime,
            ),
          ),
        ),
      );
    }

    if (_error != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
        decoration: BoxDecoration(
          color: SportEnergyColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: SportEnergyColors.outline),
        ),
        child: Column(
          children: [
            Icon(
              _connectivity.isOffline
                  ? Icons.wifi_off_rounded
                  : Icons.cloud_off_rounded,
              size: 44,
              color: SportEnergyColors.warning,
            ),
            const SizedBox(height: 10),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: SportEnergyTextStyles.bodyMuted,
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _connectivity.isOffline
                  ? null
                  : () => _resolve(forceRefresh: true),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
              style: TextButton.styleFrom(
                foregroundColor: SportEnergyColors.lime,
              ),
            ),
          ],
        ),
      );
    }

    final isOffline = _localPath != null && _source == _PlaybackSource.offline;
    final allowOffline = isOffline || _playback?.offlineDownloadAllowed == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        VideoPlayerWidget(
          key: ValueKey('cloud-$_reloadToken-$_localPath-$_networkUrl'),
          videoUrl: _networkUrl ?? '',
          localFilePath: _localPath,
          aspectRatio: widget.aspectRatio,
          textCues: widget.textCues,
          resumeKey: _resumeKey,
          initialResumePosition:
              Duration(milliseconds: _cache.resumePositionMs(_resumeKey)),
          onSavePosition: (position) =>
              _cache.saveResumePosition(_resumeKey, position),
          onRetry: () => _resolve(forceRefresh: true),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _ModeChip(
              icon: isOffline
                  ? Icons.offline_pin_rounded
                  : _source == _PlaybackSource.partial
                      ? Icons.downloading_rounded
                      : Icons.lock_outline_rounded,
              label: isOffline
                  ? 'Lecture hors ligne'
                  : _source == _PlaybackSource.partial
                      ? 'Flux sécurisé • cache partiel'
                      : 'Flux sécurisé',
              color: isOffline
                  ? SportEnergyColors.info
                  : _source == _PlaybackSource.partial
                      ? SportEnergyColors.warning
                      : SportEnergyColors.lime,
            ),
            if (!isOffline && _playback?.quality != null)
              _ModeChip(
                icon: Icons.high_quality_rounded,
                label: _playback!.quality,
                color: SportEnergyColors.textSecondary,
              ),
            if (allowOffline && !isOffline && _connectivity.isUnmetered)
              OutlinedButton.icon(
                onPressed: _downloading ? null : _downloadOffline,
                icon: _downloading
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          value: _downloadProgress > 0
                              ? _downloadProgress
                              : null,
                          strokeWidth: 2,
                          color: SportEnergyColors.lime,
                        ),
                      )
                    : const Icon(Icons.download_rounded, size: 18),
                label: Text(
                  _downloading
                      ? 'Téléchargement ${(_downloadProgress * 100).round()} %'
                      : 'Télécharger hors ligne',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: SportEnergyColors.lime,
                  side: const BorderSide(color: SportEnergyColors.outline),
                ),
              ),
            if (isOffline)
              OutlinedButton.icon(
                onPressed: _removeOffline,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Supprimer le cache'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: SportEnergyColors.textSecondary,
                  side: const BorderSide(color: SportEnergyColors.outline),
                ),
              ),
          ],
        ),
        if (!isOffline && allowOffline && !_connectivity.isUnmetered)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Téléchargement hors ligne disponible en Wi-Fi uniquement.',
              style: SportEnergyTextStyles.caption,
            ),
          ),
      ],
    );
  }
}

class _ModeChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _ModeChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
