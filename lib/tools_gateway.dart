import 'dart:ui';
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

class ToolsPage extends StatefulWidget {
  final String sessionKey;
  final String userRole;
  final List<Map<String, dynamic>> listDoos;

  const ToolsPage({
    super.key,
    required this.sessionKey,
    required this.userRole,
    required this.listDoos,
  });

  @override
  State<ToolsPage> createState() => _ToolsPageState();
}

class _ToolsPageState extends State<ToolsPage> {
  int _expandedIndex = -1;

  // ===== TEMA WARNA (Cyber Red Glass) =====
  final Color bgDark = const Color(0xFF050505);
  final Color glassBg = const Color(0x8C141417); // Transparan tipis
  final Color primaryRed = const Color(0xFFFF3B3B);
  final Color textWhite = Colors.white;
  final Color textMuted = Colors.grey.shade400;
  final Color textFaint = Colors.grey.shade600;
  final Color borderColor = const Color(0xFF27272A);

  late List<Map<String, dynamic>> categories;

  @override
  void initState() {
    super.initState();
    _initCategories();
  }

  void _initCategories() {
    categories = [
      {
        'title': 'DDoS Tools',
        'subtitle': 'Attack & Server',
        'icon': Icons.flash_on_rounded,
        'color': const Color(0xFFFF3B3B),
        'tools': [
          {'icon': Icons.flash_on, 'label': 'Attack Panel', 'page': AttackPanel(sessionKey: widget.sessionKey, listDoos: widget.listDoos)},
          {'icon': Icons.dns, 'label': 'Manage Server', 'page': ManageServerPage(keyToken: widget.sessionKey)},
        ]
      },
      {
        'title': 'Network',
        'subtitle': 'WiFi & Spam',
        'icon': Icons.wifi_tethering_rounded,
        'color': const Color(0xFFF97316),
        'tools': [
          {'icon': Icons.newspaper_outlined, 'label': 'Spam NGL', 'page': const NglPage()},
          {'icon': Icons.wifi_off, 'label': 'WiFi Killer (Int)', 'page': const WifiKillerPage()},
          if (widget.userRole == "vip" || widget.userRole == "owner")
            {'icon': Icons.router, 'label': 'WiFi Killer (Ext)', 'page': WifiInternalPage(sessionKey: widget.sessionKey)},
        ]
      },
      {
        'title': 'OSINT',
        'subtitle': 'Investigation',
        'icon': Icons.manage_search_rounded,
        'color': const Color(0xFF3B82F6),
        'tools': [
          {'icon': Icons.badge, 'label': 'NIK Detail', 'page': const NikCheckerPage()},
          {'icon': Icons.domain, 'label': 'Domain OSINT', 'page': const DomainOsintPage()},
          {'icon': Icons.phone_android, 'label': 'Phone Lookup', 'page': const PhoneLookupPage()},
          {'icon': Icons.manage_search, 'label': 'WHOIS Lookup', 'page': const WhoisPage()},
          {'icon': Icons.find_replace, 'label': 'Typosquat', 'page': const TyposquatPage()},
        ]
      },
      {
        'title': 'Downloader',
        'subtitle': 'Social Media',
        'icon': Icons.cloud_download_rounded,
        'color': const Color(0xFF06B6D4),
        'tools': [
          {'icon': Icons.video_library, 'label': 'TikTok DL', 'page': const TiktokDownloaderPage()},
          {'icon': Icons.camera_alt, 'label': 'IG Downloader', 'page': const InstagramDownloaderPage()},
        ]
      },
      {
        'title': 'Utilities',
        'subtitle': 'Extra Tools',
        'icon': Icons.handyman_rounded,
        'color': const Color(0xFF34D399),
        'tools': [
          {'icon': Icons.qr_code, 'label': 'QR Generator', 'page': const QrGeneratorPage()},
          {'icon': Icons.public, 'label': 'IP Location', 'page': const IpGeoPage()},
          {'icon': Icons.speed, 'label': 'Speed Test', 'page': const SpeedTestPage()},
          {'icon': Icons.password, 'label': 'Pass Gen', 'page': const PasswordGeneratorPage()},
          {'icon': Icons.link, 'label': 'URL Short', 'page': const UrlShortenerPage()},
        ]
      },
      {
        'title': 'Security',
        'subtitle': 'Breach & Scan',
        'icon': Icons.shield_rounded,
        'color': const Color(0xFFA78BFA),
        'tools': [
          {'icon': Icons.radar, 'label': 'Breach Check', 'page': const BreachCheckerPage()},
          {'icon': Icons.scanner, 'label': 'Web Scanner', 'page': const WebScannerPage()},
          {'icon': Icons.shield, 'label': 'RAT Control', 'page': const HoxtenRatPage()},
          {'icon': Icons.public, 'label': 'IP Location', 'page': const IpGeoPage()},
        ]
      },
      {
        'title': 'Games',
        'subtitle': 'Mini Games',
        'icon': Icons.sports_esports_rounded,
        'color': const Color(0xFFFACC15),
        'tools': [
          {'icon': Icons.sports_esports, 'label': 'Snake Game 🐍', 'page': const SnakeGamePage()},
          {'icon': Icons.grid_4x4, 'label': '2048 Game', 'page': const Game2048Page()},
          {'icon': Icons.video_library, 'label': 'Anime Stream', 'page': const HomeAnimePage()},
        ]
      },
      {
        'title': 'Converter',
        'subtitle': 'Text & Units',
        'icon': Icons.transform_rounded,
        'color': const Color(0xFFE2E8F0),
        'tools': [
          {'icon': Icons.currency_exchange, 'label': 'Currency', 'page': const ConverterPage()},
          {'icon': Icons.text_fields, 'label': 'Text Tools', 'page': const TextToolsPage()},
          {'icon': Icons.lock, 'label': 'Encoder', 'page': const EncoderToolsPage()},
          {'icon': Icons.password, 'label': 'Pass Gen', 'page': const PasswordGeneratorPage()},
          {'icon': Icons.link, 'label': 'URL Short', 'page': const UrlShortenerPage()},
          {'icon': Icons.person_add, 'label': 'Fake Identity', 'page': const FakeIdentityPage()},
          {'icon': Icons.phone_android, 'label': 'Phone Lookup', 'page': const PhoneLookupPage()},
          {'icon': Icons.directions_car, 'label': 'Cek Plat', 'page': const PlatNomorPage()},
        ]
      },
      {
        'title': 'Quick Access',
        'subtitle': 'Favorites & History',
        'icon': Icons.rocket_launch_rounded,
        'color': const Color(0xFFFF3B3B),
        'tools': [
          {'icon': Icons.history, 'label': 'History', 'page': RiwayatPage(sessionKey: widget.sessionKey, role: widget.userRole)},
          {'icon': Icons.star, 'label': 'Favorites', 'toast': true},
          {'icon': Icons.settings, 'label': 'Settings', 'toast': true},
        ]
      },
    ];
  }

  void _toggleExpand(int index) {
    setState(() {
      _expandedIndex = _expandedIndex == index ? -1 : index;
    });
  }

  @override
  Widget build(BuildContext context) {
    int totalTools = categories.fold(0, (sum, cat) => sum + (cat['tools'] as List).length);

    return Scaffold(
      backgroundColor: bgDark,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(totalTools),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: categories.length,
                itemBuilder: (context, index) => _buildAccordionItem(index),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── HEADER ────────────────────────────────────────────────
  Widget _buildHeader(int totalTools) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xB3000000), // 70% Hitam Pekat
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
        border: Border(bottom: BorderSide(color: borderColor)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFFF3B3B), Color(0xFF8B1A1A)]),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFF3B3B).withOpacity(0.3)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF3B3B).withOpacity(0.4),
                  blurRadius: 12,
                )
              ],
            ),
            child: const Icon(Icons.tune_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Tools Dashboard",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontFamily: 'Orbitron',
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Security & OSINT Suite",
                  style: TextStyle(
                    color: textFaint,
                    fontSize: 11,
                    fontFamily: 'ShareTechMono',
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFF3B3B).withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFFF3B3B).withOpacity(0.3)),
            ),
            child: Text(
              "$totalTools tools",
              style: const TextStyle(
                color: Color(0xFFFF3B3B),
                fontSize: 11,
                fontWeight: FontWeight.bold,
                fontFamily: 'ShareTechMono',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── ACCORDION ITEM ────────────────────────────────────────
  Widget _buildAccordionItem(int index) {
    final cat = categories[index];
    bool isActive = _expandedIndex == index;
    Color accentColor = cat['color'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: glassBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isActive ? borderColor.withOpacity(0.5) : borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Bagian Header Kartu
          GestureDetector(
            onTap: () => _toggleExpand(index),
            child: Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 42, height: 42,
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: accentColor.withOpacity(0.3)),
                    ),
                    child: Icon(cat['icon'], color: accentColor, size: 18),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(cat['title'], style: TextStyle(fontFamily: 'Orbitron', fontWeight: FontWeight.w700, color: textWhite, fontSize: 14)),
                        const SizedBox(height: 2),
                        Text(cat['subtitle'], style: TextStyle(fontFamily: 'ShareTechMono', color: textFaint, fontSize: 10)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: accentColor.withOpacity(0.3)),
                    ),
                    child: Text('${cat['tools'].length}', style: TextStyle(fontFamily: 'ShareTechMono', color: accentColor, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 10),
                  AnimatedRotation(
                    turns: isActive ? 0.5 : 0,
                    duration: const Duration(milliseconds: 300),
                    child: Icon(Icons.keyboard_arrow_down, color: isActive ? accentColor : textFaint),
                  ),
                ],
              ),
            ),
          ),
          // Bagian Expandable Carousel
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 300),
            crossFadeState: isActive ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: _buildCarousel(cat['tools'], accentColor),
          )
        ],
      ),
    );
  }

  // ─── CAROUSEL BUILDER ──────────────────────────────────────
  Widget _buildCarousel(List<dynamic> tools, Color accentColor) {
    return Container(
      height: 110,
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: tools.length,
        itemBuilder: (context, index) {
          final tool = tools[index];
          return GestureDetector(
            onTap: () {
              if (tool['toast'] == true) {
                _showComingSoon(context);
              } else {
                Navigator.push(context, MaterialPageRoute(builder: (_) => tool['page']));
              }
            },
            child: Container(
              width: 100,
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.03),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.05),
                      border: Border.all(color: accentColor.withOpacity(0.3)),
                    ),
                    child: Icon(tool['icon'], color: accentColor, size: 14),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tool['label'],
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: textMuted, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── TOAST / SNACKBAR ──────────────────────────────────────
  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.hourglass_top, color: Colors.white),
            const SizedBox(width: 8),
            const Text('Feature Coming Soon!', style: TextStyle(fontFamily: 'Orbitron', fontWeight: FontWeight.bold, color: Colors.white)),
          ],
        ),
        backgroundColor: primaryRed,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}