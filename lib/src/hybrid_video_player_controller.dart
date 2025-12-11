import 'dart:async';
import 'video_player_platform_interface.dart';

/// Controller for managing video playback
class HybridVideoPlayerController {
  HybridVideoPlayerController({
    required this.dataSource,
    this.thumbnailUrl,
    this.autoPlay = false,
    this.looping = false,
    this.volume = 1.0,
    this.playbackSpeed = 1.0,
  }) : _platform = VideoPlayerPlatform.instance {
    if (dataSource.isEmpty) {
      throw ArgumentError('Video URL (dataSource) is required and cannot be empty');
    }
  }

  final VideoPlayerPlatform _platform;
  final String dataSource;
  final String? thumbnailUrl;
  final bool autoPlay;
  final bool looping;
  double volume;
  double playbackSpeed;

  int? _playerId;
  bool _isInitialized = false;
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isBuffering = false;

  /// Get the player ID (for internal use)
  int? get playerId => _playerId;

  final StreamController<VideoPlayerEvent> _eventController =
      StreamController<VideoPlayerEvent>.broadcast();

  /// Stream of video player events
  Stream<VideoPlayerEvent> get eventStream => _eventController.stream;

  /// Current playback position
  Duration get position => _position;

  /// Total video duration
  Duration get duration => _duration;

  /// Whether the player is initialized
  bool get isInitialized => _isInitialized;

  /// Whether the video is currently playing
  bool get isPlaying => _isPlaying;

  /// Whether the video is buffering
  bool get isBuffering => _isBuffering;

  /// Initialize the video player
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _playerId = await _platform.create(
        dataSource: dataSource,
        autoPlay: autoPlay,
        looping: looping,
        volume: volume,
        playbackSpeed: playbackSpeed,
      );

      _platform.setEventCallback(_playerId!, _onEvent);
      await _platform.initialize(_playerId!);

      _isInitialized = true;
      _eventController.add(VideoPlayerEvent.initialized);
    } catch (e) {
      _eventController.add(VideoPlayerEvent.error(e.toString()));
      rethrow;
    }
  }

  /// Play the video
  Future<void> play() async {
    if (!_isInitialized || _playerId == null) {
      await initialize();
    }
    await _platform.play(_playerId!);
    _isPlaying = true;
    _eventController.add(VideoPlayerEvent.playing);
  }

  /// Pause the video
  Future<void> pause() async {
    if (!_isInitialized || _playerId == null) return;
    await _platform.pause(_playerId!);
    _isPlaying = false;
    _eventController.add(VideoPlayerEvent.paused);
  }

  /// Seek to a specific position
  Future<void> seekTo(Duration position) async {
    if (!_isInitialized || _playerId == null) return;
    await _platform.seekTo(_playerId!, position);
    _position = position;
    _eventController.add(VideoPlayerEvent.seekComplete);
  }

  /// Set volume (0.0 to 1.0)
  Future<void> setVolume(double volume) async {
    if (volume < 0.0 || volume > 1.0) {
      throw ArgumentError('Volume must be between 0.0 and 1.0');
    }
    this.volume = volume;
    if (!_isInitialized || _playerId == null) return;
    await _platform.setVolume(_playerId!, volume);
  }

  /// Set playback speed
  Future<void> setPlaybackSpeed(double speed) async {
    if (speed <= 0) {
      throw ArgumentError('Playback speed must be greater than 0');
    }
    this.playbackSpeed = speed;
    if (!_isInitialized || _playerId == null) return;
    await _platform.setPlaybackSpeed(_playerId!, speed);
  }

  /// Toggle play/pause
  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  /// Dispose the controller and release resources
  Future<void> dispose() async {
    if (_playerId != null) {
      await _platform.dispose(_playerId!);
      _playerId = null;
    }
    _isInitialized = false;
    _isPlaying = false;
    await _eventController.close();
  }

  void _onEvent(Map<dynamic, dynamic> event) {
    final eventType = event['event'] as String?;
    final value = event['value'];

    switch (eventType) {
      case 'initialized':
        _duration = Duration(milliseconds: value['duration'] as int? ?? 0);
        _eventController.add(VideoPlayerEvent.initialized);
        break;
      case 'position':
        _position = Duration(milliseconds: value as int? ?? 0);
        _eventController.add(VideoPlayerEvent.positionChanged(_position));
        break;
      case 'bufferingStart':
        _isBuffering = true;
        _eventController.add(VideoPlayerEvent.bufferingStart);
        break;
      case 'bufferingEnd':
        _isBuffering = false;
        _eventController.add(VideoPlayerEvent.bufferingEnd);
        break;
      case 'completed':
        _isPlaying = false;
        _eventController.add(VideoPlayerEvent.completed);
        break;
      case 'error':
        _eventController.add(VideoPlayerEvent.error(value as String? ?? 'Unknown error'));
        break;
    }
  }
}

/// Video player events
class VideoPlayerEvent {
  final String type;
  final dynamic data;

  VideoPlayerEvent._(this.type, [this.data]);

  static VideoPlayerEvent initialized = VideoPlayerEvent._('initialized');
  static VideoPlayerEvent playing = VideoPlayerEvent._('playing');
  static VideoPlayerEvent paused = VideoPlayerEvent._('paused');
  static VideoPlayerEvent bufferingStart = VideoPlayerEvent._('bufferingStart');
  static VideoPlayerEvent bufferingEnd = VideoPlayerEvent._('bufferingEnd');
  static VideoPlayerEvent completed = VideoPlayerEvent._('completed');
  static VideoPlayerEvent seekComplete = VideoPlayerEvent._('seekComplete');
  static VideoPlayerEvent positionChanged(Duration position) =>
      VideoPlayerEvent._('positionChanged', position);
  static VideoPlayerEvent error(String message) =>
      VideoPlayerEvent._('error', message);
}
