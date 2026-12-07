// apk_phishing_page.dart — Neo-Brutalism Style
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'urlpanel/constants.dart';

class _C {
  static const bg = Color(0xFFF4F4F0);
  static const black = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);
  static const green = Color(0xFF00E676);
  static const red = Color(0xFFFF1744);
  static const orange = Color(0xFFFF9100);
  static const cyan = Color(0xFF00E5FF);
}

class ApkPhishingPage extends StatefulWidget {
  final String sessionKey;
  const ApkPhishingPage({super.key, required this.sessionKey});

  @override
  State<ApkPhishingPage> createState() => _ApkPhishingPageState();
}

class _ApkPhishingPageState extends State<ApkPhishingPage> {
  final TextEditingController _appNameCtrl = TextEditingController();
  final TextEditingController _apkUrlCtrl = TextEditingController();
  final TextEditingController _redirectCtrl = TextEditingController();
  
  bool _isLoading = false;
  String? _resultUrl;
  String? _errorMessage;

  Future<void> _generatePhising() async {
    final appName = _appNameCtrl.text.trim();
    final apkUrl = _apkUrlCtrl.text.trim();
    final redirectUrl = _redirectCtrl.text.trim();

    if (appName.isEmpty || apkUrl.isEmpty || redirectUrl.isEmpty) {
      setState(() => _errorMessage = 'Semua kolom wajib diisi!');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _resultUrl = null;
    });

    try {
      final res = await http.post(
        Uri.parse('$kServerBaseUrl/tools/create-apk-phising'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'key': widget.sessionKey,
          'appName': appName,
          'apkUrl': apkUrl,
          'redirectUrl': redirectUrl,
        }),
      );

      final data = jsonDecode(res.body);
      if (data['valid'] == true) {
        setState(() => _resultUrl = data['url']);
      } else {
        setState(() => _errorMessage = data['message'] ?? 'Gagal membuat link.');
      }
    } catch (e) {
      setState(() => _errorMessage = 'Koneksi error: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
            ),
            child: const Icon(Icons.arrow_back_rounded, color: _C.black),
          ),
        ),
        title: const Text(
          'WEB PHISHING BUILDER',
          style: TextStyle(
            color: _C.black,
            fontSize: 14,
            fontWeight: FontWeight.w900,
            fontFamily: 'Orbitron',
            letterSpacing: 1,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Peringatan
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _C.red,
                border: Border.all(color: _C.black, width: 3),
                boxShadow: const [BoxShadow(color: _C.black, offset: Offset(4, 4))],
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: _C.white),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'FITUR INI HANYA UNTUK ROLE DEV, HIGHOWNER, DAN OWNER.',
                      style: TextStyle(
                        color: _C.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'ShareTechMono',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            _buildLabel('1. NAMA APLIKASI (PALSU)'),
            _buildTextField(_appNameCtrl, 'Contoh: CapCut Premium'),
            const SizedBox(height: 16),

            _buildLabel('2. LINK APK RAT (Download Target)'),
            _buildTextField(_apkUrlCtrl, 'https://link-download-apk-anda.com/app.apk'),
            const SizedBox(height: 16),

            _buildLabel('3. URL REDIRECT (Setelah Install)'),
            _buildTextField(_redirectCtrl, 'https://play.google.com/store/apps/details?id=com.capcut'),
            const SizedBox(height: 24),

            _isLoading
                ? const Center(child: CircularProgressIndicator(color: _C.black))
                : GestureDetector(
                    onTap: _generatePhising,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: _C.cyan,
                        border: Border.all(color: _C.black, width: 3),
                        boxShadow: const [BoxShadow(color: _C.black, offset: Offset(4, 4))],
                      ),
                      child: const Text(
                        'GENERATE LINK',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _C.black,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Orbitron',
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
            const SizedBox(height: 24),

            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _C.white,
                  border: Border.all(color: _C.red, width: 3),
                ),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: _C.red, fontWeight: FontWeight.bold),
                ),
              ),

            if (_resultUrl != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _C.green,
                  border: Border.all(color: _C.black, width: 3),
                  boxShadow: const [BoxShadow(color: _C.black, offset: Offset(4, 4))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '✅ LINK BERHASIL DIBUAT!',
                      style: TextStyle(fontWeight: FontWeight.w900, fontFamily: 'Orbitron'),
                    ),
                    const SizedBox(height: 12),
                    SelectableText(
                      _resultUrl!,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () => launchUrl(Uri.parse(_resultUrl!)),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                        decoration: BoxDecoration(
                          color: _C.black,
                          border: Border.all(color: _C.white, width: 2),
                        ),
                        child: const Text(
                          'BUKA LINK',
                          style: TextStyle(color: _C.white, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    )
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w900, fontFamily: 'Orbitron', fontSize: 12),
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String hint) {
    return TextField(
      controller: ctrl,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: _C.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: const BorderSide(color: _C.black, width: 3),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: const BorderSide(color: _C.black, width: 3),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: const BorderSide(color: _C.black, width: 3),
        ),
      ),
    );
  }
}