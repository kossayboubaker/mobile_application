import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';

/// Robust video player for exercise demonstrations.
///
/// Renders nothing for an empty URL, an honest error state when
/// initialization fails (unsupported platform, network error) with a retry
/// button, a spinner while loading, and a full player (progress bar, play
/// pause, mute) once the controller is ready. The controller is always
/// disposed in [State.dispose].
class VideoPlayerWidget extends StatefulWidget {
  final String videoUrl;
  final double aspectRatio;

  const VideoPlayerWidget({
    super.key,
    required this.videoUrl,
    this.aspectRatio = 16 / 9,
  });

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  VideoPlayerController? _controller;
  Future<void>? _initializeFuture;
  bool _isMuted = false;
  bool _hadError = false;

  @override
  void initState() {
    super.initState();
    _createController();
  }

  void _createController() {
    if (widget.videoUrl.isEmpty) return;
    try {
      final controller =
          VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
      _controller = controller;
      _initializeFuture = controller.initialize().then((_) {
        // Ignore the continuation if this controller was replaced by a
        // retry or disposed while initialize() was pending: calling
        // setLooping/setVolume on it would be an unhandled async error.
        if (!mounted || _controller != controller) return;
        controller.setLooping(true);
        controller.setVolume(_isMuted ? 0 : 1);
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

  void _retry() {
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

  @override
  void dispose() {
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
    if (widget.videoUrl.isEmpty) {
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

        return ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: widget.aspectRatio,
                child: VideoPlayer(controller),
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
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
