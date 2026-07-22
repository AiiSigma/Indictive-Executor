import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'fa_icon_ext.dart';

// ─── COLOR PALETTE (matches Indictive Core) ─────────────────────────────
class _LpColors {
  static const Color accentRed    = Color(0xFFFF1744);
  static const Color bgDark       = Color(0xFF05060A);
  static const Color cardDark     = Color(0xFF0D1424);
  static const Color borderDark   = Color(0xFF3A1520);
  static const Color deepRed      = Color(0xFF8B0000);
  static const Color softRed      = Color(0xFFE53935);
  static const Color glowRed      = Color(0xFFFF5252);
  static const Color greenAccent  = Color(0xFF69FF9B);
}

// ─── PARTICLE DATA ──────────────────────────────────────────────────
class _Particle {
  final double top;
  final double left;
  final double size;
  final double delayMs;
  const _Particle({
    required this.top,
    required this.left,
    required this.size,
    required this.delayMs,
  });
}

List<_Particle> _generateParticles(int count) {
  int state = (42 * 9301 + 49297) % 233280;
  double rand() {
    state = (state * 9301 + 49297) % 233280;
    return state / 233280;
  }
  final List<_Particle> out = [];
  for (int i = 0; i < count; i++) {
    final topFraction = rand();
    final leftFraction = rand();
    final size = rand() * 3 + 1;
    out.add(_Particle(
      top: topFraction * 800,
      left: leftFraction * 400,
      size: size,
      delayMs: -(i * 0.3 * 3000),
    ));
  }
  return out;
}

// ─── BG-LAYER PATTERN ─────────────────────────
class _BgPatternPainter extends CustomPainter {
  static const double _tileSize = 300;

  @override
  void paint(Canvas canvas, Size size) {
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = _LpColors.accentRed.withOpacity(0.5);

    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = _LpColors.deepRed.withOpacity(0.7);

    final crossPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = _LpColors.glowRed.withOpacity(0.4);

    final cornerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = _LpColors.borderDark.withOpacity(0.9);

    final cols = (size.width / _tileSize).ceil() + 1;
    final rows = (size.height / _tileSize).ceil() + 1;

    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < cols; col++) {
        final ox = col * _tileSize;
        final oy = row * _tileSize;

        final outerPath = Path()
          ..moveTo(ox + 150, oy + 0)
          ..lineTo(ox + 300, oy + 150)
          ..lineTo(ox + 150, oy + 300)
          ..lineTo(ox + 0, oy + 150)
          ..close();
        canvas.drawPath(outerPath, outerPaint);

        final innerPath = Path()
          ..moveTo(ox + 150, oy + 60)
          ..lineTo(ox + 240, oy + 150)
          ..lineTo(ox + 150, oy + 240)
          ..lineTo(ox + 60, oy + 150)
          ..close();
        canvas.drawPath(innerPath, innerPaint);

        canvas.drawLine(Offset(ox + 150, oy + 60), Offset(ox + 150, oy + 240), crossPaint);
        canvas.drawLine(Offset(ox + 60, oy + 150), Offset(ox + 240, oy + 150), crossPaint);

        canvas.drawLine(Offset(ox + 0, oy + 0), Offset(ox + 50, oy + 50), cornerPaint);
        canvas.drawLine(Offset(ox + 300, oy + 0), Offset(ox + 250, oy + 50), cornerPaint);
        canvas.drawLine(Offset(ox + 0, oy + 300), Offset(ox + 50, oy + 250), cornerPaint);
        canvas.drawLine(Offset(ox + 300, oy + 300), Offset(ox + 250, oy + 250), cornerPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── LANDING PAGE ───────────────────────────────────────────────────
class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> with TickerProviderStateMixin {
  int _currentPage = 0;
  bool _isLoadingVisible = true;
  bool _entranceStarted = false;
  final PageController _pageController = PageController();

  late final AnimationController _shimmerCtrl;
  late final AnimationController _particleCtrl;
  late final AnimationController _pulseCtrl;
  late final AnimationController _swipeCtrl;
  late final AnimationController _entranceCtrl;

  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    _particles = _generateParticles(15);

    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _swipeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);

    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _isLoadingVisible = false);
    });
  }

  Future<void> _openUrl(String url) async {
    final Uri uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _onSignIn() {
    HapticFeedback.lightImpact();
    Navigator.pushNamed(context, "/login");
  }

  void _onCheckPricing() {
    HapticFeedback.lightImpact();
    _showPriceCatalog();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _shimmerCtrl.dispose();
    _particleCtrl.dispose();
    _pulseCtrl.dispose();
    _swipeCtrl.dispose();
    _entranceCtrl.dispose();
    super.dispose();
  }

  Animation<double> _entranceInterval(double start, double end, Curve curve) {
    return CurvedAnimation(
      parent: _entranceCtrl,
      curve: Interval(start, end, curve: curve),
    );
  }

  Animation<double> get _topRowAnim => _entranceInterval(0.0, 0.315, const Cubic(0.33, 1, 0.68, 1));
  Animation<double> get _profileCardAnim => _entranceInterval(0.09, 0.342, const Cubic(0.33, 1, 0.68, 1));
  Animation<double> get _welcomeOuterAnim => _entranceInterval(0.198, 0.522, const Cubic(0.33, 1, 0.68, 1));
  Animation<double> get _buttonsOuterAnim => _entranceInterval(0.36, 0.702, const Cubic(0.33, 1, 0.68, 1));
  Animation<double> get _buttonsInnerAnim => _entranceInterval(0.54, 0.9, const Cubic(0.68, -0.55, 0.27, 1.55));
  Animation<double> get _footerAnim => _entranceInterval(0.45, 0.765, const Cubic(0.33, 1, 0.68, 1));

  // ─── PRICE CATALOG DIALOG (Warna disesuaikan ke tema Indictive) ────────────────────────────────────────
  void _showPriceCatalog() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
        child: Container(
          decoration: BoxDecoration(
            color: _LpColors.bgDark,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _LpColors.borderDark.withOpacity(0.8)),
            boxShadow: [
              BoxShadow(
                color: _LpColors.accentRed.withOpacity(0.2),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _LpColors.cardDark,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                  border: Border(
                    bottom: BorderSide(color: _LpColors.borderDark, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _LpColors.accentRed.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.diamond_outlined, color: _LpColors.accentRed, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        "PRICING PLAN",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: const Icon(Icons.close, color: Colors.white70, size: 20),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const _PriceCard(
                        title: "MEMBER",
                        price: "15k",
                        duration: "1 Bulan",
                        icon: Icons.person_outline,
                        color: Color(0xFF90A4AE),
                        isHighlight: true,
                      ),
                      const SizedBox(height: 12),
                      const _PriceCard(
                        title: "MEMBER",
                        price: "25k",
                        duration: "Permanent",
                        icon: Icons.star_outline_rounded,
                        color: Color(0xFFCFD8DC),
                        isHighlight: true,
                      ),
                      const SizedBox(height: 12),
                      const _PriceCard(
                        title: "RESELLER",
                        price: "50k",
                        duration: "Permanent",
                        icon: Icons.storefront_outlined,
                        color: Color(0xFFFF9800),
                        isHighlight: true,
                      ),
                      const SizedBox(height: 12),
                      const _PriceCard(
                        title: "PARTNER",
                        price: "70k",
                        duration: "Permanent",
                        icon: Icons.handshake_outlined,
                        color: Color(0xFFAB47BC),
                        isHighlight: true,
                      ),
                      const SizedBox(height: 12),
                      const _PriceCard(
                        title: "OWNER",
                        price: "100k",
                        duration: "Permanent",
                        icon: Icons.workspace_premium,
                        color: Color(0xFF29B6F6),
                        isHighlight: true,
                      ),
                      const SizedBox(height: 12),
                      const _PriceCard(
                        title: "TK",
                        price: "150k",
                        duration: "Permanent",
                        icon: Icons.verified_user_outlined,
                        color: Color(0xFF66BB6A),
                        isHighlight: true,
                      ),
                      const SizedBox(height: 12),
                      const _PriceCard(
                        title: "MODERATOR",
                        price: "200k",
                        duration: "Permanent",
                        icon: Icons.gavel_outlined,
                        color: Color(0xFFFFCA28),
                        isHighlight: true,
                      ),
                      const SizedBox(height: 12),
                      const _PriceCard(
                        title: "ADMIN",
                        price: "300k",
                        duration: "Permanent",
                        icon: Icons.admin_panel_settings_outlined,
                        color: Color(0xFFEF5350),
                        isHighlight: true,
                      ),
                      const SizedBox(height: 24),
                      _ContactButton(
                        icon: FontAwesomeIcons.telegram.toIcon(),
                        label: "Chat Admin for Order",
                        url: "https://t.me/AiiSigma",
                        color: _LpColors.accentRed,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView(
            scrollDirection: Axis.vertical,
            controller: _pageController,
            onPageChanged: (p) {
              setState(() => _currentPage = p);
              if (p == 2 && !_entranceStarted) {
                _entranceStarted = true;
                _entranceCtrl.forward();
              }
            },
            children: [
              _buildWelcomePage(),
              _buildDescPage(),
              _buildExecutorPage(),
            ],
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: AnimatedOpacity(
                opacity: _currentPage >= 2 ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 300),
                child: IgnorePointer(
                  ignoring: _currentPage >= 2,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      SizedBox(height: 20),
                      Text(
                        'Indictive Core',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Version 5.0',
                        style: TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 30,
            left: 0,
            right: 0,
            child: AnimatedOpacity(
              opacity: _currentPage >= 2 ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 300),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 22,
                      height: 45,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white54, width: 2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: AnimatedBuilder(
                        animation: _swipeCtrl,
                        builder: (context, _) {
                          final top = 6.0 + (_swipeCtrl.value * 12.0);
                          return Align(
                            alignment: Alignment.topCenter,
                            child: Padding(
                              padding: EdgeInsets.only(top: top),
                              child: Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Colors.white54,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Geser ke atas untuk melanjutkan',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedOpacity(
            opacity: _isLoadingVisible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 300),
            child: IgnorePointer(
              ignoring: !_isLoadingVisible,
              child: Container(
                color: Colors.black,
                child: const Center(
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(
                      strokeWidth: 4,
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF9E9E9E)),
                      backgroundColor: Color(0x4D9E9E9E),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomePage() {
    return Container(
      color: Colors.black,
      alignment: Alignment.center,
      child: const Text(
        '.WELCOME.',
        style: TextStyle(
          color: Colors.white,
          fontSize: 42,
          fontWeight: FontWeight.w700,
          letterSpacing: 2,
        ),
      ),
    );
  }

  Widget _buildDescPage() {
    return Container(
      color: Colors.black,
      padding: const EdgeInsets.symmetric(horizontal: 30),
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'Selamat Datang',
              style: TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 20),
            Text(
              'Selamat datang di komunitas kami! Kami sangat berterima kasih atas kehadiran Anda. Di sini, Anda dapat menikmati kenyamanan sambil memanfaatkan teknologi terbaru dan berbagai alat yang berguna. Jika Anda memiliki pertanyaan atau kendala, jangan ragu untuk menghubungi tim dukungan kami. Selamat menikmati pengalaman Anda!',
              style: TextStyle(
                color: Color(0xB3FFFFFF),
                fontSize: 15,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExecutorPage() {
    return Container(
      color: Colors.black,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Stack(
            children: [
              Positioned.fill(child: _buildBgLayer()),
              Positioned.fill(child: _buildOverlay()),
              Positioned.fill(child: _buildParticles()),
              Positioned.fill(child: _buildSafeArea()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBgLayer() {
    return Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _BgPatternPainter())),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.2),
                radius: 0.65,
                colors: [
                  _LpColors.deepRed.withOpacity(0.3),
                  Colors.transparent,
                ],
                stops: const [0.0, 1.0],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOverlay() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _LpColors.bgDark.withOpacity(0.75),
            _LpColors.bgDark.withOpacity(0.30),
            _LpColors.bgDark.withOpacity(0.65),
            _LpColors.bgDark.withOpacity(0.98),
          ],
          stops: const [0.0, 0.28, 0.65, 1.0],
        ),
      ),
    );
  }

  Widget _buildParticles() {
    return AnimatedBuilder(
      animation: _particleCtrl,
      builder: (context, _) {
        final t = _particleCtrl.value;
        double opacity, dy;
        if (t < 0.25) {
          final k = t / 0.25;
          opacity = 0.0 + k * 0.177;
          dy = 0.0 + k * 15.0;
        } else if (t < 0.5) {
          final k = (t - 0.25) / 0.25;
          opacity = 0.177 + k * (0.25 - 0.177);
          dy = 15.0 - k * 15.0;
        } else if (t < 0.75) {
          final k = (t - 0.5) / 0.25;
          opacity = 0.25 - k * (0.25 - 0.177);
          dy = 0.0 - k * 15.0;
        } else {
          final k = (t - 0.75) / 0.25;
          opacity = 0.177 - k * 0.177;
          dy = -15.0 + k * 15.0;
        }
        return Stack(
          children: _particles.map((p) {
            return Positioned(
              top: p.top + dy,
              left: p.left,
              child: Container(
                width: p.size,
                height: p.size,
                decoration: BoxDecoration(
                  color: _LpColors.glowRed.withOpacity(opacity),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _LpColors.glowRed.withOpacity(0.3),
                      blurRadius: p.size * 3,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildSafeArea() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTopRow(),
            _buildProfileCard(),
            const Spacer(),
            _buildWelcomeOuter(),
            const SizedBox(height: 24),
            _buildButtonsOuter(),
            _buildFooter(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildTopRow() {
    return AnimatedBuilder(
      animation: _topRowAnim,
      builder: (context, child) {
        final t = _topRowAnim.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, -25 * (1 - t)),
            child: child,
          ),
        );
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_LpColors.deepRed, _LpColors.accentRed],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: _LpColors.accentRed.withOpacity(0.5),
                  blurRadius: 14,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Text(
              'Indictive Core',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 11,
                letterSpacing: 1.5,
              ),
            ),
          ),
          _buildGalleryPanel(),
        ],
      ),
    );
  }

  Widget _buildGalleryPanel() {
    final galleryItems = [
      {'img': 'https://c.top4top.io/p_3855umkb10.png', 'url': 'https://t.me/indictivecore'},
      {'img': 'https://f.top4top.io/p_38551wn9l0.png', 'url': 'https://t.me/AiiSigma'},
      {'img': 'https://g.top4top.io/p_3855u3b6v1.jpg', 'url': 'https://www.tiktok.com/@aiistecu'},
    ];
    return Container(
      width: 80,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _LpColors.borderDark.withOpacity(0.7), width: 1),
        boxShadow: [
          BoxShadow(
            color: _LpColors.accentRed.withOpacity(0.08),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_LpColors.deepRed, _LpColors.accentRed],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Gallery',
              style: TextStyle(
                color: Colors.white,
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 6),
          for (final item in galleryItems) ...[
            _GalleryThumb(
              imageUrl: item['img']!,
              onTap: () => _openUrl(item['url']!),
            ),
            if (item != galleryItems.last) const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }

  Widget _buildProfileCard() {
    return AnimatedBuilder(
      animation: _profileCardAnim,
      builder: (context, child) {
        final t = _profileCardAnim.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(-40 * (1 - t), 0),
            child: child,
          ),
        );
      },
      child: Container(
        width: 215,
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.50),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _LpColors.borderDark.withOpacity(0.6), width: 1),
          boxShadow: [
            BoxShadow(
              color: _LpColors.accentRed.withOpacity(0.06),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white.withOpacity(0.12), width: 1),
              ),
              child: const Text(
                'Profile',
                style: TextStyle(
                  color: Color(0x8CFFFFFF),
                  fontSize: 8.5,
                  letterSpacing: 2,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Indictive Core',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            _profileRow('Name: ', 'IndictiveCore', Colors.white),
            _profileRow('Owner: ', '@AiiSigma', Colors.white),
            _profileRow('Status: ', 'Online', _LpColors.greenAccent, bold: true),
            _profileRow('Version: ', 'v3.0.0', Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _profileRow(String key, String val, Color valColor, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 11, height: 1.6),
          children: [
            TextSpan(text: key, style: const TextStyle(color: Color(0x8CFFFFFF))),
            TextSpan(
              text: val,
              style: TextStyle(
                color: valColor,
                fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeOuter() {
    return AnimatedBuilder(
      animation: _welcomeOuterAnim,
      builder: (context, child) {
        final t = _welcomeOuterAnim.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 60 * (1 - t)),
            child: child,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'WELCOME TO',
              style: TextStyle(
                color: Color(0x99FFFFFF),
                fontSize: 11,
                letterSpacing: 5,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _buildLogoCircle(),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildShimmerTitle(),
                      const SizedBox(height: 3),
                      const Text(
                        'IndictiveCore · Premium Tools',
                        style: TextStyle(
                          color: Color(0x80FFFFFF),
                          fontSize: 11,
                          letterSpacing: 0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoCircle() {
    return AnimatedBuilder(
      animation: _pulseCtrl,
      builder: (context, child) {
        final t = _pulseCtrl.value;
        final borderAlpha = 0.24 + t * (0.6 - 0.24);
        final shadowAlpha = 0.14 + t * (0.35 - 0.14);
        return Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _LpColors.glowRed.withOpacity(borderAlpha), width: 2.5),
            color: _LpColors.cardDark,
            boxShadow: [
              BoxShadow(
                color: _LpColors.glowRed.withOpacity(shadowAlpha),
                blurRadius: 18,
                spreadRadius: 2,
              ),
            ],
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/images/logo.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: _LpColors.cardDark,
                child: const Icon(Icons.image, color: Colors.white24, size: 24),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildShimmerTitle() {
    return AnimatedBuilder(
      animation: _shimmerCtrl,
      builder: (context, child) {
        final t = _shimmerCtrl.value;
        final begin = 1.0 - t * 4.0;
        final end = 3.0 - t * 4.0;
        return ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(begin, 0),
              end: Alignment(end, 0),
              colors: [
                Colors.white,
                _LpColors.glowRed,
                _LpColors.accentRed,
                Colors.white,
                _LpColors.softRed,
                Colors.white,
                Colors.white,
              ],
              stops: const [0, 0.16, 0.33, 0.5, 0.66, 0.83, 1.0],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: const Text(
        'Indictive Executor',
        style: TextStyle(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.5,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildButtonsOuter() {
    return AnimatedBuilder(
      animation: _buttonsOuterAnim,
      builder: (context, child) {
        final t = _buttonsOuterAnim.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 80 * (1 - t)),
            child: child,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: AnimatedBuilder(
          animation: _buttonsInnerAnim,
          builder: (context, child) {
            final t = _buttonsInnerAnim.value;
            final scale = 0.82 + t * (1.0 - 0.82);
            return Transform.scale(scale: scale, child: child);
          },
          child: Column(
            children: [
              _buildButton(
                label: 'Sign In Now',
                gradientColors: [_LpColors.deepRed, _LpColors.accentRed],
                shadowColor: _LpColors.accentRed.withOpacity(0.45),
                icon: Icons.person,
                onTap: _onSignIn,
              ),
              const SizedBox(height: 12),
              _buildButton(
                label: 'Check Pricing',
                gradientColors: [const Color(0xFF1565C0), const Color(0xFF42A5F5)],
                shadowColor: const Color(0xFF42A5F5).withOpacity(0.45),
                icon: Icons.shopping_bag_outlined,
                onTap: _onCheckPricing,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildButton({
    required String label,
    required List<Color> gradientColors,
    required Color shadowColor,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(color: shadowColor, blurRadius: 14, spreadRadius: 1),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return AnimatedBuilder(
      animation: _footerAnim,
      builder: (context, child) {
        return Opacity(opacity: _footerAnim.value, child: child);
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: _LpColors.accentRed.withOpacity(0.04),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _LpColors.accentRed.withOpacity(0.25), width: 1),
          boxShadow: [
            const BoxShadow(color: Color(0x66000000), blurRadius: 20, spreadRadius: 2),
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.warning_amber_rounded, color: _LpColors.accentRed, size: 16),
                SizedBox(width: 8),
                Text(
                  'DISCLAIMER',
                  style: TextStyle(
                    color: _LpColors.accentRed,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Use at your own risk. We are not responsible for any bans or damages. By proceeding, you agree to our terms.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0x8CFFFFFF),
                fontSize: 10,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              '© 2026 Indictive Executor',
              style: TextStyle(
                color: Color(0x61FFFFFF),
                fontSize: 9,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget Contact Button for Dialog
  Widget _ContactButton({
    required IconData icon,
    required String label,
    required String url,
    required Color color,
  }) {
    return InkWell(
      onTap: () => _openUrl(url),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── GALLERY THUMBNAIL ──────────────────────────────────────────────
class _GalleryThumb extends StatefulWidget {
  final String imageUrl;
  final VoidCallback onTap;
  const _GalleryThumb({required this.imageUrl, required this.onTap});

  @override
  State<_GalleryThumb> createState() => _GalleryThumbState();
}

class _GalleryThumbState extends State<_GalleryThumb> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 150),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: Container(
            width: 64,
            height: 50,
            decoration: BoxDecoration(
              color: _LpColors.cardDark,
              border: Border.all(color: _LpColors.borderDark.withOpacity(0.5), width: 1),
            ),
            child: Image.network(
              widget.imageUrl,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const SizedBox();
              },
              errorBuilder: (_, __, ___) => const Center(
                child: Icon(Icons.image_outlined, color: Color(0x3DFFFFFF), size: 18),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── SUB WIDGETS: DIALOG COMPONENTS ───────────────────────────────────────
class _PriceCard extends StatelessWidget {
  final String title;
  final String price;
  final String duration;
  final IconData icon;
  final Color color;
  final bool isHighlight;

  const _PriceCard({
    required this.title,
    required this.price,
    required this.duration,
    required this.icon,
    required this.color,
    this.isHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isHighlight ? color.withOpacity(0.1) : _LpColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isHighlight ? color : Colors.white.withOpacity(0.1),
          width: isHighlight ? 1.5 : 0.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  duration,
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Text(
            "Rp$price",
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}