import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';

/// Robust video player for exercise demonstrations.
///
/// Renders nothing for an empty URL, an honest error state when
/// initialization fails (unsupported platform, network error) with a retry
/// button, a spinner while loading, and a full player (progress bar, play
/// pause, mute, fullscreen, text cues) once the controller is ready. The
/// controller is always disposed in [State.dispose].
class VideoPlayerWidget extends StatefulWidget {
  final String videoUrl;

  /// Optional local file (verified offline cache). When set, playback uses
  /// the local file instead of the network URL.
  final String? localFilePath;
  final double aspectRatio;

  /// Optional text cues (e.g. exercise instructions). They are displayed as
  /// an explicit non-synchronized overlay, never presented as real subtitles.
  final List<String> textCues;

  /// Optional stable key for resume position (defaults to [videoUrl]).
  final String? resumeKey;

  /// Optional external retry handler (e.g. refresh an expiring stream token).
  final VoidCallback? onRetry;

  /// Optional hook persisting the resume position for cloud media.
  final void Function(Duration position)? onSavePosition;

  /// Optional persisted resume position for cloud media.
  final Duration? initialResumePosition;

  const VideoPlayerWidget({
    super.key,
    required this.videoUrl,
    this.localFilePath,
    this.aspectRatio = 16 / 9,
    this.textCues = const [],
    this.resumeKey,
    this.onRetry,
    this.onSavePosition,
    this.initialResumePosition,
  });

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  static final Map<String, Duration> _resumePositions = {};

  VideoPlayerController? _controller;
  Future<void>? _initializeFuture;
  bool _isMuted = false;
  bool _hadError = false;
  bool _showCues = false;
  Duration? _resumedAt;

  @override
  void initState() {
    super.initState();
    _createController();
  }

  bool get _hasSource =>
      widget.videoUrl.isNotEmpty ||
      (widget.localFilePath != null && widget.localFilePath!.isNotEmpty);

  String get _resumeKey => widget.resumeKey ?? widget.videoUrl;

  void _createController() {
    if (!_hasSource) return;
    try {
      final localPath = widget.localFilePath;
      final controller = localPath != null && localPath.isNotEmpty
          ? VideoPlayerController.file(File(localPath))
          : VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
      _controller = controller;
      _initializeFuture = controller.initialize().then((_) async {
        // Ignore the continuation if this controller was replaced by a
        // retry or disposed while initialize() was pending: calling
        // setLooping/setVolume on it would be an unhandled async error.
        if (!mounted || _controller != controller) return;
        await controller.setLooping(true);
        await controller.setVolume(_isMuted ? 0 : 1);
        await _restoreResumePosition(controller);
      }).catchError((Object e) {
        if (mounted && _controller == controller) {
          setState(() {
            _hadError = true;
          });
        }
      });
    } catch (e) {
      _hadError = true;
    }
  }

  Future<void> _restoreResumePosition(VideoPlayerController controller) async {
    final saved =
        _resumePositions[_resumeKey] ?? widget.initialResumePosition;
    if (saved == null || saved <= const Duration(seconds: 1)) return;
    try {
      final total = controller.value.duration;
      if (total > saved + const Duration(seconds: 1)) {
        await controller.seekTo(saved);
        if (mounted && _controller == controller) {
          setState(() => _resumedAt = saved);
        }
      }
    } catch (_) {
      // Resume is best-effort; playback still works from the start.
    }
  }

  void _rememberPosition() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      final position = controller.value.position;
      final total = controller.value.duration;
      if (position > Duration.zero &&
          total > Duration.zero &&
          position < total - const Duration(milliseconds: 500)) {
        _resumePositions[_resumeKey] = position;
        try {
          widget.onSavePosition?.call(position);
        } catch (_) {}
      } else {
        _resumePositions.remove(_resumeKey);
        _resumedAt = null;
        try {
          widget.onSavePosition?.call(Duration.zero);
        } catch (_) {}
      }
    } catch (_) {
      // Never let position tracking break playback.
    }
  }

  void _restart() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      _resumePositions.remove(_resumeKey);
      try {
        widget.onSavePosition?.call(Duration.zero);
      } catch (_) {}
      controller.seekTo(Duration.zero);
      if (mounted) setState(() => _resumedAt = null);
    } catch (_) {
      // Best-effort.
    }
  }

  void _retry() {
    if (widget.onRetry != null) {
      widget.onRetry!();
      return;
    }
    final old = _controller;
    _controller = null;
    _initializeFuture = null;
    old?.dispose();
    setState(() {
      _hadError = false;
      _createController();
    });
  }

  void _togglePlayPause() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      if (controller.value.isPlaying) {
        controller.pause();
        _rememberPosition();
      } else {
        controller.play();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hadError = true;
        });
      }
    }
  }

  void _toggleMute() {
    final controller = _controller;
    setState(() {
      _isMuted = !_isMuted;
    });
    if (controller == null || !controller.value.isInitialized) return;
    try {
      controller.setVolume(_isMuted ? 0 : 1);
    } catch (e) {
      // Volume control is best-effort; never crash the player.
    }
  }

  Future<void> _openFullscreen() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    _rememberPosition();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _FullscreenVideoPage(
          controller: controller,
          aspectRatio: widget.aspectRatio,
          textCues: widget.textCues,
          showCues: _showCues,
          isMuted: _isMuted,
          onToggleCues: () => setState(() => _showCues = !_showCues),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _rememberPosition();
    final controller = _controller;
    _controller = null;
    controller?.dispose();
    super.dispose();
  }

  Widget _buildError() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: BoxDecoration(
        color: SportEnergyColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.videocam_off,
            size: 48,
            color: SportEnergyColors.error,
          ),
          const SizedBox(height: 10),
          Text(
            'Vidéo indisponible.',
            textAlign: TextAlign.center,
            style: SportEnergyTextStyles.bodyMuted,
          ),
          if (_hadError)
            TextButton(
              onPressed: _retry,
              style: TextButton.styleFrom(
                foregroundColor: SportEnergyColors.lime,
              ),
              child: const Text('Réessayer'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasSource) {
      return const SizedBox.shrink();
    }
    if (_controller == null || _hadError) {
      return _buildError();
    }

    return FutureBuilder<void>(
      future: _initializeFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 48),
            decoration: BoxDecoration(
              color: SportEnergyColors.surface,
              borderRadius: BorderRadius.circular(18),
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

        final controller = _controller;
        if (controller == null || !controller.value.isInitialized) {
          return _buildError();
        }

        final showCues = _showCues && widget.textCues.isNotEmpty;
        return ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: widget.aspectRatio,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    VideoPlayer(controller),
                    if (showCues)
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: 10,
                        child: _CueOverlay(cues: widget.textCues),
                      ),
                    if (_resumedAt != null && !showCues)
                      Positioned(
                        left: 10,
                        bottom: 10,
                        child: _ResumeChip(
                          position: _resumedAt!,
                          onRestart: _restart,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                color: SportEnergyColors.surface,
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable: controller,
                      builder: (context, value, _) {
                        return IconButton(
                          tooltip: value.isPlaying ? 'Pause' : 'Lecture',
                          icon: Icon(
                            value.isPlaying
                                ? Icons.pause_circle
                                : Icons.play_circle,
                            color: SportEnergyColors.lime,
                          ),
                          iconSize: 32,
                          onPressed: _togglePlayPause,
                        );
                      },
                    ),
                    Expanded(
                      child: VideoProgressIndicator(
                        controller,
                        allowScrubbing: true,
                        colors: VideoProgressColors(
                          playedColor: SportEnergyColors.lime,
                          bufferedColor:
                              SportEnergyColors.lime.withValues(alpha: 0.3),
                          backgroundColor: SportEnergyColors.outline,
                        ),
                      ),
                    ),
                    ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable: controller,
                      builder: (context, value, _) {
                        return IconButton(
                          tooltip: _isMuted ? 'Activer le son' : 'Couper le son',
                          icon: Icon(
                            _isMuted
                                ? Icons.volume_off
                                : Icons.volume_up,
                            color: SportEnergyColors.lime,
                          ),
                          onPressed: _toggleMute,
                        );
                      },
                    ),
                    if (widget.textCues.isNotEmpty)
                      IconButton(
                        tooltip: 'Consignes textuelles (non synchronisées)',
                        icon: Icon(
                          showCues
                              ? Icons.subtitles
                              : Icons.subtitles_off_outlined,
                          color: SportEnergyColors.lime,
                        ),
                        onPressed: () =>
                            setState(() => _showCues = !_showCues),
                      ),
                    IconButton(
                      tooltip: 'Plein écran',
                      icon: const Icon(
                        Icons.fullscreen,
                        color: SportEnergyColors.lime,
                      ),
                      onPressed: _openFullscreen,
                    ),
                  ],
                ),
              ),
              if (widget.textCues.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4),
                  child: Text(
                    'Consignes textuelles indicatives (non synchronisées avec la vidéo).',
                    style: SportEnergyTextStyles.caption,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ResumeChip extends StatelessWidget {
  final Duration position;
  final VoidCallback onRestart;

  const _ResumeChip({required this.position, required this.onRestart});

  String _format(Duration value) {
    final minutes = value.inMinutes;
    final seconds = value.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.68),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Reprise à ${_format(position)}',
            style: const TextStyle(color: Colors.white, fontSize: 11.5),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRestart,
            child: const Text(
              'Recommencer',
              style: TextStyle(
                color: SportEnergyColors.lime,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CueOverlay extends StatelessWidget {
  final List<String> cues;

  const _CueOverlay({required this.cues});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'REPÈRES TEXTE • non synchronisés',
            style: TextStyle(
              color: SportEnergyColors.lime,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 4),
          for (var i = 0; i < cues.length && i < 3; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                '${i + 1}. ${cues[i]}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 11.5),
              ),
            ),
        ],
      ),
    );
  }
}

class _FullscreenVideoPage extends StatefulWidget {
  final VideoPlayerController controller;
  final double aspectRatio;
  final List<String> textCues;
  final bool showCues;
  final bool isMuted;
  final VoidCallback onToggleCues;

  const _FullscreenVideoPage({
    required this.controller,
    required this.aspectRatio,
    required this.textCues,
    required this.showCues,
    required this.isMuted,
    required this.onToggleCues,
  });

  @override
  State<_FullscreenVideoPage> createState() => _FullscreenVideoPageState();
}

class _FullscreenVideoPageState extends State<_FullscreenVideoPage> {
  bool _showCues = false;

  @override
  void initState() {
    super.initState();
    _showCues = widget.showCues;
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return PopScope(
      onPopInvokedWithResult: (_, __) {
        if (_showCues != widget.showCues) widget.onToggleCues();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: AspectRatio(
                  aspectRatio: widget.aspectRatio,
                  child: VideoPlayer(controller),
                ),
              ),
              if (_showCues && widget.textCues.isNotEmpty)
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: 18,
                  child: _CueOverlay(cues: widget.textCues),
                ),
              Positioned(
                top: 8,
                left: 8,
                right: 8,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Quitter le plein écran',
                      icon: const Icon(Icons.fullscreen_exit, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    if (widget.textCues.isNotEmpty)
                      IconButton(
                        tooltip: 'Consignes textuelles (non synchronisées)',
                        icon: Icon(
                          _showCues
                              ? Icons.subtitles
                              : Icons.subtitles_off_outlined,
                          color: Colors.white,
                        ),
                        onPressed: () {
                          setState(() => _showCues = !_showCues);
                          widget.onToggleCues();
                        },
                      ),
                    ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable: controller,
                      builder: (context, value, _) {
                        return IconButton(
                          tooltip: value.isPlaying ? 'Pause' : 'Lecture',
                          icon: Icon(
                            value.isPlaying
                                ? Icons.pause
                                : Icons.play_arrow,
                            color: Colors.white,
                          ),
                          onPressed: () {
                            if (value.isPlaying) {
                              controller.pause();
                            } else {
                              controller.play();
                            }
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
