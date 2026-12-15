// alight_motion_page.dart — HAND-DRAWN SKETCHBOOK EDITION
// ═══════════════════════════════════════════════════════════════════════════
// Redesain 1:1 dengan bahasa desain landing.dart (Hand-Drawn Clean Anime).
// Alur 2 langkah (kirim email Google → verifikasi link) tidak berubah.
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'sketchbook.dart';
import 'urlpanel/constants.dart';

class AlightMotionPage extends StatefulWidget {
  final String username;
  final String role;
  final String sessionKey;

  const AlightMotionPage({
    super.key,
    required this.username,
    required this.role,
    required this.sessionKey,
  });

  @override
  State<AlightMotionPage> createState() => _AlightMotionPageState();
}

class _AlightMotionPageState extends State<AlightMotionPage> {
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _linkCtrl = TextEditingController();

  bool _isLoading = false;
  int _step = 0; // 0 = Input Email, 1 = Input Link
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _linkCtrl.dispose();
    super.dispose();
  }

  // ==========================================
  // STEP 1: KIRIM EMAIL (VIA SERVER NODE.JS)
  // ==========================================
  Future<void> _sendEmail() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _message = 'Masukkan email Google yang valid!';
        _isError = true;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _message = null;
    });

    try {
      final uri = Uri.parse('$kServerBaseUrl/api/am/send-email');

      final res = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'key': widget.sessionKey,
          'email': email,
        }),
      ).timeout(const Duration(seconds: 60));

      final data = jsonDecode(res.body);

      if (res.statusCode == 200 && data['success'] == true) {
        setState(() {
          _step = 1;
          _message = data['message'] ??
              'Magic link terkirim! Cek inbox/spam email Google Anda, copy link verifikasinya, lalu tempel di bawah.';
          _isError = false;
        });
      } else {
        setState(() {
          _message = data['error'] ?? data['message'] ?? 'Gagal mengirim email.';
          _isError = true;
        });
      }
    } catch (e) {
      setState(() {
        _message = 'Koneksi ke server gagal: ${e.toString()}';
        _isError = true;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ==========================================
  // STEP 2: VERIFIKASI LINK (VIA SERVER NODE.JS)
  // ==========================================
  Future<void> _verifyLink() async {
    final email = _emailCtrl.text.trim();
    final link = _linkCtrl.text.trim();

    if (link.isEmpty) {
      setState(() {
        _message = 'Tempel link verifikasi dari email terlebih dahulu!';
        _isError = true;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _message = null;
    });

    try {
      final uri = Uri.parse('$kServerBaseUrl/api/am/verif2');

      final res = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'key': widget.sessionKey,
          'email': email,
          'link': link,
        }),
      ).timeout(const Duration(seconds: 90));

      final data = jsonDecode(res.body);

      if (res.statusCode == 200 && data['success'] == true) {
        setState(() {
          _message = data['message'] ??
              'Berhasil! Akun Google Anda sudah menjadi Premium Alight Motion. Silakan buka aplikasi Alight Motion.';
          _isError = false;
          _step = 0;
          _emailCtrl.clear();
          _linkCtrl.clear();
        });
      } else {
        setState(() {
          _message = data['error'] ?? data['message'] ?? 'Verifikasi gagal.';
          _isError = true;
        });
      }
    } catch (e) {
      setState(() {
        _message = 'Koneksi ke server gagal: ${e.toString()}';
        _isError = true;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _resetFlow() {
    setState(() {
      _step = 0;
      _message = null;
      _isError = false;
      _emailCtrl.clear();
      _linkCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SketchScaffold(
      title: 'ALIGHT MOTION PREMIUM',
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoCard(),
            const SizedBox(height: 16),
            _buildFormCard(),
            if (_message != null) ...[
              const SizedBox(height: 16),
              _buildMessageCard(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return SketchCard(
      padding: const EdgeInsets.all(16),
      color: Sk.yellowSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.movie_filter_rounded, color: Sk.ink, size: 24),
              SizedBox(width: 8),
              Text(
                'ALIGHT MOTION PREMIUM',
                style: TextStyle(
                  color: Sk.ink,
                  fontSize: 13.5,
                  fontFamily: 'PermanentMarker',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Verifikasi akun Google Anda untuk mendapatkan akses Premium '
            'Alight Motion. Ikuti 2 langkah di bawah ini.',
            style: skBody(13, color: Sk.inkSoft, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard() {
    return SketchCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── STEP 1: EMAIL ───────────────────────────────────────────
          _stepLabel('LANGKAH 1', 'Masukkan Email Google'),
          const SizedBox(height: 9),
          SketchField(
            controller: _emailCtrl,
            enabled: !_isLoading && _step == 0,
            keyboard: TextInputType.emailAddress,
            hint: 'contoh@gmail.com',
            icon: Icons.email_rounded,
          ),
          const SizedBox(height: 13),
          if (_step == 0)
            _isLoading
                ? _buildLoadingBar('Mengirim Magic Link...')
                : SketchButton(
                    bg: Sk.blue,
                    textColor: Sk.paperSolid,
                    iconColor: Sk.paperSolid,
                    icon: Icons.send_rounded,
                    label: 'KIRIM MAGIC LINK',
                    onTap: _sendEmail,
                  ),

          // ─── STEP 2: LINK ────────────────────────────────────────────
          if (_step == 1) ...[
            const SizedBox(height: 24),
            _sketchDivider(),
            const SizedBox(height: 16),
            _stepLabel('LANGKAH 2', 'Tempel Link Verifikasi dari Email'),
            const SizedBox(height: 9),
            SketchField(
              controller: _linkCtrl,
              enabled: !_isLoading,
              maxLines: 4,
              hint: 'Tempel link verifikasi di sini...',
              icon: Icons.link_rounded,
            ),
            const SizedBox(height: 13),
            _isLoading
                ? _buildLoadingBar('Loading Verifikasi...')
                : Column(
                    children: [
                      SketchButton(
                        bg: Sk.green,
                        icon: Icons.verified_rounded,
                        label: 'VERIFIKASI LINK',
                        onTap: _verifyLink,
                      ),
                      const SizedBox(height: 10),
                      SketchButton(
                        bg: Sk.yellowSoft,
                        icon: Icons.refresh_rounded,
                        label: 'BATAL / KIRIM ULANG',
                        onTap: _resetFlow,
                      ),
                    ],
                  ),
          ],
        ],
      ),
    );
  }

  Widget _stepLabel(String step, String title) {
    return Row(
      children: [
        SketchBadge(label: step),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: skBody(13.5, weight: FontWeight.w700, height: 1.2),
          ),
        ),
      ],
    );
  }

  Widget _sketchDivider() {
    return CustomPaint(
      size: const Size(double.infinity, 6),
      painter: _InkDashPainter(),
    );
  }

  Widget _buildLoadingBar(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: ShapeDecoration(
        color: Sk.yellowSoft,
        shadows: const [BoxShadow(color: Sk.ink, offset: Offset(3, 4))],
        shape: SkBorder.cta(2.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: Sk.ink,
            ),
          ),
          const SizedBox(width: 12),
          Text(label, style: skMono(11, weight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildMessageCard() {
    final color = _isError ? Sk.coral : Sk.green;
    final icon = _isError ? Icons.error_rounded : Icons.check_circle_rounded;
    return SketchCard(
      padding: const EdgeInsets.all(16),
      borderWidth: 2.8,
      shadowColor: color,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _message ?? '',
              style: skMono(12, weight: FontWeight.w700, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// PAINTER: GARIS PUTUS-PUTUS TINTA (pemisah langkah, khas buku sketsa)
// ═══════════════════════════════════════════════════════════════════════════
class _InkDashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Sk.inkSoft
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const dash = 10.0;
    const gap = 7.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(x + dash, size.height / 2),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
