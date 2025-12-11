import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:shimmer/shimmer.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'hybrid_video_player_controller.dart';

/// Widget that displays a video player with thumbnail support
class HybridVideoPlayerWidget extends StatefulWidget {
  final HybridVideoPlayerController controller;
  final BoxFit fit;
  final Color? backgroundColor;
  final bool showControls;

  const HybridVideoPlayerWidget({
    Key? key,
    required this.controller,
    this.fit = BoxFit.contain,
    this.backgroundColor,
    this.showControls = true,
  }) : super(key: key);

  @override
  State<HybridVideoPlayerWidget> createState() =>
      _HybridVideoPlayerWidgetState();
}

class _HybridVideoPlayerWidgetState extends State<HybridVideoPlayerWidget> {
  late StreamSubscription _eventSubscription;
  bool _isInitialized = false;
  bool _isPlaying = false;
  bool _isBuffering = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _showControlsOverlay = false;
  bool _showThumbnail = true;
  String? _errorMessage;
  bool _hasError = false;

  // Theme colors
  static const Color _primaryBlack = Color(0xFF000000);
  static const Color _primaryOrange = Color(0xFFFF6B35);
  static const Color _primaryWhite = Color(0xFFFFFFFF);
  static const Color _darkGray = Color(0xFF1A1A1A);
  static const Color _lightGray = Color(0xFF333333);

  @override
  void initState() {
    super.initState();
    _eventSubscription = widget.controller.eventStream.listen(_onEvent);
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    try {
      await widget.controller.initialize();
      if (mounted) {
        setState(() {
          _isInitialized = true;
          _hasError = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = e.toString();
          _isInitialized = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _eventSubscription.cancel();
    super.dispose();
  }

  void _onEvent(VideoPlayerEvent event) {
    if (!mounted) return;

    setState(() {
      switch (event.type) {
        case 'initialized':
          _isInitialized = true;
          _duration = widget.controller.duration;
          _hasError = false;
          _errorMessage = null;
          break;
        case 'playing':
          _isPlaying = true;
          _isBuffering = false;
          _showThumbnail = false; // Hide thumbnail when video starts playing
          break;
        case 'paused':
          _isPlaying = false;
          break;
        case 'bufferingStart':
          _isBuffering = true;
          break;
        case 'bufferingEnd':
          _isBuffering = false;
          break;
        case 'positionChanged':
          _position = event.data as Duration;
          break;
        case 'completed':
          _isPlaying = false;
          break;
        case 'error':
          _hasError = true;
          _errorMessage = event.data as String? ?? 'Unknown error occurred';
          _isInitialized = false;
          break;
      }
    });
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    if (hours > 0) {
      return '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}';
    }
    return '${twoDigits(minutes)}:${twoDigits(seconds)}';
  }

  void _handlePlayPause() {
    if (_hasError) {
      _initializePlayer();
    } else {
      widget.controller.togglePlayPause();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (widget.showControls && _isInitialized) {
          setState(() {
            _showControlsOverlay = !_showControlsOverlay;
          });
        }
      },
      child: Container(
        color: _primaryBlack,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Thumbnail with shimmer (shown before video starts playing)
            if (_showThumbnail && widget.controller.thumbnailUrl != null)
              _buildThumbnailWithShimmer(),

            // Video player view
            if (_isInitialized && widget.controller.playerId != null && !_hasError)
              _buildPlatformView()
            else if (!_hasError && !_isInitialized)
              _buildLoadingIndicator()
            else if (_hasError)
              _buildErrorWidget(),

            // Play button overlay on thumbnail
            if (_showThumbnail && !_isPlaying && !_hasError)
              _buildPlayButtonOverlay(),

            // Buffering indicator
            if (_isBuffering && _isInitialized)
              _buildBufferingIndicator(),

            // Controls overlay
            if (widget.showControls && _showControlsOverlay && _isInitialized && !_hasError)
              _buildControlsOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnailWithShimmer() {
    return Positioned.fill(
      child: CachedNetworkImage(
        imageUrl: widget.controller.thumbnailUrl!,
        fit: widget.fit,
        placeholder: (context, url) => _buildShimmerEffect(),
        errorWidget: (context, url, error) => Container(
          color: _darkGray,
          child: const Icon(
            Icons.image_not_supported,
            color: _primaryOrange,
            size: 48,
          ),
        ),
        fadeInDuration: const Duration(milliseconds: 300),
        fadeOutDuration: const Duration(milliseconds: 100),
      ),
    );
  }

  Widget _buildShimmerEffect() {
    return Shimmer.fromColors(
      baseColor: _darkGray,
      highlightColor: _lightGray,
      period: const Duration(milliseconds: 1200),
      child: Container(
        color: _darkGray,
        width: double.infinity,
        height: double.infinity,
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Container(
      color: _primaryBlack,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(_primaryOrange),
            strokeWidth: 3,
          ),
          const SizedBox(height: 16),
          Text(
            'Loading video...',
            style: TextStyle(
              color: _primaryWhite.withOpacity(0.7),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      color: _primaryBlack,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            color: _primaryOrange,
            size: 64,
          ),
          const SizedBox(height: 16),
          Text(
            'Error loading video',
            style: TextStyle(
              color: _primaryWhite,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          if (_errorMessage != null)
            Text(
              _errorMessage!,
              style: TextStyle(
                color: _primaryWhite.withOpacity(0.7),
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _initializePlayer,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryOrange,
              foregroundColor: _primaryWhite,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayButtonOverlay() {
    return GestureDetector(
      onTap: _handlePlayPause,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.3),
          shape: BoxShape.circle,
        ),
        padding: const EdgeInsets.all(20),
        child: Container(
          decoration: BoxDecoration(
            color: _primaryOrange,
            shape: BoxShape.circle,
          ),
          padding: const EdgeInsets.all(16),
          child: const Icon(
            Icons.play_arrow,
            color: _primaryWhite,
            size: 48,
          ),
        ),
      ),
    );
  }

  Widget _buildBufferingIndicator() {
    return Container(
      color: Colors.black.withOpacity(0.5),
      child: const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(_primaryOrange),
          strokeWidth: 3,
        ),
      ),
    );
  }

  Widget _buildPlatformView() {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return PlatformViewLink(
        viewType: 'hybrid_video_player_view',
        surfaceFactory: (context, controller) {
          return AndroidViewSurface(
            controller: controller as AndroidViewController,
            gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{},
            hitTestBehavior: PlatformViewHitTestBehavior.opaque,
          );
        },
        onCreatePlatformView: (params) {
          return PlatformViewsService.initSurfaceAndroidView(
            id: params.id,
            viewType: 'hybrid_video_player_view',
            layoutDirection: TextDirection.ltr,
            creationParams: {
              'playerId': widget.controller.playerId,
            },
            creationParamsCodec: const StandardMessageCodec(),
            onFocus: () => params.onFocusChanged(true),
          )
            ..addOnPlatformViewCreatedListener(params.onPlatformViewCreated)
            ..create();
        },
      );
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      return UiKitView(
        viewType: 'hybrid_video_player_view',
        creationParams: {
          'playerId': widget.controller.playerId,
        },
        creationParamsCodec: const StandardMessageCodec(),
      );
    } else {
      return Container(
        color: _primaryBlack,
        child: Center(
          child: Text(
            'Platform not supported',
            style: TextStyle(color: _primaryWhite),
          ),
        ),
      );
    }
  }

  Widget _buildControlsOverlay() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withOpacity(0.7),
            Colors.transparent,
            Colors.transparent,
            Colors.black.withOpacity(0.7),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Top controls
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: _primaryWhite),
                  onPressed: () {
                    setState(() {
                      _showControlsOverlay = false;
                    });
                  },
                ),
              ],
            ),
          ),

          // Center play/pause button
          Center(
            child: GestureDetector(
              onTap: _handlePlayPause,
              child: Container(
                decoration: BoxDecoration(
                  color: _primaryOrange,
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(16),
                child: Icon(
                  _isPlaying ? Icons.pause : Icons.play_arrow,
                  color: _primaryWhite,
                  size: 40,
                ),
              ),
            ),
          ),

          // Bottom controls
          Container(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Progress bar
                Row(
                  children: [
                    Text(
                      _formatDuration(_position),
                      style: const TextStyle(
                        color: _primaryWhite,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: _primaryOrange,
                          inactiveTrackColor: _lightGray,
                          thumbColor: _primaryOrange,
                          overlayColor: _primaryOrange.withOpacity(0.2),
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                          trackHeight: 3,
                        ),
                        child: Slider(
                          value: _duration.inMilliseconds > 0
                              ? _position.inMilliseconds / _duration.inMilliseconds
                              : 0.0,
                          onChanged: (value) {
                            final newPosition = Duration(
                              milliseconds: (value * _duration.inMilliseconds).round(),
                            );
                            widget.controller.seekTo(newPosition);
                          },
                        ),
                      ),
                    ),
                    Text(
                      _formatDuration(_duration),
                      style: const TextStyle(
                        color: _primaryWhite,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
