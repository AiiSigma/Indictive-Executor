// biometric_lock_page.dart — GLASS THEME
// Logika 100% dipertahankan: biometric auth, fallback, animasi ring,
// scan line, success/fail state, navigasi ke VideoSplashPage.
// Perubahan:
//   • Font diseragamkan: Orbitron (heading) + ShareTechMono (body/mono)
//   • Fingerprint ring DIPERKECIL (130x130) & DIPINDAH KE BAWAH
//   • Tombol "SENTUH SENSOR" DIHAPUS, diganti teks status kecil di bawah ring
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import 'video_splash_page.dart';
import 'glass_theme.dart';

const String _kBioBg = 'assets/images/bg_glass.jpg';

class BiometricLockPage extends StatefulWidget {
  const BiometricLockPage({super.key});

  @override
  State<BiometricLockPage> createState() => _BiometricLockPageState();
}

class _BiometricLockPageState extends State<BiometricLockPage>
    with TickerProviderStateMixin {
  final LocalAuthentication _auth = LocalAuthentication();

  bool _isVerified = false;
  bool _isScanning = false;

  late AnimationController _ringRotateCtrl;
  late AnimationController _ringPulseCtrl;
  late AnimationController _glowCtrl;
  late AnimationController _successCtrl;
  late AnimationController _scanLineCtrl;

  late Animation<double> _glowAnim;
  late Animation<double> _successScale;
  late Animation<double> _successOpacity;
  late Animation<double> _scanLineAnim;

  Color _ringColor = GlassPalette.cyan;
  Color _glowColor = GlassPalette.cyan;
  String _statusText = 'SENTUH SENSOR / SANDI HP';
  bool _showSuccessIcon = false;

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  void _initAnimations() {
    _ringRotateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    _ringPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _glowAnim = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut),
    );

    _successCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _successScale = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _successCtrl, curve: Curves.elasticOut),
    );
    _successOpacity =
        CurvedAnimation(parent: _successCtrl, curve: Curves.easeOut);

    _scanLineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _scanLineAnim = Tween<double>(begin: -1.0, end: 1.0).animate(
      CurvedAnimation(parent: _scanLineCtrl, curve: Curves.easeInOut),
    );
  }

  Future<void> _authenticate() async {
    if (_isScanning || _isVerified) return;

    setState(() {
      _isScanning = true;
      _statusText = 'Verifying...';
    });

    _scanLineCtrl.repeat(reverse: false);
    _scanLineCtrl.reset();
    _scanLineCtrl.forward();

    try {
      final bool canAuth =
          await _auth.canCheckBiometrics || await _auth.isDeviceSupported();

      bool authenticated = false;

      if (canAuth) {
        authenticated = await _auth.authenticate(
          localizedReason: 'Sentuh sensor untuk masuk ke SYAHID Project',
          options: const AuthenticationOptions(
            biometricOnly: false,
            stickyAuth: true,
          ),
        );
      } else {
        await Future.delayed(const Duration(milliseconds: 1500));
        authenticated = true;
      }

      if (!mounted) return;

      if (authenticated) {
        _onVerifySuccess();
      } else {
        _onVerifyFailed();
      }
    } catch (e) {
      await Future.delayed(const Duration(milliseconds: 1500));
      if (mounted) _onVerifySuccess();
    }
  }

  void _onVerifySuccess() {
    setState(() {
      _isVerified = true;
      _isScanning = false;
      _showSuccessIcon = true;
      _ringColor = GlassPalette.green;
      _glowColor = GlassPalette.green;
      _statusText = 'VERIFIKASI BERHASIL';
    });

    _successCtrl.forward();

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const VideoSplashPage(),
          transitionDuration: const Duration(milliseconds: 500),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(
            opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
            child: child,
          ),
        ),
      );
    });
  }

  void _onVerifyFailed() {
    setState(() {
      _isScanning = false;
      _ringColor = GlassPalette.red;
      _glowColor = GlassPalette.red;
      _statusText = 'VERIFIKASI GAGAL';
    });

    Future.delayed(const Duration(milliseconds: 1000), () {
      if (!mounted) return;
      setState(() {
        _ringColor = GlassPalette.cyan;
        _glowColor = GlassPalette.cyan;
        _statusText = 'SENTUH SENSOR / SANDI HP';
      });
    });
  }

  @override
  void dispose() {
    _ringRotateCtrl.dispose();
    _ringPulseCtrl.dispose();
    _glowCtrl.dispose();
    _successCtrl.dispose();
    _scanLineCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GlassPalette.bg,
      body: GlassBg(
        bgAsset: _kBioBg,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _DotGridPainter()),
            ),
            SafeArea(
              child: Column(
                children: [
                  const Spacer(flex: 2),

                  // APP NAME
                  _buildAppName(),

                  const SizedBox(height: 18),

                  _buildEditionBadge(),

                  const Spacer(flex: 1),

                  // FINGERPRINT RING KECIL
                  GestureDetector(
                    onTap: _authenticate,
                    child: _buildRingWidget(),
                  ),

                  const SizedBox(height: 14),

                  // STATUS TEXT KECIL DI BAWAH RING
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      _statusText,
                      key: ValueKey(_statusText),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _ringColor,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                        fontFamily: 'ShareTechMono',
                      ),
                    ),
                  ),

                  const Spacer(flex: 3),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRingWidget() {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _ringRotateCtrl,
        _ringPulseCtrl,
        _glowCtrl,
        _successCtrl,
        _scanLineCtrl,
      ]),
      builder: (_, __) {
        return SizedBox(
          width: 130,
          height: 130,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Outer glow
              Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _glowColor.withOpacity(_glowAnim.value * 0.35),
                      blurRadius: 30,
                      spreadRadius: 4,
                    ),
                  ],
                ),
              ),

              // Outer rotating arc
              Transform.rotate(
                angle: _ringRotateCtrl.value * math.pi * 2,
                child: CustomPaint(
                  size: const Size(125, 125),
                  painter: _ArcRingPainter(
                    color: _ringColor.withOpacity(0.7),
                    strokeWidth: 1.5,
                    gaps: 4,
                  ),
                ),
              ),

              // Middle static ring
              Container(
                width: 105,
                height: 105,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _ringColor.withOpacity(0.3),
                    width: 1.0,
                  ),
                ),
              ),

              // Counter-rotating inner arc
              Transform.rotate(
                angle: -_ringRotateCtrl.value * math.pi * 2 * 0.7,
                child: CustomPaint(
                  size: const Size(95, 95),
                  painter: _ArcRingPainter(
                    color: _ringColor.withOpacity(0.5),
                    strokeWidth: 1.2,
                    gaps: 6,
                  ),
                ),
              ),

              // Core circle
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withOpacity(0.45),
                  border: Border.all(
                    color: _ringColor.withOpacity(_glowAnim.value * 0.8),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _glowColor.withOpacity(_glowAnim.value * 0.4),
                      blurRadius: 16,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (!_showSuccessIcon)
                        Icon(
                          Icons.fingerprint,
                          size: 40,
                          color: Colors.white.withOpacity(0.85),
                        )
                      else
                        ScaleTransition(
                          scale: _successScale,
                          child: FadeTransition(
                            opacity: _successOpacity,
                            child: Icon(
                              Icons.verified_user_rounded,
                              size: 38,
                              color: _ringColor,
                            ),
                          ),
                        ),

                      if (_isScanning)
                        Positioned.fill(
                          child: ClipOval(
                            child: AnimatedBuilder(
                              animation: _scanLineAnim,
                              builder: (_, __) => CustomPaint(
                                painter: _ScanLinePainter(
                                  progress: _scanLineAnim.value,
                                  color: _ringColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Corner tick marks
              ...List.generate(4, (i) {
                final angle = i * math.pi / 2;
                return Transform.rotate(
                  angle: angle,
                  child: Transform.translate(
                    offset: const Offset(0, -62),
                    child: Container(
                      width: 8,
                      height: 2,
                      decoration: BoxDecoration(
                        color: _ringColor.withOpacity(0.8),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAppName() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [GlassPalette.blue, GlassPalette.cyan],
          ).createShader(bounds),
          child: const Text(
            'SYAHID',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: 2,
              fontFamily: 'Orbitron',
            ),
          ),
        ),
        const Text(
          ' PROJECT',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: 2,
            fontFamily: 'Orbitron',
          ),
        ),
      ],
    );
  }

  Widget _buildEditionBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(
          color: GlassPalette.cyan.withOpacity(0.6),
          width: 1.0,
        ),
        borderRadius: BorderRadius.circular(20),
        color: GlassPalette.cyan.withOpacity(0.08),
        boxShadow: [
          BoxShadow(
            color: GlassPalette.cyan.withOpacity(0.2),
            blurRadius: 12,
          ),
        ],
      ),
      child: const Text(
        'V4',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: GlassPalette.cyan,
          letterSpacing: 3,
          fontFamily: 'Orbitron',
        ),
      ),
    );
  }
}

// ─── Custom Painters (logika TIDAK berubah) ─────────────────────────────────
class _ArcRingPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final int gaps;

  const _ArcRingPainter({
    required this.color,
    required this.strokeWidth,
    required this.gaps,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - strokeWidth / 2;
    final total = math.pi * 2;
    const gapSize = 0.15;
    final segmentSize = (total / gaps) - gapSize;

    for (int i = 0; i < gaps; i++) {
      final startAngle = (total / gaps) * i;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        segmentSize,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ArcRingPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

class _ScanLinePainter extends CustomPainter {
  final double progress;
  final Color color;

  const _ScanLinePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * ((progress + 1) / 2);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.transparent,
          color.withOpacity(0.6),
          color.withOpacity(0.9),
          color.withOpacity(0.6),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, y - 2, size.width, 4))
      ..strokeWidth = 2;

    canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);

    final glowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withOpacity(0.15),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, y, size.width, 30));
    canvas.drawRect(Rect.fromLTWH(0, y, size.width, 30), glowPaint);
  }

  @override
  bool shouldRepaint(_ScanLinePainter old) => old.progress != progress;
}

class _DotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = GlassPalette.cyan.withOpacity(0.05)
      ..strokeWidth = 1;

    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      for (double y = 0; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter old) => false;
}