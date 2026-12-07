// change_password_page.dart — NEO-BRUTALISM (FULL)
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'urlpanel/constants.dart';

class _C {
  static const bg     = Color(0xFFF4F4F0);
  static const white  = Color(0xFFFFFFFF);
  static const black  = Color(0xFF000000);
  static const yellow = Color(0xFFFFD600);
  static const green  = Color(0xFF00E676);
  static const red    = Color(0xFFFF1744);
  static const pink   = Color(0xFFFF4081);
}

class ChangePasswordPage extends StatefulWidget {
  final String username;
  final String sessionKey;

  const ChangePasswordPage({
    super.key,
    required this.username,
    required this.sessionKey,
  });

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final oldPassCtrl = TextEditingController();
  final newPassCtrl = TextEditingController();
  final confirmPassCtrl = TextEditingController();

  bool isLoading = false;
  bool _obscurePassword = true;

  Future<void> _changePassword() async {
    final oldPass = oldPassCtrl.text.trim();
    final newPass = newPassCtrl.text.trim();
    final confirmPass = confirmPassCtrl.text.trim();

    if (oldPass.isEmpty || newPass.isEmpty || confirmPass.isEmpty) {
      _showMessage("Semua field harus diisi.");
      return;
    }

    if (newPass != confirmPass) {
      _showMessage("Password baru tidak cocok dengan konfirmasi.");
      return;
    }

    setState(() => isLoading = true);

    try {
      final res = await http.post(
        Uri.parse("$kServerBaseUrl/changepass"),
        body: {
          "username": widget.username,
          "oldPass": oldPass,
          "newPass": newPass,
          "sessionKey": widget.sessionKey,
        },
      );

      final data = jsonDecode(res.body);

      if (data['success'] == true) {
        _showMessage("Password berhasil diubah!", isSuccess: true);
        oldPassCtrl.clear();
        newPassCtrl.clear();
        confirmPassCtrl.clear();
      } else {
        _showMessage(data['message'] ?? "Gagal mengubah password");
      }
    } catch (e) {
      _showMessage("Koneksi error: $e");
    }

    if (mounted) setState(() => isLoading = false);
  }

  void _showMessage(String msg, {bool isSuccess = false}) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _C.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: _C.black, width: 4),
        ),
        title: Row(
          children: [
            Icon(
              isSuccess
                  ? Icons.check_circle_outline
                  : Icons.info_outline,
              color: isSuccess ? _C.green : _C.yellow,
            ),
            const SizedBox(width: 10),
            Text(
              isSuccess ? "Sukses" : "Peringatan",
              style: const TextStyle(
                color: _C.black,
                fontWeight: FontWeight.bold,
                fontFamily: 'Orbitron',
              ),
            ),
          ],
        ),
        content: Text(msg,
            style: const TextStyle(
                color: _C.black,
                fontFamily: 'ShareTechMono',
                fontWeight: FontWeight.bold)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              backgroundColor: _C.yellow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
                side: const BorderSide(color: _C.black, width: 3),
              ),
            ),
            child: const Text("OK",
                style: TextStyle(
                    color: _C.black,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Orbitron')),
          ),
        ],
      ),
    );
  }

  Widget _buildInput(TextEditingController controller, String label,
      IconData icon, [bool isPassword = false]) {
    return Container(
      height: 56,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: _C.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _C.black, width: 3),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword ? _obscurePassword : false,
        style: const TextStyle(
            color: _C.black,
            fontSize: 15,
            fontFamily: 'ShareTechMono',
            fontWeight: FontWeight.bold),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
              color: _C.black,
              fontFamily: 'Orbitron',
              fontWeight: FontWeight.bold,
              fontSize: 12),
          prefixIcon: Icon(icon, color: _C.black),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: _C.black,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      appBar: AppBar(
        backgroundColor: _C.white,
        shape: const Border(bottom: BorderSide(color: _C.black, width: 4)),
        iconTheme: const IconThemeData(color: _C.black),
        title: const Text(
          "CHANGE PASSWORD",
          style: TextStyle(
            color: _C.black,
            fontFamily: 'Orbitron',
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),

            // Header Icon
            Center(
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: _C.yellow,
                  border: Border.all(color: _C.black, width: 4),
                  boxShadow: const [
                    BoxShadow(color: _C.pink, offset: Offset(6, 6)),
                  ],
                ),
                child: const Icon(Icons.lock_reset,
                    color: _C.black, size: 48),
              ),
            ),
            const SizedBox(height: 20),

            const Center(
              child: Text(
                "SECURITY UPDATE",
                style: TextStyle(
                  color: _C.black,
                  fontSize: 22,
                  fontFamily: 'Orbitron',
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                "Masukkan password lama dan baru.",
                style: TextStyle(
                  color: Color(0xFF444444),
                  fontFamily: 'ShareTechMono',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 32),

            _buildInput(oldPassCtrl, "Old Password",
                Icons.lock_outline, true),
            _buildInput(newPassCtrl, "New Password",
                Icons.vpn_key, true),
            _buildInput(confirmPassCtrl, "Confirm Password",
                Icons.enhanced_encryption, true),

            const SizedBox(height: 16),

            GestureDetector(
              onTap: isLoading ? null : _changePassword,
              child: Container(
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  color: _C.green,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _C.black, width: 3),
                  boxShadow: const [
                    BoxShadow(color: _C.black, offset: Offset(4, 4)),
                  ],
                ),
                child: Center(
                  child: isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                              strokeWidth: 3, color: _C.black),
                        )
                      : const Text(
                          "UPDATE PASSWORD",
                          style: TextStyle(
                            color: _C.black,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'Orbitron',
                            letterSpacing: 1,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    oldPassCtrl.dispose();
    newPassCtrl.dispose();
    confirmPassCtrl.dispose();
    super.dispose();
  }
}