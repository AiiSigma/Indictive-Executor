import 'dart:math' as math;

import 'package:flutter/material.dart';

/// ═══════════════════════════════════════════════════════════════
///  VERIFIED BADGE GAYA TIKTOK
///  Lingkaran biru dengan tepi bergerigi (scallop) seperti
///  centang biru TikTok / X. Digambar via CustomPainter.
///
///  Cara pakai:
///    VerifiedBadge(size: 18)                     // default biru TikTok
///    VerifiedBadge(size: 22, color: _C.blue)     // warna custom
///
///  Hanya untuk role OWNER.
/// ═══════════════════════════════════════════════════════════════

/// Warna biru khas centang verified TikTok/X.
const Color kVerifiedBlue = Color(0xFF20D5EC);

class VerifiedBadge extends StatelessWidget {
  final double size;
  final Color color;

  const VerifiedBadge({
    super.key,
    this.size = 18,
    this.color = kVerifiedBlue,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _VerifiedBadgePainter(badgeColor: color),
    );
  }
}

class _VerifiedBadgePainter extends CustomPainter {
  final Color badgeColor;

  _VerifiedBadgePainter({required this.badgeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    // ── 1. BENTUK GERIGI (scallop) ──
    // 24 titik: bergantian radius luar (R) dan dalam (r),
    // menghasilkan tepi bergerigi seperti badge TikTok.
    const points = 12;          // jumlah gerigi (TikTok ~ 12-16)
    const rOuter = 1.0;
    const rInner = 0.86;        // kedalaman gerigi (makin kecil makin dalam)
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final angle = (i * math.pi) / points - math.pi / 2;
      final radius = (i.isEven ? rOuter : rInner) * (w / 2);
      final x = cx + radius * math.cos(angle);
      final y = cy + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    // ── 2. ISI BADGE ──
    final badgePaint = Paint()
      ..color = badgeColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(path, badgePaint);

    // ── 3. CENTANG PUTIH ──
    // Digambar dengan stroke tebal, ujung membulat, sedikit mengecil
    // supaya pas di dalam badge (proporsional seperti TikTok).
    final checkPath = Path()
      ..moveTo(w * 0.28, h * 0.52)
      ..lineTo(w * 0.44, h * 0.68)
      ..lineTo(w * 0.74, h * 0.34);

    final checkPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    canvas.drawPath(checkPath, checkPaint);
  }

  @override
  bool shouldRepaint(covariant _VerifiedBadgePainter oldDelegate) =>
      oldDelegate.badgeColor != badgeColor;
}
