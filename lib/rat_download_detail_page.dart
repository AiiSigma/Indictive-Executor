// rat_download_detail_page.dart — NEO-BRUTALISM COLORFUL (FULL)
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'glass_theme.dart';
import 'rat_phising_page.dart';
import 'rat_tutorial_page.dart';

class _C {
  static const bg      = Color(0xFFF4F4F0);
  static const white   = Color(0xFFFFFFFF);
  static const black   = Color(0xFF000000);
  static const black54 = Color(0x8A000000); // ✅ FIX: ditambahkan untuk _C.black54
  static const yellow  = Color(0xFFFFD600);
  static const green   = Color(0xFF00E676);
  static const pink    = Color(0xFFFF4081);
  static const blue    = Color(0xFF2979FF);
  static const cyan    = Color(0xFF00E5FF);
  static const red     = Color(0xFFFF1744);
  static const orange  = Color(0xFFFF9100);
}

class RatDownloadDetailPage extends StatefulWidget {
  final String username;
  final String role;
  final String sessionKey;
  final bool isVip;

  const RatDownloadDetailPage({
    super.key,
    required this.username,
    required this.role,
    required this.sessionKey,
    this.isVip = false,
  });

  @override
  State<RatDownloadDetailPage> createState() => _RatDownloadDetailPageState();
}

class _RatDownloadDetailPageState extends State<RatDownloadDetailPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!canAccessRat(widget.role, widget.isVip)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'AKSES DITOLAK — Role kamu tidak diizinkan.',
              style: TextStyle(fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold),
            ),
            backgroundColor: _C.red,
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
        SnackBar(
          content: const Text('Gagal membuka link.',
              style: TextStyle(fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)),
          backgroundColor: _C.red,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: _C.black, width: 3),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _C.white,
                border: Border.all(color: _C.black, width: 4),
                boxShadow: const [
                  BoxShadow(color: _C.cyan, offset: Offset(4, 4)),
                ],
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _C.yellow,
                        border: Border.all(color: _C.black, width: 3),
                      ),
                      child: const Icon(Icons.arrow_back_rounded, color: _C.black, size: 22),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'DETAIL APK RAT',
                      style: TextStyle(
                        color: _C.black,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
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
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: _C.white,
                        border: Border.all(color: _C.black, width: 4),
                        boxShadow: const [
                          BoxShadow(color: _C.cyan, offset: Offset(6, 6)),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _C.cyan,
                                  border: Border.all(color: _C.black, width: 3),
                                ),
                                child: const Icon(Icons.android_rounded, color: _C.black, size: 28),
                              ),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Text(
                                  'APK RAT — REMOTE ACCESS TOOL',
                                  style: TextStyle(
                                    color: _C.black,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    fontFamily: 'Orbitron',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'APK RAT adalah aplikasi Android yang memungkinkan kamu mengakses dan mengontrol perangkat target secara remote, lengkap dengan fitur file manager, screen capture, dan live monitoring.',
                            style: TextStyle(
                              color: _C.black54,
                              fontSize: 12,
                              height: 1.5,
                              fontFamily: 'ShareTechMono',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    _infoRow('VERSI', 'v4.2.1 (Latest)', _C.green),
                    _infoRow('UKURAN', '± 34 MB', _C.blue),
                    _infoRow('MIN. ANDROID', 'Android 7.0 (Nougat)', _C.yellow),
                    _infoRow('IZIN', 'Storage, Internet, Accessibility', _C.pink),
                    _infoRow('SUMBER', 'MediaFire (Official)', _C.orange),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _C.white,
                        border: Border.all(color: _C.black, width: 3),
                        boxShadow: const [
                          BoxShadow(color: _C.orange, offset: Offset(4, 4)),
                        ],
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.warning_amber_rounded, color: _C.orange, size: 22),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Gunakan APK RAT hanya untuk tujuan legal dan dengan izin pemilik perangkat. Penyalahgunaan adalah tanggung jawab pengguna.',
                              style: TextStyle(
                                color: _C.black54,
                                fontSize: 11,
                                height: 1.4,
                                fontFamily: 'ShareTechMono',
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 60,
                      child: GlassButton(
                        text: 'UNDUH SEKARANG',
                        icon: Icons.download_rounded,
                        bgColor: _C.cyan,
                        textColor: _C.black,
                        fontSize: 14,
                        radius: 0,
                        onTap: () => _openUrl(kRatApkMediafireUrl),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 60,
                      child: GlassButton(
                        text: 'TONTON TUTORIAL',
                        icon: Icons.play_circle_filled_rounded,
                        bgColor: _C.yellow,
                        textColor: _C.black,
                        fontSize: 14,
                        radius: 0,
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
    );
  }

  Widget _infoRow(String label, String value, Color accent) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: _C.white,
          border: Border.all(color: _C.black, width: 3),
          boxShadow: [BoxShadow(color: accent, offset: const Offset(3, 3))],
        ),
        child: Row(
          children: [
            SizedBox(
              width: 110,
              child: Text(
                label,
                style: const TextStyle(
                  color: _C.black,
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
                  color: _C.black54,
                  fontSize: 12,
                  fontFamily: 'ShareTechMono',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}