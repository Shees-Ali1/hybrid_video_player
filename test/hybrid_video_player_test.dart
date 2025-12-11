import 'package:flutter_test/flutter_test.dart';
import 'package:hybrid_video_player/hybrid_video_player.dart';
import 'package:hybrid_video_player/hybrid_video_player_platform_interface.dart';
import 'package:hybrid_video_player/hybrid_video_player_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockHybridVideoPlayerPlatform
    with MockPlatformInterfaceMixin
    implements HybridVideoPlayerPlatform {

  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final HybridVideoPlayerPlatform initialPlatform = HybridVideoPlayerPlatform.instance;

  test('$MethodChannelHybridVideoPlayer is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelHybridVideoPlayer>());
  });

  test('getPlatformVersion', () async {
    HybridVideoPlayer hybridVideoPlayerPlugin = HybridVideoPlayer();
    MockHybridVideoPlayerPlatform fakePlatform = MockHybridVideoPlayerPlatform();
    HybridVideoPlayerPlatform.instance = fakePlatform;

    expect(await hybridVideoPlayerPlugin.getPlatformVersion(), '42');
  });
}
