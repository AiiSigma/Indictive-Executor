// alight_motion_page.dart — Neo-Brutalism Style (FIXED VERSION)
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'urlpanel/constants.dart';

class _C {
  static const bg = Color(0xFFF4F4F0);
  static const black = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);
  static const yellow = Color(0xFFFFD600);
  static const green = Color(0xFF00E676);
  static const purple = Color(0xFF7C4DFF);
  static const blue = Color(0xFF2979FF);
  static const orange = Color(0xFFFF9100);
  static const red = Color(0xFFFF1744);
}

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
      // 🔥 MENEMBAK SERVER NODE.JS KAMU, BUKAN VARHAD LANGSUNG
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
      // 🔥 MENEMBAK SERVER NODE.JS KAMU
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
              '✅ Berhasil! Akun Google Anda sudah menjadi Premium Alight Motion. Silakan buka aplikasi Alight Motion.';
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
    return Scaffold(
      backgroundColor: _C.bg,
      appBar: AppBar(
        backgroundColor: _C.white,
        elevation: 0,
        centerTitle: false,
        shape: const Border(bottom: BorderSide(color: _C.black, width: 4)),
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _C.white,
              border: Border.all(color: _C.black, width: 3),
              boxShadow: const [
                BoxShadow(color: _C.black, offset: Offset(2, 2))
              ],
            ),
            child: const Icon(Icons.arrow_back_rounded, color: _C.black),
          ),
        ),
        title: const Text(
          'ALIGHT MOTION PREMIUM',
          style: TextStyle(
            color: _C.black,
            fontSize: 14,
            fontWeight: FontWeight.w900,
            fontFamily: 'Orbitron',
            letterSpacing: 1,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(16),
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
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.yellow,
        border: Border.all(color: _C.black, width: 4),
        boxShadow: const [BoxShadow(color: _C.black, offset: Offset(4, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Row(
            children: [
              Icon(Icons.movie_filter_rounded, color: _C.black, size: 24),
              SizedBox(width: 8),
              Text(
                'ALIGHT MOTION PREMIUM',
                style: TextStyle(
                  color: _C.black,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Orbitron',
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            'Verifikasi akun Google Anda untuk mendapatkan akses Premium Alight Motion. Ikuti 2 langkah di bawah ini.',
            style: TextStyle(
              color: _C.black,
              fontSize: 11,
              height: 1.5,
              fontFamily: 'ShareTechMono',
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.white,
        border: Border.all(color: _C.black, width: 4),
        boxShadow: const [BoxShadow(color: _C.purple, offset: Offset(6, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // STEP 1: EMAIL
          _stepLabel('LANGKAH 1', 'Masukkan Email Google'),
          const SizedBox(height: 8),
          TextField(
            controller: _emailCtrl,
            enabled: !_isLoading && _step == 0,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(
                fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold),
            decoration: _inputDecoration(
              hint: 'contoh@gmail.com',
              icon: Icons.email_rounded,
              disabled: _step != 0,
            ),
          ),
          const SizedBox(height: 12),
          if (_step == 0)
            _isLoading
                ? _buildLoadingBar('Mengirim Magic Link...')
                : _buildButton(
                    text: 'KIRIM MAGIC LINK',
                    color: _C.blue,
                    textColor: _C.white,
                    icon: Icons.send_rounded,
                    onTap: _sendEmail,
                  ),

          // STEP 2: LINK
          if (_step == 1) ...[
            const SizedBox(height: 24),
            const Divider(color: _C.black, thickness: 2, height: 2),
            const SizedBox(height: 16),
            _stepLabel('LANGKAH 2', 'Tempel Link Verifikasi dari Email'),
            const SizedBox(height: 8),
            TextField(
              controller: _linkCtrl,
              enabled: !_isLoading,
              maxLines: 4,
              style: const TextStyle(
                  fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold),
              decoration: _inputDecoration(
                hint: 'Tempel link verifikasi di sini...',
                icon: Icons.link_rounded,
                disabled: false,
              ),
            ),
            const SizedBox(height: 12),
            _isLoading
                ? _buildLoadingBar('Loading Verifikasi...')
                : Column(
                    children: [
                      _buildButton(
                        text: 'VERIFIKASI LINK',
                        color: _C.green,
                        textColor: _C.black,
                        icon: Icons.verified_rounded,
                        onTap: _verifyLink,
                      ),
                      const SizedBox(height: 8),
                      _buildButton(
                        text: 'BATAL / KIRIM ULANG',
                        color: _C.orange,
                        textColor: _C.black,
                        icon: Icons.refresh_rounded,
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: _C.black,
            border: Border.all(color: _C.black, width: 2),
          ),
          child: Text(
            step,
            style: const TextStyle(
              color: _C.white,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              fontFamily: 'Orbitron',
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: _C.black,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              fontFamily: 'Orbitron',
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    required bool disabled,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontFamily: 'ShareTechMono',
        color: Colors.black45,
        fontSize: 12,
      ),
      prefixIcon: Icon(icon, color: _C.black, size: 20),
      filled: true,
      fillColor: disabled ? Colors.grey[200] : _C.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: _C.black, width: 3),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: _C.black, width: 3),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: _C.black, width: 3),
      ),
    );
  }

  Widget _buildButton({
    required String text,
    required Color color,
    required Color textColor,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: _C.black, width: 3),
          boxShadow: const [BoxShadow(color: _C.black, offset: Offset(4, 4))],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: textColor, size: 18),
            const SizedBox(width: 8),
            Text(
              text,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w900,
                fontFamily: 'Orbitron',
                fontSize: 12,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingBar(String label) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        color: _C.yellow,
        border: Border.all(color: _C.black, width: 3),
        boxShadow: const [BoxShadow(color: _C.black, offset: Offset(4, 4))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: _C.black,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(
              color: _C.black,
              fontWeight: FontWeight.w900,
              fontFamily: 'Orbitron',
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageCard() {
    final color = _isError ? _C.red : _C.green;
    final icon = _isError ? Icons.error_rounded : Icons.check_circle_rounded;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.white,
        border: Border.all(color: color, width: 4),
        boxShadow: [BoxShadow(color: color, offset: const Offset(4, 4))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _message ?? '',
              style: const TextStyle(
                color: _C.black,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                height: 1.5,
                fontFamily: 'ShareTechMono',
              ),
            ),
          ),
        ],
      ),
    );
  }
}