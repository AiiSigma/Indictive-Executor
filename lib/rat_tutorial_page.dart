import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'glass_theme.dart';
import 'rat_phising_page.dart';

class RatTutorialPage extends StatefulWidget {
  final String username, role, sessionKey;
  const RatTutorialPage({super.key, required this.username, required this.role, required this.sessionKey});

  @override
  State<RatTutorialPage> createState() => _RatTutorialPageState();
}

class _RatTutorialPageState extends State<RatTutorialPage> {
  VideoPlayerController? _videoController;
  bool _videoReady = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  void _initVideo() {
    try {
      _videoController = VideoPlayerController.asset('assets/videos/tutorial_rat.mp4')
        ..initialize().then((_) {
          if (!mounted) return;
          setState(() => _videoReady = true);
          _videoController?.setLooping(true);
          _videoController?.play();
        });
    } catch (_) {}
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GlassPalette.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('VIDEO TUTORIAL', style: TextStyle(color: Colors.white, fontFamily: 'Orbitron')),
      ),
      body: Center(
        child: _videoReady && _videoController != null
            ? AspectRatio(
                // ✅ UKURAN 9:16 (PORTRAIT)
                aspectRatio: 9 / 16,
                child: VideoPlayer(_videoController!),
              )
            : const CircularProgressIndicator(color: Colors.cyan),
      ),
    );
  }
}