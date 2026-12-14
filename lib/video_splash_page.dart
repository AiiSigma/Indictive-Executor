// video_splash_page.dart — SYAHID V5 SKETCHBOOK INTRO SPLASH
// ═══════════════════════════════════════════════════════════════════════════
// Porting 1:1 dari desain HTML "Video Splash Page — SYAHID V5 Sketchbook"
// ✅ Pemutar video intro fullscreen langsung dari aset lokal (assets/videos/intro_splash.mp4)
// ✅ Bingkai garis putus-putus sketsa di tepi layar (.sketch-frame-border)
// ✅ Tombol Mute/Unmute organik di kiri atas & tombol SKIP berstabilo pink di kanan atas
// ✅ Transisi halus ke halaman utama (LandingPage) saat video selesai atau tombol SKIP ditekan
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'landing.dart';

// ═══════════════════════════════════════════════════════════════════════════
// KONFIGURASI VIDEO ASET LOKAL
// ═══════════════════════════════════════════════════════════════════════════
const String kIntroVideoAsset = 'assets/videos/intro_splash.mp4';
const String kIntroVideoAssetFallback = 'assets/videos/intro_splash.mp4';

// ═══════════════════════════════════════════════════════════════════════════
// PALET WARNA SKETCHBOOK — persis dari :root CSS HTML
// ═══════════════════════════════════════════════════════════════════════════
class _C {
  static const paper = Color(0xFFFDFBF7); // --paper
  static const ink = Color(0xFF1E1E24); // --ink
  static const inkSoft = Color(0xFF4A4A55); // --ink-soft
  static const white = Color(0xFFFFFFFF);

  // Palet Spidol & Stabilo
  static const yellow = Color(0xFFFFE66D);
  static const green = Color(0xFF7AE582);
  static const pink = Color(0xFFFF85A1);
  static const purple = Color(0xFFB388EB);
  static const blue = Color(0xFF64DFDF);
  static const cyan = Color(0xFF80FFDB);
}

class VideoSplashPage extends StatefulWidget {
  final Widget? nextPage;
  final VoidCallback? onFinished;

  const VideoSplashPage({
    super.key,
    this.nextPage,
    this.onFinished,
  });

  @override
  State<VideoSplashPage> createState() => _VideoSplashPageState();
}

class _VideoSplashPageState extends State<VideoSplashPage>
    with SingleTickerProviderStateMixin {
  VideoPlayerController? _videoController;
  VoidCallback? _videoListener;

  bool _isMuted = true;
  bool _isVideoReady = false;
  bool _isCompleted = false;

  // Animasi masuk tombol SKIP
  late final AnimationController _skipEntranceCtrl;
  late final Animation<double> _skipOpacity;
  late final Animation<Offset> _skipSlide;

  @override
  void initState() {
    super.initState();

    _skipEntranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _skipOpacity = CurvedAnimation(
      parent: _skipEntranceCtrl,
      curve: Curves.easeOut,
    );
    _skipSlide = Tween<Offset>(
      begin: const Offset(0, -0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _skipEntranceCtrl,
        curve: Curves.easeOutBack,
      ),
    );
    _skipEntranceCtrl.forward();

    _initVideoSource();
  }

  @override
  void dispose() {
    _detachVideo();
    _skipEntranceCtrl.dispose();
    super.dispose();
  }

  void _detachVideo() {
    final ctrl = _videoController;
    final listener = _videoListener;
    if (ctrl != null && listener != null) {
      ctrl.removeListener(listener);
    }
    _videoListener = null;
    ctrl?.dispose();
    _videoController = null;
  }

  // ═════════════════════════════════════════════════════════════════════════
  // 1. INISIALISASI SUMBER VIDEO DARI ASET LOKAL
  // ═════════════════════════════════════════════════════════════════════════
  Future<void> _initVideoSource() async {
    final controller = VideoPlayerController.asset(kIntroVideoAsset);
    try {
      await controller.initialize();
      if (!mounted || _isCompleted) {
        await controller.dispose();
        return;
      }

      _detachVideo();

      await controller.setLooping(false);
      await controller.setVolume(_isMuted ? 0.0 : 1.0);
      await controller.play();

      void onVideoTick() {
        if (!mounted || _isCompleted || _videoController != controller) return;
        final val = controller.value;
        if (val.hasError) {
          controller.removeListener(onVideoTick);
          _navigateToLanding();
          return;
        }
        if (val.isInitialized &&
            val.duration > Duration.zero &&
            (val.isCompleted ||
                val.position >=
                    val.duration - const Duration(milliseconds: 120))) {
          controller.removeListener(onVideoTick);
          _navigateToLanding();
        }
      }

      _videoListener = onVideoTick;
      controller.addListener(onVideoTick);

      if (mounted) {
        setState(() {
          _videoController = controller;
          _isVideoReady = true;
        });
      }
    } catch (_) {
      try {
        await controller.dispose();
      } catch (_) {}
      if (mounted && !_isCompleted) {
        _navigateToLanding();
      }
    }
  }

  // Toggle Mute / Unmute suara video
  Future<void> _toggleVideoMute() async {
    final nextMuted = !_isMuted;
    setState(() => _isMuted = nextMuted);
    try {
      await _videoController?.setVolume(nextMuted ? 0.0 : 1.0);
    } catch (_) {}
  }

  // Navigasi ke halaman tujuan (LandingPage)
  void _navigateToLanding() {
    if (_isCompleted || !mounted) return;
    _isCompleted = true;

    try {
      _videoController?.pause();
    } catch (_) {}

    if (widget.onFinished != null) {
      widget.onFinished!();
      return;
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, __, ___) => widget.nextPage ?? const LandingPage(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // BUILD UTAMA
  // ═════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: _C.paper,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ─── LAYER 0: LATAR KERTAS SKETCHBOOK (#FDFBF7 + DOT GRID) ───
          const RepaintBoundary(
            child: CustomPaint(painter: _SketchbookPaperPainter()),
          ),

          // ─── LAYER 1: PEMUTAR VIDEO FULLSCREEN DARI ASET LOKAL ───
          if (_isVideoReady &&
              _videoController != null &&
              _videoController!.value.isInitialized)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _videoController!.value.size.width,
                height: _videoController!.value.size.height,
                child: VideoPlayer(_videoController!),
              ),
            ),

          // ─── LAYER 2: BINGKAI GARIS PUTUS-PUTUS DI TEPI LAYAR ───
          const Positioned.fill(
            child: IgnorePointer(
              child: Padding(
                padding: EdgeInsets.all(10),
                child: CustomPaint(
                  painter: _DashedSketchFramePainter(),
                ),
              ),
            ),
          ),

          // ─── TOMBOL MUTE/UNMUTE POJOK KIRI ATAS ───
          Positioned(
            top: topInset + 18,
            left: 18,
            child: _SketchMuteButton(
              isMuted: _isMuted,
              onTap: _toggleVideoMute,
            ),
          ),

          // ─── TOMBOL SKIP POJOK KANAN ATAS ───
          Positioned(
            top: topInset + 18,
            right: 18,
            child: FadeTransition(
              opacity: _skipOpacity,
              child: SlideTransition(
                position: _skipSlide,
                child: _SketchSkipButton(onTap: _navigateToLanding),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// TOMBOL MUTE / UNMUTE & TOMBOL SKIP SKETSA
// ═══════════════════════════════════════════════════════════════════════════
class _SketchMuteButton extends StatelessWidget {
  final bool isMuted;
  final VoidCallback onTap;

  const _SketchMuteButton({
    required this.isMuted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: ShapeDecoration(
          color: isMuted ? _C.white : _C.yellow,
          shape: const _WobblyMuteBorder(borderWidth: 2.2),
          shadows: const [
            BoxShadow(
              color: _C.ink,
              offset: Offset(2, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Icon(
          isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          color: _C.ink,
          size: 20,
        ),
      ),
    );
  }
}

class _SketchSkipButton extends StatelessWidget {
  final VoidCallback onTap;

  const _SketchSkipButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: const ShapeDecoration(
          color: _C.pink,
          shape: _SketchPillBorder(borderWidth: 2.2),
          shadows: [
            BoxShadow(
              color: _C.ink,
              offset: Offset(2.5, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'SKIP',
              style: TextStyle(
                fontFamily: 'PermanentMarker',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _C.ink,
                letterSpacing: 1.0,
              ),
            ),
            SizedBox(width: 4),
            Icon(
              Icons.arrow_forward_rounded,
              size: 16,
              color: _C.ink,
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// MODEL & PAINTERS (LATAR KERTAS & BINGKAI PUTUS-PUTUS)
// ═══════════════════════════════════════════════════════════════════════════
class _SketchDoodle {
  double x;
  double y;
  double vy;
  double rot;
  double vrot;
  double size;
  int shape;
  Color color;

  _SketchDoodle({
    required this.x,
    required this.y,
    required this.vy,
    required this.rot,
    required this.vrot,
    required this.size,
    required this.shape,
    required this.color,
  });
}

class _SketchbookPaperPainter extends CustomPainter {
  const _SketchbookPaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x241E1E24)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    const step = 20.0;
    final points = <Offset>[];
    for (double x = 16; x < size.width; x += step) {
      for (double y = 16; y < size.height; y += step) {
        points.add(Offset(x, y));
      }
    }
    canvas.drawPoints(ui.PointMode.points, points, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DashedSketchFramePainter extends CustomPainter {
  const _DashedSketchFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndCorners(
      rect,
      topLeft: const Radius.circular(22),
      topRight: const Radius.circular(16),
      bottomRight: const Radius.circular(24),
      bottomLeft: const Radius.circular(18),
    );
    final path = Path()..addRRect(rrect);

    final borderPaint = Paint()
      ..color = const Color(0x401E1E24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    for (final metric in path.computeMetrics()) {
      double dist = 0;
      const dash = 8.0;
      const gap = 5.0;
      bool draw = true;
      while (dist < metric.length) {
        final next = dist + (draw ? dash : gap);
        if (draw) {
          canvas.drawPath(
            metric.extractPath(dist, next.clamp(0, metric.length)),
            borderPaint,
          );
        }
        dist = next;
        draw = !draw;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FallbackSketchCanvasPainter extends CustomPainter {
  final List<_SketchDoodle> doodles;
  final double tick;

  const _FallbackSketchCanvasPainter({
    required this.doodles,
    required this.tick,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final strokePaint = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round;

    // 1. Floating doodle shapes
    for (final d in doodles) {
      d.y += d.vy;
      d.rot += d.vrot;
      if (d.y < -30) d.y = h + 30;

      canvas.save();
      canvas.translate(d.x, d.y);
      canvas.rotate(d.rot);

      final fillPaint = Paint()
        ..color = d.color
        ..style = PaintingStyle.fill;

      if (d.shape == 0) {
        canvas.drawCircle(Offset.zero, d.size * 0.6, fillPaint);
        canvas.drawCircle(Offset.zero, d.size * 0.6, strokePaint);
      } else if (d.shape == 1) {
        final rect = Rect.fromCenter(
          center: Offset.zero,
          width: d.size,
          height: d.size,
        );
        canvas.drawRect(rect, fillPaint);
        canvas.drawRect(rect, strokePaint);
      } else {
        final tri = Path()
          ..moveTo(0, -d.size * 0.7)
          ..lineTo(d.size * 0.65, d.size * 0.5)
          ..lineTo(-d.size * 0.65, d.size * 0.5)
          ..close();
        canvas.drawPath(tri, fillPaint);
        canvas.drawPath(tri, strokePaint);
      }
      canvas.restore();
    }

    // 2. Kartu Stiker Tengah berayun (SYAHID V5 ~ Hand-Drawn Sketchbook ~)
    final cx = w / 2;
    final cy = h * 0.48;
    final wobble = math.sin(tick * 1.4) * 0.025;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(wobble);

    // Bayangan hard-shadow ink
    canvas.drawRect(
      const Rect.fromLTWH(-114, -46, 236, 98),
      Paint()..color = _C.ink,
    );

    // Kotak stiker kuning
    const stickerRect = Rect.fromLTWH(-118, -50, 236, 98);
    canvas.drawRect(stickerRect, Paint()..color = _C.yellow);
    canvas.drawRect(
      stickerRect,
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    // Judul "SYAHID V5"
    final titlePainter = TextPainter(
      text: const TextSpan(
        text: 'SYAHID V5',
        style: TextStyle(
          fontFamily: 'PermanentMarker',
          fontSize: 26,
          color: _C.ink,
          letterSpacing: 0.6,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    titlePainter.paint(
      canvas,
      Offset(-titlePainter.width / 2, -26),
    );

    // Subjudul "~ Hand-Drawn Sketchbook ~"
    final subPainter = TextPainter(
      text: const TextSpan(
        text: '~ Hand-Drawn Sketchbook ~',
        style: TextStyle(
          fontFamily: 'GochiHand',
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: _C.inkSoft,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    subPainter.paint(
      canvas,
      Offset(-subPainter.width / 2, 10),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FallbackSketchCanvasPainter old) => true;
}

// ═══════════════════════════════════════════════════════════════════════════
// ORGANIC BORDERS (MUTE BUTTON & SKIP PILL)
// ═══════════════════════════════════════════════════════════════════════════
class _WobblyMuteBorder extends OutlinedBorder {
  final double borderWidth;
  const _WobblyMuteBorder({required this.borderWidth});

  Path _path(Rect rect) {
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final rx = rect.width / 2;
    final ry = rect.height / 2;
    const c = 0.551915;

    final top = Offset(cx, cy - ry * 0.97);
    final right = Offset(cx + rx * 1.02, cy);
    final bottom = Offset(cx, cy + ry * 0.98);
    final left = Offset(cx - rx * 1.01, cy);

    return Path()
      ..moveTo(top.dx, top.dy)
      ..cubicTo(
        top.dx + rx * c,
        top.dy,
        right.dx,
        right.dy - ry * c,
        right.dx,
        right.dy,
      )
      ..cubicTo(
        right.dx,
        right.dy + ry * c,
        bottom.dx + rx * c,
        bottom.dy,
        bottom.dx,
        bottom.dy,
      )
      ..cubicTo(
        bottom.dx - rx * c,
        bottom.dy,
        left.dx,
        left.dy + ry * c,
        left.dx,
        left.dy,
      )
      ..cubicTo(
        left.dx,
        left.dy - ry * c,
        top.dx - rx * c,
        top.dy,
        top.dx,
        top.dy,
      )
      ..close();
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _path(rect),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _WobblyMuteBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _WobblyMuteBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _SketchPillBorder extends OutlinedBorder {
  final double borderWidth;
  const _SketchPillBorder({required this.borderWidth});

  Path _path(Rect rect) {
    final r = math.min(rect.height * 0.48, rect.width * 0.45);
    return Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          rect,
          topLeft: Radius.elliptical(r * 1.05, r * 0.92),
          topRight: Radius.elliptical(r * 0.85, r * 1.04),
          bottomRight: Radius.elliptical(r * 1.05, r * 0.88),
          bottomLeft: Radius.elliptical(r * 0.88, r * 1.02),
        ),
      );
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _path(rect),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _SketchPillBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _SketchPillBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}