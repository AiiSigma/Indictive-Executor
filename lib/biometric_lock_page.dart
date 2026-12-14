// biometric_lock_page.dart — ABOUT !ndictiveCore | AiiSigma (SKETCHBOOK EDITION)
// ═══════════════════════════════════════════════════════════════════════════
// Porting 1:1 dari desain HTML "About — !ndictiveCore | AiiSigma"
// ✅ Semua gambar menggunakan aset lokal (assets/images/...) dengan fallback aman
// ✅ Kartu asimetris bergaris tangan, speech bubble, meteran bergaris, & kertas bergaris
// ✅ Transisi halaman Splash Screen menuju VideoSplashPage
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'video_splash_page.dart';

// ═══════════════════════════════════════════════════════════════════════════
// KONFIGURASI ASSET LOKAL & LINK (Ubah nama file di folder assets/images/)
// ═══════════════════════════════════════════════════════════════════════════
const String kAboutBannerAsset = 'assets/images/bg_rat_control.jpg';
const String kDevAvatarAsset = 'assets/images/bg_manage_sender.jpg';
const String kAvatarFrameAsset = 'assets/images/avatar_frame.webp';
const String kAppLogoAsset = 'assets/images/apocalypse_logo.png';
const String kTelegramChannelUrl = 'https://t.me/indictivex';

// ═══════════════════════════════════════════════════════════════════════════
// PALET WARNA HAND-DRAWN SKETCHBOOK — persis dari :root CSS HTML
// ═══════════════════════════════════════════════════════════════════════════
class _C {
  static const paper = Color(0xFFFCF8F2); // --paper
  static const paperCard = Color(0xFFFFFDF9); // --paper-card
  static const paperTint = Color(0xFFF3ECE0); // --paper-tint
  static const ink = Color(0xFF231F20); // --ink
  static const inkSoft = Color(0xFF5A534E); // --ink-soft
  static const moss = Color(0xFF4E7A51); // --moss
  static const mossLight = Color(0xFFDCEAD8); // --moss-light
  static const amber = Color(0xFFF4B942); // --amber
  static const amberLight = Color(0xFFFFF1CC); // --amber-light
  static const coral = Color(0xFFE86F58); // --coral
  static const telegramBg = Color(0xFFD9F0F7); // --telegram-bg
  static const bannerFallback = Color(0xFFCBE4D6);
}

class BiometricLockPage extends StatefulWidget {
  final Widget? nextPage;
  final VoidCallback? onContinue;

  const BiometricLockPage({
    super.key,
    this.nextPage,
    this.onContinue,
  });

  @override
  State<BiometricLockPage> createState() => _BiometricLockPageState();
}

class _BiometricLockPageState extends State<BiometricLockPage>
    with TickerProviderStateMixin {
  bool _showSplashOverlay = false;
  bool _isNavigating = false;

  late final AnimationController _entranceCtrl;
  late final Animation<double> _entranceFade;
  late final AnimationController _spinnerCtrl;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _entranceFade = CurvedAnimation(
      parent: _entranceCtrl,
      curve: Curves.easeOutCubic,
    );
    _entranceCtrl.forward();

    _spinnerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _spinnerCtrl.dispose();
    super.dispose();
  }

  // ═════════════════════════════════════════════════════════════════════════
  // TOAST STICKY NOTE (persis #toastNote di HTML)
  // ═════════════════════════════════════════════════════════════════════════
  void _showToast(String message) {
    if (!mounted) return;
    final overlay = OverlayEntry(
      builder: (_) => _SketchToastNote(message: message),
    );
    Overlay.of(context, rootOverlay: true).insert(overlay);
    Future.delayed(const Duration(milliseconds: 2200), overlay.remove);
  }

  // ═════════════════════════════════════════════════════════════════════════
  // AKSI TOMBOL: JOIN TELEGRAM & LANJUTKAN KE SPLASH
  // ═════════════════════════════════════════════════════════════════════════
  Future<void> _openTelegramChannel() async {
    try {
      final uri = Uri.parse(kTelegramChannelUrl);
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await Clipboard.setData(const ClipboardData(text: kTelegramChannelUrl));
        _showToast('Link Telegram disalin ke clipboard!');
      }
    } catch (_) {
      await Clipboard.setData(const ClipboardData(text: kTelegramChannelUrl));
      _showToast('Link Telegram disalin ke clipboard!');
    }
  }

  Future<void> _goToSplashPage() async {
    if (_isNavigating) return;
    setState(() {
      _showSplashOverlay = true;
      _isNavigating = true;
    });
    _spinnerCtrl.repeat();

    await Future.delayed(const Duration(milliseconds: 750));
    if (!mounted || !_showSplashOverlay) return;

    _spinnerCtrl.stop();
    if (widget.onContinue != null) {
      widget.onContinue!();
      return;
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, __, ___) =>
            widget.nextPage ?? const VideoSplashPage(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  void _backToAboutPage() {
    _spinnerCtrl.stop();
    setState(() {
      _showSplashOverlay = false;
      _isNavigating = false;
    });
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
        children: [
          // 1. Latar kertas buku sketsa (pola titik-titik + gradasi hangat)
          const Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _SketchbookPaperPainter()),
            ),
          ),

          // 2. Konten utama scrollable
          FadeTransition(
            opacity: _entranceFade,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTopBanner(topInset),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildProfileTopRow(),
                        const SizedBox(height: 12),
                        _buildIdentityBlock(),
                        const SizedBox(height: 16),
                        _buildActionButtonsRow(),
                        const SizedBox(height: 16),
                        _buildAppSpotlightCard(),
                        const SizedBox(height: 16),
                        _buildAboutNotebookCard(),
                        const SizedBox(height: 16),
                        _buildDeveloperNoteCard(),
                        const SizedBox(height: 14),
                        _buildSketchFooter(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Overlay Transisi Menuju Video Splash Screen
          if (_showSplashOverlay)
            Positioned.fill(
              child: _buildSplashTransitionOverlay(),
            ),
        ],
      ),
    );
  }

  // ─── 1. TOP BANNER DENGAN ASET LOKAL & AKSEN DAUN HAND-DRAWN ───
  Widget _buildTopBanner(double topInset) {
    final bannerHeight = 165.0 + topInset;

    return Container(
      height: bannerHeight,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: _C.bannerFallback,
        border: Border(
          bottom: BorderSide(color: _C.ink, width: 3),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Gambar Banner Lokal (assets/images/...)
          Image.asset(
            kAboutBannerAsset,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (_, __, ___) => Container(
              color: _C.bannerFallback,
              child: Center(
                child: Text(
                  'Banner • !ndictiveCore',
                  style: _architect(20, color: _C.ink),
                ),
              ),
            ),
          ),

          // Gradasi tipis agar pill navigasi tetap kontras terbaca
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x40231F20),
                  Color(0x00231F20),
                  Color(0x2E231F20),
                ],
                stops: [0.0, 0.48, 1.0],
              ),
            ),
          ),

          // Hiasan Daun Hand-Drawn Sudut Kanan Atas
          Positioned(
            top: topInset > 0 ? topInset - 4 : -4,
            right: -4,
            child: const IgnorePointer(
              child: SizedBox(
                width: 92,
                height: 74,
                child: CustomPaint(painter: _BannerLeafPainter()),
              ),
            ),
          ),

          // Bar Navigasi Atas (.top-nav-pill)
          Positioned(
            top: topInset + 14,
            left: 14,
            right: 14,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: ShapeDecoration(
                    color: _C.paperCard,
                    shadows: const [
                      BoxShadow(color: _C.ink, offset: Offset(2, 3)),
                    ],
                    shape: _NavTagBorder(borderWidth: 2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('✎', style: _mono(12, weight: FontWeight.w700)),
                      const SizedBox(width: 6),
                      Text(
                        'About !ndictiveCore',
                        style: _mono(11, weight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── 2. FOTO PROFIL DEVELOPER (ASET LOKAL) & SPEECH BUBBLE ───
  Widget _buildProfileTopRow() {
    return Transform.translate(
      offset: const Offset(0, -34),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Avatar Holder (96x96 + optional 118x118 frame overlay)
            SizedBox(
              width: 96,
              height: 96,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: ShapeDecoration(
                      color: _C.amberLight,
                      shadows: const [
                        BoxShadow(color: _C.ink, offset: Offset(3, 4)),
                      ],
                      shape: _OrganicAvatarBorder(borderWidth: 3),
                    ),
                    child: ClipPath(
                      clipper: _OrganicAvatarClipper(),
                      child: Image.asset(
                        kDevAvatarAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: _C.mossLight,
                          alignment: Alignment.center,
                          child: Text('Aii', style: _architect(26)),
                        ),
                      ),
                    ),
                  ),

                  // Overlay Avatar Frame (.png / .webp lokal opsional)
                  Positioned(
                    width: 118,
                    height: 118,
                    child: IgnorePointer(
                      child: Image.asset(
                        kAvatarFrameAsset,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 16),

            // Speech Bubble Quote di samping avatar
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: ShapeDecoration(
                        color: _C.paperCard,
                        shadows: const [
                          BoxShadow(color: _C.ink, offset: Offset(3, 3)),
                        ],
                        shape: _SpeechBubbleBorder(borderWidth: 2.2),
                      ),
                      child: RichText(
                        text: TextSpan(
                          style: _patrick(14.5, height: 1.32),
                          children: const [
                            TextSpan(
                              text: 'Developer kok jual project??',
                            ),
                            TextSpan(
                              text: '!ndictiveCore',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                            TextSpan(text: '.”'),
                          ],
                        ),
                      ),
                    ),

                    // Segitiga ekor speech bubble di kiri bawah
                    const Positioned(
                      left: -7,
                      bottom: 13,
                      child: SizedBox(
                        width: 12,
                        height: 14,
                        child: CustomPaint(painter: _SpeechTailPainter()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── IDENTITAS DEVELOPER (NAMA, HANDLE, & MINI BADGES) ───
  Widget _buildIdentityBlock() {
    return Transform.translate(
      offset: const Offset(0, -22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(
                'AiiSigma',
                style: _architect(26, spacing: 0.5, height: 1.1),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: _C.mossLight,
                  border: Border.all(color: _C.ink, width: 2),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(color: _C.ink, offset: Offset(2, 2)),
                  ],
                ),
                child: Text(
                  'DEVELOPER',
                  style: _mono(11, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '@AiiSigmaa • creator of !ndictiveCore',
            style: _mono(12, color: _C.inkSoft),
          ),
          const SizedBox(height: 10),

          // Badge Strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _C.paperTint,
              border: Border.all(color: _C.ink, width: 2),
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(color: _C.ink, offset: Offset(2, 3)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _miniBadge(
                  bg: const Color(0xFFE2F3F6),
                  icon: Icons.bolt_rounded,
                ),
                const SizedBox(width: 8),
                _miniBadge(
                  bg: const Color(0xFFDCEAD8),
                  icon: Icons.eco_rounded,
                ),
                const SizedBox(width: 8),
                _miniBadge(
                  bg: const Color(0xFFFFF1CC),
                  icon: Icons.edit_rounded,
                ),
                const SizedBox(width: 8),
                _miniBadge(
                  bg: const Color(0xFFFADBD8),
                  icon: Icons.build_rounded,
                ),
                const SizedBox(width: 10),
                Text(
                  'BUILD 2026',
                  style: _mono(11, weight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniBadge({required Color bg, required IconData icon}) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: _C.ink, width: 1.8),
      ),
      child: Icon(icon, size: 14, color: _C.ink),
    );
  }

  // ─── 3. TOMBOL AKSI: JOIN TELEGRAM & LANJUTKAN KE SPLASH ───
  Widget _buildActionButtonsRow() {
    return Transform.translate(
      offset: const Offset(0, -18),
      child: Row(
        children: [
          Expanded(
            child: _SketchActionButton(
              bg: _C.telegramBg,
              leading: const SizedBox(
                width: 18,
                height: 18,
                child: CustomPaint(painter: _TelegramPlanePainter()),
              ),
              label: 'Join Telegram',
              onTap: _openTelegramChannel,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _SketchActionButton(
              bg: _C.mossLight,
              label: 'Lanjutkan',
              trailing: const Icon(
                Icons.arrow_forward_rounded,
                size: 19,
                color: _C.ink,
              ),
              onTap: _goToSplashPage,
            ),
          ),
        ],
      ),
    );
  }

  // ─── 4. KARTU PROFIL APLIKASI (!ndictiveCore DENGAN ASET LOKAL LOGO) ───
  Widget _buildAppSpotlightCard() {
    return Transform.translate(
      offset: const Offset(0, -18),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: ShapeDecoration(
          color: _C.paperCard,
          shadows: const [BoxShadow(color: _C.ink, offset: Offset(4, 5))],
          shape: _SketchCardBorder(borderWidth: 2.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card Eyebrow
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'APPLICATION CORE',
                  style: _mono(
                    11,
                    color: _C.inkSoft,
                    weight: FontWeight.w700,
                    spacing: 0.6,
                  ),
                ),
                Text(
                  'v1.0 • STABLE',
                  style: _mono(
                    11,
                    color: _C.inkSoft,
                    weight: FontWeight.w700,
                    spacing: 0.6,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Logo & Title Row
            Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: ShapeDecoration(
                    color: _C.amberLight,
                    shadows: const [
                      BoxShadow(color: _C.ink, offset: Offset(3, 3)),
                    ],
                    shape: _AppLogoBorder(borderWidth: 2.5),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(14),
                      topRight: Radius.circular(18),
                      bottomRight: Radius.circular(13),
                      bottomLeft: Radius.circular(16),
                    ),
                    child: Image.asset(
                      kAppLogoAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: _C.amber,
                        alignment: Alignment.center,
                        child: Text('!C', style: _architect(22)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '!ndictiveCore',
                        style: _architect(22, height: 1.15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Smart Core Engine & Personal Utility Suite',
                        style: _patrick(15, color: _C.inkSoft),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Engine Meter
            const SizedBox(height: 12),
            Container(
              height: 10,
              width: double.infinity,
              decoration: BoxDecoration(
                color: _C.paperTint,
                border: Border.all(color: _C.ink, width: 2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: 0.85,
                  child: Container(
                    decoration: const BoxDecoration(
                      border: Border(
                        right: BorderSide(color: _C.ink, width: 2),
                      ),
                    ),
                    child: const CustomPaint(
                      painter: _MossStripesPainter(),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'CORE MODULE: ACTIVE',
                  style: _mono(10, color: _C.inkSoft),
                ),
                Text(
                  'HANDCRAFTED BY AIISIGMA',
                  style: _mono(10, color: _C.inkSoft),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── 5. KARTU TENTANG APLIKASI (KERTAS BERGARIS) ───
  Widget _buildAboutNotebookCard() {
    return Transform.translate(
      offset: const Offset(0, -18),
      child: Container(
        decoration: ShapeDecoration(
          color: _C.paperCard,
          shadows: const [BoxShadow(color: _C.ink, offset: Offset(4, 5))],
          shape: _SketchCardBorder(borderWidth: 2.5),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.elliptical(18, 22),
            topRight: Radius.elliptical(24, 16),
            bottomRight: Radius.elliptical(16, 24),
            bottomLeft: Radius.elliptical(22, 18),
          ),
          child: CustomPaint(
            painter: const _NotebookRuledLinesPainter(step: 28),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section Heading Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2,
                    ),
                    decoration: ShapeDecoration(
                      color: _C.amberLight,
                      shadows: const [
                        BoxShadow(color: _C.ink, offset: Offset(2, 2)),
                      ],
                      shape: _HeadingTagBorder(borderWidth: 2),
                    ),
                    child: Text(
                      'Tentang !ndictiveCore',
                      style: _architect(18),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // About Text
                  RichText(
                    text: TextSpan(
                      style: _patrick(16, height: 1.75),
                      children: const [
                        TextSpan(
                          text: '!ndictiveCore',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                        TextSpan(
                          text:
                              ' adalah proyek aplikasi yang dikembangkan oleh ',
                        ),
                        TextSpan(
                          text: 'AiiSigma',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                        TextSpan(
                          text:
                              ' dengan fokus pada kecepatan, keamanan inti sistem, dan antarmuka yang ringan namun berkarakter.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Feature Checklist
                  _buildChecklistRow('Arsitektur inti ringan & responsif'),
                  _buildChecklistRow('Proteksi akses & kontrol sistem terpadu'),
                  _buildChecklistRow(
                    'Dirancang khusus dengan sentuhan personal',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChecklistRow(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: _C.mossLight,
              border: Border.all(color: _C.ink, width: 2),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Center(
              child: Text(
                '✓',
                style: _patrick(12, weight: FontWeight.w900, height: 1.0),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: _patrick(16, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }

  // ─── 6. CATATAN DEVELOPER & FOOTER SKETCH ───
  Widget _buildDeveloperNoteCard() {
    return Transform.translate(
      offset: const Offset(0, -18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: ShapeDecoration(
          color: _C.paperTint,
          shadows: const [BoxShadow(color: _C.ink, offset: Offset(4, 5))],
          shape: _SketchCardBorder(borderWidth: 2.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'DEVELOPER NOTE',
                  style: _mono(
                    11,
                    color: _C.inkSoft,
                    weight: FontWeight.w700,
                    spacing: 0.6,
                  ),
                ),
                Text(
                  '✎ AIISIGMA',
                  style: _mono(
                    11,
                    color: _C.inkSoft,
                    weight: FontWeight.w700,
                    spacing: 0.6,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            RichText(
              text: TextSpan(
                style: _patrick(15.5, height: 1.45),
                children: const [
                  TextSpan(text: '“Terima kasih sudah menggunakan '),
                  TextSpan(
                    text: '!ndictiveCore',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  TextSpan(
                    text:
                        '. Gabung ke channel Telegram untuk info pembaruan versi terbaru!”',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSketchFooter() {
    return Transform.translate(
      offset: const Offset(0, -16),
      child: Center(
        child: Text(
          '~ sketched & coded by AiiSigma • !ndictiveCore ~',
          textAlign: TextAlign.center,
          style: _gochi(18, color: _C.inkSoft),
        ),
      ),
    );
  }

  // ─── OVERLAY TRANSISI MENUJU VIDEO SPLASH SCREEN ───
  Widget _buildSplashTransitionOverlay() {
    return Container(
      color: _C.paper,
      child: CustomPaint(
        painter: const _SketchbookPaperPainter(),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxWidth: 340),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              decoration: ShapeDecoration(
                color: _C.paperCard,
                shadows: const [
                  BoxShadow(color: _C.ink, offset: Offset(6, 6)),
                ],
                shape: _SketchCardBorder(borderWidth: 3),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RotationTransition(
                    turns: _spinnerCtrl,
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: CustomPaint(painter: _SketchSpinnerPainter()),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _C.mossLight,
                      border: Border.all(color: _C.ink, width: 2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'MEMUAT SPLASH SCREEN',
                      style: _mono(10, weight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('!ndictiveCore', style: _architect(22)),
                  const SizedBox(height: 6),
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: _patrick(15, color: _C.inkSoft, height: 1.4),
                      children: const [
                        TextSpan(text: 'Mengarahkan ke halaman '),
                        TextSpan(
                          text: 'Video Splash',
                          style: TextStyle(
                            color: _C.ink,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        TextSpan(text: '...'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _SketchActionButton(
                    bg: _C.mossLight,
                    leading: const Icon(
                      Icons.arrow_back_rounded,
                      size: 18,
                      color: _C.ink,
                    ),
                    label: 'Kembali ke Halaman About',
                    onTap: _backToAboutPage,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// TOMBOL AKSI SKETCH DENGAN EFEK TEKAN TACTILE (.sketch-btn:active)
// ═══════════════════════════════════════════════════════════════════════════
class _SketchActionButton extends StatefulWidget {
  final Color bg;
  final String label;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback onTap;

  const _SketchActionButton({
    required this.bg,
    required this.label,
    required this.onTap,
    this.leading,
    this.trailing,
  });

  @override
  State<_SketchActionButton> createState() => _SketchActionButtonState();
}

class _SketchActionButtonState extends State<_SketchActionButton> {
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: ShapeDecoration(
          color: widget.bg,
          shadows: [
            BoxShadow(
              color: _C.ink,
              offset: _pressed ? const Offset(1, 1) : const Offset(3, 3),
            ),
          ],
          shape: _WobblyButtonBorder(borderWidth: 2.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.leading != null) ...[
              widget.leading!,
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _patrick(16, weight: FontWeight.w900),
              ),
            ),
            if (widget.trailing != null) ...[
              const SizedBox(width: 6),
              widget.trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

class _SketchToastNote extends StatelessWidget {
  final String message;
  const _SketchToastNote({required this.message});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: _C.amberLight,
                border: Border.all(color: _C.ink, width: 2.5),
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(color: _C.ink, offset: Offset(4, 4)),
                ],
              ),
              child: Text(
                message,
                style: _patrick(15, weight: FontWeight.w900),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// FONT HELPERS (Menggunakan font offline di folder fonts/ proyek)
// ═══════════════════════════════════════════════════════════════════════════
TextStyle _architect(
  double size, {
  Color color = _C.ink,
  double spacing = 0,
  double? height,
}) {
  return TextStyle(
    fontFamily: 'PermanentMarker',
    fontSize: size,
    color: color,
    letterSpacing: spacing,
    height: height,
  );
}

TextStyle _gochi(
  double size, {
  Color color = _C.ink,
  double? height,
}) {
  return TextStyle(
    fontFamily: 'GochiHand',
    fontSize: size,
    color: color,
    height: height,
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
// CUSTOM PAINTERS
// ═══════════════════════════════════════════════════════════════════════════

// ─── Latar kertas buku sketsa (polka dots + gradasi halus) ───
class _SketchbookPaperPainter extends CustomPainter {
  const _SketchbookPaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final gradPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0x0DF4B942),
          Color(0x0F4E7A51),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, gradPaint);

    final dotPaint = Paint()
      ..color = const Color(0x1C231F20)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    const step = 20.0;
    final points = <Offset>[];
    for (double x = 0; x < size.width; x += step) {
      for (double y = 0; y < size.height; y += step) {
        points.add(Offset(x, y));
      }
    }
    canvas.drawPoints(ui.PointMode.points, points, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Hiasan daun hand-drawn di sudut kanan atas banner ───
class _BannerLeafPainter extends CustomPainter {
  const _BannerLeafPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 100.0;
    final sy = size.height / 80.0;

    final stemPaint = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    final stem = Path()
      ..moveTo(100 * sx, 8 * sy)
      ..quadraticBezierTo(68 * sx, 24 * sy, 44 * sx, 14 * sy)
      ..moveTo(74 * sx, 17 * sy)
      ..quadraticBezierTo(60 * sx, 36 * sy, 50 * sx, 40 * sy);
    canvas.drawPath(stem, stemPaint);

    final leafStroke = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    final coralLeaf = Path()
      ..moveTo(44 * sx, 14 * sy)
      ..cubicTo(34 * sx, 6 * sy, 25 * sx, 14 * sy, 36 * sx, 22 * sy)
      ..cubicTo(42 * sx, 25 * sy, 44 * sx, 14 * sy, 44 * sx, 14 * sy)
      ..close();
    canvas.drawPath(coralLeaf, Paint()..color = _C.coral);
    canvas.drawPath(coralLeaf, leafStroke);

    final amberLeaf = Path()
      ..moveTo(50 * sx, 40 * sy)
      ..cubicTo(42 * sx, 48 * sy, 49 * sx, 58 * sy, 57 * sx, 50 * sy)
      ..cubicTo(60 * sx, 45 * sy, 50 * sx, 40 * sy, 50 * sx, 40 * sy)
      ..close();
    canvas.drawPath(amberLeaf, Paint()..color = _C.amber);
    canvas.drawPath(amberLeaf, leafStroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Ekor speech bubble di kiri bawah ───
class _SpeechTailPainter extends CustomPainter {
  const _SpeechTailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height * 0.52)
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(path, Paint()..color = _C.paperCard);

    final stroke = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final borderPath = Path()
      ..moveTo(size.width - 1, 0)
      ..lineTo(0, size.height * 0.52)
      ..lineTo(size.width - 1, size.height);
    canvas.drawPath(borderPath, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Ikon pesawat kertas Telegram (SVG path persis dari HTML) ───
class _TelegramPlanePainter extends CustomPainter {
  const _TelegramPlanePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24.0;
    final sy = size.height / 24.0;

    final paint = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(21.5 * sx, 3.5 * sy)
      ..lineTo(2.5 * sx, 10.8 * sy)
      ..lineTo(9.5 * sx, 13.5 * sy)
      ..lineTo(18.5 * sx, 6.5 * sy)
      ..lineTo(11.5 * sx, 15.0 * sy)
      ..lineTo(11.5 * sx, 20.5 * sy)
      ..lineTo(15.2 * sx, 16.8 * sy)
      ..lineTo(19.2 * sx, 19.8 * sy)
      ..lineTo(21.5 * sx, 3.5 * sy)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Garis belang-belang hijau meteran progres (.meter-fill) ───
class _MossStripesPainter extends CustomPainter {
  const _MossStripesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _C.moss);
    final altPaint = Paint()
      ..color = const Color(0xFF689B6C)
      ..strokeWidth = 4.2;
    const step = 8.5;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        altPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Garis horizontal buku catatan (.about-notebook) ───
class _NotebookRuledLinesPainter extends CustomPainter {
  final double step;
  const _NotebookRuledLinesPainter({this.step = 28.0});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x4778B7C5)
      ..strokeWidth = 1.0;
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _NotebookRuledLinesPainter old) =>
      old.step != step;
}

// ─── Spinner Sketsa di Overlay Splash ───
class _SketchSpinnerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 4) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = _C.paperTint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi / 2,
      false,
      Paint()
        ..color = _C.moss
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      0,
      math.pi / 2,
      false,
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ═══════════════════════════════════════════════════════════════════════════
// ORGANIC HAND-DRAWN BORDERS & CLIPPERS
// ═══════════════════════════════════════════════════════════════════════════
Path _organicAvatarPath(Rect rect) {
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

class _OrganicAvatarClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _organicAvatarPath(Offset.zero & size);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _OrganicAvatarBorder extends OutlinedBorder {
  final double borderWidth;
  const _OrganicAvatarBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _organicAvatarPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _organicAvatarPath(rect),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _OrganicAvatarBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _OrganicAvatarBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _SketchCardBorder extends OutlinedBorder {
  final double borderWidth;
  const _SketchCardBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.elliptical(18, 22),
        topRight: const Radius.elliptical(24, 16),
        bottomRight: const Radius.elliptical(16, 24),
        bottomLeft: const Radius.elliptical(22, 18),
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
      _SketchCardBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _SketchCardBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _WobblyButtonBorder extends OutlinedBorder {
  final double borderWidth;
  const _WobblyButtonBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.elliptical(20, 14),
        topRight: const Radius.elliptical(14, 18),
        bottomRight: const Radius.elliptical(18, 14),
        bottomLeft: const Radius.elliptical(14, 20),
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
      _WobblyButtonBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _WobblyButtonBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _SpeechBubbleBorder extends OutlinedBorder {
  final double borderWidth;
  const _SpeechBubbleBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.circular(16),
        topRight: const Radius.circular(20),
        bottomRight: const Radius.circular(18),
        bottomLeft: const Radius.circular(14),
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
      _SpeechBubbleBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _SpeechBubbleBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _NavTagBorder extends OutlinedBorder {
  final double borderWidth;
  const _NavTagBorder({required this.borderWidth});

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
      _NavTagBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) => _NavTagBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _AppLogoBorder extends OutlinedBorder {
  final double borderWidth;
  const _AppLogoBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.circular(16),
        topRight: const Radius.circular(20),
        bottomRight: const Radius.circular(15),
        bottomLeft: const Radius.circular(18),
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
      _AppLogoBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) => _AppLogoBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _HeadingTagBorder extends OutlinedBorder {
  final double borderWidth;
  const _HeadingTagBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.circular(10),
        topRight: const Radius.circular(14),
        bottomRight: const Radius.circular(10),
        bottomLeft: const Radius.circular(12),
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
      _HeadingTagBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _HeadingTagBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}