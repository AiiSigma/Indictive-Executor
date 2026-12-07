// rat_tutorial_page.dart — NEO-BRUTALISM COLORFUL (FULL)
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'glass_theme.dart';

class _C {
  static const bg      = Color(0xFFF4F4F0);
  static const white   = Color(0xFFFFFFFF);
  static const black   = Color(0xFF000000);
  static const yellow  = Color(0xFFFFD600);
  static const cyan    = Color(0xFF00E5FF);
}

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
      backgroundColor: _C.bg,
      appBar: AppBar(
        backgroundColor: _C.white,
        elevation: 0,
        shape: const Border(
          bottom: BorderSide(color: _C.black, width: 4),
        ),
        iconTheme: const IconThemeData(color: _C.black),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _C.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'VIDEO TUTORIAL',
          style: TextStyle(
            color: _C.black,
            fontFamily: 'Orbitron',
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Container(
            decoration: BoxDecoration(
              color: _C.black,
              border: Border.all(color: _C.black, width: 4),
              boxShadow: const [
                BoxShadow(color: _C.cyan, offset: Offset(8, 8)),
              ],
            ),
            child: _videoReady && _videoController != null
                ? AspectRatio(
                    aspectRatio: 9 / 16,
                    child: VideoPlayer(_videoController!),
                  )
                : const Padding(
                    padding: EdgeInsets.all(40.0),
                    child: CircularProgressIndicator(color: _C.cyan, strokeWidth: 3),
                  ),
          ),
        ),
      ),
    );
  }
}