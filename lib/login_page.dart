// login_page.dart — NEO-BRUTALISM (FULL FIX)
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:video_player/video_player.dart';

import 'splash.dart';
import 'dashboard_page.dart'; // Pastikan ini di-import dengan benar
import 'urlpanel/constants.dart';
import 'glass_theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  final userController = TextEditingController();
  final passController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool isLoading = false;
  bool _obscurePassword = true;
  String? androidId;

  late AnimationController _controller;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  late VideoPlayerController _videoController;

  @override
  void initState() {
    super.initState();
    _initAnim();
    _initVideo();
    initLogin();
  }

  void _initAnim() {
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();

    _fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  void _initVideo() {
    _videoController = VideoPlayerController.asset('assets/videos/banner.mp4')
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() {});
        _videoController.setLooping(true);
        _videoController.setVolume(0);
        _videoController.play();
      }).catchError((e) {
        debugPrint("Video init error: $e");
      });
  }

  Future<void> initLogin() async {
    androidId = await getAndroidId();

    final prefs = await SharedPreferences.getInstance();
    final savedUser = prefs.getString("username");
    final savedPass = prefs.getString("password");
    final savedKey = prefs.getString("key");

    if (savedUser != null && savedPass != null && savedKey != null) {
      final uri = Uri.parse(
          "$kServerBaseUrl/myInfo?username=$savedUser&password=$savedPass&androidId=$androidId&key=$savedKey");

      try {
        final res = await http.get(uri).timeout(const Duration(seconds: 15));
        final data = jsonDecode(res.body);

        if (data['valid'] == true) {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => DashboardPage(
                  username: data['username'] ?? savedUser,
                  password: savedPass, // pakai savedPass dari prefs
                  role: data['role'] ?? 'member',
                isVip: data['isVip'] == true,
                  expiredDate: data['expiredDate'] ?? '-',
                  sessionKey: data['key'] ?? savedKey,
                  listBug: List<Map<String, dynamic>>.from(data['listBug'] ?? []),
                  listDoos: List<Map<String, dynamic>>.from(data['listDDoS'] ?? []),
                  news: data['news'] ?? [],
                  isVerified: data['isVerified'] == true, // 🆕 TAMBAHKAN BARIS INI
                ),
              ),
            );
          }
        }
      } catch (_) {}
    }
  }

  Future<String> getAndroidId() async {
    final deviceInfo = DeviceInfoPlugin();
    final android = await deviceInfo.androidInfo;
    return android.id ?? "unknown_device";
  }

  Future<void> login() async {
    if (!_formKey.currentState!.validate()) return;

    final username = userController.text.trim();
    final password = passController.text.trim();

    setState(() => isLoading = true);

    try {
      final validate = await http.post(
        Uri.parse("$kServerBaseUrl/validate"),
        body: {
          "username": username,
          "password": password,
          "androidId": androidId ?? "unknown_device",
        },
      ).timeout(const Duration(seconds: 15));

      final validData = jsonDecode(validate.body);

      if (validData['expired'] == true) {
        _showPopup(
          title: "ACCESS EXPIRED",
          message: "Masa akses Anda telah habis.\nSilakan perpanjang akses.",
          color: GlassPalette.orange,
          showContact: true,
        );
      } else if (validData['valid'] != true) {
        final String errorMsg = (validData['message'] ?? "").toLowerCase();

        if (errorMsg.contains("perangkat") ||
            errorMsg.contains("device") ||
            errorMsg.contains("another")) {
          _showPopup(
            title: "SESI AKTIF",
            message:
                "Akun ini sedang login di perangkat lain.\nSilakan logout terlebih dahulu di perangkat lama.",
            color: GlassPalette.orange,
          );
        } else {
          _showPopup(
            title: "LOGIN GAGAL",
            message: "Username atau password salah.",
            color: GlassPalette.red,
          );
        }
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString("username", username);
        await prefs.setString("password", password);
        await prefs.setString("key", validData['key']);

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => DashboardPage(
                username: validData['username'] ?? username, // 🆕 FIX: Gunakan validData, bukan data
                password: password,
                role: validData['role'] ?? 'member',
                isVip: validData['isVip'] == true,
                expiredDate: validData['expiredDate'] ?? '-',
                sessionKey: validData['key'] ?? '',
                listBug: List<Map<String, dynamic>>.from(validData['listBug'] ?? []),
                listDoos: List<Map<String, dynamic>>.from(validData['listDDoS'] ?? []),
                news: validData['news'] ?? [],
                isVerified: validData['isVerified'] == true, // 🆕 TAMBAHKAN BARIS INI
              ),
            ),
          );
        }
      }
    } on TimeoutException {
      _showPopup(
        title: "TIMEOUT",
        message:
            "Server tidak merespons dalam 15 detik.\nCoba lagi atau periksa koneksi.",
        color: GlassPalette.orange,
      );
    } catch (e) {
      _showPopup(
        title: "CONNECTION ERROR",
        message:
            "Gagal terhubung ke server.\nPeriksa koneksi internet Anda.",
        color: GlassPalette.red,
      );
    }

    if (mounted) setState(() => isLoading = false);
  }

  void _showPopup({
    required String title,
    required String message,
    Color color = GlassPalette.red,
    bool showContact = false,
  }) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: GlassPalette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: GlassPalette.black, width: 4),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            fontFamily: 'Orbitron',
          ),
        ),
        content: Text(
          message,
          style: const TextStyle(
            color: GlassPalette.black,
            fontSize: 12,
            height: 1.5,
            fontFamily: 'ShareTechMono',
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          if (showContact)
            TextButton(
              onPressed: () async {
                await launchUrl(Uri.parse("https://t.me/SQUADCIT"),
                    mode: LaunchMode.externalApplication);
              },
              child: Text(
                "Contact Admin",
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Orbitron',
                ),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              "Close",
              style: TextStyle(
                color: Colors.black54,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                fontFamily: 'Orbitron',
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GlassPalette.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildVideoBackground(),
          Container(color: Colors.black.withOpacity(0.7)),
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      const SizedBox(height: 40),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                        decoration: BoxDecoration(
                          color: GlassPalette.yellow,
                          border: Border.all(
                              color: GlassPalette.black, width: 4),
                          boxShadow: const [
                            BoxShadow(
                                color: GlassPalette.black,
                                offset: Offset(6, 6)),
                          ],
                        ),
                        child: const Text(
                          "SYAHID",
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: GlassPalette.black,
                            letterSpacing: 4,
                            fontFamily: 'Orbitron',
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: GlassPalette.pink,
                          border: Border.all(
                              color: GlassPalette.black, width: 3),
                        ),
                        child: const Text(
                          "APK BUG X SADAP",
                          style: TextStyle(
                              color: GlassPalette.white,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Orbitron',
                              fontSize: 10),
                        ),
                      ),
                      const SizedBox(height: 40),
                      Container(
                        decoration: BoxDecoration(
                          color: GlassPalette.white,
                          border: Border.all(
                              color: GlassPalette.black, width: 4),
                          boxShadow: const [
                            BoxShadow(
                                color: GlassPalette.purple,
                                offset: Offset(8, 8)),
                          ],
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          height: 220,
                          child: Image.asset(
                            'assets/images/Rangers.png',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Center(
                                child: Icon(
                                  Icons.image_not_supported_outlined,
                                  color: Colors.black54,
                                  size: 30,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 35),
                      Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            _buildBrutalInput(userController, "USERNAME",
                                Icons.person_outline),
                            const SizedBox(height: 18),
                            _buildBrutalInput(passController, "PASSWORD",
                                Icons.lock_outline, true),
                            const SizedBox(height: 28),
                            _buildBrutalButton(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoBackground() {
    if (_videoController.value.isInitialized) {
      return SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: _videoController.value.size.width,
            height: _videoController.value.size.height,
            child: VideoPlayer(_videoController),
          ),
        ),
      );
    } else {
      return Container(color: GlassPalette.black);
    }
  }

  Widget _buildBrutalInput(TextEditingController controller, String label,
      IconData icon, [bool isPassword = false]) {
    return Container(
      decoration: BoxDecoration(
        color: GlassPalette.white,
        border: Border.all(color: GlassPalette.black, width: 3),
        boxShadow: const [
          BoxShadow(color: GlassPalette.cyan, offset: Offset(4, 4)),
        ],
      ),
      child: SizedBox(
        height: 60,
        child: TextFormField(
          controller: controller,
          obscureText: isPassword ? _obscurePassword : false,
          style: const TextStyle(
            color: GlassPalette.black,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
            fontFamily: 'ShareTechMono',
          ),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: const TextStyle(
              color: GlassPalette.black,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
              fontFamily: 'Orbitron',
            ),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 18, right: 12),
              child: Icon(
                icon,
                color: GlassPalette.black,
                size: 22,
              ),
            ),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 20, minHeight: 20),
            suffixIcon: isPassword
                ? IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: Colors.black54,
                      size: 20,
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
                const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          ),
        ),
      ),
    );
  }

  Widget _buildBrutalButton() {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: GlassButton(
        text: "LOGIN",
        icon: isLoading ? null : Icons.login_rounded,
        isLoading: isLoading,
        bgColor: GlassPalette.yellow,
        textColor: GlassPalette.black,
        fontSize: 16,
        radius: 0,
        onTap: login,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _videoController.dispose();
    userController.dispose();
    passController.dispose();
    super.dispose();
  }
}