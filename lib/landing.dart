// landing.dart — GLASS THEME (font diseragamkan)
// Logika 100% dipertahankan.
// ═══════════════════════════════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fa_icon_ext.dart';
import 'toko_akun_page.dart';
import 'glass_theme.dart';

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

    _videoController = VideoPlayerController.asset('assets/videos/banner.mp4')
      ..initialize().then((_) {
        setState(() {});
        _videoController.setLooping(true);
        _videoController.play();
      }).catchError((e) {
        debugPrint("Error loading video: $e");
      });

    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut),
    );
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

  void _showPriceCatalog() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
        child: GlassCard(
          radius: 24,
          borderWidth: 1.5,
          padding: EdgeInsets.zero,
          bgColor: Colors.black.withOpacity(0.55),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                  border: Border(
                    bottom: BorderSide(
                      color: GlassPalette.border,
                      width: 1.2,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: GlassPalette.cyan.withOpacity(0.15),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: GlassPalette.cyan.withOpacity(0.6),
                          width: 1.2,
                        ),
                      ),
                      child: const Icon(Icons.diamond_outlined,
                          color: GlassPalette.cyan, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        "PRICING PLAN",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                          fontFamily: 'Orbitron',
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: const Icon(Icons.close,
                          color: GlassPalette.textSub, size: 20),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: const [
                      _PriceCard(
                        title: "MEMBER",
                        price: "20k",
                        duration: "1 Bulan",
                        icon: Icons.person_outline,
                        color: Color(0xFF90A4AE),
                      ),
                      SizedBox(height: 12),
                      _PriceCard(
                        title: "MEMBER",
                        price: "25k",
                        duration: "Permanent",
                        icon: Icons.star_outline_rounded,
                        color: Color(0xFFCFD8DC),
                      ),
                      SizedBox(height: 12),
                      _PriceCard(
                        title: "VIP",
                        price: "30k",
                        duration: "Permanent",
                        icon: Icons.handshake_outlined,
                        color: Color(0xFFAB47BC),
                      ),
                      SizedBox(height: 12),
                      _PriceCard(
                        title: "RESELLER",
                        price: "35k",
                        duration: "Permanent",
                        icon: Icons.storefront_outlined,
                        color: Color(0xFFFF9800),
                      ),
                      SizedBox(height: 12),
                      _PriceCard(
                        title: "ADMIN",
                        price: "45k",
                        duration: "Permanent",
                        icon: Icons.admin_panel_settings_outlined,
                        color: Color(0xFFEF5350),
                      ),
                      SizedBox(height: 12),
                      _PriceCard(
                        title: "OWNER",
                        price: "55k",
                        duration: "Permanent",
                        icon: Icons.workspace_premium,
                        color: Color(0xFF29B6F6),
                      ),
                      SizedBox(height: 24),
                      _ContactButton(
                        icon: Icons.send,
                        label: "Chat Admin for Order",
                        url: "https://t.me/SQUADCIT",
                        color: GlassPalette.blue,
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
      backgroundColor: GlassPalette.bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: _videoController.value.isInitialized
                ? VideoPlayer(_videoController)
                : Container(color: GlassPalette.bg),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    GlassPalette.bg.withOpacity(0.85),
                    GlassPalette.bg.withOpacity(0.4),
                    GlassPalette.bg.withOpacity(0.95),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: Column(
                  children: [
                    const Spacer(flex: 1),
                    GlassCard(
                      radius: 16,
                      borderWidth: 1.5,
                      padding: const EdgeInsets.all(4),
                      bgColor: Colors.white.withOpacity(0.05),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/images/apocalypse_logo.png',
                          width: 80,
                          height: 80,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Container(
                            width: 80,
                            height: 80,
                            color: GlassPalette.surfaceAlt,
                            child: const Icon(Icons.image,
                                color: GlassPalette.textDim, size: 40),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ShaderMask(
                      shaderCallback: (bounds) => LinearGradient(
                        colors: [
                          GlassPalette.white,
                          GlassPalette.blue.withOpacity(0.9),
                        ],
                      ).createShader(bounds),
                      child: const Text(
                        "WELCOME BACK",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.5,
                          fontFamily: 'Orbitron',
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "Premium tools for your digital needs.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                        fontFamily: 'ShareTechMono',
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: _FeatureChip(
                                icon: Icons.flash_on_rounded, label: "Fast"),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: _FeatureChip(
                                icon: Icons.security_rounded, label: "Safe"),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: _FeatureChip(
                                icon: Icons.support_agent_rounded,
                                label: "24/7"),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: _ContactButton(
                              icon: FontAwesomeIcons.telegram.toIcon(),
                              label: "Telegram",
                              url: "https://t.me/SQUADCIT",
                              color: GlassPalette.blue,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _ContactButton(
                              icon: FontAwesomeIcons.tiktok.toIcon(),
                              label: "TikTok",
                              url: "https://www.tiktok.com/@squad_cit",
                              color: GlassPalette.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Center(
                      child: Text(
                        "Powered By Syahid",
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.white54,
                          fontFamily: 'ShareTechMono',
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          GlassButton(
                            text: "BUY ACCOUNT",
                            icon: Icons.shopping_cart_outlined,
                            bgColor: GlassPalette.blue.withOpacity(0.3),
                            textColor: GlassPalette.white,
                            hasArrow: false,
                            onTap: () async {
                              final prefs =
                                  await SharedPreferences.getInstance();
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
                          const SizedBox(height: 12),
                          GlassButton(
                            text: "Sign In Now",
                            icon: Icons.arrow_forward_rounded,
                            bgColor: GlassPalette.blue,
                            textColor: GlassPalette.white,
                            onTap: () =>
                                Navigator.pushNamed(context, "/login"),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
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

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _FeatureChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 12,
      padding: const EdgeInsets.symmetric(vertical: 12),
      borderWidth: 1.2,
      bgColor: Colors.white.withOpacity(0.06),
      child: Column(
        children: [
          Icon(icon, color: GlassPalette.white, size: 20),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 9,
              fontWeight: FontWeight.w600,
              fontFamily: 'Orbitron',
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String url;
  final Color color;

  const _ContactButton({
    required this.icon,
    required this.label,
    required this.url,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final Uri uri = Uri.parse(url);
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.4), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.2),
              blurRadius: 12,
            ),
          ],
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
                fontSize: 10,
                fontWeight: FontWeight.w600,
                fontFamily: 'Orbitron',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceCard extends StatelessWidget {
  final String title;
  final String price;
  final String duration;
  final IconData icon;
  final Color color;

  const _PriceCard({
    required this.title,
    required this.price,
    required this.duration,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.5), width: 1.2),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withOpacity(0.4), width: 1),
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
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Orbitron',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  duration,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 10,
                    fontFamily: 'ShareTechMono',
                  ),
                ),
              ],
            ),
          ),
          Text(
            "Rp$price",
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              fontFamily: 'Orbitron',
            ),
          ),
        ],
      ),
    );
  }
}