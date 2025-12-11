import 'package:flutter/material.dart';
import 'package:hybrid_video_player/hybrid_video_player.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late HybridVideoPlayerController _controller;

  // Theme colors
  static const Color _primaryBlack = Color(0xFF000000);
  static const Color _primaryOrange = Color(0xFFFF6B35);
  static const Color _primaryWhite = Color(0xFFFFFFFF);
  static const Color _darkGray = Color(0xFF1A1A1A);

  @override
  void initState() {
    super.initState();
    // Example video URL - replace with your own video URL
    _controller = HybridVideoPlayerController(
      dataSource: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
      // Optional thumbnail URL - you can provide a thumbnail image URL
      thumbnailUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/images/BigBuckBunny.jpg',
      autoPlay: false,
      looping: false,
      volume: 1.0,
      playbackSpeed: 1.0,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reel Video Player Example',
      theme: ThemeData(
        primaryColor: _primaryOrange,
        scaffoldBackgroundColor: _primaryBlack,
        colorScheme: ColorScheme.dark(
          primary: _primaryOrange,
          secondary: _primaryOrange,
          surface: _darkGray,
          background: _primaryBlack,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: _darkGray,
          foregroundColor: _primaryWhite,
          elevation: 0,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: _primaryOrange,
            foregroundColor: _primaryWhite,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        useMaterial3: true,
      ),
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Reel Video Player'),
          centerTitle: true,
        ),
        backgroundColor: _primaryBlack,
        body: SingleChildScrollView(
          child: Column(
            children: [
              // Video Player Widget
              AspectRatio(
                aspectRatio: 16 / 9,
                child: HybridVideoPlayerWidget(
                  controller: _controller,
                  fit: BoxFit.contain,
                  showControls: true,
                ),
              ),
              // Controls
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Play/Pause buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => _controller.play(),
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Play'),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton.icon(
                          onPressed: () => _controller.pause(),
                          icon: const Icon(Icons.pause),
                          label: const Text('Pause'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Seek buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () {
                            final currentPos = _controller.position.inSeconds;
                            final newPos = currentPos + 10;
                            _controller.seekTo(Duration(seconds: newPos));
                          },
                          icon: const Icon(Icons.forward_10),
                          label: const Text('+10s'),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            final currentPos = _controller.position.inSeconds;
                            final newPos = (currentPos - 10).clamp(0, double.infinity).toInt();
                            _controller.seekTo(Duration(seconds: newPos));
                          },
                          icon: const Icon(Icons.replay_10),
                          label: const Text('-10s'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Event stream display
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _darkGray,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: StreamBuilder<VideoPlayerEvent>(
                        stream: _controller.eventStream,
                        builder: (context, snapshot) {
                          if (snapshot.hasData) {
                            final event = snapshot.data!;
                            Color eventColor = _primaryWhite;
                            IconData eventIcon = Icons.info_outline;
                            
                            if (event.type == 'error') {
                              eventColor = _primaryOrange;
                              eventIcon = Icons.error_outline;
                            } else if (event.type == 'playing') {
                              eventColor = Colors.green;
                              eventIcon = Icons.play_circle_outline;
                            } else if (event.type == 'completed') {
                              eventColor = Colors.blue;
                              eventIcon = Icons.check_circle_outline;
                            }

                            return Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(eventIcon, color: eventColor, size: 20),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Event: ${event.type}',
                                    style: TextStyle(
                                      color: eventColor,
                                      fontSize: 14,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Video info
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _darkGray,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          _buildInfoRow('Status', _controller.isInitialized ? 'Initialized' : 'Not Initialized'),
                          const SizedBox(height: 8),
                          _buildInfoRow('Playing', _controller.isPlaying ? 'Yes' : 'No'),
                          const SizedBox(height: 8),
                          _buildInfoRow('Buffering', _controller.isBuffering ? 'Yes' : 'No'),
                          const SizedBox(height: 8),
                          _buildInfoRow('Position', _formatDuration(_controller.position)),
                          const SizedBox(height: 8),
                          _buildInfoRow('Duration', _formatDuration(_controller.duration)),
                        ],
                      ),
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

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: _primaryWhite.withOpacity(0.7),
            fontSize: 14,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: _primaryWhite,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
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
}
