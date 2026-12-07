// landing.dart — NEO-BRUTALISM (FULL)
// ✅ Background video full screen (perbaikan bagian bawah)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fa_icon_ext.dart';
import 'toko_akun_page.dart';
import 'glass_theme.dart';

class _C {
  static const bg      = Color(0xFFF4F4F0);
  static const white   = Color(0xFFFFFFFF);
  static const black   = Color(0xFF000000);
  static const yellow  = Color(0xFFFFD600);
  static const green   = Color(0xFF00E676);
  static const pink    = Color(0xFFFF4081);
  static const blue    = Color(0xFF2979FF);
  static const red     = Color(0xFFFF1744);
  static const cyan    = Color(0xFF00E5FF);
}

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  late VideoPlayerController _videoController;

  @override
  void initState() {
    super.initState();

    // Status bar transparan (edge-to-edge) — tidak menyembunyikan total
    // agar tampilan tetap familiar, tapi konten bisa full di belakangnya.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ));

    _videoController =
        VideoPlayerController.asset('assets/videos/banner.mp4')
          ..initialize().then((_) {
            if (!mounted) return;
            setState(() {});
            _videoController.setLooping(true);
            _videoController.setVolume(0);
            _videoController.play();
          }).catchError((e) => debugPrint("Video error: $e"));

    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _fadeAnim = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _videoController.dispose();
    super.dispose();
  }

  Future<void> _openUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      debugPrint('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.black,
      extendBody: true,
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand, // ← KUNCI: paksa Stack mengisi seluruh layar
        children: [
          // VIDEO BACKGROUND — full screen, cover seluruh layar
          Positioned.fill(
            child: _videoController.value.isInitialized
                ? SizedBox.expand(
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: _videoController.value.size.width,
                        height: _videoController.value.size.height,
                        child: VideoPlayer(_videoController),
                      ),
                    ),
                  )
                : Container(color: _C.black),
          ),
          // DARK OVERLAY
          Positioned.fill(
            child: Container(color: Colors.black.withOpacity(0.7)),
          ),
          // KONTEN — SafeArea agar tidak tertutup notch, background tetap full
          SafeArea(
            top: true,
            bottom: true,
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: _C.white,
                          border: Border.all(color: _C.black, width: 4),
                          boxShadow: const [
                            BoxShadow(color: _C.pink, offset: Offset(6, 6))
                          ],
                        ),
                        child: Image.asset(
                          'assets/images/apocalypse_logo.png',
                          width: 90,
                          height: 90,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Container(
                            width: 90,
                            height: 90,
                            color: _C.black,
                            child: const Icon(Icons.image,
                                color: Colors.white54, size: 40),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                        decoration: BoxDecoration(
                          color: _C.yellow,
                          border: Border.all(color: _C.black, width: 4),
                          boxShadow: const [
                            BoxShadow(color: _C.black, offset: Offset(6, 6))
                          ],
                        ),
                        child: const Text(
                          "WELCOME BACK",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: _C.black,
                            letterSpacing: 1,
                            fontFamily: 'Orbitron',
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _C.pink,
                          border: Border.all(color: _C.black, width: 3),
                        ),
                        child: const Text(
                          "PREMIUM TOOLS FOR YOUR DIGITAL NEEDS",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            color: _C.white,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'ShareTechMono',
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                      Row(
                        children: [
                          Expanded(
                              child: _featureChip(
                                  Icons.flash_on_rounded, "FAST", _C.green)),
                          const SizedBox(width: 10),
                          Expanded(
                              child: _featureChip(Icons.security_rounded,
                                  "SAFE", _C.blue)),
                          const SizedBox(width: 10),
                          Expanded(
                              child: _featureChip(Icons.support_agent_rounded,
                                  "24/7", _C.cyan)),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: _contactButton(
                              FontAwesomeIcons.telegram.toIcon(),
                              "Telegram",
                              "https://t.me/SQUADCIT",
                              _C.blue,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _contactButton(
                              FontAwesomeIcons.tiktok.toIcon(),
                              "TikTok",
                              "https://www.tiktok.com/@squad_cit",
                              _C.black,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        "Powered By Syahid",
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white70,
                          fontFamily: 'ShareTechMono',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 30),
                      GlassButton(
                        text: "BUY ACCOUNT",
                        icon: Icons.shopping_cart_outlined,
                        bgColor: _C.yellow,
                        textColor: _C.black,
                        onTap: () async {
                          final prefs = await SharedPreferences.getInstance();
                          final savedKey = prefs.getString('key') ?? '';
                          if (!context.mounted) return;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  TokoAkunPage(sessionKey: savedKey),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      GlassButton(
                        text: "SIGN IN NOW",
                        icon: Icons.arrow_forward_rounded,
                        bgColor: _C.green,
                        textColor: _C.black,
                        onTap: () =>
                            Navigator.pushNamed(context, "/login"),
                      ),
                      const SizedBox(height: 40), // ← beri ruang bawah ekstra
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _featureChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: _C.black, width: 3),
        boxShadow: const [BoxShadow(color: _C.black, offset: Offset(3, 3))],
      ),
      child: Column(
        children: [
          Icon(icon, color: _C.black, size: 22),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: _C.black,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              fontFamily: 'Orbitron',
            ),
          ),
        ],
      ),
    );
  }

  Widget _contactButton(IconData icon, String label, String url, Color color) {
    return GestureDetector(
      onTap: () => _openUrl(url),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: _C.white,
          border: Border.all(color: _C.black, width: 3),
          boxShadow: [BoxShadow(color: color, offset: const Offset(4, 4))],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: _C.black,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                fontFamily: 'Orbitron',
              ),
            ),
          ],
        ),
      ),
    );
  }
}