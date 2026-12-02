import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'home_page.dart';

class WaLauncherPage extends StatefulWidget {
  final String username;
  final String password;
  final String sessionKey;
  final List<Map<String, dynamic>> listBug;
  final String role;
  final String expiredDate;
  final VoidCallback? onBack;

  const WaLauncherPage({
    super.key,
    required this.username,
    required this.password,
    required this.sessionKey,
    required this.listBug,
    required this.role,
    required this.expiredDate,
    this.onBack,
  });

  @override
  State<WaLauncherPage> createState() => _WaLauncherPageState();
}

class _WaLauncherPageState extends State<WaLauncherPage>
    with TickerProviderStateMixin {
  late AnimationController _orbitCtrl;
  late AnimationController _pulseCtrl;
  late AnimationController _glowCtrl;
  late AnimationController _entranceCtrl;
  late AnimationController _tapCtrl;

  late Animation<double> _entrance;
  late Animation<double> _pulse;
  late Animation<double> _glow;

  int? _tappedIndex;

  static const _bgColor    = Color(0xFF000000);
  static const _surfaceColor= Color(0xFF0A0F1C);
  static const _borderColor = Color(0xFF1E293B);
  static const _silver      = Color(0xFFCBD5E1);
  static const _silverDim   = Color(0xFF64748B);
  static const _textColor   = Color(0xFFE2EDF9);

  // BUG NO = merah, BUG GRUP = biru
  static const _redColor  = Color(0xFFEF4444);
  static const _blueColor = Color(0xFF3B82F6);

  @override
  void initState() {
    super.initState();

    // Orbit lebih lambat — dari 9s jadi 22s
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 22),
    )..repeat();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);

    _tapCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    );

    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _entrance = CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOutBack);
    _pulse    = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    _glow     = Tween<double>(begin: 0.25, end: 0.85).animate(
      CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut),
    );

    _entranceCtrl.forward();
  }

  @override
  void dispose() {
    _orbitCtrl.dispose();
    _pulseCtrl.dispose();
    _glowCtrl.dispose();
    _tapCtrl.dispose();
    _entranceCtrl.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.pop(context);
    }
  }

  void _launch(int index, String mode) async {
    setState(() => _tappedIndex = index);
    await Future.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, anim, __) => HomePage(
          username: widget.username,
          password: widget.password,
          sessionKey: widget.sessionKey,
          listBug: widget.listBug,
          role: widget.role,
          expiredDate: widget.expiredDate,
          initialBugMode: mode,
        ),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: anim,
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size         = MediaQuery.of(context).size;
    final orbitRadius  = size.width * 0.33;

    return Scaffold(
      backgroundColor: _bgColor,
      body: Stack(
        children: [
          // ── BACKGROUND GRID ─────────────────────────────
          Positioned.fill(child: CustomPaint(painter: _GridPainter())),

          // ── AMBIENT RADIAL GLOW ─────────────────────────
          Center(
            child: AnimatedBuilder(
              animation: _glow,
              builder: (_, __) => Container(
                width: size.width * 0.9,
                height: size.width * 0.9,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _redColor.withOpacity(_glow.value * 0.06),
                      _blueColor.withOpacity(_glow.value * 0.04),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // ── MAIN CONTENT ────────────────────────────────
          SafeArea(
            child: FadeTransition(
              opacity: _entrance,
              child: Column(
                children: [

                  // ── TOP BAR ─────────────────────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: _handleBack,
                          child: Container(
                            width: 40, height: 40,
                            decoration: BoxDecoration(
                              color: _surfaceColor,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _borderColor.withOpacity(0.8)),
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: _silver,
                              size: 16,
                            ),
                          ),
                        ),
                        const Expanded(
                          child: Center(
                            child: Text(
                              'SELECT ATTACK MODE',
                              style: TextStyle(
                                color: _textColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 40),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // ── ORBIT SYSTEM ─────────────────────────
                  AnimatedBuilder(
                    animation: Listenable.merge([_orbitCtrl, _pulse, _glow]),
                    builder: (_, __) {
                      final angle = _orbitCtrl.value * 2 * math.pi;
                      return SizedBox(
                        width: size.width,
                        height: size.width,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [

                            // Outer glow ring
                            Container(
                              width: orbitRadius * 2 + 50,
                              height: orbitRadius * 2 + 50,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _silver.withOpacity(0.03),
                                  width: 24,
                                ),
                              ),
                            ),

                            // Main orbit ring
                            Container(
                              width: orbitRadius * 2,
                              height: orbitRadius * 2,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _silver.withOpacity(0.10),
                                  width: 1,
                                ),
                              ),
                            ),

                            // Dashed tick marks on orbit
                            ..._buildOrbitTicks(orbitRadius),

                            // Center logo — Apocalypse image
                            Transform.scale(
                              scale: _pulse.value,
                              child: _buildCenterLogo(),
                            ),

                            // BUG NO (index 0)
                            Transform.translate(
                              offset: Offset(
                                orbitRadius * math.cos(angle),
                                orbitRadius * math.sin(angle),
                              ),
                              child: GestureDetector(
                                onTap: () => _launch(0, 'number'),
                                child: _buildCard(
                                  index: 0,
                                  icon: Icons.phone_android_rounded,
                                  label: 'BUG NO',
                                  sublabel: 'Number Attack',
                                  color: _redColor,
                                ),
                              ),
                            ),

                            // BUG GRUP (index 1) — posisi berlawanan
                            Transform.translate(
                              offset: Offset(
                                orbitRadius * math.cos(angle + math.pi),
                                orbitRadius * math.sin(angle + math.pi),
                              ),
                              child: GestureDetector(
                                onTap: () => _launch(1, 'group'),
                                child: _buildCard(
                                  index: 1,
                                  icon: Icons.group_rounded,
                                  label: 'BUG GRUP',
                                  sublabel: 'Group Attack',
                                  color: _blueColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  const Spacer(),

                  // ── BOTTOM HINT ──────────────────────────
                  Padding(
                    padding: const EdgeInsets.only(bottom: 32),
                    child: AnimatedBuilder(
                      animation: _glow,
                      builder: (_, __) => Column(
                        children: [
                          // Dot indicator blink
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 4, height: 4,
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                decoration: BoxDecoration(
                                  color: _redColor.withOpacity(0.4 + _glow.value * 0.4),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Container(
                                width: 4, height: 4,
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                decoration: BoxDecoration(
                                  color: _silver.withOpacity(0.2 + _glow.value * 0.2),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Container(
                                width: 4, height: 4,
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                decoration: BoxDecoration(
                                  color: _blueColor.withOpacity(0.4 + _glow.value * 0.4),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'TAP TO LAUNCH',
                            style: TextStyle(
                              color: _silverDim.withOpacity(0.35 + _glow.value * 0.2),
                              fontSize: 9,
                              letterSpacing: 3,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── CENTER LOGO — Apocalypse image, tidak di-crop ─────────────────────
  Widget _buildCenterLogo() {
    return AnimatedBuilder(
      animation: _glow,
      builder: (_, __) => Stack(
        alignment: Alignment.center,
        children: [
          // Glow ring background — dekoratif saja
          Container(
            width: 124,
            height: 124,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF060910),
              border: Border.all(color: _silver.withOpacity(0.15), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: _redColor.withOpacity(_glow.value * 0.22),
                  blurRadius: 32,
                  spreadRadius: 4,
                ),
                BoxShadow(
                  color: _blueColor.withOpacity(_glow.value * 0.18),
                  blurRadius: 32,
                  spreadRadius: 4,
                ),
              ],
            ),
          ),
          // Image apocalypse — full visible, tidak di-crop
          SizedBox(
            width: 114,
            height: 114,
            child: Image.asset(
              'assets/images/apocalypse.png',
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
    );
  }

  // ── ORBIT CARD ────────────────────────────────────────────────────────
  Widget _buildCard({
    required int index,
    required IconData icon,
    required String label,
    required String sublabel,
    required Color color,
  }) {
    final isTapped = _tappedIndex == index;
    return AnimatedScale(
      scale: isTapped ? 0.90 : 1.0,
      duration: const Duration(milliseconds: 150),
      child: AnimatedBuilder(
        animation: _glow,
        builder: (_, __) => Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withOpacity(isTapped ? 0.8 : 0.35),
              width: isTapped ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(_glow.value * (isTapped ? 0.6 : 0.28)),
                blurRadius: isTapped ? 28 : 18,
                spreadRadius: isTapped ? 2 : 0,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon container
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: color.withOpacity(0.25),
                    width: 0.8,
                  ),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 20,
                ),
              ),
              const SizedBox(height: 7),
              // Label
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 1),
              // Sublabel
              Text(
                sublabel,
                style: TextStyle(
                  color: _silverDim.withOpacity(0.7),
                  fontSize: 6.5,
                  letterSpacing: 0.2,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── TICK MARKS ────────────────────────────────────────────────────────
  List<Widget> _buildOrbitTicks(double orbitRadius) {
    const tickCount = 12;
    return List.generate(tickCount, (i) {
      final a = (i / tickCount) * 2 * math.pi;
      final dx = orbitRadius * math.cos(a);
      final dy = orbitRadius * math.sin(a);
      return Transform.translate(
        offset: Offset(dx, dy),
        child: Container(
          width: 3,
          height: 3,
          decoration: BoxDecoration(
            color: _silver.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
        ),
      );
    });
  }
}

// ── GRID PAINTER ──────────────────────────────────────────────────────────
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFFFFFF).withOpacity(0.022)
      ..strokeWidth = 0.5;
    const spacing = 38.0;
    for (double x = 0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter _) => false;
}
