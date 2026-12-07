// tools_gateway.dart — NEO-BRUTALISM COLORFUL (FULL FIX)
import 'package:flutter/material.dart';
import 'manage_server.dart';
import 'wifi_internal.dart';
import 'wifi_external.dart';
import 'ddos_panel.dart';
import 'nik_check.dart';
import 'tiktok_page.dart';
import 'instagram_page.dart';
import 'qr_gen.dart';
import 'domain_page.dart';
import 'spam_ngl.dart';
import 'riwayat_page.dart';
import 'breach_checker.dart';
import 'web_scanner.dart';
import 'ip_geo.dart';
import 'password_generator.dart';
import 'encoder_tools.dart';
import 'phone_lookup.dart';
import 'snake_game.dart';
import 'game_2048.dart';
import 'anime.dart';
import 'text_tools.dart';
import 'fake_identity.dart';
import 'plat_nomor.dart';
import 'converter_page.dart';
import 'url_shortener.dart';
import 'typosquat_checker.dart';
import 'speed_test.dart';
import 'whois_page.dart';
import 'hoxten_controller.dart';

class _C {
  static const bg      = Color(0xFFF4F4F0);
  static const white   = Color(0xFFFFFFFF);
  static const black   = Color(0xFF000000);
  static const yellow  = Color(0xFFFFD600);
  static const green   = Color(0xFF00E676);
  static const pink    = Color(0xFFFF4081);
  static const purple  = Color(0xFF7C4DFF);
  static const blue    = Color(0xFF2979FF);
  static const orange  = Color(0xFFFF9100);
  static const cyan    = Color(0xFF00E5FF);
  static const red     = Color(0xFFFF1744);
}

class ToolsPage extends StatelessWidget {
  final String sessionKey;
  final String userRole;
  final List<Map<String, dynamic>> listDoos;

  const ToolsPage({
    super.key,
    required this.sessionKey,
    required this.userRole,
    required this.listDoos,
  });

  static const Map<String, int> _toolCounts = {
    'DDoS Tools': 2,
    'Network': 3,
    'OSINT': 5,
    'Downloader': 2,
    'Utilities': 5,
    'Security': 7,
    'Games': 2,
    'Converter': 8,
    'Quick Access': 3,
  };

  @override
  Widget build(BuildContext context) {
    final totalTools = _toolCounts.values.fold(0, (a, b) => a + b);
    return Scaffold(
      backgroundColor: _C.bg,
      body: SafeArea(
        child: Column(
          children: [
            // HEADER BRUTAL
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _C.white,
                border: Border.all(color: _C.black, width: 4),
                boxShadow: const [
                  BoxShadow(color: _C.purple, offset: Offset(6, 6)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: _C.yellow,
                      border: Border.all(color: _C.black, width: 3),
                    ),
                    child: const Icon(Icons.tune_rounded,
                        color: _C.black, size: 30),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "TOOLS DASHBOARD",
                          style: TextStyle(
                            color: _C.black,
                            fontSize: 16,
                            fontFamily: 'Orbitron',
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          "Security & OSINT Suite",
                          style: TextStyle(
                            color: Colors.black54, // ✅ FIX
                            fontSize: 12,
                            fontFamily: 'ShareTechMono',
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _C.green,
                      border: Border.all(color: _C.black, width: 2),
                    ),
                    child: Text(
                      "$totalTools",
                      style: const TextStyle(
                        color: _C.black,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Orbitron',
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // GRID
            Expanded(
              child: GridView.count(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 1.05,
                children: [
                  _buildToolCard(
                    icon: Icons.flash_on_rounded,
                    title: "DDoS Tools",
                    subtitle: "Attack & Server",
                    accentColor: _C.red,
                    onTap: () => _showDDoSTools(context),
                  ),
                  _buildToolCard(
                    icon: Icons.wifi_tethering_rounded,
                    title: "Network",
                    subtitle: "WiFi & Spam",
                    accentColor: _C.orange,
                    onTap: () => _showNetworkTools(context),
                  ),
                  _buildToolCard(
                    icon: Icons.manage_search_rounded,
                    title: "OSINT",
                    subtitle: "Investigation",
                    accentColor: _C.cyan,
                    onTap: () => _showOSINTTools(context),
                  ),
                  _buildToolCard(
                    icon: Icons.cloud_download_rounded,
                    title: "Downloader",
                    subtitle: "Social Media",
                    accentColor: _C.blue,
                    onTap: () => _showDownloaderTools(context),
                  ),
                  _buildToolCard(
                    icon: Icons.handyman_rounded,
                    title: "Utilities",
                    subtitle: "Extra Tools",
                    accentColor: _C.green,
                    onTap: () => _showUtilityTools(context),
                  ),
                  _buildToolCard(
                    icon: Icons.shield_rounded,
                    title: "Security",
                    subtitle: "Breach & Scan",
                    accentColor: _C.pink,
                    onTap: () => _showSecurityTools(context),
                  ),
                  _buildToolCard(
                    icon: Icons.sports_esports_rounded,
                    title: "Games",
                    subtitle: "Mini Games",
                    accentColor: _C.yellow,
                    onTap: () => _showGames(context),
                  ),
                  _buildToolCard(
                    icon: Icons.transform_rounded,
                    title: "Converter",
                    subtitle: "Text & Units",
                    accentColor: _C.purple,
                    onTap: () => _showConverterTools(context),
                  ),
                  _buildToolCard(
                    icon: Icons.rocket_launch_rounded,
                    title: "Quick Access",
                    subtitle: "Favorites & History",
                    accentColor: _C.blue,
                    onTap: () => _showQuickAccess(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    final count = _toolCounts[title] ?? 0;
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutBack,
      builder: (context, double scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: accentColor,
            border: Border.all(color: _C.black, width: 4),
            boxShadow: const [
              BoxShadow(color: _C.black, offset: Offset(4, 4)),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _C.white,
                        border: Border.all(color: _C.black, width: 3),
                      ),
                      child: Icon(icon, color: _C.black, size: 24),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: _C.black,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          "$count",
                          style: const TextStyle(
                            color: _C.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Orbitron',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  title,
                  style: const TextStyle(
                    color: _C.black,
                    fontSize: 15,
                    fontFamily: 'Orbitron',
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  "Tap to open", // ✅ FIX: ganti dari `subtitle` + `_C.black87`
                  style: TextStyle(
                    color: Colors.black87, // ✅ FIX
                    fontSize: 11,
                    fontFamily: 'ShareTechMono',
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── BOTTOM SHEETS NEO-BRUTALISM ──
  Widget _brutalSheet(BuildContext context, String title, IconData icon,
      Color accent, List<Widget> options) {
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
      decoration: const BoxDecoration(
        color: _C.bg,
        border: Border(top: BorderSide(color: _C.black, width: 4)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: accent,
              border: Border.all(color: _C.black, width: 3),
              boxShadow: const [
                BoxShadow(color: _C.black, offset: Offset(4, 4)),
              ],
            ),
            child: Row(
              children: [
                Icon(icon, color: _C.black, size: 24),
                const SizedBox(width: 12),
                Text(title,
                    style: const TextStyle(
                      color: _C.black,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Orbitron',
                    )),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Column(children: options),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _C.white,
          border: Border.all(color: _C.black, width: 3),
          boxShadow: [BoxShadow(color: color, offset: const Offset(4, 4))],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color,
                border: Border.all(color: _C.black, width: 2),
              ),
              child: Icon(icon, color: _C.black, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: _C.black,
                  fontFamily: 'Orbitron',
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: _C.black, size: 14),
          ],
        ),
      ),
    );
  }

  void _showQuickAccess(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) =>
          _brutalSheet(ctx, "Quick Access", Icons.rocket_launch, _C.blue, [
        _buildToolOption(
          icon: Icons.history_rounded,
          label: "Riwayat Aktivitas",
          color: _C.cyan,
          onTap: () {
            Navigator.pop(ctx);
            Navigator.push(
                ctx,
                MaterialPageRoute(
                    builder: (_) =>
                        RiwayatPage(sessionKey: sessionKey, role: userRole)));
          },
        ),
        _buildToolOption(
          icon: Icons.star,
          label: "Favorites (Coming Soon)",
          color: _C.yellow,
          onTap: () => _comingSoon(ctx),
        ),
        _buildToolOption(
          icon: Icons.settings,
          label: "Settings (Coming Soon)",
          color: _C.pink,
          onTap: () => _comingSoon(ctx),
        ),
      ]),
    );
  }

  void _showDDoSTools(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) =>
          _brutalSheet(ctx, "DDoS Tools", Icons.flash_on, _C.red, [
        _buildToolOption(
          icon: Icons.flash_on,
          label: "Attack Panel",
          color: _C.red,
          onTap: () {
            Navigator.pop(ctx);
            Navigator.push(
                ctx,
                MaterialPageRoute(
                    builder: (_) => AttackPanel(
                        sessionKey: sessionKey, listDoos: listDoos)));
          },
        ),
        _buildToolOption(
          icon: Icons.dns,
          label: "Manage Server",
          color: _C.orange,
          onTap: () {
            Navigator.pop(ctx);
            Navigator.push(
                ctx,
                MaterialPageRoute(
                    builder: (_) =>
                        ManageServerPage(keyToken: sessionKey)));
          },
        ),
      ]),
    );
  }

  void _showNetworkTools(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) =>
          _brutalSheet(ctx, "Network Tools", Icons.wifi, _C.orange, [
        _buildToolOption(
          icon: Icons.newspaper_outlined,
          label: "Spam NGL",
          color: _C.pink,
          onTap: () {
            Navigator.pop(ctx);
            Navigator.push(
                ctx, MaterialPageRoute(builder: (_) => const NglPage()));
          },
        ),
        _buildToolOption(
          icon: Icons.wifi_off,
          label: "WiFi Killer (Internal)",
          color: _C.red,
          onTap: () {
            Navigator.pop(ctx);
            Navigator.push(ctx,
                MaterialPageRoute(builder: (_) => const WifiKillerPage()));
          },
        ),
        if (userRole == "vip" || userRole == "owner")
          _buildToolOption(
            icon: Icons.router,
            label: "WiFi Killer (External)",
            color: _C.purple,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(
                  ctx,
                  MaterialPageRoute(
                      builder: (_) =>
                          WifiInternalPage(sessionKey: sessionKey)));
            },
          ),
      ]),
    );
  }

  void _showOSINTTools(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) =>
          _brutalSheet(ctx, "OSINT Tools", Icons.search, _C.cyan, [
        _buildToolOption(
            icon: Icons.badge,
            label: "NIK Detail",
            color: _C.cyan,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const NikCheckerPage()));
            }),
        _buildToolOption(
            icon: Icons.domain,
            label: "Domain OSINT",
            color: _C.blue,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const DomainOsintPage()));
            }),
        _buildToolOption(
            icon: Icons.phone_android,
            label: "Phone Lookup",
            color: _C.green,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const PhoneLookupPage()));
            }),
        _buildToolOption(
            icon: Icons.manage_search,
            label: "WHOIS Lookup",
            color: _C.yellow,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const WhoisPage()));
            }),
        _buildToolOption(
            icon: Icons.find_replace,
            label: "Typosquat Checker",
            color: _C.pink,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const TyposquatPage()));
            }),
      ]),
    );
  }

  void _showDownloaderTools(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) =>
          _brutalSheet(ctx, "Downloader", Icons.download, _C.blue, [
        _buildToolOption(
            icon: Icons.video_library,
            label: "TikTok Downloader",
            color: _C.pink,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(
                  ctx,
                  MaterialPageRoute(
                      builder: (_) => const TiktokDownloaderPage()));
            }),
        _buildToolOption(
            icon: Icons.camera_alt,
            label: "Instagram Downloader",
            color: _C.purple,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(
                  ctx,
                  MaterialPageRoute(
                      builder: (_) => const InstagramDownloaderPage()));
            }),
      ]),
    );
  }

  void _showUtilityTools(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) =>
          _brutalSheet(ctx, "Utilities", Icons.build, _C.green, [
        _buildToolOption(
            icon: Icons.qr_code,
            label: "QR Generator",
            color: _C.green,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const QrGeneratorPage()));
            }),
        _buildToolOption(
            icon: Icons.public,
            label: "IP Geolocation",
            color: _C.blue,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const IpGeoPage()));
            }),
        _buildToolOption(
            icon: Icons.speed,
            label: "Speed Test",
            color: _C.yellow,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const SpeedTestPage()));
            }),
        _buildToolOption(
            icon: Icons.password,
            label: "Password Generator",
            color: _C.pink,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(
                  ctx,
                  MaterialPageRoute(
                      builder: (_) => const PasswordGeneratorPage()));
            }),
        _buildToolOption(
            icon: Icons.link,
            label: "URL Shortener",
            color: _C.cyan,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const UrlShortenerPage()));
            }),
      ]),
    );
  }

  void _showSecurityTools(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) =>
          _brutalSheet(ctx, "Security Tools", Icons.shield, _C.pink, [
        _buildToolOption(
            icon: Icons.radar,
            label: "Breach Checker",
            color: _C.red,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const BreachCheckerPage()));
            }),
        _buildToolOption(
            icon: Icons.scanner,
            label: "Web Scanner",
            color: _C.blue,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const WebScannerPage()));
            }),
        _buildToolOption(
            icon: Icons.public,
            label: "IP Geolocation",
            color: _C.cyan,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const IpGeoPage()));
            }),
        _buildToolOption(
            icon: Icons.find_replace,
            label: "Typosquat Checker",
            color: _C.yellow,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const TyposquatPage()));
            }),
        _buildToolOption(
            icon: Icons.manage_search,
            label: "WHOIS Lookup",
            color: _C.green,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const WhoisPage()));
            }),
        _buildToolOption(
            icon: Icons.speed,
            label: "Speed Test",
            color: _C.orange,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const SpeedTestPage()));
            }),
        _buildToolOption(
            icon: Icons.admin_panel_settings,
            label: "SYAHID RAT Controller",
            color: _C.purple,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const HoxtenRatPage()));
            }),
      ]),
    );
  }

  void _showGames(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) =>
          _brutalSheet(ctx, "Mini Games", Icons.sports_esports, _C.yellow, [
        _buildToolOption(
            icon: Icons.sports_esports,
            label: "Snake Game 🐍",
            color: _C.green,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const SnakeGamePage()));
            }),
        _buildToolOption(
            icon: Icons.grid_4x4,
            label: "2048 Game",
            color: _C.yellow,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const Game2048Page()));
            }),
        _buildToolOption(
            icon: Icons.video_library,
            label: "Anime Stream",
            color: _C.pink,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const HomeAnimePage()));
            }),
      ]),
    );
  }

  void _showConverterTools(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) =>
          _brutalSheet(ctx, "Converter & Tools", Icons.transform, _C.purple, [
        _buildToolOption(
            icon: Icons.currency_exchange,
            label: "Mata Uang & Satuan",
            color: _C.purple,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const ConverterPage()));
            }),
        _buildToolOption(
            icon: Icons.text_fields,
            label: "Text Tools",
            color: _C.blue,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const TextToolsPage()));
            }),
        _buildToolOption(
            icon: Icons.lock,
            label: "Encoder / Hash",
            color: _C.green,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const EncoderToolsPage()));
            }),
        _buildToolOption(
            icon: Icons.password,
            label: "Password Generator",
            color: _C.yellow,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(
                  ctx,
                  MaterialPageRoute(
                      builder: (_) => const PasswordGeneratorPage()));
            }),
        _buildToolOption(
            icon: Icons.link,
            label: "URL Shortener",
            color: _C.cyan,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const UrlShortenerPage()));
            }),
        _buildToolOption(
            icon: Icons.person_add,
            label: "Fake Identity Generator",
            color: _C.pink,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const FakeIdentityPage()));
            }),
        _buildToolOption(
            icon: Icons.phone_android,
            label: "Phone Lookup",
            color: _C.orange,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const PhoneLookupPage()));
            }),
        _buildToolOption(
            icon: Icons.directions_car,
            label: "Cek Plat Nomor",
            color: _C.red,
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const PlatNomorPage()));
            }),
      ]),
    );
  }

  void _comingSoon(BuildContext ctx) {
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(
        content: const Text('Fitur Coming Soon!',
            style: TextStyle(
                fontFamily: 'Orbitron',
                fontWeight: FontWeight.bold,
                color: _C.black)),
        backgroundColor: _C.yellow,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: const BorderSide(color: _C.black, width: 3),
        ),
      ),
    );
  }
}