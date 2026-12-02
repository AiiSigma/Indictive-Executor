// rat_download_detail_page.dart — GLASS THEME + ROLE GUARD
// Halaman detail APK RAT + tombol unduh MediaFire + tombol tutorial.
// ═══════════════════════════════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'glass_theme.dart';
import 'rat_phising_page.dart';
import 'rat_tutorial_page.dart';

class RatDownloadDetailPage extends StatefulWidget {
  final String username;
  final String role;
  final String sessionKey;

  const RatDownloadDetailPage({
    super.key,
    required this.username,
    required this.role,
    required this.sessionKey,
  });

  @override
  State<RatDownloadDetailPage> createState() => _RatDownloadDetailPageState();
}

class _RatDownloadDetailPageState extends State<RatDownloadDetailPage> {
  static const String _kBg = 'assets/images/bg_glass.jpg';

  @override
  void initState() {
    super.initState();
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

  Future<void> _openUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal membuka link.',
              style: TextStyle(fontFamily: 'ShareTechMono')),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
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
              // APP BAR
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
                    const Expanded(
                      child: Text(
                        'DETAIL APK RAT',
                        style: TextStyle(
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

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // HERO
                      GlassCard(
                        radius: 22,
                        borderWidth: 1.5,
                        padding: const EdgeInsets.all(20),
                        bgColor: GlassPalette.cyan.withOpacity(0.12),
                        borderColor: GlassPalette.cyan.withOpacity(0.55),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: GlassPalette.cyan
                                        .withOpacity(0.25),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: GlassPalette.cyan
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
                                const Expanded(
                                  child: Text(
                                    'APK RAT — REMOTE ACCESS TOOL',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'Orbitron',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'APK RAT adalah aplikasi Android yang '
                              'memungkinkan kamu mengakses dan mengontrol '
                              'perangkat target secara remote, lengkap '
                              'dengan fitur file manager, screen capture, '
                              'dan live monitoring.',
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

                      const SizedBox(height: 18),

                      // SPESIFIKASI
                      _infoRow('VERSI', 'v4.2.1 (Latest)'),
                      _infoRow('UKURAN', '± 24 MB'),
                      _infoRow('MIN. ANDROID', 'Android 7.0 (Nougat)'),
                      _infoRow('IZIN', 'Internet, Accessibility'),
                      _infoRow('SUMBER', 'MediaFire (Official)'),

                      const SizedBox(height: 22),

                      // CATATAN
                      GlassCard(
                        radius: 14,
                        borderWidth: 1.2,
                        padding: const EdgeInsets.all(14),
                        bgColor: GlassPalette.orange.withOpacity(0.10),
                        borderColor: GlassPalette.orange.withOpacity(0.45),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.warning_amber_rounded,
                                color: GlassPalette.orange, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Gunakan APK RAT hanya untuk tujuan legal '
                                'dan dengan izin pemilik perangkat. '
                                'Penyalahgunaan adalah tanggung jawab '
                                'pengguna.',
                                style: TextStyle(
                                  color: GlassPalette.orange
                                      .withOpacity(0.9),
                                  fontSize: 11,
                                  height: 1.4,
                                  fontFamily: 'ShareTechMono',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 26),

                      // TOMBOL UNDUH
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: GlassButton(
                          text: 'UNDUH SEKARANG',
                          icon: Icons.download_rounded,
                          bgColor: GlassPalette.cyan,
                          textColor: GlassPalette.white,
                          fontSize: 13,
                          radius: 14,
                          onTap: () => _openUrl(kRatApkMediafireUrl),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // TOMBOL TUTORIAL
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: GlassButton(
                          text: 'TONTON TUTORIAL',
                          icon: Icons.play_circle_filled_rounded,
                          bgColor: GlassPalette.orange.withOpacity(0.3),
                          textColor: GlassPalette.white,
                          fontSize: 13,
                          radius: 14,
                          hasArrow: false,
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

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: GlassPalette.border, width: 1.2),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 110,
              child: Text(
                label,
                style: TextStyle(
                  color: GlassPalette.textDim,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Orbitron',
                  letterSpacing: 1,
                ),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontFamily: 'ShareTechMono',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}