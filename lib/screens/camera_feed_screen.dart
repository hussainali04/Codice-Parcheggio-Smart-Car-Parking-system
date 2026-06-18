import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'dart:async';

class CameraFeedScreen extends StatefulWidget {
  const CameraFeedScreen({super.key});

  @override
  State<CameraFeedScreen> createState() => _CameraFeedScreenState();
}

class _CameraFeedScreenState extends State<CameraFeedScreen> {
  VideoPlayerController? _controller;
  bool _isLoading = true;
  String? _error;
  int _retryCount = 0;
  static const int _maxRetries = 3;
  static const String _videoPath = 'assets/videos/VID-20251230-WA0066.mp4';
  bool _isDisposed = false;
  Timer? _blinkTimer;
  bool _liveIndicatorVisible = true;

  @override
  void initState() {
    super.initState();
    // Blink LIVE indicator
    _blinkTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _liveIndicatorVisible = !_liveIndicatorVisible;
        });
      }
    });
    // Delay initialization slightly to ensure widget is fully mounted
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_isDisposed) {
        _initializeVideo();
      }
    });
  }

  Future<void> _initializeVideo() async {
    if (_isDisposed || !mounted) return;

    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Dispose previous controller if exists
      if (_controller != null) {
        try {
          await _controller!.dispose();
        } catch (e) {
          print('Warning: Error disposing previous controller: $e');
        }
        _controller = null;
      }

      // Load video from assets
      _controller = VideoPlayerController.asset(_videoPath);
      
      // Initialize with timeout
      await _controller!.initialize().timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw TimeoutException('Video initialization timeout');
        },
      ).catchError((error) {
        print('❌ Video initialization error: $error');
        throw error;
      });

      if (_isDisposed || !mounted) {
        await _controller?.dispose();
        return;
      }

      // Set up listener for errors
      _controller!.addListener(_videoListener);

      // Set looping (like a live stream)
      _controller!.setLooping(true);

      // Start playing
      await _controller!.play().catchError((error) {
        print('❌ Error playing video: $error');
        if (mounted && !_isDisposed) {
          setState(() {
            _error = 'Error playing video: $error';
            _isLoading = false;
          });
        }
      });

      if (mounted && !_isDisposed) {
        setState(() {
          _isLoading = false;
          _retryCount = 0;
        });
      }
    } catch (e) {
      print('❌ Video initialization error: $e');
      
      if (_isDisposed || !mounted) return;
      
      // Dispose controller on error
      try {
        await _controller?.dispose();
        _controller = null;
      } catch (disposeError) {
        print('Error disposing controller: $disposeError');
      }
      
      if (_retryCount < _maxRetries) {
        // Retry with exponential backoff
        _retryCount++;
        final delay = Duration(seconds: _retryCount * 2);
        if (mounted && !_isDisposed) {
          setState(() {
            _error = 'Retrying... (${_retryCount}/$_maxRetries)';
          });
        }
        
        await Future.delayed(delay);
        if (mounted && !_isDisposed) {
          _initializeVideo();
        }
      } else {
        if (mounted && !_isDisposed) {
          setState(() {
            _error = 'Failed to load video: $e\n\nTroubleshooting:\n'
                '• Ensure video is at: assets/videos/VID-20251230-WA0066.mp4\n'
                '• Verify video format is supported (MP4)\n'
                '• Check pubspec.yaml includes assets/videos/\n'
                '• Run: flutter pub get\n'
                '• Try restarting the app';
            _isLoading = false;
          });
        }
      }
    }
  }

  void _videoListener() {
    if (_isDisposed || !mounted || _controller == null) return;
    
    try {
      // Handle video completion (backup for looping)
      if (_controller!.value.position >= _controller!.value.duration &&
          !_controller!.value.isLooping) {
        _controller!.seekTo(Duration.zero);
        _controller!.play();
      }

      // Handle errors
      if (_controller!.value.hasError) {
        print('❌ Video player error: ${_controller!.value.errorDescription}');
        if (mounted && !_isDisposed) {
          setState(() {
            _error = 'Video playback error: ${_controller!.value.errorDescription}';
          });
        }
      }
    } catch (e) {
      print('Error in video listener: $e');
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _blinkTimer?.cancel();
    try {
      _controller?.removeListener(_videoListener);
    } catch (e) {
      print('Error removing listener: $e');
    }
    try {
      _controller?.dispose();
    } catch (e) {
      print('Error disposing controller: $e');
    }
    _controller = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Camera Feed',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: const Color(0xFFFFA500),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _retryCount = 0;
              _initializeVideo();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'Initializing camera feed...',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          : _error != null && _retryCount >= _maxRetries
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _error!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () {
                            _retryCount = 0;
                            _initializeVideo();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFA500),
                          ),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : _controller != null && _controller!.value.isInitialized
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Live Stream Container
                          Card(
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Stack(
                                children: [
                                  // Video player
                                  AspectRatio(
                                    aspectRatio: _controller!.value.aspectRatio > 0
                                        ? _controller!.value.aspectRatio
                                        : 16 / 9,
                                    child: VideoPlayer(_controller!),
                                  ),
                                  // Live indicator overlay (top left)
                                  Positioned(
                                    top: 12,
                                    left: 12,
                                    child: AnimatedOpacity(
                                      opacity: _liveIndicatorVisible ? 1.0 : 0.3,
                                      duration: const Duration(milliseconds: 500),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.red,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 6,
                                              height: 6,
                                              decoration: const BoxDecoration(
                                                color: Colors.white,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            const Text(
                                              'LIVE',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  // Camera icon overlay (bottom left)
                                  Positioned(
                                    bottom: 12,
                                    left: 12,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withOpacity(0.6),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Icon(
                                        Icons.videocam,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                  // Loading overlay (if buffering)
                                  if (_controller!.value.isBuffering)
                                    Container(
                                      color: Colors.black54,
                                      child: const Center(
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : const Center(
                      child: Text('No video available'),
                    ),
    );
  }

}
