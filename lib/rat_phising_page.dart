// rat_phising_page.dart — HAND-DRAWN SKETCHBOOK EDITION (REDIRECT)
// ═══════════════════════════════════════════════════════════════════════════
// Halaman ini sekarang berfungsi sebagai GERBANG REDIRECT: begitu dibuka,
// langsung mengarah ke RatDownloadDetailPage (tanpa menu pilihan lagi).
// Konstanta publik & canAccessRat dipertahankan karena dipakai
// dashboard_page.dart dan rat_download_detail_page.dart.
// ═══════════════════════════════════════════════════════════════════════════
import 'package:flutter/material.dart';

import 'rat_download_detail_page.dart';
import 'sketchbook.dart';

const String kRatApkMediafireUrl =
    'https://www.mediafire.com/folder/ktrzgcu2e2dfr/phising';
const String kRatTutorialCatboxUrl =
    'https://files.catbox.moe/056lhb.mp4';

// Sistem role: RAT untuk owner dan member VIP (flag isVip)
bool canAccessRat(String role, [bool isVip = false]) {
  final r = role.toLowerCase();
  return r == 'owner' || (r == 'member' && isVip);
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
      if (!mounted) return;

      // Role tidak diizinkan → tolak & kembali.
      if (!canAccessRat(widget.role, widget.isVip)) {
        showSkToast(context, 'AKSES DITOLAK — Role kamu tidak diizinkan.');
        Navigator.of(context).pop();
        return;
      }

      // Role diizinkan → langsung arahkan ke detail APK RAT.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => RatDownloadDetailPage(
            username: widget.username,
            role: widget.role,
            sessionKey: widget.sessionKey,
            isVip: widget.isVip,
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    // Layar transisi singkat bergaya sketsa (hanya tampak sekejap).
    return Scaffold(
      backgroundColor: Sk.paper,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(
                  color: Sk.ink,
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(height: 18),
              Text('MEMBUKA APK RAT...', style: skTitle(15, color: Sk.inkSoft)),
              const SizedBox(height: 6),
              Text('menyiapkan kertas sketsa', style: skMono(11, color: Sk.inkSoft)),
            ],
          ),
        ),
      ),
    );
  }
}
