import 'dart:async';
import 'package:flutter/services.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

abstract class VideoPlayerPlatform extends PlatformInterface {
  VideoPlayerPlatform() : super(token: _token);

  static final Object _token = Object();
  static VideoPlayerPlatform _instance = MethodChannelVideoPlayer();

  static VideoPlayerPlatform get instance => _instance;

  static set instance(VideoPlayerPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<int> create({
    required String dataSource,
    bool autoPlay = false,
    bool looping = false,
    double volume = 1.0,
    double playbackSpeed = 1.0,
  });

  Future<void> initialize(int playerId);

  Future<void> play(int playerId);

  Future<void> pause(int playerId);

  Future<void> seekTo(int playerId, Duration position);

  Future<void> setVolume(int playerId, double volume);

  Future<void> setPlaybackSpeed(int playerId, double speed);

  Future<void> dispose(int playerId);

  void setEventCallback(int playerId, Function(Map<dynamic, dynamic>) callback);
}

class MethodChannelVideoPlayer extends VideoPlayerPlatform {
  final MethodChannel _channel = const MethodChannel('hybrid_video_player');
  final Map<int, Function(Map<dynamic, dynamic>)> _eventCallbacks = {};

  MethodChannelVideoPlayer() {
    _channel.setMethodCallHandler(_handleMethodCall);
  }

  @override
  Future<int> create({
    required String dataSource,
    bool autoPlay = false,
    bool looping = false,
    double volume = 1.0,
    double playbackSpeed = 1.0,
  }) async {
    final result = await _channel.invokeMethod<int>('create', {
      'dataSource': dataSource,
      'autoPlay': autoPlay,
      'looping': looping,
      'volume': volume,
      'playbackSpeed': playbackSpeed,
    });
    return result ?? -1;
  }

  @override
  Future<void> initialize(int playerId) async {
    await _channel.invokeMethod('initialize', {'playerId': playerId});
  }

  @override
  Future<void> play(int playerId) async {
    await _channel.invokeMethod('play', {'playerId': playerId});
  }

  @override
  Future<void> pause(int playerId) async {
    await _channel.invokeMethod('pause', {'playerId': playerId});
  }

  @override
  Future<void> seekTo(int playerId, Duration position) async {
    await _channel.invokeMethod('seekTo', {
      'playerId': playerId,
      'position': position.inMilliseconds,
    });
  }

  @override
  Future<void> setVolume(int playerId, double volume) async {
    await _channel.invokeMethod('setVolume', {
      'playerId': playerId,
      'volume': volume,
    });
  }

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {
    await _channel.invokeMethod('setPlaybackSpeed', {
      'playerId': playerId,
      'speed': speed,
    });
  }

  @override
  Future<void> dispose(int playerId) async {
    await _channel.invokeMethod('dispose', {'playerId': playerId});
    _eventCallbacks.remove(playerId);
  }

  @override
  void setEventCallback(int playerId, Function(Map<dynamic, dynamic>) callback) {
    _eventCallbacks[playerId] = callback;
  }

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    if (call.method == 'onEvent') {
      final playerId = call.arguments['playerId'] as int?;
      final event = call.arguments['event'] as Map<dynamic, dynamic>?;
      if (playerId != null && event != null) {
        _eventCallbacks[playerId]?.call(event);
      }
    }
  }
}
