// biometric_lock_page.dart — NEO-BRUTALISM (FULL)
// ✅ Logika local_auth & navigasi UTUH 100%
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import 'video_splash_page.dart';
import 'glass_theme.dart';

class _C {
  static const bg      = Color(0xFFF4F4F0);
  static const white   = Color(0xFFFFFFFF);
  static const black   = Color(0xFF000000);
  static const yellow  = Color(0xFFFFD600);
  static const green   = Color(0xFF00E676);
  static const pink    = Color(0xFFFF4081);
  static const cyan    = Color(0xFF00E5FF);
  static const red     = Color(0xFFFF1744);
}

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
  bool _isHolding = false;

  late AnimationController _holdProgressCtrl;
  late AnimationController _successCtrl;

  late Animation<double> _successScale;
  late Animation<double> _successOpacity;

  Color _ringColor = _C.cyan;
  String _statusText = 'TEKAN & TAHAN UNTUK MASUK';
  bool _showSuccessIcon = false;

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  void _initAnimations() {
    _holdProgressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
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
  }

  void _onHoldStart() {
    if (_isScanning || _isVerified) return;
    setState(() {
      _isHolding = true;
      _statusText = 'MEMINDAI...';
    });
    _holdProgressCtrl.forward(from: 0);
    _holdProgressCtrl.addStatusListener(_onHoldStatus);
  }

  void _onHoldEnd() {
    if (!_isHolding || _isScanning || _isVerified) return;
    setState(() {
      _isHolding = false;
      _statusText = 'TEKAN & TAHAN UNTUK MASUK';
      _ringColor = _C.cyan;
    });
    _holdProgressCtrl.stop();
    _holdProgressCtrl.reset();
    _holdProgressCtrl.removeStatusListener(_onHoldStatus);
  }

  void _onHoldStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _holdProgressCtrl.removeStatusListener(_onHoldStatus);
      _authenticate();
    }
  }

  Future<void> _authenticate() async {
    if (_isScanning || _isVerified) return;

    setState(() {
      _isScanning = true;
      _statusText = 'VERIFIKASI...';
    });

    try {
      final bool canAuth =
          await _auth.canCheckBiometrics || await _auth.isDeviceSupported();

      bool authenticated = false;

      if (canAuth) {
        authenticated = await _auth.authenticate(
          localizedReason: 'Sentuh sensor untuk masuk ke Syahid Project',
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
      _isHolding = false;
      _showSuccessIcon = true;
      _ringColor = _C.green;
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
      _isHolding = false;
      _ringColor = _C.red;
      _statusText = 'VERIFIKASI GAGAL';
    });

    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() {
        _ringColor = _C.cyan;
        _statusText = 'TEKAN & TAHAN UNTUK MASUK';
      });
    });
  }

  @override
  void dispose() {
    _holdProgressCtrl.dispose();
    _successCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: _C.yellow,
                    border: Border.all(color: _C.black, width: 4),
                    boxShadow: const [
                      BoxShadow(color: _C.black, offset: Offset(4, 4)),
                    ],
                  ),
                  child: const Text(
                    'SYAHID',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: _C.black,
                      letterSpacing: 2,
                      fontFamily: 'Orbitron',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  ' PROJECT',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: _C.black,
                    letterSpacing: 2,
                    fontFamily: 'Orbitron',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: _C.pink,
                border: Border.all(color: _C.black, width: 3),
                boxShadow: const [
                  BoxShadow(color: _C.black, offset: Offset(4, 4)),
                ],
              ),
              child: const Text(
                'V5 SECURE LOCK',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: _C.white,
                  letterSpacing: 2,
                  fontFamily: 'Orbitron',
                ),
              ),
            ),
            const Spacer(flex: 3),
            GestureDetector(
              onLongPressStart: (_) => _onHoldStart(),
              onLongPressEnd: (_) => _onHoldEnd(),
              onLongPressCancel: () => _onHoldEnd(),
              child: _buildRingWidget(),
            ),
            const SizedBox(height: 24),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Container(
                key: ValueKey(_statusText),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: _C.white,
                  border: Border.all(color: _C.black, width: 3),
                  boxShadow: [
                    BoxShadow(color: _ringColor, offset: const Offset(3, 3)),
                  ],
                ),
                child: Text(
                  _statusText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _C.black,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    fontFamily: 'Orbitron',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildRingWidget() {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _holdProgressCtrl,
        _successCtrl,
      ]),
      builder: (_, __) {
        return SizedBox(
          width: 110,
          height: 110,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 110,
                height: 110,
                child: CircularProgressIndicator(
                  value: _holdProgressCtrl.value,
                  strokeWidth: 8,
                  backgroundColor: Colors.black12,
                  valueColor: AlwaysStoppedAnimation<Color>(_ringColor),
                ),
              ),
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _C.white,
                  border: Border.all(color: _C.black, width: 4),
                  boxShadow: const [
                    BoxShadow(color: _C.black, offset: Offset(3, 3)),
                  ],
                ),
                child: Center(
                  child: !_showSuccessIcon
                      ? Icon(
                          Icons.fingerprint,
                          size: 44,
                          color: _ringColor,
                        )
                      : ScaleTransition(
                          scale: _successScale,
                          child: FadeTransition(
                            opacity: _successOpacity,
                            child: Icon(
                              Icons.verified_user_rounded,
                              size: 40,
                              color: _ringColor,
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}