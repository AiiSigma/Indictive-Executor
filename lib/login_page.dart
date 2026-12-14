// login_page.dart — SYAHID V5 SKETCHBOOK (HAND-DRAWN THEME - LOCAL FONTS)
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'dashboard_page.dart';
import 'urlpanel/constants.dart';

// ═══════════════════════════════════════════════════════════════════════════
// PALET KERTAS, TINTA, STABILO & HELPER FONT LOKAL (_C)
// Menggunakan family font sesuai pubspec.yaml:
// 'PermanentMarker', 'GochiHand', dan 'PatrickHand'
// ═══════════════════════════════════════════════════════════════════════════
class _C {
  static const Color paper = Color(0xFFFDFBF7);
  static const Color paperDark = Color(0xFFF3EFE6);
  static const Color ink = Color(0xFF1E1E24);
  static const Color inkSoft = Color(0xFF4A4A55);
  static const Color inkDim = Color(0xFF7C7C8A);
  static const Color white = Color(0xFFFFFFFF);

  // Warna Spidol & Stabilo
  static const Color yellow = Color(0xFFFFE66D);
  static const Color green = Color(0xFF7AE582);
  static const Color pink = Color(0xFFFF85A1);
  static const Color purple = Color(0xFFB388EB);
  static const Color blue = Color(0xFF64DFDF);
  static const Color orange = Color(0xFFFFB563);
  static const Color cyan = Color(0xFF80FFDB);
  static const Color red = Color(0xFFFF6B6B);
  static const Color telegramBlue = Color(0xFF29B6F6);

  // Radius organik ala gambar tangan
  static const BorderRadius organicCardRadius = BorderRadius.only(
    topLeft: Radius.circular(22),
    topRight: Radius.circular(14),
    bottomRight: Radius.circular(20),
    bottomLeft: Radius.circular(14),
  );

  static const BorderRadius organicInputRadius = BorderRadius.only(
    topLeft: Radius.circular(15),
    topRight: Radius.circular(22),
    bottomRight: Radius.circular(15),
    bottomLeft: Radius.circular(20),
  );

  static const BorderRadius organicPillRadius = BorderRadius.only(
    topLeft: Radius.circular(99),
    topRight: Radius.circular(85),
    bottomRight: Radius.circular(99),
    bottomLeft: Radius.circular(88),
  );

  // Helper TextStyle untuk aset font lokal dari pubspec.yaml
  static TextStyle marker({
    double fontSize = 14,
    Color color = ink,
    double? letterSpacing,
    double? height,
  }) {
    return TextStyle(
      fontFamily: 'PermanentMarker',
      fontSize: fontSize,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextStyle gochi({
    double fontSize = 14,
    Color color = ink,
    FontWeight fontWeight = FontWeight.normal,
    double? height,
  }) {
    return TextStyle(
      fontFamily: 'GochiHand',
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
      height: height,
    );
  }

  static TextStyle patrick({
    double fontSize = 14,
    Color color = ink,
    FontWeight fontWeight = FontWeight.normal,
    double? letterSpacing,
    double? height,
  }) {
    return TextStyle(
      fontFamily: 'PatrickHand',
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  static const String _ownerHandle = '@AiiSigmaa';
  static const String _ownerTelegramUrl = 'https://t.me/AiiSigmaa';

  final TextEditingController userController = TextEditingController();
  final TextEditingController passController = TextEditingController();
  final FocusNode _userFocus = FocusNode();
  final FocusNode _passFocus = FocusNode();

  bool isLoading = false;
  bool _obscurePassword = true;
  bool _hasUserText = false;
  bool _isUserFocused = false;
  bool _isPassFocused = false;
  String? androidId;

  late AnimationController _entranceCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  late Animation<double> _tiltAnim;

  late AnimationController _bgLoopCtrl;
  late AnimationController _pulseCtrl;
  late List<_DoodleParticle> _doodles;

  @override
  void initState() {
    super.initState();
    _initDoodles();
    _initAnimations();
    _setupInputListeners();
    initLogin();
  }

  /// Menginisialisasi partikel bentuk geometris sketsa untuk latar belakang
  void _initDoodles() {
    final rng = math.Random(42);
    const palette = [
      _C.yellow,
      _C.green,
      _C.pink,
      _C.blue,
      _C.purple,
      _C.orange,
    ];
    _doodles = List.generate(14, (i) {
      return _DoodleParticle(
        nx: rng.nextDouble(),
        ny: rng.nextDouble(),
        size: 8.0 + rng.nextDouble() * 10.0,
        speedY: 0.12 + rng.nextDouble() * 0.18,
        driftX: (rng.nextDouble() - 0.5) * 0.08,
        phase: rng.nextDouble() * math.pi * 2,
        rotSpeed: (rng.nextDouble() - 0.5) * 4.0,
        color: palette[i % palette.length],
        kind: i % 3,
      );
    });
  }

  /// Mengatur animasi masuk halaman, gelombang latar, dan denyut indikator online
  void _initAnimations() {
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    )..forward();

    final curved = CurvedAnimation(
      parent: _entranceCtrl,
      curve: Curves.easeOutCubic,
    );

    _fadeAnim = curved;
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(curved);
    _tiltAnim = Tween<double>(
      begin: -0.007, // -0.4 derajat
      end: 0.0,
    ).animate(curved);

    _bgLoopCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  /// Listener untuk tombol hapus cepat username & efek fokus input
  void _setupInputListeners() {
    userController.addListener(() {
      final hasText = userController.text.isNotEmpty;
      if (hasText != _hasUserText) {
        setState(() => _hasUserText = hasText);
      }
    });
    _userFocus.addListener(() {
      if (_userFocus.hasFocus != _isUserFocused) {
        setState(() => _isUserFocused = _userFocus.hasFocus);
      }
    });
    _passFocus.addListener(() {
      if (_passFocus.hasFocus != _isPassFocused) {
        setState(() => _isPassFocused = _passFocus.hasFocus);
      }
    });
  }

  // ═════════════════════════════════════════════════════════════════════════
  // LOGIKA AUTENTIKASI & AUTO-LOGIN
  // ═════════════════════════════════════════════════════════════════════════
  Future<void> initLogin() async {
    androidId = await getAndroidId();

    final prefs = await SharedPreferences.getInstance();
    final savedUser = prefs.getString("username");
    final savedPass = prefs.getString("password");
    final savedKey = prefs.getString("key");

    if (savedUser != null && savedPass != null && savedKey != null) {
      final uri = Uri.parse(
        "$kServerBaseUrl/myInfo?username=$savedUser&password=$savedPass&androidId=$androidId&key=$savedKey",
      );

      try {
        final res = await http.get(uri).timeout(const Duration(seconds: 15));
        final data = jsonDecode(res.body);

        if (data['valid'] == true && mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => DashboardPage(
                username: data['username'] ?? savedUser,
                password: savedPass,
                role: data['role'] ?? 'member',
                isVip: data['isVip'] == true,
                expiredDate: data['expiredDate'] ?? '-',
                sessionKey: data['key'] ?? savedKey,
                listBug: List<Map<String, dynamic>>.from(data['listBug'] ?? []),
                listDoos:
                    List<Map<String, dynamic>>.from(data['listDDoS'] ?? []),
                news: data['news'] ?? [],
              ),
            ),
          );
        }
      } catch (_) {}
    }
  }

  Future<String> getAndroidId() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      final android = await deviceInfo.androidInfo;
      return android.id;
    } catch (_) {
      return "unknown_device";
    }
  }

  Future<void> login() async {
    if (isLoading) return;
    FocusScope.of(context).unfocus();

    final username = userController.text.trim();
    final password = passController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      _showPopup(
        title: "LOGIN GAGAL",
        message: "Username atau password tidak boleh kosong.",
        accentColor: _C.red,
      );
      return;
    }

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
          message:
              "Masa akses Anda telah habis.\nSilakan perpanjang akses ke Owner.",
          accentColor: _C.orange,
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
            accentColor: _C.orange,
          );
        } else {
          _showPopup(
            title: "LOGIN GAGAL",
            message: "Username atau password salah.",
            accentColor: _C.red,
          );
        }
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString("username", username);
        await prefs.setString("password", password);
        await prefs.setString("key", validData['key'] ?? '');

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => DashboardPage(
                username: validData['username'] ?? username,
                password: password,
                role: validData['role'] ?? 'member',
                isVip: validData['isVip'] == true,
                expiredDate: validData['expiredDate'] ?? '-',
                sessionKey: validData['key'] ?? '',
                listBug:
                    List<Map<String, dynamic>>.from(validData['listBug'] ?? []),
                listDoos: List<Map<String, dynamic>>.from(
                    validData['listDDoS'] ?? []),
                news: validData['news'] ?? [],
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
        accentColor: _C.orange,
      );
    } catch (_) {
      _showPopup(
        title: "CONNECTION ERROR",
        message: "Gagal terhubung ke server.\nPeriksa koneksi internet Anda.",
        accentColor: _C.red,
      );
    }

    if (mounted) setState(() => isLoading = false);
  }

  // ═════════════════════════════════════════════════════════════════════════
  // SKETCHBOOK ALERT DIALOG (_showPopup & _openOwnerContact)
  // ═════════════════════════════════════════════════════════════════════════
  void _showPopup({
    required String title,
    required String message,
    Color accentColor = _C.red,
    bool showContact = false,
    bool isOwnerCard = false,
  }) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: "Dismiss",
      barrierColor: _C.ink.withOpacity(0.68),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, __) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: Material(
              color: Colors.transparent,
              child: _SketchAlertDialog(
                title: title,
                message: message,
                accentColor: accentColor,
                showContact: showContact,
                isOwnerCard: isOwnerCard,
                ownerHandle: _ownerHandle,
                ownerTelegramUrl: _ownerTelegramUrl,
                onOpenContact: () {
                  Navigator.pop(ctx);
                  _openOwnerContact();
                },
                onClose: () => Navigator.pop(ctx),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (ctx, anim, _, child) {
        final scale = Tween<double>(begin: 0.9, end: 1.0).animate(
          CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
        );
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(scale: scale, child: child),
        );
      },
    );
  }

  void _openOwnerContact() {
    _showPopup(
      title: "TELEGRAM OWNER",
      message:
          "Hubungi Owner resmi untuk aktivasi atau perpanjangan akun:\n\n"
          "Username: $_ownerHandle\n"
          "Link: $_ownerTelegramUrl",
      accentColor: _C.blue,
      isOwnerCard: true,
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // UI BUILD — 4 LAYER SKETCHBOOK SCAFFOLD
  // ═════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.paper,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // LAYER 0 & 1: KERTAS POLKA DOTS + GELOMBANG & DOODLE MENGAMBANG
          AnimatedBuilder(
            animation: _bgLoopCtrl,
            builder: (context, _) {
              return CustomPaint(
                painter: _SketchPaperBackgroundPainter(
                  progress: _bgLoopCtrl.value,
                  doodles: _doodles,
                ),
              );
            },
          ),

          // LAYER 2: BINGKAI GARIS PUTUS-PUTUS TEPI HALAMAN (padding: 10)
          SafeArea(
            child: IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: CustomPaint(
                  painter: _DashedPageBorderPainter(),
                ),
              ),
            ),
          ),

          // LAYER 3: KONTEN UTAMA + ANIMASI MASUK
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: AnimatedBuilder(
                  animation: _tiltAnim,
                  builder: (context, child) => Transform.rotate(
                    angle: _tiltAnim.value,
                    child: child,
                  ),
                  child: Center(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 22,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 400),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // 1. HEADER CLUSTER: SYAHID V5 + APK BUG X SADAP
                            _buildBrandCluster(),

                            // 2. RANGERS SKETCHBOOK POLAROID BANNER
                            const SizedBox(height: 18),
                            _buildRangersPolaroidBanner(),

                            // 3. KARTU FORM BUKU CATATAN BERGARIS
                            const SizedBox(height: 22),
                            _buildNotebookLoginForm(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── 1. BRAND CLUSTER (_buildBrandCluster) ───────────────────────────────
  Widget _buildBrandCluster() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Stiker Utama: SYAHID V5
        Transform.rotate(
          angle: -1.6 * math.pi / 180,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
            decoration: BoxDecoration(
              color: _C.yellow,
              border: Border.all(color: _C.ink, width: 3.5),
              borderRadius: _C.organicCardRadius,
              boxShadow: const [
                BoxShadow(color: _C.ink, offset: Offset(5, 6)),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Coretan stabilo hijau di bawah teks
                Positioned(
                  bottom: 2,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 7,
                    decoration: BoxDecoration(
                      color: _C.green.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                Text(
                  "!ndictiveCore",
                  style: _C.marker(
                    fontSize: 31,
                    color: _C.ink,
                    letterSpacing: 3,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Pill Subjudul: APK BUG X SADAP
        Transform.translate(
          offset: const Offset(0, -7),
          child: Transform.rotate(
            angle: 1.8 * math.pi / 180,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: _C.pink,
                border: Border.all(color: _C.ink, width: 2.5),
                borderRadius: _C.organicPillRadius,
                boxShadow: const [
                  BoxShadow(color: _C.ink, offset: Offset(2.5, 3)),
                ],
              ),
              child: Text(
                "APLIKASI BUG",
                style: _C.marker(
                  fontSize: 11,
                  color: _C.ink,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─── 2. RANGERS SKETCHBOOK POLAROID BANNER ───────────────────────────────
  Widget _buildRangersPolaroidBanner() {
    return Transform.rotate(
      angle: 0.4 * math.pi / 180,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Bingkai Polaroid Putih dengan Bayangan Ungu
          Container(
            width: double.infinity,
            height: 176,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: _C.white,
              border: Border.all(color: _C.ink, width: 3.5),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(24),
                bottomRight: Radius.circular(14),
                bottomLeft: Radius.circular(22),
              ),
              boxShadow: const [
                BoxShadow(color: _C.purple, offset: Offset(5, 6)),
              ],
            ),
            child: Container(
              decoration: BoxDecoration(
                color: _C.paperDark,
                border: Border.all(color: _C.ink, width: 2),
                borderRadius: BorderRadius.circular(13),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: Image.asset(
                  'assets/images/Rangers.png',
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  errorBuilder: (_, __, ___) => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.image_not_supported_outlined,
                          color: _C.inkSoft,
                          size: 30,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "assets/images/Rangers.png",
                          style: _C.patrick(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _C.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Selotip Washi Tape Kiri Atas
          Positioned(
            top: -9,
            left: 14,
            child: _CornerWashiTape(
              color: _C.blue.withOpacity(0.82),
              angleDeg: -14,
            ),
          ),

          // Selotip Washi Tape Kanan Atas
          Positioned(
            top: -9,
            right: 14,
            child: _CornerWashiTape(
              color: _C.yellow.withOpacity(0.85),
              angleDeg: 14,
            ),
          ),
        ],
      ),
    );
  }

  // ─── 3. NOTEBOOK LOGIN FORM (_buildNotebookLoginForm) ────────────────────
  Widget _buildNotebookLoginForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tab Pembatas Buku: ACCESS GATE
        Transform.translate(
          offset: const Offset(16, 3),
          child: Container(
            padding: const EdgeInsets.fromLTRB(15, 5, 15, 7),
            decoration: const BoxDecoration(
              color: _C.cyan,
              border: Border(
                top: BorderSide(color: _C.ink, width: 3),
                left: BorderSide(color: _C.ink, width: 3),
                right: BorderSide(color: _C.ink, width: 3),
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(14),
                topRight: Radius.circular(18),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.vpn_key_rounded, size: 15, color: _C.ink),
                const SizedBox(width: 6),
                Text(
                  "ACCESS GATE",
                  style: _C.marker(
                    fontSize: 11.5,
                    color: _C.ink,
                    letterSpacing: 0.9,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Kartu Utama Buku Catatan Bergaris
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: _C.white,
            border: Border.all(color: _C.ink, width: 3.5),
            borderRadius: _C.organicCardRadius,
            boxShadow: const [
              BoxShadow(color: _C.ink, offset: Offset(5, 6)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: CustomPaint(
              painter: _RuledNotebookPainter(),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header Kartu: MASUK AKUN + SKETCH EDITION
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "MASUK AKUN",
                          style: _C.marker(
                            fontSize: 15,
                            letterSpacing: 0.6,
                            color: _C.ink,
                          ),
                        ),
                        Transform.rotate(
                          angle: 1.5 * math.pi / 180,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: _C.green,
                              border: Border.all(color: _C.ink, width: 2),
                              borderRadius: _C.organicPillRadius,
                              boxShadow: const [
                                BoxShadow(
                                  color: _C.ink,
                                  offset: Offset(1.5, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              "SKETCH EDITION",
                              style: _C.marker(
                                fontSize: 9.5,
                                color: _C.ink,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),
                    const _DashedDivider(),
                    const SizedBox(height: 12),

                    // Input 1: USERNAME
                    _buildSketchInputField(
                      controller: userController,
                      focusNode: _userFocus,
                      isFocused: _isUserFocused,
                      label: "USERNAME",
                      hint: "Ketik username kamu...",
                      icon: Icons.person_outline_rounded,
                      badgeColor: _C.yellow,
                      shadowColor: _C.blue,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => _passFocus.requestFocus(),
                      suffix: _hasUserText
                          ? IconButton(
                              onPressed: () {
                                userController.clear();
                                _userFocus.requestFocus();
                              },
                              icon: const Icon(
                                Icons.cancel_rounded,
                                size: 19,
                                color: _C.red,
                              ),
                              tooltip: "Hapus username",
                            )
                          : null,
                    ),

                    const SizedBox(height: 14),

                    // Input 2: PASSWORD
                    _buildSketchInputField(
                      controller: passController,
                      focusNode: _passFocus,
                      isFocused: _isPassFocused,
                      label: "PASSWORD",
                      hint: "••••••••",
                      icon: Icons.lock_outline_rounded,
                      badgeColor: _C.cyan,
                      shadowColor: _C.pink,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => login(),
                      suffix: IconButton(
                        onPressed: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          size: 20,
                          color: _C.inkSoft,
                        ),
                        tooltip: "Tampilkan/sembunyikan password",
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Tombol Stempel LOGIN
                    _TactileSketchButton(
                      label: "LOGIN",
                      icon: Icons.login_rounded,
                      isLoading: isLoading,
                      onTap: login,
                    ),

                    const SizedBox(height: 16),
                    const _DashedDivider(),
                    const SizedBox(height: 13),

                    // Footer Bantuan & Tombol Stiker Contact Owner
                    _buildFormFooterRow(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSketchInputField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required bool isFocused,
    required String label,
    required String hint,
    required IconData icon,
    required Color badgeColor,
    required Color shadowColor,
    bool obscureText = false,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
    Widget? suffix,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      height: 58,
      transform: Matrix4.translationValues(0, isFocused ? -1.0 : 0.0, 0),
      decoration: BoxDecoration(
        color: isFocused ? const Color(0xFFFFFFFD) : _C.paper,
        border: Border.all(color: _C.ink, width: 2.5),
        borderRadius: _C.organicInputRadius,
        boxShadow: [
          BoxShadow(
            color: isFocused ? _C.yellow : shadowColor,
            offset: isFocused ? const Offset(4, 4.5) : const Offset(3, 3.5),
          ),
        ],
      ),
      child: Row(
        children: [
          // Lencana Ikon Bulat Organik
          Container(
            width: 34,
            height: 34,
            margin: const EdgeInsets.only(left: 11, right: 10),
            decoration: BoxDecoration(
              color: badgeColor,
              border: Border.all(color: _C.ink, width: 2),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(15),
                bottomRight: Radius.circular(17),
                bottomLeft: Radius.circular(16),
              ),
            ),
            child: Icon(icon, size: 19, color: _C.ink),
          ),

          // Kolom Label + TextField
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: _C.marker(
                    fontSize: 10.5,
                    color: _C.inkSoft,
                    letterSpacing: 1.2,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                TextField(
                  controller: controller,
                  focusNode: focusNode,
                  obscureText: obscureText,
                  textInputAction: textInputAction,
                  onSubmitted: onSubmitted,
                  cursorColor: _C.ink,
                  style: _C.patrick(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: _C.ink,
                    letterSpacing: 0.6,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    hintText: hint,
                    hintStyle: _C.patrick(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w400,
                      color: _C.inkDim,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (suffix != null) suffix,
        ],
      ),
    );
  }

  Widget _buildFormFooterRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Belum punya akses?",
                style: _C.gochi(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  color: _C.ink,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                "Beli atau perpanjang VIP",
                style: _C.patrick(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  color: _C.inkSoft,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _ContactOwnerStickerButton(
          handle: _ownerHandle,
          pulseAnim: _pulseCtrl,
          onTap: _openOwnerContact,
        ),
      ],
    );
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _bgLoopCtrl.dispose();
    _pulseCtrl.dispose();
    userController.dispose();
    passController.dispose();
    _userFocus.dispose();
    _passFocus.dispose();
    super.dispose();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// WIDGET & CUSTOM PAINTERS SKETCHBOOK
// ═══════════════════════════════════════════════════════════════════════════

class _DoodleParticle {
  final double nx;
  final double ny;
  final double size;
  final double speedY;
  final double driftX;
  final double phase;
  final double rotSpeed;
  final Color color;
  final int kind;

  const _DoodleParticle({
    required this.nx,
    required this.ny,
    required this.size,
    required this.speedY,
    required this.driftX,
    required this.phase,
    required this.rotSpeed,
    required this.color,
    required this.kind,
  });
}

class _SketchPaperBackgroundPainter extends CustomPainter {
  final double progress;
  final List<_DoodleParticle> doodles;

  _SketchPaperBackgroundPainter({
    required this.progress,
    required this.doodles,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Base kertas + gradasi lembut
    canvas.drawRect(rect, Paint()..color = _C.paper);
    final gradPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withOpacity(0.65),
          _C.paperDark.withOpacity(0.45),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, gradPaint);

    // 2. Polka Dots setiap 20px
    final dotPaint = Paint()..color = _C.ink.withOpacity(0.14);
    for (double x = 10; x < size.width; x += 20) {
      for (double y = 10; y < size.height; y += 20) {
        canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
      }
    }

    // 3. Dua gelombang garis spidol putus-putus pastel
    final tick = progress * math.pi * 2 * 6;
    for (int i = 0; i < 2; i++) {
      final wavePaint = Paint()
        ..color = (i == 0 ? _C.purple : _C.blue)
            .withOpacity(i == 0 ? 0.25 : 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;

      final path = Path();
      for (double x = 0; x <= size.width; x += 14) {
        final y = size.height * (0.22 + i * 0.56) +
            math.sin(x * 0.014 + tick + i * 1.6) * 20;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      _drawDashedPath(canvas, path, wavePaint, 8, 6);
    }

    // 4. Stiker doodle mengambang perlahan
    for (final d in doodles) {
      final dy = ((d.ny - progress * d.speedY * 4) % 1.0 + 1.0) % 1.0;
      final dx =
          ((d.nx + math.sin(progress * math.pi * 2 + d.phase) * d.driftX) %
                      1.0 +
                  1.0) %
              1.0;
      final cx = dx * size.width;
      final cy = dy * size.height;
      final rot = d.phase + progress * math.pi * 2 * d.rotSpeed;

      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(rot);

      final fillPaint = Paint()..color = d.color.withOpacity(0.55);
      final strokePaint = Paint()
        ..color = _C.ink.withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round;

      if (d.kind == 0) {
        canvas.drawCircle(Offset.zero, d.size * 0.55, fillPaint);
        canvas.drawCircle(Offset.zero, d.size * 0.55, strokePaint);
      } else if (d.kind == 1) {
        final s = d.size * 0.9;
        final r = Rect.fromCenter(center: Offset.zero, width: s, height: s);
        canvas.drawRect(r, fillPaint);
        canvas.drawRect(r, strokePaint);
      } else {
        final tri = Path()
          ..moveTo(0, -d.size * 0.65)
          ..lineTo(d.size * 0.6, d.size * 0.45)
          ..lineTo(-d.size * 0.6, d.size * 0.45)
          ..close();
        canvas.drawPath(tri, fillPaint);
        canvas.drawPath(tri, strokePaint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SketchPaperBackgroundPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _DashedPageBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _C.ink.withOpacity(0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(18),
        ),
      );
    _drawDashedPath(canvas, path, paint, 8, 5);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RuledNotebookPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = _C.blue.withOpacity(0.22)
      ..strokeWidth = 1.1;

    for (double y = 24; y < size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 2,
      width: double.infinity,
      child: CustomPaint(painter: _DashedLinePainter()),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _C.ink.withOpacity(0.28)
      ..strokeWidth = 2;

    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(math.min(x + 6, size.width), size.height / 2),
        paint,
      );
      x += 10;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CornerWashiTape extends StatelessWidget {
  final Color color;
  final double angleDeg;

  const _CornerWashiTape({
    required this.color,
    required this.angleDeg,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angleDeg * math.pi / 180,
      child: Container(
        width: 62,
        height: 17,
        decoration: BoxDecoration(
          color: color,
          border: Border.symmetric(
            vertical: BorderSide(
              color: _C.ink.withOpacity(0.35),
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _TactileSketchButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool isLoading;
  final VoidCallback onTap;

  const _TactileSketchButton({
    required this.label,
    required this.icon,
    required this.isLoading,
    required this.onTap,
  });

  @override
  State<_TactileSketchButton> createState() => _TactileSketchButtonState();
}

class _TactileSketchButtonState extends State<_TactileSketchButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final active = _pressed && !widget.isLoading;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        if (!widget.isLoading) widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 95),
        height: 56,
        width: double.infinity,
        transform: Matrix4.identity()
          ..translate(active ? 2.5 : 0.0, active ? 2.5 : 0.0)
          ..rotateZ(active ? 0.0 : -0.5 * math.pi / 180),
        decoration: BoxDecoration(
          color: widget.isLoading
              ? _C.paperDark
              : (active ? _C.green : _C.yellow),
          border: Border.all(color: _C.ink, width: 3.5),
          borderRadius: _C.organicPillRadius,
          boxShadow: [
            BoxShadow(
              color: _C.ink,
              offset: active ? const Offset(1.5, 1.5) : const Offset(4.5, 5.5),
            ),
          ],
        ),
        child: Center(
          child: widget.isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(_C.ink),
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(widget.icon, size: 22, color: _C.ink),
                    const SizedBox(width: 9),
                    Text(
                      widget.label,
                      style: _C.marker(
                        fontSize: 17,
                        letterSpacing: 1.4,
                        color: _C.ink,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ContactOwnerStickerButton extends StatefulWidget {
  final String handle;
  final Animation<double> pulseAnim;
  final VoidCallback onTap;

  const _ContactOwnerStickerButton({
    required this.handle,
    required this.pulseAnim,
    required this.onTap,
  });

  @override
  State<_ContactOwnerStickerButton> createState() =>
      _ContactOwnerStickerButtonState();
}

class _ContactOwnerStickerButtonState
    extends State<_ContactOwnerStickerButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 95),
        padding: const EdgeInsets.fromLTRB(7, 6, 11, 6),
        transform: Matrix4.identity()
          ..translate(_pressed ? 2.0 : 0.0, _pressed ? 2.0 : 0.0)
          ..rotateZ(_pressed ? 0.0 : -1.2 * math.pi / 180),
        decoration: BoxDecoration(
          color: _pressed ? _C.yellow : _C.cyan,
          border: Border.all(color: _C.ink, width: 2.5),
          borderRadius: _C.organicPillRadius,
          boxShadow: [
            BoxShadow(
              color: _C.ink,
              offset: _pressed ? const Offset(1.5, 1.5) : const Offset(3, 3.5),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Ikon Telegram + Titik Online Berdenyut
            SizedBox(
              width: 28,
              height: 28,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: _C.telegramBlue,
                      border: Border.all(color: _C.ink, width: 2),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(15),
                        topRight: Radius.circular(13),
                        bottomRight: Radius.circular(14),
                        bottomLeft: Radius.circular(15),
                      ),
                    ),
                    child: Center(
                      child: Transform.rotate(
                        angle: -0.45,
                        child: const Icon(
                          Icons.send_rounded,
                          size: 14,
                          color: _C.white,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: -3,
                    right: -3,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 1.0, end: 1.25)
                          .animate(widget.pulseAnim),
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: _C.green,
                          shape: BoxShape.circle,
                          border: Border.all(color: _C.ink, width: 1.8),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "CONTACT OWNER",
                  style: _C.marker(
                    fontSize: 11.5,
                    letterSpacing: 0.5,
                    height: 1.05,
                    color: _C.ink,
                  ),
                ),
                Text(
                  widget.handle,
                  style: _C.patrick(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    color: _C.inkSoft,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 3),
            const Icon(Icons.north_east_rounded, size: 15, color: _C.ink),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SKETCHBOOK ALERT DIALOG (_SketchAlertDialog)
// ═══════════════════════════════════════════════════════════════════════════
class _SketchAlertDialog extends StatefulWidget {
  final String title;
  final String message;
  final Color accentColor;
  final bool showContact;
  final bool isOwnerCard;
  final String ownerHandle;
  final String ownerTelegramUrl;
  final VoidCallback onOpenContact;
  final VoidCallback onClose;

  const _SketchAlertDialog({
    required this.title,
    required this.message,
    required this.accentColor,
    required this.showContact,
    required this.isOwnerCard,
    required this.ownerHandle,
    required this.ownerTelegramUrl,
    required this.onOpenContact,
    required this.onClose,
  });

  @override
  State<_SketchAlertDialog> createState() => _SketchAlertDialogState();
}

class _SketchAlertDialogState extends State<_SketchAlertDialog> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final Color titleColor = widget.accentColor == _C.red
        ? const Color(0xFFD90429)
        : (widget.accentColor == _C.blue || widget.isOwnerCard
            ? const Color(0xFF0077B6)
            : const Color(0xFFD97706));

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Transform.rotate(
        angle: -0.7 * math.pi / 180,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // Kartu Utama Dialog
            Container(
              margin: const EdgeInsets.only(top: 10),
              width: double.infinity,
              decoration: BoxDecoration(
                color: _C.paper,
                border: Border.all(color: _C.ink, width: 3.5),
                borderRadius: _C.organicCardRadius,
                boxShadow: const [
                  BoxShadow(color: _C.ink, offset: Offset(6, 7)),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CustomPaint(
                  painter: _DialogDotsPainter(),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: _C.marker(
                            fontSize: 19,
                            letterSpacing: 0.6,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.message,
                          style: _C.patrick(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _C.inkSoft,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (widget.isOwnerCard) ...[
                              _DialogPillButton(
                                label: _copied
                                    ? "✓ TERSALIN!"
                                    : "SALIN ${widget.ownerHandle}",
                                color: _copied ? _C.yellow : _C.cyan,
                                onTap: () async {
                                  await Clipboard.setData(
                                    ClipboardData(text: widget.ownerHandle),
                                  );
                                  if (!mounted) return;
                                  setState(() => _copied = true);
                                  Future.delayed(
                                    const Duration(milliseconds: 1600),
                                    () {
                                      if (mounted) {
                                        setState(() => _copied = false);
                                      }
                                    },
                                  );
                                },
                              ),
                              _DialogPillButton(
                                label: "BUKA TELEGRAM ↗",
                                color: _C.green,
                                onTap: () async {
                                  await launchUrl(
                                    Uri.parse(widget.ownerTelegramUrl),
                                    mode: LaunchMode.externalApplication,
                                  );
                                },
                              ),
                            ],
                            if (widget.showContact)
                              _DialogPillButton(
                                label: "CONTACT OWNER",
                                color: _C.orange,
                                onTap: widget.onOpenContact,
                              ),
                            _DialogPillButton(
                              label: "TUTUP",
                              color: _C.yellow,
                              onTap: widget.onClose,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Selotip Washi Tape Bergaris Diagonal di Bagian Atas
            Positioned(
              top: 0,
              child: Transform.rotate(
                angle: -2 * math.pi / 180,
                child: CustomPaint(
                  size: const Size(96, 19),
                  painter: _DiagonalWashiTapePainter(
                    accentColor: widget.accentColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogPillButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _DialogPillButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: _C.ink, width: 2.5),
          borderRadius: _C.organicPillRadius,
          boxShadow: const [
            BoxShadow(color: _C.ink, offset: Offset(2.5, 3)),
          ],
        ),
        child: Text(
          label,
          style: _C.marker(
            fontSize: 11.5,
            letterSpacing: 0.5,
            color: _C.ink,
          ),
        ),
      ),
    );
  }
}

class _DialogDotsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = _C.ink.withOpacity(0.12);
    for (double x = 8; x < size.width; x += 16) {
      for (double y = 8; y < size.height; y += 16) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DiagonalWashiTapePainter extends CustomPainter {
  final Color accentColor;

  _DiagonalWashiTapePainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRect(rect);

    canvas.drawRect(rect, Paint()..color = _C.yellow.withOpacity(0.88));

    final stripePaint = Paint()..color = accentColor.withOpacity(0.85);
    for (double x = -size.height; x < size.width + size.height; x += 20) {
      final stripe = Path()
        ..moveTo(x, size.height)
        ..lineTo(x + 10, size.height)
        ..lineTo(x + 10 + size.height, 0)
        ..lineTo(x + size.height, 0)
        ..close();
      canvas.drawPath(stripe, stripePaint);
    }
    canvas.restore();

    final edgePaint = Paint()
      ..color = _C.ink.withOpacity(0.35)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset.zero, Offset(0, size.height), edgePaint);
    canvas.drawLine(
      Offset(size.width, 0),
      Offset(size.width, size.height),
      edgePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _DiagonalWashiTapePainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}

// Helper untuk menggambar garis putus-putus pada Path apa pun
void _drawDashedPath(
  Canvas canvas,
  Path path,
  Paint paint,
  double dashWidth,
  double dashSpace,
) {
  for (final metric in path.computeMetrics()) {
    double distance = 0.0;
    while (distance < metric.length) {
      final next = math.min(distance + dashWidth, metric.length);
      canvas.drawPath(metric.extractPath(distance, next), paint);
      distance = next + dashSpace;
    }
  }
}