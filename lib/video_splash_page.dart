import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'landing.dart';

class VideoSplashPage extends StatefulWidget {
  const VideoSplashPage({super.key});

  @override
  State<VideoSplashPage> createState() => _VideoSplashPageState();
}

class _VideoSplashPageState extends State<VideoSplashPage>
    with TickerProviderStateMixin {
  late VideoPlayerController _videoController;

  double _loadProgress = 0.0;
  int _progressPercent = 0;
  bool _isVideoReady = false;
  bool _isCompleted = false;
  Timer? _progressTimer;

  final List<String> _loadingMessages = [
    'Initializing system...',
    'Loading core modules...',
    'Syncing user data...',
    'Loading user session...',
    'Configuring interface...',
    'Connecting to server...',
    'Applying configurations...',
    'Optimizing performance...',
    'Finalizing setup...',
    'System ready.',
  ];
  String _currentMessage = 'Initializing system...';

  late AnimationController _skipFadeCtrl;
  late Animation<double> _skipFade;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _initAnimations();
    _initVideo();
    _startProgressTimer();
  }

  void _initAnimations() {
    _skipFadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _skipFade = CurvedAnimation(parent: _skipFadeCtrl, curve: Curves.easeOut);

    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) _skipFadeCtrl.forward();
    });
  }

  void _initVideo() {
    _videoController =
        VideoPlayerController.asset('assets/videos/intro_splash.mp4')
          ..initialize().then((_) {
            if (mounted) {
              setState(() => _isVideoReady = true);
              _videoController.setLooping(false);
              _videoController.setVolume(1.0);
              _videoController.play();

              _videoController.addListener(() {
                if (_videoController.value.isCompleted && !_isCompleted) {
                  _navigateToLanding();
                }
              });
            }
          }).catchError((e) {
            debugPrint('Video error: $e');
          });
  }

  void _startProgressTimer() {
    const interval = Duration(milliseconds: 280);
    int ticks = 0;
    const totalTicks = 100;

    _progressTimer = Timer.periodic(interval, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      ticks++;
      final newPercent = (ticks * 100 ~/ totalTicks).clamp(0, 100);

      setState(() {
        _loadProgress = (ticks / totalTicks).clamp(0.0, 1.0);
        _progressPercent = newPercent;
        _currentMessage = _getLoadingMessage(newPercent);
      });

      if (ticks >= totalTicks) {
        timer.cancel();
        _navigateToLanding();
      }
    });
  }

  String _getLoadingMessage(int percent) {
    if (percent < 10) return _loadingMessages[0];
    if (percent < 20) return _loadingMessages[1];
    if (percent < 30) return _loadingMessages[2];
    if (percent < 40) return _loadingMessages[3];
    if (percent < 50) return _loadingMessages[4];
    if (percent < 60) return _loadingMessages[5];
    if (percent < 70) return _loadingMessages[6];
    if (percent < 80) return _loadingMessages[7];
    if (percent < 90) return _loadingMessages[8];
    return _loadingMessages[9];
  }

  void _navigateToLanding() {
    if (_isCompleted) return;
    _isCompleted = true;
    _progressTimer?.cancel();

    if (!mounted) return;

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const LandingPage(),
        transitionDuration: const Duration(milliseconds: 600),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _videoController.dispose();
    _skipFadeCtrl.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_isVideoReady)
            Positioned.fill(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _videoController.value.size.width,
                  height: _videoController.value.size.height,
                  child: VideoPlayer(_videoController),
                ),
              ),
            )
          else
            const Positioned.fill(child: ColoredBox(color: Colors.black)),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: size.height * 0.45,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Color(0xCC000000),
                    Color(0xEE000000)
                  ],
                  stops: [0.0, 0.5, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 12, right: 16),
                child: FadeTransition(
                  opacity: _skipFade,
                  child: GestureDetector(
                    onTap: _navigateToLanding,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0xFFFF0000), offset: Offset(3, 3)),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.skip_next_rounded,
                              color: Colors.white, size: 16),
                          SizedBox(width: 4),
                          Text(
                            'SKIP',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                              fontFamily: 'Orbitron',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.black,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0xFF00FFFF), offset: Offset(4, 4)),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.black,
                              border: Border.all(
                                  color: const Color(0xFF00FFFF), width: 2),
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              color: Color(0xFF00FFFF),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      'SYSTEM READY',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1,
                                        fontFamily: 'Orbitron',
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Color(0xFF00FF00),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 400),
                                  child: Text(
                                    _currentMessage,
                                    key: ValueKey(_currentMessage),
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 11,
                                      letterSpacing: 0.3,
                                      fontFamily: 'ShareTechMono',
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.zero,
                                  child: LinearProgressIndicator(
                                    value: _loadProgress,
                                    minHeight: 6,
                                    backgroundColor: Colors.white24,
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                            Color(0xFF00FFFF)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Icon(
                            Icons.wifi_tethering_rounded,
                            color: Colors.white54,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(
                          '$_progressPercent%',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                            fontFamily: 'Orbitron',
                          ),
                        ),
                        const Spacer(),
                        const Text(
                          'SYAHID PROJECT',
                          style: TextStyle(
                            color: Colors.white30,
                            fontSize: 10,
                            letterSpacing: 2,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Orbitron',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}