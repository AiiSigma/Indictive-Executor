// rat_phising_page.dart — GLASS THEME + ROLE GUARD
// Halaman pilihan: Download APK RAT / Video Tutorial
// ═══════════════════════════════════════════════════════════════════════════
import 'package:flutter/material.dart';

import 'glass_theme.dart';
import 'rat_download_detail_page.dart';
import 'rat_tutorial_page.dart';

// ─── GANTI LINK DI SINI (owner) ─────────────────────────────────────────────
const String kRatApkMediafireUrl =
    'https://www.mediafire.com/file/o357s8p5p3ujoim/Phising.apk/file'; // contoh: https://www.mediafire.com/file/xxxxx/rat.apk/file
const String kRatTutorialCatboxUrl =
    'https://files.catbox.moe/056lhb.mp4'; // contoh: https://files.catbox.moe/xxxxx.mp4

// ─── ROLE GUARD ─────────────────────────────────────────────────────────────
const List<String> kRatAllowedRoles = [
  'vip',
  'reseller',
  'partner',
  'moderator',
  'owner',
  'highowner',
  'dev',
];

bool canAccessRat(String role) =>
    kRatAllowedRoles.contains(role.toLowerCase());

// ─── PAGE ───────────────────────────────────────────────────────────────────
class RatPhisingPage extends StatefulWidget {
  final String username;
  final String role;
  final String sessionKey;

  const RatPhisingPage({
    super.key,
    required this.username,
    required this.role,
    required this.sessionKey,
  });

  @override
  State<RatPhisingPage> createState() => _RatPhisingPageState();
}

class _RatPhisingPageState extends State<RatPhisingPage> {
  static const String _kBg = 'assets/images/bg_glass.jpg';

  @override
  void initState() {
    super.initState();
    // Role guard di halaman
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!canAccessRat(widget.role)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'AKSES DITOLAK — Role kamu tidak diizinkan.',
              style: TextStyle(fontFamily: 'ShareTechMono'),
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
        Navigator.of(context).pop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GlassPalette.bg,
      body: GlassBg(
        bgAsset: _kBg,
        child: SafeArea(
          child: Column(
            children: [
              // ── APP BAR ──
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: GlassPalette.borderLit, width: 1.2),
                        ),
                        child: const Icon(Icons.arrow_back_rounded,
                            color: GlassPalette.white, size: 20),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'APK RAT / PHISING',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Orbitron',
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── CONTENT ──
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // HERO CARD
                      GlassCard(
                        radius: 22,
                        borderWidth: 1.5,
                        padding: const EdgeInsets.all(20),
                        bgColor: GlassPalette.purple.withOpacity(0.12),
                        borderColor: GlassPalette.purple.withOpacity(0.55),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: GlassPalette.purple
                                        .withOpacity(0.25),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: GlassPalette.purple
                                          .withOpacity(0.6),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: const Icon(
                                      Icons.android_rounded,
                                      color: GlassPalette.white,
                                      size: 26),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'PREMIUM ACCESS',
                                        style: TextStyle(
                                          color: GlassPalette.purple
                                              .withOpacity(0.9),
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'Orbitron',
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'APK RAT + TUTORIAL',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'Orbitron',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Pilih salah satu opsi di bawah. '
                              'Pastikan kamu sudah login dengan role yang '
                              'diizinkan sebelum mengunduh atau menonton '
                              'tutorial.',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                height: 1.5,
                                fontFamily: 'ShareTechMono',
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // CARD DOWNLOAD
                      _actionCard(
                        title: 'DOWNLOAD APK RAT',
                        subtitle:
                            'Unduh file APK RAT terbaru via MediaFire',
                        badge: 'DOWNLOAD',
                        icon: Icons.download_rounded,
                        accent: GlassPalette.cyan,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RatDownloadDetailPage(
                                username: widget.username,
                                role: widget.role,
                                sessionKey: widget.sessionKey,
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 14),

                      // CARD TUTORIAL
                      _actionCard(
                        title: 'VIDEO TUTORIAL',
                        subtitle:
                            'Tonton panduan penggunaan APK RAT',
                        badge: 'TUTORIAL',
                        icon: Icons.play_circle_filled_rounded,
                        accent: GlassPalette.orange,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RatTutorialPage(
                                username: widget.username,
                                role: widget.role,
                                sessionKey: widget.sessionKey,
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 24),

                      // INFO ROLE
                      GlassCard(
                        radius: 14,
                        borderWidth: 1.2,
                        padding: const EdgeInsets.all(14),
                        bgColor: Colors.white.withOpacity(0.05),
                        child: Row(
                          children: [
                            const Icon(Icons.lock_outline_rounded,
                                color: GlassPalette.textSub, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Hanya role VIP, Reseller, Partner, '
                                'Moderator, Owner, HighOwner, Dev yang '
                                'bisa mengakses fitur ini.',
                                style: TextStyle(
                                  color: GlassPalette.textSub,
                                  fontSize: 11,
                                  height: 1.4,
                                  fontFamily: 'ShareTechMono',
                                ),
                              ),
                            ),
                          ],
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
    );
  }

  Widget _actionCard({
    required String title,
    required String subtitle,
    required String badge,
    required IconData icon,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        radius: 20,
        borderWidth: 1.5,
        padding: const EdgeInsets.all(18),
        bgColor: accent.withOpacity(0.12),
        borderColor: accent.withOpacity(0.55),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.25),
                borderRadius: BorderRadius.circular(14),
                border:
                    Border.all(color: accent.withOpacity(0.6), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: accent.withOpacity(0.35),
                    blurRadius: 14,
                  ),
                ],
              ),
              child: Icon(icon, color: GlassPalette.white, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    badge,
                    style: TextStyle(
                      color: accent,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Orbitron',
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Orbitron',
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: GlassPalette.textSub,
                      fontSize: 10,
                      fontFamily: 'ShareTechMono',
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios,
                color: GlassPalette.textDim, size: 14),
          ],
        ),
      ),
    );
  }
}