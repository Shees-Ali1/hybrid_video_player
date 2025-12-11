# Reel Video Player

Reel video player - A hybrid video player plugin for Flutter that works seamlessly on both iOS and Android platforms. This plugin provides native video playback with full control over play, pause, seek, volume, and playback speed.

## Features

- ✅ **Cross-platform**: Works on both iOS and Android
- ✅ **Native Performance**: Uses ExoPlayer on Android and AVPlayer on iOS
- ✅ **Thumbnail Support**: Optional thumbnail image with beautiful shimmer loading effect
- ✅ **Beautiful Theme**: Stunning black, orange, and white color scheme
- ✅ **Full Control**: Play, pause, seek, volume, and playback speed control
- ✅ **Event Stream**: Real-time events for position, buffering, completion, etc.
- ✅ **Error Handling**: Comprehensive error handling with retry functionality
- ✅ **Customizable UI**: Built-in widget with customizable controls
- ✅ **Easy to Use**: Simple API with controller-based approach
- ✅ **Fast Performance**: Optimized for smooth video playback

## Installation

Add this to your package's `pubspec.yaml` file:

```yaml
dependencies:
  hybrid_video_player: ^0.0.1
```

Then run:

```bash
flutter pub get
```

## Platform Setup

### Android

The plugin uses ExoPlayer, which is automatically included. No additional setup required.

**Minimum SDK**: 24

### iOS

The plugin uses AVPlayer, which is part of AVFoundation. No additional setup required.

**Minimum iOS Version**: 13.0

## Usage

### Basic Example

```dart
import 'package:hybrid_video_player/hybrid_video_player.dart';

// Create a controller with video URL (required) and optional thumbnail
final controller = HybridVideoPlayerController(
  dataSource: 'https://example.com/video.mp4', // Required: Video URL
  thumbnailUrl: 'https://example.com/thumbnail.jpg', // Optional: Thumbnail URL
  autoPlay: false,
  looping: false,
  volume: 1.0,
  playbackSpeed: 1.0,
);

// Use the widget
HybridVideoPlayerWidget(
  controller: controller,
  showControls: true,
)
```

### Example with Thumbnail

```dart
// Video URL is required, thumbnail is optional
final controller = HybridVideoPlayerController(
  dataSource: 'https://example.com/video.mp4', // Required
  thumbnailUrl: 'https://example.com/thumbnail.jpg', // Optional - shows shimmer while loading
);

HybridVideoPlayerWidget(
  controller: controller,
  showControls: true,
)
```

### Complete Example

```dart
import 'package:flutter/material.dart';
import 'package:hybrid_video_player/hybrid_video_player.dart';

class VideoPlayerPage extends StatefulWidget {
  @override
  _VideoPlayerPageState createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
  late HybridVideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = HybridVideoPlayerController(
      dataSource: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
      thumbnailUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/BigBuckBunny.jpg', // Optional thumbnail
      autoPlay: false,
      looping: false,
    );
    
    // Listen to events
    _controller.eventStream.listen((event) {
      print('Event: ${event.type}');
      if (event.type == 'completed') {
        print('Video playback completed!');
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Video Player')),
      body: Column(
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: HybridVideoPlayerWidget(
              controller: _controller,
              showControls: true,
            ),
          ),
          Padding(
            padding: EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: () => _controller.play(),
                  child: Text('Play'),
                ),
                SizedBox(width: 16),
                ElevatedButton(
                  onPressed: () => _controller.pause(),
                  child: Text('Pause'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```

## API Reference

### HybridVideoPlayerController

The main controller class for managing video playback.

#### Constructor

```dart
HybridVideoPlayerController({
  required String dataSource,
  String? thumbnailUrl,
  bool autoPlay = false,
  bool looping = false,
  double volume = 1.0,
  double playbackSpeed = 1.0,
})
```

**Parameters:**
- `dataSource`: **Required** - The video URL or file path (cannot be empty)
- `thumbnailUrl`: **Optional** - Thumbnail image URL to display before video starts playing. Shows beautiful shimmer effect while loading
- `autoPlay`: Whether to start playing automatically (default: false)
- `looping`: Whether to loop the video (default: false)
- `volume`: Volume level from 0.0 to 1.0 (default: 1.0)
- `playbackSpeed`: Playback speed multiplier (default: 1.0)

#### Methods

- `Future<void> initialize()` - Initialize the video player
- `Future<void> play()` - Start playing the video
- `Future<void> pause()` - Pause the video
- `Future<void> seekTo(Duration position)` - Seek to a specific position
- `Future<void> setVolume(double volume)` - Set volume (0.0 to 1.0)
- `Future<void> setPlaybackSpeed(double speed)` - Set playback speed
- `Future<void> togglePlayPause()` - Toggle between play and pause
- `Future<void> dispose()` - Dispose the controller and release resources

#### Properties

- `Stream<VideoPlayerEvent> eventStream` - Stream of video player events
- `Duration position` - Current playback position
- `Duration duration` - Total video duration
- `bool isInitialized` - Whether the player is initialized
- `bool isPlaying` - Whether the video is currently playing
- `bool isBuffering` - Whether the video is buffering

### HybridVideoPlayerWidget

A widget that displays the video player with thumbnail support and beautiful theme.

#### Constructor

```dart
HybridVideoPlayerWidget({
  required HybridVideoPlayerController controller,
  BoxFit fit = BoxFit.contain,
  Color? backgroundColor,
  bool showControls = true,
})
```

**Parameters:**
- `controller`: The video player controller (must include video URL, thumbnail is optional)
- `fit`: How the video should be fitted (default: BoxFit.contain)
- `backgroundColor`: Background color (default: Colors.black)
- `showControls`: Whether to show built-in controls overlay (default: true)

#### Features:
- **Thumbnail Display**: If `thumbnailUrl` is provided in the controller, it will be displayed with a shimmer loading effect
- **Auto-hide Thumbnail**: Thumbnail automatically hides when video starts playing
- **Beautiful Theme**: Uses black (#000000), orange (#FF6B35), and white (#FFFFFF) color scheme
- **Shimmer Loading**: Elegant shimmer animation while thumbnail is loading
- **Error Handling**: Displays error messages with retry functionality

### VideoPlayerEvent

Events emitted by the video player.

**Event Types:**
- `initialized` - Player is initialized and ready
- `playing` - Video started playing
- `paused` - Video paused
- `bufferingStart` - Buffering started
- `bufferingEnd` - Buffering ended
- `completed` - Video playback completed
- `seekComplete` - Seek operation completed
- `positionChanged(Duration)` - Position updated
- `error(String)` - An error occurred

## Color Theme

Reel Video Player uses a stunning color scheme:

- **Primary Black**: `#000000` - Main background and base color
- **Primary Orange**: `#FF6B35` - Accent color for buttons, progress bars, and highlights
- **Primary White**: `#FFFFFF` - Text and icon color

The theme is applied throughout the player:
- Play/pause buttons use orange background
- Progress bar uses orange for active track
- Controls overlay uses black with transparency
- Error messages use orange for emphasis
- All text uses white for contrast

## Thumbnail Support

### Features:
- **Optional Thumbnail**: Provide a thumbnail URL to show before video starts
- **Shimmer Loading**: Beautiful shimmer animation while thumbnail loads
- **Auto-hide**: Thumbnail automatically disappears when video playback starts
- **Cached Loading**: Uses cached network images for fast loading
- **Error Handling**: Shows fallback icon if thumbnail fails to load

### Usage:
```dart
final controller = HybridVideoPlayerController(
  dataSource: 'https://example.com/video.mp4', // Required
  thumbnailUrl: 'https://example.com/thumbnail.jpg', // Optional
);
```

**Note**: Video URL (`dataSource`) is **required** and cannot be empty. Thumbnail URL is completely optional.

## Supported Video Formats

### Android (ExoPlayer)
- MP4, WebM, MKV, AVI, FLV, and more
- HLS, DASH, SmoothStreaming
- HTTP, HTTPS, file://, content:// URIs

### iOS (AVPlayer)
- MP4, MOV, M4V
- HLS, HTTP Live Streaming
- HTTP, HTTPS, file:// URIs

## Performance

Reel Video Player is optimized for fast and smooth performance:

- **Cached Thumbnails**: Uses `cached_network_image` for efficient thumbnail loading
- **Efficient State Management**: Optimized state updates for smooth UI
- **Native Performance**: Leverages native ExoPlayer (Android) and AVPlayer (iOS)
- **Smooth Animations**: Hardware-accelerated transitions and animations
- **Memory Efficient**: Proper resource cleanup and disposal

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Author

sheesX - [GitHub](https://github.com/sheesX)

## Support

If you encounter any issues or have questions, please file an issue on the [GitHub repository](https://github.com/sheesX/hybrid_video_player/issues).
