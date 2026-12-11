// rat_phising_page.dart — NEO-BRUTALISM COLORFUL (FULL)
import 'package:flutter/material.dart';
import 'glass_theme.dart';
import 'rat_download_detail_page.dart';
import 'rat_tutorial_page.dart';

const String kRatApkMediafireUrl =
    'https://www.mediafire.com/folder/ktrzgcu2e2dfr/phising';
const String kRatTutorialCatboxUrl =
    'https://files.catbox.moe/056lhb.mp4';

// Sistem role: RAT untuk owner dan member VIP (flag isVip)
bool canAccessRat(String role, [bool isVip = false]) {
  final r = role.toLowerCase();
  return r == 'owner' || (r == 'member' && isVip);
}

class _C {
  static const bg      = Color(0xFFF4F4F0);
  static const white   = Color(0xFFFFFFFF);
  static const black   = Color(0xFF000000);
  static const black54 = Color(0x8A000000); // ✅ FIX: ditambahkan
  static const yellow  = Color(0xFFFFD600);
  static const green   = Color(0xFF00E676);
  static const pink    = Color(0xFFFF4081);
  static const blue    = Color(0xFF2979FF);
  static const cyan    = Color(0xFF00E5FF);
  static const red     = Color(0xFFFF1744);
}

class RatPhisingPage extends StatefulWidget {
  final String username;
  final String role;
  final String sessionKey;
  final bool isVip;

  const RatPhisingPage({
    super.key,
    required this.username,
    required this.role,
    required this.sessionKey,
    this.isVip = false,
  });

  @override
  State<RatPhisingPage> createState() => _RatPhisingPageState();
}

class _RatPhisingPageState extends State<RatPhisingPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!canAccessRat(widget.role, widget.isVip)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('AKSES DITOLAK — Role kamu tidak diizinkan.',
                style: TextStyle(fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)),
            backgroundColor: _C.red,
          ),
        );
        Navigator.of(context).pop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      body: SafeArea(
        child: Column(
          children: [
            // APP BAR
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
                      'APK RAT / PHISING',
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
                    // HERO
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: _C.white,
                        border: Border.all(color: _C.black, width: 4),
                        boxShadow: const [
                          BoxShadow(color: _C.pink, offset: Offset(6, 6)),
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
                                  color: _C.pink,
                                  border: Border.all(color: _C.black, width: 3),
                                ),
                                child: const Icon(Icons.android_rounded, color: _C.white, size: 28),
                              ),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'PREMIUM ACCESS',
                                      style: TextStyle(
                                        color: _C.pink,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'Orbitron',
                                        letterSpacing: 1.5,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'APK RAT + TUTORIAL',
                                      style: TextStyle(
                                        color: _C.black,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w900,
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
                            'Pilih salah satu opsi di bawah. Pastikan kamu sudah login dengan role yang diizinkan.',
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

                    // CARD DOWNLOAD
                    _actionCard(
                      title: 'DOWNLOAD APK RAT',
                      subtitle: 'Unduh file APK RAT terbaru via MediaFire',
                      badge: 'DOWNLOAD',
                      icon: Icons.download_rounded,
                      accent: _C.cyan,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RatDownloadDetailPage(
                              username: widget.username,
                              role: widget.role,
                              sessionKey: widget.sessionKey,
                              isVip: widget.isVip,
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 16),

                    // CARD TUTORIAL
                    _actionCard(
                      title: 'VIDEO TUTORIAL',
                      subtitle: 'Tonton panduan penggunaan APK RAT',
                      badge: 'TUTORIAL',
                      icon: Icons.play_circle_filled_rounded,
                      accent: _C.yellow,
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

                    const SizedBox(height: 20),

                    // INFO
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _C.white,
                        border: Border.all(color: _C.black, width: 3),
                        boxShadow: const [
                          BoxShadow(color: _C.green, offset: Offset(4, 4)),
                        ],
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.lock_outline_rounded, color: _C.green, size: 20),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Hanya role VIP, Reseller, Partner, Moderator, Owner, HighOwner, Dev yang bisa mengakses fitur ini.',
                              style: TextStyle(
                                color: _C.black54,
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
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _C.white,
          border: Border.all(color: _C.black, width: 4),
          boxShadow: [
            BoxShadow(color: accent, offset: const Offset(6, 6)),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: accent,
                border: Border.all(color: _C.black, width: 3),
              ),
              child: Icon(icon, color: _C.black, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    badge,
                    style: TextStyle(
                      color: _C.black,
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
                      color: _C.black,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Orbitron',
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: _C.black54,
                      fontSize: 10,
                      fontFamily: 'ShareTechMono',
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: _C.black, size: 14),
          ],
        ),
      ),
    );
  }
}