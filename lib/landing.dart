// landing.dart — !ndictiveCore | AiiSigma (HAND-DRAWN CLEAN ANIME EDITION)
// ═══════════════════════════════════════════════════════════════════════════
// Porting 1:1 dari desain HTML "Landing Page — !ndictiveCore | AiiSigma"
// ✅ Semua gambar menggunakan Image.asset lokal (tanpa link URL eksternal)
// ✅ Latar langit 8-bit berlapis + awan piksel animasi langkah (stepped drift)
// ✅ Karakter anime berdiri di depan kartu HUD + 3 pill fitur (FAST, SAFE, 24/7)
// ✅ Modal Toko Akun hand-drawn, navigasi ke LoginPage, & tautan Telegram/TikTok
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'fa_icon_ext.dart';
import 'login_page.dart';

// ═══════════════════════════════════════════════════════════════════════════
// KONFIGURASI ASET GAMBAR LOKAL & TAUTAN SOSIAL
// (Simpan file gambar di folder assets/images/ & daftarkan di pubspec.yaml)
// ═══════════════════════════════════════════════════════════════════════════
const String kLandingAnimeAsset = 'assets/images/anime.webp';
const String kLandingLogoAsset = 'assets/images/apocalypse_logo.png';

const String kTelegramUrl = 'https://t.me/indictivex';
const String kTikTokUrl = 'https://www.tiktok.com/@aiistecu';

// ═══════════════════════════════════════════════════════════════════════════
// PALET WARNA HAND-DRAWN CLEAN ANIME EDITION — persis dari :root CSS HTML
// ═══════════════════════════════════════════════════════════════════════════
class _C {
  static const paper = Color(0xFFFCF8F2); // --paper
  static const paperCard = Color(0xF0FFFDF9); // rgba(255, 253, 249, 0.94)
  static const paperSolid = Color(0xFFFFFDF9); // --paper-solid
  static const paperTint = Color(0xFFF3ECE0); // --paper-tint
  static const ink = Color(0xFF231F20); // --ink
  static const inkSoft = Color(0xFF5C554F); // --ink-soft
  static const yellow = Color(0xFFFFD43B); // --yellow
  static const yellowSoft = Color(0xFFFFF3BF); // --yellow-soft
  static const blue = Color(0xFF339AF0); // --blue
  static const blueDeep = Color(0xFF1C7ED6); // .title-word-blue
  static const blueSoft = Color(0xFFD0EBFF); // --blue-soft
  static const green = Color(0xFF51CF66); // --green
  static const coral = Color(0xFFFF6B6B); // --coral
  static const amber = Color(0xFFF59F00); // .welcome-heading span
}

class LandingPage extends StatefulWidget {
  final VoidCallback? onSignIn;

  const LandingPage({
    super.key,
    this.onSignIn,
  });

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage>
    with TickerProviderStateMixin {
  // Animasi masuk HUD (.hudEntrance)
  late final AnimationController _entranceCtrl;
  late final Animation<double> _entranceFade;
  late final Animation<Offset> _entranceSlide;

  // Animasi piksel 8-bit (awan bergerak bertahap & bintang berkedip)
  late final AnimationController _pixelLoopCtrl;

  @override
  void initState() {
    super.initState();

    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _entranceFade = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
    );
    _entranceSlide = Tween<Offset>(
      begin: const Offset(0, 0.03),
      end: Offset.zero,
    ).animate(_entranceFade);
    _entranceCtrl.forward();

    _pixelLoopCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _pixelLoopCtrl.dispose();
    super.dispose();
  }

  // ═════════════════════════════════════════════════════════════════════════
  // TOAST NOTIFIKASI SINGKAT (.hud-toast di atas layar)
  // ═════════════════════════════════════════════════════════════════════════
  void _showHudToast(String message) {
    if (!mounted) return;
    final overlay = OverlayEntry(
      builder: (_) => _HudTopToast(message: message),
    );
    Overlay.of(context, rootOverlay: true).insert(overlay);
    Future.delayed(const Duration(milliseconds: 2200), overlay.remove);
  }

  // ═════════════════════════════════════════════════════════════════════════
  // NAVIGASI SIGN IN -> LOGIN PAGE
  // ═════════════════════════════════════════════════════════════════════════
  void _handleSignIn() {
    if (widget.onSignIn != null) {
      widget.onSignIn!();
      return;
    }
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, __, ___) => const LoginPage(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // BUKA TAUTAN SOSIAL (TELEGRAM / TIKTOK) DENGAN MODAL FALLBACK
  // ═════════════════════════════════════════════════════════════════════════
  Future<void> _openSocialLink(String platform, String url) async {
    try {
      final uri = Uri.parse(url);
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) return;
    } catch (_) {}

    if (!mounted) return;
    _showExternalUrlModal(platform, url);
  }

  void _showExternalUrlModal(String platform, String url) {
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0xA6231F20),
      builder: (ctx) => _SketchModalDialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'BUKA ${platform.toUpperCase()}',
              style: _architect(18),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _C.paper,
                border: Border.all(color: _C.ink, width: 2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                url,
                style: _mono(12, weight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 16),
            _SketchCtaButton(
              bg: _C.blueSoft,
              label: 'SALIN & OKE',
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: url));
                if (ctx.mounted) Navigator.of(ctx).pop();
                _showHudToast('Link $platform disalin ke clipboard!');
              },
            ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // MODAL TOKO AKUN (BUY ACCOUNT — persis #tokoModal di HTML)
  // ═════════════════════════════════════════════════════════════════════════
  void _openTokoModal() {
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0xA6231F20),
      builder: (ctx) => _SketchModalDialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Modal
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('TOKO AKUN', style: _architect(19)),
                GestureDetector(
                  onTap: () => Navigator.of(ctx).pop(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _C.coral,
                      border: Border.all(color: _C.ink, width: 2),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: const [
                        BoxShadow(color: _C.ink, offset: Offset(2, 2)),
                      ],
                    ),
                    child: Text(
                      'X',
                      style: _architect(13, color: _C.paperSolid),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Plan 1: MEMBER VIP (30 HARI)
            _buildPlanBox(
              title: 'MEMBER VIP (30 HARI)',
              desc: 'Akses Global Sender + Full Bug Payload',
              price: 'RP 50.000',
              priceBg: _C.blueSoft,
            ),
            const SizedBox(height: 10),

            // Plan 2: OWNER ACCESS (PERMANEN)
            _buildPlanBox(
              title: 'OWNER ACCESS (PERMANEN)',
              desc: 'Full Owner Panel + Verified Badge + Unlimited',
              price: 'RP 150.000',
              priceBg: _C.yellow,
            ),
            const SizedBox(height: 16),

            // Tombol Order / Tutup
            Row(
              children: [
                Expanded(
                  child: _SketchCtaButton(
                    bg: _C.blueSoft,
                    icon: Icons.send_rounded,
                    label: 'ORDER',
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _openSocialLink('Telegram', kTelegramUrl);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SketchCtaButton(
                    bg: _C.yellow,
                    label: 'TUTUP',
                    onTap: () => Navigator.of(ctx).pop(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanBox({
    required String title,
    required String desc,
    required String price,
    required Color priceBg,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _C.paper,
        border: Border.all(color: _C.ink, width: 2.2),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(color: _C.ink, offset: Offset(3, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: _architect(15)),
          const SizedBox(height: 2),
          Text(
            desc,
            style: _patrick(14, color: _C.inkSoft),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
            decoration: BoxDecoration(
              color: priceBg,
              border: Border.all(color: _C.ink, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              price,
              style: _mono(11, weight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // BUILD UTAMA
  // ═════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final topPadding = media.padding.top + 14.0;
    final bottomPadding = media.padding.bottom + 22.0;

    return Scaffold(
      backgroundColor: _C.paper,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ─── LAYER 1: LATAR LANGIT CERAH 8-BIT + AWAN PIKSEL + KILAU BINTANG ───
          Positioned.fill(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _pixelLoopCtrl,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _PixelSkyBackgroundPainter(
                      progress: _pixelLoopCtrl.value,
                    ),
                  );
                },
              ),
            ),
          ),

          // ─── LAYER 2: KONTEN UTAMA (HEADER + HERO ANIME + BOTTOM HUD CARD) ───
          FadeTransition(
            opacity: _entranceFade,
            child: SlideTransition(
              position: _entranceSlide,
              child: Padding(
                padding: EdgeInsets.fromLTRB(18, topPadding, 18, bottomPadding),
                child: Column(
                  children: [
                    // 1. TOP CLEAN HEADER
                    _buildTopCleanHeader(),

                    // 2 & 3. HERO STAGE + BOTTOM CARD (Karakter Anime berada di depan Card!)
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final totalH = constraints.maxHeight;
                          // Karakter berdiri di atas & sedikit menutupi bagian atas kartu
                          final charHeight = (totalH * 0.62).clamp(250.0, 380.0);

                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // Cahaya lembut di belakang karakter
                              Positioned(
                                top: totalH * 0.14,
                                left: 0,
                                right: 0,
                                child: IgnorePointer(
                                  child: Center(
                                    child: Container(
                                      width: 290,
                                      height: 290,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: RadialGradient(
                                          colors: [
                                            Color(0xB3FFFFFF),
                                            Color(0x00FFFFFF),
                                          ],
                                          stops: [0.0, 0.70],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              // BOTTOM HUD CARD (.main-hud-card)
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: _buildMainHudCard(),
                              ),

                              // KARAKTER ANIME (.anime-character-wrap di depan card)
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 185,
                                height: charHeight,
                                child: IgnorePointer(
                                  child: Center(
                                    child: SizedBox(
                                      width: 365,
                                      height: charHeight,
                                      child: _buildAnimeCharacterImage(),
                                    ),
                                  ),
                                ),
                              ),

                              // 3 PILL FITUR MINIMALIS DI SISI KANAN (FAST, SAFE, 24/7)
                              Positioned(
                                top: 24,
                                right: 0,
                                child: _buildMinimalFeaturePills(),
                              ),
                            ],
                          );
                        },
                      ),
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

  // ─── 1. TOP CLEAN HEADER ───
  Widget _buildTopCleanHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Brand Pill (!ndictiveCore)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: ShapeDecoration(
            color: _C.paperSolid,
            shadows: const [
              BoxShadow(color: _C.ink, offset: Offset(3, 3)),
            ],
            shape: _BrandPillBorder(borderWidth: 2.2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _C.green,
                  shape: BoxShape.circle,
                  border: Border.all(color: _C.ink, width: 1.5),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '!ndictiveCore',
                style: _mono(11, weight: FontWeight.w700),
              ),
            ],
          ),
        ),

        // Judul Dual-Tone Bersih di Kanan Atas
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 24,
                  height: 26,
                  decoration: BoxDecoration(
                    color: _C.paperSolid,
                    border: Border.all(color: _C.ink, width: 2.2),
                    borderRadius: BorderRadius.circular(7),
                    boxShadow: const [
                      BoxShadow(color: _C.ink, offset: Offset(2, 2)),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '!',
                    style: _architect(16, height: 1.0),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  'NDICTIVE',
                  style: _architect(
                    19,
                    color: _C.blueDeep,
                    spacing: 0.6,
                    shadows: const [
                      Shadow(
                        color: _C.paperSolid,
                        offset: Offset(1.5, 1.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'by AiiSigma • V5',
              style: _mono(10, color: _C.inkSoft, weight: FontWeight.w700),
            ),
          ],
        ),
      ],
    );
  }

  // ─── GAMBAR KARAKTER ANIME LOKAL (Image.asset tanpa link URL) ───
  Widget _buildAnimeCharacterImage() {
    return Image.asset(
      kLandingAnimeAsset,
      fit: BoxFit.contain,
      alignment: Alignment.bottomCenter,
      errorBuilder: (_, __, ___) {
        // Fallback rapi bila file aset anime_character.webp belum ditambahkan
        return Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: 210,
            height: 250,
            decoration: ShapeDecoration(
              color: _C.yellowSoft,
              shadows: const [
                BoxShadow(color: _C.ink, offset: Offset(4, 5)),
              ],
              shape: _MainCardBorder(borderWidth: 2.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 46,
                  color: _C.ink,
                ),
                const SizedBox(height: 8),
                Text('!ndictiveCore', style: _architect(18)),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text(
                    'Letakkan karakter anime di\nassets/images/anime.webp',
                    textAlign: TextAlign.center,
                    style: _mono(9.5, color: _C.inkSoft),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─── 3 PILL FITUR MINIMALIS DI SISI KANAN ───
  Widget _buildMinimalFeaturePills() {
    return Column(
      children: [
        _MiniFeaturePill(
          bg: _C.yellow,
          icon: Icons.flash_on_rounded,
          iconColor: _C.ink,
          textColor: _C.ink,
          label: 'FAST',
          onTap: () => _showHudToast('FAST ENGINE • Respon Cepat'),
        ),
        const SizedBox(height: 10),
        _MiniFeaturePill(
          bg: _C.blue,
          icon: Icons.security_rounded,
          iconColor: _C.paperSolid,
          textColor: _C.paperSolid,
          label: 'SAFE',
          onTap: () => _showHudToast('SAFE SYSTEM • Proteksi Aman'),
        ),
        const SizedBox(height: 10),
        _MiniFeaturePill(
          bg: _C.paperSolid,
          icon: Icons.support_agent_rounded,
          iconColor: _C.blue,
          textColor: _C.ink,
          label: '24/7',
          onTap: () => _showHudToast('24/7 ONLINE • Aktif Nonstop'),
        ),
      ],
    );
  }

  // ─── 3. BOTTOM HUD CARD (WELCOME BACK + CTA & CONTACT BUTTONS) ───
  Widget _buildMainHudCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: ShapeDecoration(
        color: _C.paperCard,
        shadows: const [
          BoxShadow(color: _C.ink, offset: Offset(5, 6)),
        ],
        shape: _MainCardBorder(borderWidth: 3.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header Card: Avatar Logo Lokal + Welcome Heading
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: ShapeDecoration(
                  color: _C.yellowSoft,
                  shadows: const [
                    BoxShadow(color: _C.ink, offset: Offset(2.5, 3)),
                  ],
                  shape: _CtaShapeBorder(borderWidth: 2.5),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(13),
                    topRight: Radius.circular(17),
                    bottomRight: Radius.circular(12),
                    bottomLeft: Radius.circular(15),
                  ),
                  child: Image.asset(
                    kLandingLogoAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: _C.yellow,
                      alignment: Alignment.center,
                      child: Text('!Core', style: _architect(15)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: _architect(23, height: 1.15),
                        children: const [
                          TextSpan(text: 'WELCOME '),
                          TextSpan(
                            text: 'BACK',
                            style: TextStyle(
                              color: _C.amber,
                              shadows: [
                                Shadow(
                                  color: _C.ink,
                                  offset: Offset(1, 1),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Premium Tools for Your Digital Needs',
                      style: _patrick(15, color: _C.inkSoft, height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Dua Tombol Utama Berdampingan: BUY ACCOUNT & SIGN IN NOW
          Row(
            children: [
              Expanded(
                child: _SketchCtaButton(
                  bg: _C.yellow,
                  icon: Icons.shopping_cart_rounded,
                  label: 'BUY ACCOUNT',
                  onTap: _openTokoModal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SketchCtaButton(
                  bg: _C.green,
                  icon: Icons.arrow_forward_rounded,
                  label: 'SIGN IN NOW',
                  onTap: _handleSignIn,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Dua Tombol Sosial / Kontak: Telegram & TikTok
          Row(
            children: [
              Expanded(
                child: _SketchSocialButton(
                  icon: FontAwesomeIcons.telegram.toIcon(),
                  iconColor: _C.blue,
                  iconSize: 16,
                  label: 'Telegram',
                  onTap: () => _openSocialLink('Telegram', kTelegramUrl),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SketchSocialButton(
                  icon: FontAwesomeIcons.tiktok.toIcon(),
                  iconColor: _C.ink,
                  iconSize: 15,
                  label: 'TikTok',
                  onTap: () => _openSocialLink('TikTok', kTikTokUrl),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Footer Credit
          Text(
            'Powered By AiiSigma',
            textAlign: TextAlign.center,
            style: _mono(10, color: _C.inkSoft, weight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// WIDGET KOMPONEN INTERAKTIF (PILL FITUR, CTA BUTTON, SOCIAL BUTTON, MODAL)
// ═══════════════════════════════════════════════════════════════════════════
class _MiniFeaturePill extends StatefulWidget {
  final Color bg;
  final IconData icon;
  final Color iconColor;
  final Color textColor;
  final String label;
  final VoidCallback onTap;

  const _MiniFeaturePill({
    required this.bg,
    required this.icon,
    required this.iconColor,
    required this.textColor,
    required this.label,
    required this.onTap,
  });

  @override
  State<_MiniFeaturePill> createState() => _MiniFeaturePillState();
}

class _MiniFeaturePillState extends State<_MiniFeaturePill> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 110),
        child: Container(
          width: 44,
          height: 44,
          decoration: ShapeDecoration(
            color: widget.bg,
            shadows: const [
              BoxShadow(color: _C.ink, offset: Offset(2.5, 3)),
            ],
            shape: _FeaturePillBorder(borderWidth: 2.2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, size: 18, color: widget.iconColor),
              const SizedBox(height: 1),
              Text(
                widget.label,
                style: _mono(
                  8,
                  color: widget.textColor,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SketchCtaButton extends StatefulWidget {
  final Color bg;
  final IconData? icon;
  final String label;
  final VoidCallback onTap;

  const _SketchCtaButton({
    required this.bg,
    required this.label,
    required this.onTap,
    this.icon,
  });

  @override
  State<_SketchCtaButton> createState() => _SketchCtaButtonState();
}

class _SketchCtaButtonState extends State<_SketchCtaButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(
          _pressed ? 2.0 : 0.0,
          _pressed ? 2.0 : 0.0,
          0.0,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
        decoration: ShapeDecoration(
          color: widget.bg,
          shadows: [
            BoxShadow(
              color: _C.ink,
              offset: _pressed ? const Offset(1, 1) : const Offset(3, 4),
            ),
          ],
          shape: _CtaShapeBorder(borderWidth: 2.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, size: 19, color: _C.ink),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _architect(13.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SketchSocialButton extends StatefulWidget {
  final IconData icon;
  final Color iconColor;
  final double iconSize;
  final String label;
  final VoidCallback onTap;

  const _SketchSocialButton({
    required this.icon,
    required this.iconColor,
    required this.iconSize,
    required this.label,
    required this.onTap,
  });

  @override
  State<_SketchSocialButton> createState() => _SketchSocialButtonState();
}

class _SketchSocialButtonState extends State<_SketchSocialButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(
          _pressed ? 2.0 : 0.0,
          _pressed ? 2.0 : 0.0,
          0.0,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _C.paperSolid,
          border: Border.all(color: _C.ink, width: 2.2),
          borderRadius: BorderRadius.circular(13),
          boxShadow: [
            BoxShadow(
              color: _C.ink,
              offset: _pressed ? Offset.zero : const Offset(2.5, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(widget.icon, size: widget.iconSize, color: widget.iconColor),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _mono(11, weight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SketchModalDialog extends StatelessWidget {
  final Widget child;
  const _SketchModalDialog({required this.child});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 355),
        decoration: ShapeDecoration(
          color: _C.paperSolid,
          shadows: const [
            BoxShadow(color: _C.ink, offset: Offset(6, 7)),
          ],
          shape: _ModalCardBorder(borderWidth: 3.0),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(26),
            bottomRight: Radius.circular(18),
            bottomLeft: Radius.circular(24),
          ),
          child: CustomPaint(
            painter: const _SubtleDotGridPainter(step: 16.0, alpha: 0x14),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _HudTopToast extends StatelessWidget {
  final String message;
  const _HudTopToast({required this.message});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: _C.yellowSoft,
                border: Border.all(color: _C.ink, width: 2.5),
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(color: _C.ink, offset: Offset(3, 4)),
                ],
              ),
              child: Text(
                message,
                style: _mono(11, weight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// PAINTER: LANGIT CERAH 8-BIT + 3 AWAN PIKSEL + 2 KILAU BINTANG
// ═══════════════════════════════════════════════════════════════════════════
class _PixelSkyBackgroundPainter extends CustomPainter {
  final double progress;
  const _PixelSkyBackgroundPainter({required this.progress});

  // Gerakan langkah (steps) persis CSS animation: steps(4) infinite alternate
  double _steppedWave(double phase, int steps, double amplitude) {
    final pingPong = phase < 0.5 ? (phase * 2.0) : (2.0 - phase * 2.0);
    final quantized = (pingPong * steps).floor() / steps;
    return quantized * amplitude;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Pita langit 8-bit 5 tingkat (#7ED4FF -> #E6F8FF)
    final bands = <List<dynamic>>[
      [0.00, 0.20, const Color(0xFF7ED4FF)],
      [0.20, 0.40, const Color(0xFF9EE0FF)],
      [0.40, 0.62, const Color(0xFFBCEBFF)],
      [0.62, 0.82, const Color(0xFFD4F3FF)],
      [0.82, 1.00, const Color(0xFFE6F8FF)],
    ];
    for (final b in bands) {
      canvas.drawRect(
        Rect.fromLTRB(0, h * (b[0] as double), w, h * (b[1] as double)),
        Paint()..color = b[2] as Color,
      );
    }

    // 2. Tekstur titik kertas sketsa halus di atas langit (1 batch GPU drawPoints)
    final dotPaint = Paint()
      ..color = const Color(0x0F231F20)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    const step = 20.0;
    final points = <Offset>[];
    for (double x = 10; x < w; x += step) {
      for (double y = 10; y < h; y += step) {
        points.add(Offset(x, y));
      }
    }
    canvas.drawPoints(ui.PointMode.points, points, dotPaint);

    // 3. Awan 8-Bit 1 (Kiri Atas: top 74, left 14, width 104)
    final dx1 = _steppedWave(progress, 4, 10.0);
    _drawPixelCloud1(canvas, Offset(14 + dx1, 74), 104);

    // 4. Awan 8-Bit 2 (Kanan Atas: top 122, right 54, width 84)
    final dx2 = _steppedWave((progress + 0.35) % 1.0, 4, -10.0);
    _drawPixelCloud2(canvas, Offset(w - 54 - 84 + dx2, 122), 84);

    // 5. Awan 8-Bit 3 (Tengah Kiri: top 236, left 16, width 68, opacity 0.92)
    final dx3 = _steppedWave((progress + 0.65) % 1.0, 3, 10.0);
    _drawPixelCloud3(canvas, Offset(16 + dx3, 236), 68, opacity: 0.92);

    // 6. Kilau Bintang Piksel 8-Bit (2 titik)
    final blink1 = ((progress * 10).floor() % 2 == 0) ? 0.9 : 0.35;
    _drawPixelSparkle(
      canvas,
      const Offset(136, 64),
      14,
      const Color(0xFFFFFFFF).withOpacity(blink1),
    );

    final blink2 = (((progress + 0.25) * 10).floor() % 2 == 0) ? 0.9 : 0.35;
    _drawPixelSparkle(
      canvas,
      Offset(w - 64 - 14, 175),
      14,
      const Color(0xFFFFF3BF).withOpacity(blink2),
    );
  }

  // SVG viewBox="0 0 26 14"
  void _drawPixelCloud1(Canvas canvas, Offset origin, double width) {
    final u = width / 26.0;
    void px(double x, double y, double pw, double ph, Paint p) {
      canvas.drawRect(
        Rect.fromLTWH(origin.dx + x * u, origin.dy + y * u, pw * u, ph * u),
        p,
      );
    }

    // Drop shadow lembut
    final shadowPaint = Paint()..color = const Color(0x2E339AF0);
    px(2, 13, 22, 1.4, shadowPaint);

    // Fill putih
    final white = Paint()..color = const Color(0xFFFFFFFF);
    px(8, 2, 6, 2, white);
    px(8, 4, 10, 2, white);
    px(4, 6, 18, 2, white);
    px(2, 8, 22, 4, white);

    // Shading bawah awan (#CBEFFF)
    final shade = Paint()..color = const Color(0xFFCBEFFF);
    px(2, 10, 22, 2, shade);

    // Outline piksel biru (#5BA4CF)
    final out = Paint()..color = const Color(0xFF5BA4CF);
    px(8, 1, 6, 1, out);
    px(14, 3, 4, 1, out);
    px(18, 5, 4, 1, out);
    px(22, 7, 2, 1, out);
    px(24, 8, 1, 4, out);
    px(2, 12, 22, 1, out);
    px(1, 8, 1, 4, out);
    px(2, 6, 2, 1, out);
    px(4, 4, 4, 1, out);
    px(7, 2, 1, 2, out);
  }

  // SVG viewBox="0 0 22 12"
  void _drawPixelCloud2(Canvas canvas, Offset origin, double width) {
    final u = width / 22.0;
    void px(double x, double y, double pw, double ph, Paint p) {
      canvas.drawRect(
        Rect.fromLTWH(origin.dx + x * u, origin.dy + y * u, pw * u, ph * u),
        p,
      );
    }

    final shadowPaint = Paint()..color = const Color(0x2E339AF0);
    px(2, 11, 18, 1.3, shadowPaint);

    final white = Paint()..color = const Color(0xFFFFFFFF);
    px(7, 2, 5, 2, white);
    px(5, 4, 11, 2, white);
    px(2, 6, 18, 4, white);

    final shade = Paint()..color = const Color(0xFFCBEFFF);
    px(2, 8, 18, 2, shade);

    final out = Paint()..color = const Color(0xFF5BA4CF);
    px(7, 1, 5, 1, out);
    px(12, 3, 4, 1, out);
    px(16, 5, 4, 1, out);
    px(20, 6, 1, 4, out);
    px(2, 10, 18, 1, out);
    px(1, 6, 1, 4, out);
    px(2, 5, 3, 1, out);
    px(5, 3, 2, 1, out);
    px(6, 2, 1, 1, out);
  }

  // SVG viewBox="0 0 18 10"
  void _drawPixelCloud3(
    Canvas canvas,
    Offset origin,
    double width, {
    double opacity = 1.0,
  }) {
    final u = width / 18.0;
    void px(double x, double y, double pw, double ph, Paint p) {
      canvas.drawRect(
        Rect.fromLTWH(origin.dx + x * u, origin.dy + y * u, pw * u, ph * u),
        p,
      );
    }

    final white = Paint()..color = const Color(0xFFFFFFFF).withOpacity(opacity);
    px(6, 2, 4, 2, white);
    px(4, 4, 10, 2, white);
    px(2, 6, 14, 2, white);

    final shade = Paint()..color = const Color(0xFFCBEFFF).withOpacity(opacity);
    px(2, 7, 14, 1, shade);

    final out = Paint()..color = const Color(0xFF5BA4CF).withOpacity(opacity);
    px(6, 1, 4, 1, out);
    px(10, 3, 4, 1, out);
    px(14, 5, 2, 1, out);
    px(16, 6, 1, 2, out);
    px(2, 8, 14, 1, out);
    px(1, 6, 1, 2, out);
    px(2, 4, 2, 1, out);
    px(4, 2, 2, 1, out);
  }

  // SVG viewBox="0 0 7 7"
  void _drawPixelSparkle(
    Canvas canvas,
    Offset origin,
    double size,
    Color color,
  ) {
    final u = size / 7.0;
    final p = Paint()..color = color;
    canvas.drawRect(
      Rect.fromLTWH(origin.dx + 3 * u, origin.dy, u, 7 * u),
      p,
    );
    canvas.drawRect(
      Rect.fromLTWH(origin.dx, origin.dy + 3 * u, 7 * u, u),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _PixelSkyBackgroundPainter old) =>
      old.progress != progress;
}

class _SubtleDotGridPainter extends CustomPainter {
  final double step;
  final int alpha;
  const _SubtleDotGridPainter({this.step = 16.0, this.alpha = 0x14});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Color.fromARGB(alpha, 0x23, 0x1F, 0x20)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    final points = <Offset>[];
    for (double x = 8; x < size.width; x += step) {
      for (double y = 8; y < size.height; y += step) {
        points.add(Offset(x, y));
      }
    }
    canvas.drawPoints(ui.PointMode.points, points, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ═══════════════════════════════════════════════════════════════════════════
// FONT HELPERS (Menggunakan font offline di folder fonts/ proyek)
// ═══════════════════════════════════════════════════════════════════════════
TextStyle _architect(
  double size, {
  Color color = _C.ink,
  double spacing = 0,
  double? height,
  List<Shadow>? shadows,
}) {
  return TextStyle(
    fontFamily: 'PermanentMarker',
    fontSize: size,
    color: color,
    letterSpacing: spacing,
    height: height,
    shadows: shadows,
  );
}

TextStyle _patrick(
  double size, {
  Color color = _C.ink,
  double? height,
  FontWeight? weight,
}) {
  return TextStyle(
    fontFamily: 'PatrickHand',
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
  );
}

TextStyle _mono(
  double size, {
  Color color = _C.ink,
  double spacing = 0,
  FontWeight? weight,
}) {
  return TextStyle(
    fontFamily: 'ShareTechMono',
    fontSize: size,
    color: color,
    letterSpacing: spacing,
    fontWeight: weight,
  );
}

// ═══════════════════════════════════════════════════════════════════════════
// ORGANIC HAND-DRAWN BORDERS (Asimetris persis CSS border-radius)
// ═══════════════════════════════════════════════════════════════════════════
class _BrandPillBorder extends OutlinedBorder {
  final double borderWidth;
  const _BrandPillBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.circular(14),
        topRight: const Radius.circular(18),
        bottomRight: const Radius.circular(14),
        bottomLeft: const Radius.circular(16),
      ),
    );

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
      _BrandPillBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _BrandPillBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _FeaturePillBorder extends OutlinedBorder {
  final double borderWidth;
  const _FeaturePillBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.circular(13),
        topRight: const Radius.circular(16),
        bottomRight: const Radius.circular(12),
        bottomLeft: const Radius.circular(15),
      ),
    );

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
      _FeaturePillBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _FeaturePillBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _MainCardBorder extends OutlinedBorder {
  final double borderWidth;
  const _MainCardBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.elliptical(22, 26),
        topRight: const Radius.elliptical(28, 20),
        bottomRight: const Radius.elliptical(20, 28),
        bottomLeft: const Radius.elliptical(26, 22),
      ),
    );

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
      _MainCardBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _MainCardBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _CtaShapeBorder extends OutlinedBorder {
  final double borderWidth;
  const _CtaShapeBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.circular(15),
        topRight: const Radius.circular(19),
        bottomRight: const Radius.circular(14),
        bottomLeft: const Radius.circular(17),
      ),
    );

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
      _CtaShapeBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _CtaShapeBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _ModalCardBorder extends OutlinedBorder {
  final double borderWidth;
  const _ModalCardBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.circular(20),
        topRight: const Radius.circular(26),
        bottomRight: const Radius.circular(18),
        bottomLeft: const Radius.circular(24),
      ),
    );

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
      _ModalCardBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _ModalCardBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}