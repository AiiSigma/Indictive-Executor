// rat_download_detail_page.dart — HAND-DRAWN SKETCHBOOK EDITION
// ═══════════════════════════════════════════════════════════════════════════
// Redesain 1:1 dengan bahasa desain landing.dart (Hand-Drawn Clean Anime):
// kertas hangat + border tinta organik + bayangan offset + font sketsa.
// ═══════════════════════════════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'rat_phising_page.dart';
import 'sketchbook.dart';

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
      if (!mounted) return;
      if (!canAccessRat(widget.role, widget.isVip)) {
        showSkToast(context, 'AKSES DITOLAK — Role kamu tidak diizinkan.');
        Navigator.of(context).pop();
      }
    });
  }

  Future<void> _openUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      showSkToast(context, 'Gagal membuka link.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SketchScaffold(
      title: 'DETAIL APK RAT',
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── HERO KARTU SKETCH ────────────────────────────────────────
            SketchCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: ShapeDecoration(
                          color: Sk.blueSoft,
                          shape: SkBorder.pill(2.6),
                          shadows: const [
                            BoxShadow(color: Sk.ink, offset: Offset(2.5, 3)),
                          ],
                        ),
                        child: const Icon(
                          Icons.android_rounded,
                          color: Sk.ink,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text(
                          'APK RAT — REMOTE ACCESS TOOL',
                          style: TextStyle(
                            fontFamily: 'PermanentMarker',
                            fontSize: 13.5,
                            color: Sk.ink,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'APK RAT adalah aplikasi Android yang memungkinkan kamu '
                    'mengakses dan mengontrol perangkat target secara remote, '
                    'lengkap dengan fitur file manager, screen capture, dan '
                    'live monitoring.',
                    style: skBody(13.5, color: Sk.inkSoft, height: 1.45),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ─── BARIS INFO VERSI/UKURAN/DLL ─────────────────────────────
            _infoRow('VERSI', 'v4.2.1 (Latest)', Sk.green),
            _infoRow('UKURAN', '± 34 MB', Sk.blue),
            _infoRow('MIN. ANDROID', 'Android 7.0 (Nougat)', Sk.yellow),
            _infoRow('IZIN', 'Storage, Internet, Accessibility', Sk.coral),
            _infoRow('SUMBER', 'MediaFire (Official)', Sk.amber),

            const SizedBox(height: 24),

            // ─── PERINGATAN LEGAL ─────────────────────────────────────────
            SketchCard(
              padding: const EdgeInsets.all(14),
              borderWidth: 2.6,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Sk.amber,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Gunakan APK RAT hanya untuk tujuan legal dan dengan izin '
                      'pemilik perangkat. Penyalahgunaan adalah tanggung jawab '
                      'pengguna.',
                      style: skMono(
                        11,
                        color: Sk.inkSoft,
                        weight: FontWeight.w700,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ─── TOMBOL UNDUH & TUTORIAL ─────────────────────────────────
            SketchButton(
              bg: Sk.green,
              icon: Icons.download_rounded,
              label: 'UNDUH SEKARANG',
              onTap: () => _openUrl(kRatApkMediafireUrl),
            ),
            const SizedBox(height: 14),
            SketchButton(
              bg: Sk.yellow,
              icon: Icons.play_circle_filled_rounded,
              label: 'TONTON TUTORIAL',
              onTap: () => _openUrl(kRatTutorialCatboxUrl),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, Color accent) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SketchCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        borderWidth: 2.6,
        shadowColor: accent,
        dotGrid: false,
        child: Row(
          children: [
            SizedBox(
              width: 108,
              child: Text(label, style: skMono(10, weight: FontWeight.w700, spacing: 1)),
            ),
            Expanded(
              child: Text(
                value,
                style: skMono(12, color: Sk.inkSoft, weight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
