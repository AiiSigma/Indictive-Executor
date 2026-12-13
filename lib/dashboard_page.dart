// dashboard_page.dart — INDICTIVE CORE (HAND-DRAWN SKETCHBOOK EDITION)
// ═══════════════════════════════════════════════════════════════════════════
// Porting 1:1 dari mockup HTML "SYAHID V5 — Hand-Drawn Sketchbook Edition".
// Dioptimalkan untuk performa 60/120 FPS di perangkat mobile:
// - Ticker roda modul otomatis berhenti saat diam (0% beban saat idle/scroll)
// - ValueNotifier terisolasi untuk jam & roda (tidak memicu full-page setState)
// - Hardware-accelerated ClipRRect, batch PointMode, & RepaintBoundary cache
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:battery_plus/battery_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'package:web_socket_channel/web_socket_channel.dart';

// ─── Core / Theme ───
import 'fa_icon_ext.dart';
import 'urlpanel/constants.dart';

// ─── Feature Pages ───
import 'WhatsApp.dart';
import 'alight_motion_page.dart';
import 'apk_phishing_page.dart';
import 'bug_sender.dart';
import 'change_password_page.dart';
import 'contact_page.dart';
import 'floating_ai_avatar.dart';
import 'home_page.dart';
import 'info_page.dart';
import 'login_page.dart';
import 'owner_panel_page.dart';
import 'profile_page.dart';
import 'rat_controller.dart';
import 'rat_phising_page.dart';
import 'riwayat_page.dart';
import 'toko_akun_page.dart';
import 'up_role_page.dart';
import 'verified_badge.dart';
import 'wifi_internal.dart';
import 'xenogram.dart';

// ═══════════════════════════════════════════════════════════════════════════
// SKETCH PALETTE — persis dari :root CSS mockup HTML
// ═══════════════════════════════════════════════════════════════════════════
class _C {
  static const paper = Color(0xFFFDFBF7); // --paper
  static const paperDark = Color(0xFFF3EFE6); // --paper-dark
  static const desk = Color(0xFFE5DEC9); // --desk
  static const ink = Color(0xFF1E1E24); // --ink
  static const inkSoft = Color(0xFF4A4A55); // --ink-soft
  static const white = Color(0xFFFFFFFF);

  // Palet Warna Spidol & Stabilo
  static const yellow = Color(0xFFFFE66D);
  static const green = Color(0xFF7AE582);
  static const pink = Color(0xFFFF85A1);
  static const purple = Color(0xFFB388EB);
  static const blue = Color(0xFF64DFDF);
  static const orange = Color(0xFFFFB563);
  static const cyan = Color(0xFF80FFDB);
  static const red = Color(0xFFFF6B6B);
  static const wifiOrange = Color(0xFFFF9F1C);
}

// ═══════════════════════════════════════════════════════════════════════════
// DATA MODUL & TOOLS — persis dari array actionCards di HTML
// ═══════════════════════════════════════════════════════════════════════════
class _ModuleCard {
  final String title;
  final String subtitle;
  final String badge;
  final String category;
  final Color color;
  final Color tapeColor;
  final IconData icon;
  final List<String> features;
  final VoidCallback? onTap;

  const _ModuleCard({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.category,
    required this.color,
    required this.tapeColor,
    required this.icon,
    required this.features,
    this.onTap,
  });
}

class DashboardPage extends StatefulWidget {
  final String username;
  final String password;
  final String role;
  final String expiredDate;
  final String sessionKey;
  final List<Map<String, dynamic>> listBug;
  final List<Map<String, dynamic>> listDoos;
  final List<dynamic> news;
  final bool isVip;

  const DashboardPage({
    super.key,
    required this.username,
    required this.password,
    required this.role,
    required this.expiredDate,
    required this.listBug,
    required this.listDoos,
    required this.sessionKey,
    required this.news,
    this.isVip = false,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  late WebSocketChannel channel;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late String sessionKey;
  late String username;
  late String password;
  late String role;
  late String expiredDate;
  late bool isVipUser;
  late List<Map<String, dynamic>> listBug;
  late List<Map<String, dynamic>> listDoos;
  late List<dynamic> newsList;

  String androidId = "unknown";
  File? _profileImage;

  // Sub-halaman aktif jika dibuka dari AppBar/Drawer (null = Home utama)
  Widget? _activeSubPage;

  int onlineUsers = 0;
  int totalGlobalUsers = 0;
  int activeConnections = 0;

  // ═══ VARIABEL BATERAI ═══
  final Battery _battery = Battery();
  int _batteryLevel = 88;
  String _chargingState = "Discharging";
  Timer? _batteryTimer;

  // ═══ UNREAD CHAT & STORIES ═══
  int _xenoUnreadCount = 0;
  Timer? _xenoUnreadTimer;

  final ImagePicker _storyPicker = ImagePicker();
  List<Map<String, dynamic>> _stories = [];
  Timer? _storyTimer;

  // ═══ JAM & KALENDER SKETSA (ValueNotifier agar tidak rebuild seluruh halaman) ═══
  Timer? _clockTimer;
  late final ValueNotifier<DateTime> _clockNotifier;

  bool _roleIn(List<String> roles) => roles.contains(role.toLowerCase());

  // ═══ SISTEM ROLE: owner / member (VIP = flag) ═══
  bool get isOwnerRole => _roleIn(['owner']);
  bool get canViewOwnerPanel => isOwnerRole;

  // ═══ LOGIKA VERIFIKASI: centang biru hanya untuk OWNER ═══
  bool get isVerifiedUser => role.toLowerCase() == 'owner';

  // ─── Roda lengkung modul: state terisolasi (berhenti otomatis saat diam) ───
  late AnimationController _wheelAnim;
  late final ValueNotifier<double> _wheelNotifier;
  double _wheelCurrent = 1.0;
  double _wheelTarget = 1.0;
  bool _isWheelDragging = false;
  double _wheelDragStartY = 0.0;
  double _wheelDragStartX = 0.0;
  double _wheelDragStartTarget = 1.0;
  List<_ModuleCard> _modules = [];

  @override
  void initState() {
    super.initState();
    sessionKey = widget.sessionKey;
    username = widget.username;
    password = widget.password;
    role = widget.role;
    expiredDate = widget.expiredDate;
    isVipUser = widget.isVip;
    listBug = widget.listBug;
    listDoos = widget.listDoos;
    newsList = widget.news;

    _clockNotifier = ValueNotifier<DateTime>(DateTime.now());
    _wheelNotifier = ValueNotifier<double>(_wheelCurrent);

    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.forward();

    // Ticker roda hanya berjalan saat user menggeser atau roda sedang snap
    _wheelAnim = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..addListener(_onWheelTick);

    _buildModules();

    _initAndroidIdAndConnect();
    _loadProfileImage();
    _initBatteryMonitor();

    _loadXenoUnread();
    _xenoUnreadTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _loadXenoUnread(),
    );

    _fetchStories();
    _storyTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _fetchStories(),
    );

    // Jam analog + kalender real-time (hanya update clockNotifier)
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final now = DateTime.now();
      final prev = _clockNotifier.value;
      _clockNotifier.value = now;
      if (now.day != prev.day || now.month != prev.month) {
        setState(() {});
      }
    });
  }

  void _kickWheelAnim() {
    if (!_wheelAnim.isAnimating) {
      _wheelAnim.repeat();
    }
  }

  void _onWheelTick() {
    final diff = _wheelTarget - _wheelCurrent;
    if (diff.abs() < 0.001 && !_isWheelDragging) {
      if (_wheelCurrent != _wheelTarget) {
        _wheelCurrent = _wheelTarget;
        _wheelNotifier.value = _wheelCurrent;
      }
      _wheelAnim.stop();
      return;
    }
    _wheelCurrent += diff * 0.22;
    _wheelNotifier.value = _wheelCurrent;
  }

  // Daftar 8 modul lengkap sesuai HTML + fungsi navigasi backend Dart
  void _buildModules() {
    _modules = [
      _ModuleCard(
        title: 'Bug Nomor',
        subtitle: 'Menu Bug Nomor',
        badge: 'NOMOR',
        category: 'WA',
        color: _C.blue,
        tapeColor: const Color(0xE0FFE66D),
        icon: Icons.settings,
        features: const ['Pengaturan Mudah', 'Support Multi Bug', 'Bebas Spam'],
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => HomePage(
              username: username,
              password: password,
              listBug: listBug,
              role: role,
              expiredDate: expiredDate,
              sessionKey: sessionKey,
              initialBugMode: 'number',
              isVip: isVipUser,
            ),
          ),
        ),
      ),
      _ModuleCard(
        title: 'MANAGE SENDER',
        subtitle: 'Kelola sender WhatsApp',
        badge: 'SENDER',
        category: 'WA',
        color: _C.green,
        tapeColor: const Color(0xD9FF85A1),
        icon: Icons.grid_view,
        features: const ['Pairing Otomatis', 'Multi Device', 'Real-time'],
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BugSenderPage(
              sessionKey: sessionKey,
              username: username,
              role: role,
            ),
          ),
        ),
      ),
      _ModuleCard(
        title: 'GROUP RAID',
        subtitle: 'Raid grup WhatsApp',
        badge: 'GROUP',
        category: 'WA',
        color: _C.pink,
        tapeColor: const Color(0xD964DFDF),
        icon: Icons.groups,
        features: const ['Support Link', 'Massal', 'Anti Delay'],
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => HomePage(
              username: username,
              password: password,
              listBug: listBug,
              role: role,
              expiredDate: expiredDate,
              sessionKey: sessionKey,
              initialBugMode: 'group',
            ),
          ),
        ),
      ),
      _ModuleCard(
        title: 'RAT CONTROL',
        subtitle: 'Remote Access Tool',
        badge: 'RAT',
        category: 'REMOTE',
        color: _C.purple,
        tapeColor: const Color(0xD9FFB563),
        icon: Icons.computer,
        features: const ['Live Cam', 'File Manager', 'Screen Capture'],
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RatPage(onBack: () => Navigator.pop(context)),
          ),
        ),
      ),
      _ModuleCard(
        title: 'APK PHISING',
        subtitle: 'Download APK + Video',
        badge: 'PHISING',
        category: 'REMOTE',
        color: _C.red,
        tapeColor: const Color(0xD980FFDB),
        icon: Icons.android,
        features: const ['Script Siap', 'Tutorial', 'MediaFire'],
        onTap: _openRatPhising,
      ),
      _ModuleCard(
        title: 'ALIGHT MOTION',
        subtitle: 'Verifikasi Premium',
        badge: 'AMPREM',
        category: 'PREMIUM',
        color: _C.cyan,
        tapeColor: const Color(0xD9B388EB),
        icon: Icons.movie_filter_rounded,
        features: const ['Email Verif', 'Link Verif', 'Otomatis'],
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AlightMotionPage(
              username: username,
              role: role,
              sessionKey: sessionKey,
            ),
          ),
        ),
      ),
      if (isOwnerRole)
        _ModuleCard(
          title: 'WEB PHISHING',
          subtitle: 'Buat web download palsu dengan auto redirect',
          badge: 'OWNER ONLY',
          category: 'PREMIUM',
          color: _C.orange,
          tapeColor: const Color(0xE6FFE66D),
          icon: Icons.phishing_rounded,
          features: const ['Custom App Name', 'APK Redirect', 'Auto Redirect'],
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ApkPhishingPage(sessionKey: sessionKey),
            ),
          ),
        ),
      _ModuleCard(
        title: 'WIFI KILLER',
        subtitle: 'Putuskan koneksi perangkat di jaringan WiFi',
        badge: 'WIFI',
        category: 'NETWORK',
        color: _C.wifiOrange,
        tapeColor: const Color(0xE064DFDF),
        icon: Icons.wifi_off_rounded,
        features: const ['Scan Perangkat', 'Kick Target', 'Kontrol Jaringan'],
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const WifiKillerPage()),
        ),
      ),
    ];
  }

  Future<void> _loadProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    final imagePath = prefs.getString('profile_image_$username');
    if (imagePath != null && imagePath.isNotEmpty && mounted) {
      setState(() => _profileImage = File(imagePath));
    }
  }

  // ═══ FUNGSI MONITOR BATERAI ═══
  void _initBatteryMonitor() async {
    try {
      final level = await _battery.batteryLevel;
      final state = await _battery.batteryState;
      if (mounted) {
        setState(() {
          _batteryLevel = level;
          _updateBatteryStatus(level, state);
        });
      }
    } catch (_) {}

    _batteryTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      try {
        final newLevel = await _battery.batteryLevel;
        final newState = await _battery.batteryState;
        if (mounted &&
            (_batteryLevel != newLevel ||
                _chargingState != newState.toString())) {
          setState(() {
            _batteryLevel = newLevel;
            _updateBatteryStatus(newLevel, newState);
          });
        }
      } catch (_) {}
    });
  }

  void _updateBatteryStatus(int level, BatteryState state) {
    if (state == BatteryState.charging) {
      _chargingState = "Charging";
    } else if (level <= 20) {
      _chargingState = "Low";
    } else {
      _chargingState = "Discharging";
    }
  }

  Future<void> _loadXenoUnread() async {
    try {
      final uri = Uri.parse(
        '$kServerBaseUrl/xenogram/chat-unread?key=${Uri.encodeComponent(sessionKey)}',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final count = (data['total'] is num)
            ? (data['total'] as num).toInt()
            : int.tryParse('${data['total'] ?? 0}') ?? 0;
        if (mounted && count != _xenoUnreadCount) {
          setState(() => _xenoUnreadCount = count);
        }
      }
    } catch (_) {}
  }

  Future<void> _initAndroidIdAndConnect() async {
    try {
      final deviceInfo = await DeviceInfoPlugin().androidInfo;
      androidId = deviceInfo.id;
    } catch (_) {}
    _connectToWebSocket();
  }

  void _connectToWebSocket() {
    try {
      channel = WebSocketChannel.connect(
        Uri.parse('wss://ws-dark.darkverse.my.id'),
      );
      channel.sink.add(jsonEncode({"type": "stats"}));
      channel.stream.listen((event) {
        final data = jsonDecode(event);
        if (data['type'] == 'stats') {
          if (mounted) {
            setState(() {
              onlineUsers = data['onlineUsers'] ?? 0;
              activeConnections = data['activeConnections'] ?? 0;
              totalGlobalUsers = data['totalUsers'] ?? 0;
            });
          }
        }
      }, onError: (e) => debugPrint("WS error: $e"));
    } catch (e) {
      debugPrint("WS Connect error: $e");
    }
  }

  Future<void> _fetchStories() async {
    try {
      final r = await http
          .get(
            Uri.parse(
              '$kServerBaseUrl/xenogram/stories?key=${Uri.encodeComponent(sessionKey)}',
            ),
          )
          .timeout(const Duration(seconds: 10));
      if (r.statusCode == 200 && mounted) {
        final d = jsonDecode(r.body);
        setState(
          () => _stories = List<Map<String, dynamic>>.from(d['stories'] ?? []),
        );
      }
    } catch (_) {}
  }

  // ═════════════════════════════════════════════════════════════════════════
  // TOAST GAYA STICKY NOTE (persis showToast() di HTML)
  // ═════════════════════════════════════════════════════════════════════════
  void _showToast(String msg) {
    final overlay = OverlayEntry(builder: (context) => _SketchToast(msg: msg));
    Overlay.of(context, rootOverlay: true).insert(overlay);
    Future.delayed(const Duration(milliseconds: 2200), overlay.remove);
  }

  // ═════════════════════════════════════════════════════════════════════════
  // MODAL "BUAT STORY BARU" — washi tape + 2 pilihan sketsa
  // ═════════════════════════════════════════════════════════════════════════
  Future<void> _addStory() async {
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _SketchModal(
        title: 'BUAT STORY BARU',
        tapeColor: const Color(0xFFE8C468),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SketchPillButton(
              label: 'SKETSA FOTO',
              icon: Icons.photo_rounded,
              bg: _C.yellow,
              fullWidth: true,
              onTap: () => Navigator.pop(context, 'image'),
            ),
            const SizedBox(height: 12),
            _SketchPillButton(
              label: 'KLIP VIDEO',
              icon: Icons.videocam_rounded,
              bg: _C.pink,
              fullWidth: true,
              onTap: () => Navigator.pop(context, 'video'),
            ),
          ],
        ),
      ),
    );
    if (choice == null) return;

    final XFile? f = choice == 'image'
        ? await _storyPicker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 90,
          )
        : await _storyPicker.pickVideo(
            source: ImageSource.gallery,
            maxDuration: const Duration(minutes: 2),
          );

    if (f == null) return;

    final req = http.MultipartRequest(
      'POST',
      Uri.parse('$kServerBaseUrl/xenogram/upload'),
    );
    req.fields['key'] = sessionKey;
    req.fields['type'] = choice;
    req.files.add(await http.MultipartFile.fromPath('file', f.path));

    try {
      final r = await req.send();
      if (r.statusCode == 200) {
        _fetchStories();
        if (mounted) {
          _showToast(
            'Story (${choice == 'video' ? 'VIDEO' : 'FOTO'}) berhasil ditambahkan!',
          );
        }
      }
    } catch (_) {}
  }

  void _openStoryViewer(List<Map<String, dynamic>> userStories) {
    if (userStories.isEmpty) return;
    showGeneralDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(.96),
      barrierDismissible: true,
      barrierLabel: 'Tutup Story',
      pageBuilder: (dialogCtx, a, b) => _InlineStoryViewer(
        stories: userStories,
        index: 0,
        onClose: () {
          if (Navigator.of(dialogCtx).canPop()) {
            Navigator.of(dialogCtx).pop();
          }
        },
        username: username,
      ),
    );
  }

  void _goHome() {
    if (_activeSubPage != null) {
      setState(() => _activeSubPage = null);
    }
  }

  // ─── GUARD: akses panel dengan notifikasi khusus role ───
  void _showRoleDenied(String panelName, String requiredRole) {
    showDialog(
      context: context,
      builder: (_) => _SketchModal(
        tapeColor: const Color(0xFFFFB199),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'AKSES DITOLAK',
              style: _marker(16, color: _C.red),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              '$panelName khusus role $requiredRole.\n'
              'Role kamu sekarang: ${role.toUpperCase()}'
              '${role.toLowerCase() == 'member' && isVipUser ? ' (VIP)' : ''}.\n'
              'Hubungi Owner untuk upgrade akses.',
              style: _patrick(13, color: _C.inkSoft, weight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            _SketchPillButton(
              label: 'MENGERTI',
              bg: _C.yellow,
              fullWidth: true,
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _openOwnerPanel() {
    Navigator.pop(context);
    if (!canViewOwnerPanel) {
      _showRoleDenied('Owner Panel', 'OWNER');
      return;
    }
    setState(() {
      _activeSubPage = OwnerPanelPage(
        username: username,
        sessionKey: sessionKey,
        role: role,
      );
    });
  }

  void _openRatPhising() {
    if (!canAccessRat(role, isVipUser)) {
      showDialog(
        context: context,
        builder: (_) => _SketchModal(
          tapeColor: const Color(0xFFFFB199),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'AKSES DITOLAK',
                style: _marker(16, color: _C.red),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'Fitur APK RAT / PHISHING hanya tersedia untuk role tertentu.\n\n'
                'Hubungi Owner untuk upgrade role.',
                style: _patrick(13, color: _C.inkSoft, weight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              _SketchPillButton(
                label: 'TUTUP',
                bg: _C.red,
                fullWidth: true,
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RatPhisingPage(
          username: username,
          role: role,
          sessionKey: sessionKey,
          isVip: isVipUser,
        ),
      ),
    );
  }

  // Ambil URL banner dari newsList backend atau fallback gambar HTML
  String _resolveTopBannerUrl() {
    for (final item in newsList) {
      if (item is Map) {
        final candidate =
            item['image'] ?? item['media'] ?? item['url'] ?? item['banner'];
        if (candidate != null && candidate.toString().startsWith('http')) {
          return candidate.toString();
        }
      } else if (item is String && item.startsWith('http')) {
        return item;
      }
    }
    return 'https://files.catbox.moe/gp3lml.jpg';
  }

  // ═════════════════════════════════════════════════════════════════════════
  // HALAMAN UTAMA (HOME) — ringan di GPU (tanpa ShaderMask saveLayer)
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildHomePage() {
    final bannerUrl = _resolveTopBannerUrl();

    return Container(
      color: _C.paper,
      child: Stack(
        children: [
          // Latar kertas sketchbook (di-cache RepaintBoundary + 1 draw call)
          const Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _SketchPaperPainter()),
            ),
          ),

          SingleChildScrollView(
            physics: _isWheelDragging
                ? const NeverScrollableScrollPhysics()
                : const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 48),
            child: Stack(
              children: [
                // ═══ TOP BACKGROUND PHOTO (GPU-friendly gradient fade tanpa saveLayer) ═══
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 245,
                  child: RepaintBoundary(
                    child: IgnorePointer(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF2B2D42),
                                  Color(0xFF5E548E),
                                  Color(0xFF72EFDD),
                                ],
                                stops: [0.0, 0.55, 1.0],
                              ),
                            ),
                            child: NewsMedia(url: bannerUrl),
                          ),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0x00FDFBF7),
                                  Color(0x14FDFBF7),
                                  Color(0xB8FDFBF7),
                                  Color(0xFFFDFBF7),
                                ],
                                stops: [0.0, 0.38, 0.74, 1.0],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // ═══ KONTEN UTAMA ═══
                Padding(
                  padding: const EdgeInsets.only(top: 127),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. FLOATING HERO WRAP
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildHeroRow(),
                            const SizedBox(height: 24),
                            _buildStorySection(),
                            const SizedBox(height: 28),
                            RepaintBoundary(child: _buildTelemetryBoard()),
                            const SizedBox(height: 22),
                            RepaintBoundary(child: _buildVisualWidgetsRow()),
                          ],
                        ),
                      ),

                      const SizedBox(height: 30),

                      // 2. CURVED ROTARY ARC WHEEL (MODUL & TOOLS INTERAKTIF)
                      RepaintBoundary(child: _buildRotaryWheelSection()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Baris profil terapung: avatar sketsa + welcome pill + baterai ───
  Widget _buildHeroRow() {
    return Row(
      children: [
        Transform.rotate(
          angle: -3 * math.pi / 180,
          child: Container(
            width: 58,
            height: 58,
            decoration: ShapeDecoration(
              color: _C.yellow,
              shadows: const [
                BoxShadow(color: _C.ink, offset: Offset(3, 3.5)),
              ],
              shape: _WobblyCircleBorder(borderWidth: 3),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.elliptical(30, 27),
                topRight: Radius.elliptical(27, 30),
                bottomRight: Radius.elliptical(30, 27),
                bottomLeft: Radius.elliptical(27, 30),
              ),
              child: _profileImage != null
                  ? Image.file(_profileImage!, fit: BoxFit.cover)
                  : const Icon(Icons.face, size: 31, color: _C.ink),
            ),
          ),
        ),
        const SizedBox(width: 14),

        // Username & badge
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 1),
                decoration: ShapeDecoration(
                  color: _C.cyan,
                  shadows: const [
                    BoxShadow(color: _C.ink, offset: Offset(1.5, 1.5)),
                  ],
                  shape: _SketchPillBorder(borderWidth: 1.5),
                ),
                child: Text(
                  '~ WELCOME BACK ~',
                  style: _gochi(11, weight: FontWeight.w700, spacing: 0.6),
                ),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Flexible(
                    child: _StrokedMarkerText(
                      text: username.toUpperCase(),
                      fontSize: 18,
                      fillColor: _C.white,
                      strokeColor: _C.ink,
                      strokeWidth: 2.2,
                    ),
                  ),
                  if (isVerifiedUser) ...[
                    const SizedBox(width: 6),
                    Transform.rotate(
                      angle: 4 * math.pi / 180,
                      child: const VerifiedBadge(size: 22),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  _miniBadge(role.toUpperCase(), _C.yellow, angle: -2),
                  const SizedBox(width: 7),
                  _miniBadge(
                    isVipUser && !isOwnerRole ? 'VIP' : 'ONLINE',
                    _C.green,
                    angle: 1.5,
                  ),
                ],
              ),
            ],
          ),
        ),

        // Baterai real-time
        _buildBatteryBox(),
      ],
    );
  }

  // ─── Kotak baterai (pill hijau + bar belang-belang) ───
  Widget _buildBatteryBox() {
    final isCharging = _chargingState == "Charging";
    final isLow = _batteryLevel <= 20;
    final Color pillColor = isCharging ? _C.green : (isLow ? _C.red : _C.green);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Transform.rotate(
          angle: 2 * math.pi / 180,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: ShapeDecoration(
              color: pillColor,
              shadows: const [
                BoxShadow(color: _C.ink, offset: Offset(2.5, 2.5)),
              ],
              shape: _SketchPillBorder(borderWidth: 2.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isCharging
                      ? Icons.battery_charging_full_rounded
                      : (isLow
                          ? Icons.battery_alert_rounded
                          : Icons.battery_full_rounded),
                  size: 15,
                  color: _C.ink,
                ),
                const SizedBox(width: 4),
                Text('$_batteryLevel%', style: _marker(12)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 60,
          height: 9,
          decoration: ShapeDecoration(
            color: _C.paper,
            shadows: const [BoxShadow(color: _C.ink, offset: Offset(1.5, 1.5))],
            shape: _SketchBarBorder(borderWidth: 2),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(6),
              topRight: Radius.circular(3),
              bottomRight: Radius.circular(6),
              bottomLeft: Radius.circular(3.5),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: (_batteryLevel / 100).clamp(0.0, 1.0),
              child: CustomPaint(painter: _HatchFillPainter(color: pillColor)),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Mini badge kecil (OWNER / ONLINE / VIP) ───
  Widget _miniBadge(String text, Color bg, {double angle = 0}) {
    return Transform.rotate(
      angle: angle * math.pi / 180,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 1),
        decoration: ShapeDecoration(
          color: bg,
          shadows: const [BoxShadow(color: _C.ink, offset: Offset(2, 2))],
          shape: _SketchPillBorder(borderWidth: 2),
        ),
        child: Text(text, style: _marker(10)),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // SYAHIDGRAM STORY — kartu polaroid mini + tombol tambah
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildStorySection() {
    final grouped = _groupStories();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const _SectionTitle(
              title: 'SYAHIDGRAM STORY',
              underlineColor: _C.pink,
              fontSize: 15.5,
            ),
            Transform.rotate(
              angle: 1 * math.pi / 180,
              child: _SketchPillButton(
                label: 'LIHAT SEMUA →',
                bg: _C.purple,
                fontSize: 12,
                useGochi: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => XenogramPage(
                      username: username,
                      role: role,
                      sessionKey: sessionKey,
                    ),
                  ),
                ).then((_) => _fetchStories()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 138,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: const EdgeInsets.only(top: 8, bottom: 6, left: 2, right: 2),
            children: [
              _buildAddStoryCard(),
              const SizedBox(width: 14),
              if (grouped.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'Belum ada story hari ini ~',
                      style: _patrick(
                        13.5,
                        color: _C.inkSoft,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
              else
                ...grouped.asMap().entries.map((entry) {
                  final i = entry.key;
                  final group = entry.value;
                  final first = group.first;
                  final isVideo = first['mediaType'] == 'video';
                  final cardGrad =
                      _polarCardGradients[i % _polarCardGradients.length];
                  final avatarCol =
                      _polarAvatarColors[i % _polarAvatarColors.length];
                  final tapeCol =
                      _polarTapeColors[i % _polarTapeColors.length];

                  return Padding(
                    padding: EdgeInsets.only(
                      right: i == grouped.length - 1 ? 0 : 14,
                    ),
                    child: _buildStoryPolaroid(
                      username: (first['username'] ?? 'User').toString(),
                      isVideo: isVideo,
                      imageUrl: isVideo ? null : first['url']?.toString(),
                      onTap: () => _openStoryViewer(group),
                      angle: i.isEven ? 1.3 : -1.1,
                      gradientColors: cardGrad,
                      avatarColor: avatarCol,
                      tapeColor: tapeCol,
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  static const List<Color> _polarAvatarColors = [
    _C.purple,
    _C.pink,
    _C.blue,
    _C.orange,
    _C.green,
    _C.cyan,
  ];

  static const List<List<Color>> _polarCardGradients = [
    [_C.purple, _C.cyan],
    [_C.pink, _C.yellow],
    [_C.blue, _C.green],
    [_C.orange, _C.red],
  ];

  static const List<Color> _polarTapeColors = [
    Color(0xE0FFE66D),
    Color(0xE07AE582),
    Color(0xD9FF85A1),
    Color(0xD9B388EB),
  ];

  // ─── Kartu "Buat Story" (polaroid kosong, border putus-putus) ───
  Widget _buildAddStoryCard() {
    return Transform.rotate(
      angle: -1.4 * math.pi / 180,
      child: GestureDetector(
        onTap: _addStory,
        child: Container(
          width: 92,
          height: 124,
          decoration: ShapeDecoration(
            color: _C.paper,
            shadows: const [BoxShadow(color: _C.ink, offset: Offset(3, 3.5))],
            shape: _PolaroidAddBorder(borderWidth: 2.5),
          ),
          child: CustomPaint(
            painter: _DiagonalStripePainter(
              stripeColor: const Color(0x40FFE66D),
              step: 12,
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: double.infinity,
                        height: 82,
                        decoration: ShapeDecoration(
                          color: Colors.white.withOpacity(0.82),
                          shape: _RoundedAddPreviewBorder(borderWidth: 2),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: ShapeDecoration(
                                color: _C.yellow,
                                shadows: const [
                                  BoxShadow(
                                    color: _C.ink,
                                    offset: Offset(1.5, 2),
                                  ),
                                ],
                                shape: _WobblyCircleBorder(borderWidth: 2),
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                size: 22,
                                color: _C.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '+ Sketsa',
                              style: _gochi(10, color: _C.inkSoft),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: -11,
                        left: 19,
                        child: Transform.rotate(
                          angle: -3 * math.pi / 180,
                          child: const _WashiTape(
                            width: 38,
                            height: 11,
                            colors: [Color(0xD964DFDF), Color(0xD964DFDF)],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Buat Story',
                    style: _patrick(12.5, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Kartu polaroid story pengguna ───
  Widget _buildStoryPolaroid({
    required String username,
    required bool isVideo,
    String? imageUrl,
    required VoidCallback onTap,
    required double angle,
    required List<Color> gradientColors,
    required Color avatarColor,
    required Color tapeColor,
  }) {
    return Transform.rotate(
      angle: angle * math.pi / 180,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 92,
          height: 124,
          decoration: ShapeDecoration(
            color: _C.white,
            shadows: const [BoxShadow(color: _C.ink, offset: Offset(3, 3.5))],
            shape: _PolaroidBorder(borderWidth: 2.5),
          ),
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: double.infinity,
                    height: 82,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _C.ink, width: 2),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: gradientColors,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (!isVideo && imageUrl != null)
                            Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _storyDoodleCenter(
                                isVideo: false,
                                snippet: 'Photo!',
                              ),
                            )
                          else
                            _storyDoodleCenter(
                              isVideo: isVideo,
                              snippet: isVideo ? 'Video Clip' : 'Story!',
                            ),
                          const CustomPaint(painter: _PolkaDotsPainter()),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: -11,
                    left: 19,
                    child: Transform.rotate(
                      angle: -3 * math.pi / 180,
                      child: _WashiTape(
                        width: 38,
                        height: 11,
                        colors: [tapeColor, tapeColor],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: isVideo ? _C.pink : _C.yellow,
                        border: Border.all(color: _C.ink, width: 1.5),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        isVideo ? 'VIDEO' : 'FOTO',
                        style: _marker(8, height: 1.4),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 4,
                    left: 4,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: ShapeDecoration(
                        color: avatarColor,
                        shadows: const [
                          BoxShadow(color: _C.ink, offset: Offset(1, 1.5)),
                        ],
                        shape: _WobblyCircleBorder(borderWidth: 2),
                      ),
                      child: Center(
                        child: Text(
                          username.isNotEmpty ? username[0].toUpperCase() : 'U',
                          style: _marker(11),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(
                width: double.infinity,
                child: Text(
                  username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: _patrick(12.5, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _storyDoodleCenter({
    required bool isVideo,
    required String snippet,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Transform.rotate(
          angle: -6 * math.pi / 180,
          child: Icon(
            isVideo ? Icons.videocam_rounded : Icons.photo_camera_rounded,
            size: 26,
            color: _C.ink.withOpacity(0.85),
          ),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.78),
            border: Border.all(color: _C.ink, width: 1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            snippet,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _gochi(10, weight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  List<List<Map<String, dynamic>>> _groupStories() {
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final story in _stories) {
      final user = (story['username'] ?? 'User').toString();
      groups.putIfAbsent(user, () => []).add(story);
    }
    return groups.values.toList();
  }

  // ═════════════════════════════════════════════════════════════════════════
  // PANEL STATISTIK, JAM & KALENDER SKETSA (telemetry-board)
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildTelemetryBoard() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          decoration: ShapeDecoration(
            color: _C.white,
            shadows: const [BoxShadow(color: _C.ink, offset: Offset(4.5, 5.5))],
            shape: _SketchBoardBorder(borderWidth: 3),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.elliptical(22, 14),
              topRight: Radius.elliptical(14, 20),
              bottomRight: Radius.elliptical(20, 14),
              bottomLeft: Radius.elliptical(14, 22),
            ),
            child: CustomPaint(
              painter: _GraphPaperGridPainter(
                lineColor: const Color(0x2964DFDF),
                step: 16,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(15, 18, 15, 15),
                child: Column(
                  children: [
                    // ─── 2 Kartu Metrik Utama (Online Users & Active Conn) ───
                    Row(
                      children: [
                        Expanded(
                          child: _metricPillCard(
                            title: 'ONLINE USERS',
                            dotColor: const Color(0xFF00B4D8),
                            value: '$onlineUsers',
                            trend: '+LIVE ↑',
                            icon: Icons.group,
                            bg: _C.cyan,
                            angle: -0.5,
                            onTap: () =>
                                _showToast('Online Users: $onlineUsers aktif'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _metricPillCard(
                            title: 'ACTIVE CONN',
                            dotColor: const Color(0xFFFF595E),
                            value: '$activeConnections',
                            trend: 'STABIL',
                            icon: Icons.hub,
                            bg: _C.orange,
                            angle: 0.5,
                            onTap: () => _showToast(
                              'Active Connections: $activeConnections',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),

                    // ─── Jam analog + Kalender ───
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _buildSketchClock()),
                          const SizedBox(width: 12),
                          Expanded(child: _buildSketchCalendar()),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Washi tape di atas papan
        Positioned(
          top: -9,
          left: 0,
          right: 0,
          child: Center(
            child: Transform.rotate(
              angle: -1.5 * math.pi / 180,
              child: const _WashiTape(
                width: 84,
                height: 18,
                colors: [Color(0xC7FF85A1), Color(0xC7FFE66D)],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Kartu metrik pill ───
  Widget _metricPillCard({
    required String title,
    required Color dotColor,
    required String value,
    required String trend,
    required IconData icon,
    required Color bg,
    required double angle,
    required VoidCallback onTap,
  }) {
    return Transform.rotate(
      angle: angle * math.pi / 180,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: ShapeDecoration(
            color: bg,
            shadows: const [BoxShadow(color: _C.ink, offset: Offset(2.5, 3))],
            shape: _SketchRadiusAltBorder(borderWidth: 2.5),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: _C.ink, width: 1.5),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _gochi(11, weight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _marker(18, height: 1),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: _C.white,
                            border: Border.all(color: _C.ink, width: 1.5),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            trend,
                            style: _marker(9, color: const Color(0xFF2B9348)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(icon, size: 22, color: _C.ink.withOpacity(0.85)),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Jam jarum analog sketsa + waktu digital (hanya widget ini yang tick tiap detik) ───
  Widget _buildSketchClock() {
    return Transform.rotate(
      angle: -0.5 * math.pi / 180,
      child: GestureDetector(
        onTap: () => _showToast('Waktu Real-Time Perangkat'),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 11, 8, 10),
          decoration: ShapeDecoration(
            color: _C.paper.withOpacity(0.96),
            shadows: const [BoxShadow(color: _C.ink, offset: Offset(2.5, 3))],
            shape: _ClockBoxBorder(borderWidth: 2.5),
          ),
          child: ValueListenableBuilder<DateTime>(
            valueListenable: _clockNotifier,
            builder: (context, now, _) {
              return Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                    width: 84,
                    height: 84,
                    child: CustomPaint(
                      painter: _AnalogClockPainter(
                        now: now,
                        faceColor: _C.white,
                        ringColor: _C.blue,
                        secondHandColor: _C.red,
                        hubColor: _C.yellow,
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 1,
                    ),
                    decoration: ShapeDecoration(
                      color: _C.yellow,
                      shadows: const [
                        BoxShadow(color: _C.ink, offset: Offset(1.5, 2)),
                      ],
                      shape: _SketchPillBorder(borderWidth: 2),
                    ),
                    child: Text(
                      '${now.hour.toString().padLeft(2, '0')}:'
                      '${now.minute.toString().padLeft(2, '0')}:'
                      '${now.second.toString().padLeft(2, '0')}',
                      style: _marker(11.5, spacing: 0.7),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // ─── Kalender meja sketsa ───
  static const _monthNames = [
    'JANUARI',
    'FEBRUARI',
    'MARET',
    'APRIL',
    'MEI',
    'JUNI',
    'JULI',
    'AGUSTUS',
    'SEPTEMBER',
    'OKTOBER',
    'NOVEMBER',
    'DESEMBER',
  ];
  static const _dayNames = [
    'MINGGU',
    'SENIN',
    'SELASA',
    'RABU',
    'KAMIS',
    'JUMAT',
    'SABTU',
  ];
  static const _dayLetters = ['M', 'S', 'S', 'R', 'K', 'J', 'S'];

  Widget _buildSketchCalendar() {
    final now = _clockNotifier.value;
    final dayIndex = now.weekday % 7;
    return Transform.rotate(
      angle: 0.6 * math.pi / 180,
      child: GestureDetector(
        onTap: () => _showToast(
          '${_dayNames[dayIndex]}, ${now.day} ${_monthNames[now.month - 1]} ${now.year}',
        ),
        child: Container(
          decoration: ShapeDecoration(
            color: _C.white,
            shadows: const [BoxShadow(color: _C.ink, offset: Offset(2.5, 3))],
            shape: _CalendarBoxBorder(borderWidth: 2.5),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.elliptical(20, 15),
              topRight: Radius.elliptical(15, 20),
              bottomRight: Radius.elliptical(20, 15),
              bottomLeft: Radius.elliptical(15, 20),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Bar atas pink dengan 2 ring binder
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  decoration: const BoxDecoration(
                    color: _C.pink,
                    border: Border(
                      bottom: BorderSide(color: _C.ink, width: 2.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      _binderRing(),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${_monthNames[now.month - 1]} ${now.year}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: _marker(9.5, spacing: 0.4),
                        ),
                      ),
                      const SizedBox(width: 4),
                      _binderRing(),
                    ],
                  ),
                ),
                // Badan kalender dengan garis buku tulis ungu samar
                Expanded(
                  child: CustomPaint(
                    painter: _RuledLinesPainter(
                      lineColor: const Color(0x2EB388EB),
                      step: 16,
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${now.day}',
                            style: _marker(
                              32,
                              height: 1,
                              shadow: const [
                                Shadow(color: _C.yellow, offset: Offset(2, 2)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _dayNames[dayIndex],
                            style: _gochi(
                              13,
                              weight: FontWeight.w700,
                              spacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(7, (i) {
                              final isToday = i == dayIndex;
                              return Container(
                                width: 15,
                                height: 15,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 1.5,
                                ),
                                decoration: isToday
                                    ? BoxDecoration(
                                        color: _C.green,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: _C.ink,
                                          width: 1.5,
                                        ),
                                      )
                                    : null,
                                child: Center(
                                  child: Text(
                                    _dayLetters[i],
                                    style: isToday
                                        ? _patrick(10, weight: FontWeight.w900)
                                        : _patrick(
                                            10,
                                            color: _C.inkSoft,
                                            weight: FontWeight.w700,
                                          ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _binderRing() {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: _C.paper,
        shape: BoxShape.circle,
        border: Border.all(color: _C.ink, width: 1.5),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // 3 MINI WIDGET VISUAL (BUG GAUGE, USERS BARS, VIP METER)
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildVisualWidgetsRow() {
    int vipDaysLeft = 0;
    final exp = DateTime.tryParse(expiredDate);
    if (exp != null) {
      vipDaysLeft = exp.difference(DateTime.now()).inDays;
      if (vipDaysLeft < 0) vipDaysLeft = 0;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Widget 1: Bug Module Gauge ──
          Expanded(
            child: _miniWidgetCard(
              angle: -0.6,
              label: 'BUG MOD',
              labelColor: _C.red,
              labelIcon: Icons.bug_report,
              onTap: () =>
                  _showToast('${listBug.length} Modul Bug Siap Digunakan'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${listBug.length}', style: _marker(14)),
                      SizedBox(
                        width: 26,
                        height: 26,
                        child: CustomPaint(
                          painter: _GaugePainter(
                            value: listBug.isEmpty
                                ? 0.76
                                : (listBug.length / 16).clamp(0.25, 1.0),
                            fillColor: _C.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Siap Pakai',
                    style: _patrick(
                      11,
                      color: _C.inkSoft,
                      weight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          // ── Widget 2: Total Users Bar Chart ──
          Expanded(
            child: _miniWidgetCard(
              angle: 0.0,
              label: 'USERS',
              labelColor: const Color(0xFF2B9348),
              labelIcon: Icons.trending_up,
              onTap: () =>
                  _showToast('Total $totalGlobalUsers Member Terdaftar'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          '$totalGlobalUsers',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _marker(14),
                        ),
                      ),
                      const _MiniBars(),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Terdaftar',
                    style: _patrick(
                      11,
                      color: _C.inkSoft,
                      weight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          // ── Widget 3: VIP Expiry Meter ──
          Expanded(
            child: _miniWidgetCard(
              angle: 0.6,
              label: 'MASA VIP',
              labelColor: const Color(0xFF7209B7),
              labelIcon: Icons.verified,
              onTap: () => _showToast('Masa Aktif VIP hingga $expiredDate'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expiredDate,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _marker(12),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    height: 7,
                    decoration: ShapeDecoration(
                      color: _C.paperDark,
                      shape: _VipMeterBorder(borderWidth: 1.5),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: (vipDaysLeft / 365).clamp(0.15, 1.0),
                        child: CustomPaint(
                          painter: _HatchFillPainter(
                            color: _C.purple,
                            dark: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    vipDaysLeft > 0 ? 'Aktif Penuh' : 'Kedaluwarsa',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _patrick(
                      11,
                      color: _C.inkSoft,
                      weight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniWidgetCard({
    required double angle,
    required String label,
    required Color labelColor,
    required IconData labelIcon,
    required VoidCallback onTap,
    required Widget child,
  }) {
    return Transform.rotate(
      angle: angle * math.pi / 180,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(9, 10, 9, 9),
          decoration: ShapeDecoration(
            color: _C.white,
            shadows: const [BoxShadow(color: _C.ink, offset: Offset(2.5, 3))],
            shape: _MiniWidgetBorder(borderWidth: 2.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: _gochi(
                      11,
                      color: labelColor,
                      weight: FontWeight.w700,
                    ),
                  ),
                  Icon(labelIcon, size: 14, color: labelColor),
                ],
              ),
              const SizedBox(height: 4),
              child,
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // CURVED ROTARY ARC WHEEL (MODUL & TOOLS INTERAKTIF)
  // Ringan: hanya area roda ini yang di-update via ValueListenableBuilder,
  // dan ticker otomatis berhenti saat tidak disentuh.
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildRotaryWheelSection() {
    const double centerY = 184;
    const double arcRadius = 175;
    const double iconRadius = 194;
    const double stepAngle = 0.39;
    const double startAngle = -0.96;
    const double endAngle = 0.96;
    final int total = _modules.length;

    return LayoutBuilder(
      builder: (context, cons) {
        final w = cons.maxWidth;
        final double apexFromRight = (w * 0.12).clamp(40.0, 53.0);
        final double circleCenterX = (w - apexFromRight) + arcRadius;
        final double leftPanelWidth = (w * 0.38).clamp(134.0, 180.0);

        // Panel kiri atas statis (di-cache agar tidak rebuild saat roda diputar)
        final leftHeader = Positioned(
          top: 18,
          left: 18,
          width: leftPanelWidth,
          child: IgnorePointer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pilih Modul',
                  style: _marker(
                    w < 380 ? 18 : 20,
                    spacing: 0.4,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                _ScribbleUnderline(
                  width: (leftPanelWidth * 0.72).clamp(95.0, 125.0),
                  color: _C.purple,
                  strokeWidth: 3.8,
                ),
                const SizedBox(height: 4),
                Text(
                  'Geser roda di kanan atau ketuk ikon untuk pilih tools',
                  style: _patrick(
                    13,
                    color: _C.inkSoft,
                    weight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                Transform.rotate(
                  angle: -1.5 * math.pi / 180,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2,
                    ),
                    decoration: ShapeDecoration(
                      color: _C.yellow,
                      shadows: const [
                        BoxShadow(color: _C.ink, offset: Offset(2, 2)),
                      ],
                      shape: _SketchPillBorder(borderWidth: 2),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.swipe_vertical,
                          size: 14,
                          color: _C.ink,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'GESER / KETUK',
                          style: _gochi(11.5, weight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

        return SizedBox(
          height: 492,
          width: w,
          child: ClipRect(
            child: CustomPaint(
              painter: _DashedTopBottomBorderPainter(
                color: const Color(0x3D1E1E24),
                strokeWidth: 2.5,
              ),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x00FDFBF7),
                      Color(0xCCFFFFFF),
                      Color(0xCCFFFFFF),
                      Color(0x00FDFBF7),
                    ],
                    stops: [0.0, 0.12, 0.88, 1.0],
                  ),
                ),
                child: ValueListenableBuilder<double>(
                  valueListenable: _wheelNotifier,
                  builder: (context, wheelPos, _) {
                    final int activeIdx = _wrappedIndex(wheelPos.round());
                    final activeModule = _modules[_safeIdx(activeIdx)];

                    return Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: (event) {
                        if (event.localPosition.dy > 345) return;
                        _wheelDragStartY = event.localPosition.dy;
                        _wheelDragStartX = event.localPosition.dx;
                        _wheelDragStartTarget = _wheelTarget;
                        if (!_isWheelDragging) {
                          setState(() => _isWheelDragging = true);
                        }
                      },
                      onPointerMove: (event) {
                        if (!_isWheelDragging) return;
                        final dy = event.localPosition.dy - _wheelDragStartY;
                        final dx = event.localPosition.dx - _wheelDragStartX;
                        final effectiveDelta =
                            dy.abs() >= dx.abs() ? dy : -dx * 0.9;
                        _wheelTarget =
                            _wheelDragStartTarget - (effectiveDelta / 60.0);
                        _kickWheelAnim();
                      },
                      onPointerUp: (_) {
                        if (!_isWheelDragging) return;
                        _wheelTarget = _wheelTarget.roundToDouble();
                        _kickWheelAnim();
                        setState(() => _isWheelDragging = false);
                      },
                      onPointerCancel: (_) {
                        if (!_isWheelDragging) return;
                        _wheelTarget = _wheelTarget.roundToDouble();
                        _kickWheelAnim();
                        setState(() => _isWheelDragging = false);
                      },
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // ─── Lengkungan Garis & Jarum Penunjuk Aktif ───
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _ArcWheelPainter(
                                circleCenterX: circleCenterX,
                                centerY: centerY,
                                arcRadius: arcRadius,
                                startAngle: startAngle,
                                endAngle: endAngle,
                                pointerColor: activeModule.color,
                              ),
                            ),
                          ),

                          leftHeader,

                          // ─── Node Ikon + Label Mengikuti Kurva Kanan ───
                          ...List.generate(total, (idx) {
                            double diff = idx - wheelPos;
                            while (diff > total / 2) diff -= total;
                            while (diff < -total / 2) diff += total;

                            final angle = diff * stepAngle;
                            final x =
                                circleCenterX - iconRadius * math.cos(angle);
                            final y = centerY + iconRadius * math.sin(angle);

                            final absDiff = diff.abs();
                            final isCenter = absDiff < 0.42;
                            final opacity = (math.max(
                              0.0,
                              1.0 - math.pow(absDiff / 2.6, 2.3),
                            )).toDouble();
                            if (opacity < 0.15) {
                              return const SizedBox.shrink();
                            }
                            final scale = (isCenter
                                    ? 1.03
                                    : math.max(0.84, 1.0 - absDiff * 0.05))
                                .toDouble();

                            final card = _modules[idx];
                            final double iconSize = isCenter ? 48 : 40;
                            final double maxLabelWidth =
                                (x - iconSize - 26.0).clamp(86.0, 156.0);

                            return Positioned(
                              right: w - x,
                              top: y - (iconSize / 2),
                              child: Transform.scale(
                                scale: scale,
                                alignment: Alignment.centerRight,
                                child: Opacity(
                                  opacity: opacity,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      final activeNow =
                                          _wrappedIndex(wheelPos.round());
                                      if (activeNow == idx) {
                                        _openModuleModal(card);
                                      } else {
                                        double delta =
                                            (idx - activeNow).toDouble();
                                        while (delta > total / 2) {
                                          delta -= total;
                                        }
                                        while (delta < -total / 2) {
                                          delta += total;
                                        }
                                        _wheelTarget =
                                            wheelPos.roundToDouble() + delta;
                                        _kickWheelAnim();
                                      }
                                    },
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        ConstrainedBox(
                                          constraints: BoxConstraints(
                                            maxWidth: maxLabelWidth,
                                          ),
                                          child: isCenter
                                              ? Transform.rotate(
                                                  angle: -1.5 * math.pi / 180,
                                                  child: Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 7,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white
                                                          .withOpacity(0.96),
                                                      border: Border.all(
                                                        color: _C.ink,
                                                        width: 2,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        10,
                                                      ),
                                                      boxShadow: const [
                                                        BoxShadow(
                                                          color: _C.ink,
                                                          offset:
                                                              Offset(2.5, 2.5),
                                                        ),
                                                      ],
                                                    ),
                                                    child: Text(
                                                      card.title,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      textAlign: TextAlign.right,
                                                      style: _marker(
                                                        w < 380 ? 11.5 : 13,
                                                      ),
                                                    ),
                                                  ),
                                                )
                                              : Padding(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 7,
                                                    vertical: 2,
                                                  ),
                                                  child: Text(
                                                    card.title,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    textAlign: TextAlign.right,
                                                    style: _patrick(
                                                      w < 380 ? 12.5 : 13.5,
                                                      color: _C.inkSoft,
                                                      weight: FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                        ),
                                        const SizedBox(width: 9),
                                        Transform.rotate(
                                          angle: isCenter
                                              ? -4 * math.pi / 180
                                              : 0,
                                          child: Container(
                                            width: iconSize,
                                            height: iconSize,
                                            decoration: ShapeDecoration(
                                              color: isCenter
                                                  ? card.color
                                                  : _C.white,
                                              shadows: [
                                                BoxShadow(
                                                  color: _C.ink,
                                                  offset: isCenter
                                                      ? const Offset(3, 3.5)
                                                      : const Offset(2, 2.5),
                                                ),
                                              ],
                                              shape: _NodeIconBorder(
                                                borderWidth: isCenter ? 3 : 2.5,
                                              ),
                                            ),
                                            child: Icon(
                                              card.icon,
                                              size: 21,
                                              color: _C.ink,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),

                          // ─── Catatan Detail Modul Aktif (Kiri Bawah) ───
                          Positioned(
                            bottom: 78,
                            left: 18,
                            right: 18,
                            child: _buildWheelActiveNote(activeModule),
                          ),

                          // ─── Tombol Aksi Utama di Bawah Roda ───
                          Positioned(
                            bottom: 16,
                            left: 18,
                            right: 18,
                            child: GestureDetector(
                              onTap: () => _openModuleModal(activeModule),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 12,
                                ),
                                decoration: ShapeDecoration(
                                  color: activeModule.color,
                                  shadows: const [
                                    BoxShadow(
                                      color: _C.ink,
                                      offset: Offset(4, 4.5),
                                    ),
                                  ],
                                  shape: _SketchPillBorder(borderWidth: 3),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'BUKA • ${activeModule.title.toUpperCase()}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: _marker(14, spacing: 0.7),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 18,
                                      color: _C.ink,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  int _wrappedIndex(int raw) {
    final total = _modules.length;
    return ((raw % total) + total) % total;
  }

  int _safeIdx(int idx) {
    if (_modules.isEmpty) return 0;
    return idx % _modules.length;
  }

  // ─── Kartu catatan detail modul aktif (dengan garis notebook cyan) ───
  Widget _buildWheelActiveNote(_ModuleCard card) {
    return Transform.rotate(
      angle: -0.4 * math.pi / 180,
      child: Container(
        decoration: ShapeDecoration(
          color: _C.white,
          shadows: const [BoxShadow(color: _C.ink, offset: Offset(3.5, 4))],
          shape: _SketchRadiusAltBorder(borderWidth: 2.5),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.elliptical(15, 20),
            topRight: Radius.elliptical(22, 14),
            bottomRight: Radius.elliptical(14, 21),
            bottomLeft: Radius.elliptical(20, 15),
          ),
          child: CustomPaint(
            painter: _RuledLinesPainter(
              lineColor: const Color(0x3864DFDF),
              step: 20,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: card.color,
                          border: Border.all(color: _C.ink, width: 1.5),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(card.badge, style: _marker(9.5)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          card.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _patrick(
                            13,
                            color: _C.inkSoft,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 6),
                    child: CustomPaint(
                      size: const Size(double.infinity, 2),
                      painter: _DashedLinePainter(),
                    ),
                  ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: card.features
                        .map(
                          (f) => Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle,
                                size: 13,
                                color: Color(0xFF2B9348),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                f,
                                style: _patrick(
                                  12.5,
                                  color: _C.ink,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Modal detail modul ───
  void _openModuleModal(_ModuleCard card) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => _SketchModal(
        tapeColor: card.tapeColor,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: card.color,
                    border: Border.all(color: _C.ink, width: 2),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(card.badge, style: _marker(10)),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: _C.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: _C.ink, width: 2),
                    ),
                    child: Center(
                      child: Text(
                        'X',
                        style: _marker(12, color: _C.white),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(card.title, style: _marker(20)),
            const SizedBox(height: 2),
            Text(
              card.subtitle,
              style: _patrick(14, color: _C.inkSoft, weight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              decoration: ShapeDecoration(
                color: _C.white,
                shape: _DashedBoxBorder(borderWidth: 2.5),
              ),
              child: Column(
                children: card.features
                    .map(
                      (f) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle,
                              size: 18,
                              color: Color(0xFF2B9348),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                f,
                                style: _patrick(15, weight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 14),
            _SketchPillButton(
              label: 'JALANKAN MODUL →',
              bg: card.color,
              fullWidth: true,
              onTap: () {
                Navigator.pop(context);
                card.onTap?.call();
              },
            ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // TOP HAND-DRAWN APP BAR (persis .sketch-appbar HTML)
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildSketchAppBar() {
    return CustomPaint(
      painter: _DashedBottomBorderPainter(
        color: const Color(0x591E1E24),
        strokeWidth: 2.5,
      ),
      child: Container(
        color: _C.paper.withOpacity(0.94),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 9),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // ─── Tombol menu (buka drawer) ───
            _SketchIconButton(
              bg: _C.white,
              icon: Icons.menu_rounded,
              size: 38,
              iconSize: 20,
              onTap: () => _scaffoldKey.currentState?.openDrawer(),
            ),

            // ─── Judul aplikasi "Indictive Core" + stabilo pink di bawah teks ───
            GestureDetector(
              onTap: _goHome,
              child: Transform.rotate(
                angle: -1.2 * math.pi / 180,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: ShapeDecoration(
                    color: _C.yellow,
                    shadows: const [
                      BoxShadow(color: _C.ink, offset: Offset(2.5, 3)),
                    ],
                    shape: _SketchPillBorder(borderWidth: 2.5),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        bottom: 1,
                        left: 6,
                        right: 6,
                        height: 5,
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0x73FF85A1),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      const Text(
                        'Indictive Core',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'PermanentMarker',
                          fontSize: 14.5,
                          letterSpacing: 0.8,
                          color: _C.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ─── 4 Tombol Kanan (Info, WA, Support, Profile) ───
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SketchIconButton(
                  bg: _C.blue,
                  icon: Icons.notifications_active_rounded,
                  size: 38,
                  iconSize: 19,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InfoPage(sessionKey: sessionKey),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _SketchIconButton(
                  bg: _C.green,
                  faIcon: FontAwesomeIcons.whatsapp.toIcon(),
                  size: 38,
                  iconSize: 19,
                  badge: _xenoUnreadCount,
                  onTap: () {
                    setState(() {
                      _activeSubPage = WhatsAppPage(
                        username: username,
                        role: role,
                        sessionKey: sessionKey,
                      );
                    });
                  },
                ),
                const SizedBox(width: 6),
                _SketchIconButton(
                  bg: _C.cyan,
                  icon: Icons.headset_mic_rounded,
                  size: 38,
                  iconSize: 19,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ContactPage()),
                  ),
                ),
                const SizedBox(width: 6),
                _SketchIconButton(
                  bg: _C.pink,
                  faIcon: FontAwesomeIcons.circleUser.toIcon(),
                  size: 38,
                  iconSize: 18,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProfilePage(
                        username: username,
                        password: password,
                        role: role,
                        expiredDate: expiredDate,
                        sessionKey: sessionKey,
                      ),
                    ),
                  ).then((_) => _loadProfileImage()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // CUSTOM SKETCHBOOK DRAWER (sidebar kiri persis .sketch-drawer HTML)
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildCustomDrawer() {
    return Drawer(
      backgroundColor: _C.paper,
      width: 285,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(18),
          bottomRight: Radius.circular(24),
        ),
        side: BorderSide(color: _C.ink, width: 3),
      ),
      child: CustomPaint(
        painter: _SketchPaperPainter(step: 18),
        child: SafeArea(
          child: Column(
            children: [
              // ─── HEADER DRAWER ───
              CustomPaint(
                painter: _DashedBottomBorderPainter(
                  color: _C.ink,
                  strokeWidth: 2.5,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 22,
                  ),
                  color: _C.paperDark,
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: ShapeDecoration(
                          color: _C.yellow,
                          shadows: const [
                            BoxShadow(color: _C.ink, offset: Offset(2.5, 3)),
                          ],
                          shape: _WobblyCircleBorder(borderWidth: 2.5),
                        ),
                        child: ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.elliptical(30, 27),
                            topRight: Radius.elliptical(27, 30),
                            bottomRight: Radius.elliptical(30, 27),
                            bottomLeft: Radius.elliptical(27, 30),
                          ),
                          child: _profileImage != null
                              ? Image.file(_profileImage!, fit: BoxFit.cover)
                              : const Icon(Icons.face, size: 30, color: _C.ink),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    username.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _marker(15),
                                  ),
                                ),
                                if (isVerifiedUser) ...[
                                  const SizedBox(width: 6),
                                  const VerifiedBadge(size: 20),
                                ],
                              ],
                            ),
                            const SizedBox(height: 6),
                            _miniBadge(role.toUpperCase(), _C.yellow, angle: -2),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // ─── MENU LIST ───
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  children: [
                    if (canViewOwnerPanel)
                      _sketchDrawerItem(
                        icon: Icons.workspace_premium_rounded,
                        label: 'Owner Panel',
                        onTap: _openOwnerPanel,
                      ),
                    _sketchDrawerItem(
                      icon: Icons.shopping_cart_rounded,
                      label: 'Toko Akun',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                TokoAkunPage(sessionKey: sessionKey),
                          ),
                        );
                      },
                    ),
                    _sketchDrawerItem(
                      icon: Icons.upgrade_rounded,
                      label: 'Up Role',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => UpRolePage(
                              username: username,
                              sessionKey: sessionKey,
                              currentRole: role,
                              expiredDate: expiredDate,
                            ),
                          ),
                        );
                      },
                    ),
                    _sketchDrawerItem(
                      icon: Icons.history_rounded,
                      label: 'Riwayat Aktivitas',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                RiwayatPage(sessionKey: sessionKey, role: role),
                          ),
                        );
                      },
                    ),
                    _sketchDrawerItem(
                      icon: Icons.lock_outline_rounded,
                      label: 'Ganti Password',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChangePasswordPage(
                              username: username,
                              sessionKey: sessionKey,
                            ),
                          ),
                        );
                      },
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: DashedDivider(),
                    ),
                    _sketchDrawerItem(
                      icon: Icons.logout_rounded,
                      label: 'Log Out',
                      isDanger: true,
                      onTap: () async {
                        Navigator.pop(context);
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.clear();
                        if (!mounted) return;
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const LoginPage()),
                          (route) => false,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sketchDrawerItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isDanger = false,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4.5),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: ShapeDecoration(
            color: isDanger ? _C.red : _C.white,
            shadows: const [BoxShadow(color: _C.ink, offset: Offset(2.5, 3))],
            shape: _SketchRadiusAltBorder(borderWidth: 2.5),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: isDanger ? _C.white : _C.ink),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: _patrick(
                    15,
                    color: isDanger ? _C.white : _C.ink,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: isDanger ? _C.white : _C.ink,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // BUILD UTAMA (tanpa bottom bar agar persis mockup HTML)
  // ═════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _activeSubPage == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _activeSubPage != null) {
          _goHome();
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: _C.paper,
        drawer: _buildCustomDrawer(),
        drawerEnableOpenDragGesture: true,
        body: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _buildSketchAppBar(),
                  Expanded(
                    child: FadeTransition(
                      opacity: _animation,
                      child: _activeSubPage ?? _buildHomePage(),
                    ),
                  ),
                ],
              ),
            ),
            // ═══ AI AVATAR MENGAMBANG ═══
            FloatingAiAvatar(sessionKey: sessionKey, username: username),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _xenoUnreadTimer?.cancel();
    _storyTimer?.cancel();
    _batteryTimer?.cancel();
    _clockTimer?.cancel();
    _clockNotifier.dispose();
    _wheelNotifier.dispose();
    _wheelAnim.dispose();
    try {
      channel.sink.close(status.goingAway);
    } catch (_) {}
    _controller.dispose();
    super.dispose();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// KELAS KECIL PEMBANTU UI
// ═══════════════════════════════════════════════════════════════════════════

// Teks judul dengan garis pinggir tinta (_C.ink) seperti -webkit-text-stroke
class _StrokedMarkerText extends StatelessWidget {
  final String text;
  final double fontSize;
  final Color fillColor;
  final Color strokeColor;
  final double strokeWidth;

  const _StrokedMarkerText({
    required this.text,
    required this.fontSize,
    required this.fillColor,
    required this.strokeColor,
    this.strokeWidth = 2.0,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'PermanentMarker',
            fontSize: fontSize,
            letterSpacing: 0.5,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..color = strokeColor,
            shadows: const [
              Shadow(color: _C.ink, offset: Offset(2, 2.5)),
              Shadow(color: Color(0x73000000), blurRadius: 8),
            ],
          ),
        ),
        Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'PermanentMarker',
            fontSize: fontSize,
            letterSpacing: 0.5,
            color: fillColor,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final Color underlineColor;
  final double fontSize;
  const _SectionTitle({
    required this.title,
    required this.underlineColor,
    this.fontSize = 17,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: _marker(fontSize, spacing: 0.6)),
        const SizedBox(height: 1),
        _ScribbleUnderline(
          width: 155,
          color: underlineColor,
          strokeWidth: 3.5,
        ),
      ],
    );
  }
}

class _ScribbleUnderline extends StatelessWidget {
  final double width;
  final Color color;
  final double strokeWidth;
  const _ScribbleUnderline({
    required this.width,
    required this.color,
    required this.strokeWidth,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 8,
      child: CustomPaint(
        painter: _ScribbleLinePainter(color: color, strokeWidth: strokeWidth),
      ),
    );
  }
}

class _WashiTape extends StatelessWidget {
  final double width;
  final double height;
  final List<Color> colors;
  const _WashiTape({
    required this.width,
    required this.height,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, height),
      painter: _WashiTapePainter(colors: colors),
    );
  }
}

class _SketchPillButton extends StatelessWidget {
  final String label;
  final Color bg;
  final IconData? icon;
  final VoidCallback onTap;
  final double fontSize;
  final EdgeInsetsGeometry padding;
  final bool fullWidth;
  final bool useGochi;

  const _SketchPillButton({
    required this.label,
    required this.bg,
    required this.onTap,
    this.icon,
    this.fontSize = 13.5,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    this.fullWidth = false,
    this.useGochi = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: fullWidth ? double.infinity : null,
        padding: padding,
        decoration: ShapeDecoration(
          color: bg,
          shadows: const [BoxShadow(color: _C.ink, offset: Offset(3, 3.5))],
          shape: _SketchPillBorder(borderWidth: 2.5),
        ),
        child: Row(
          mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 19, color: _C.ink),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: useGochi
                    ? _gochi(fontSize, weight: FontWeight.w700)
                    : _marker(fontSize, spacing: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SketchIconButton extends StatelessWidget {
  final Color bg;
  final IconData? icon;
  final IconData? faIcon;
  final double size;
  final double iconSize;
  final int badge;
  final VoidCallback onTap;
  const _SketchIconButton({
    required this.bg,
    required this.size,
    required this.iconSize,
    required this.onTap,
    this.icon,
    this.faIcon,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: size,
              height: size,
              decoration: ShapeDecoration(
                color: bg,
                shadows: const [
                  BoxShadow(color: _C.ink, offset: Offset(2, 2.5)),
                ],
                shape: _SquircleSketchBorder(borderWidth: 2.5),
              ),
              child: Center(
                child: Icon(faIcon ?? icon, size: iconSize, color: _C.ink),
              ),
            ),
            if (badge > 0)
              Positioned(
                right: -5,
                top: -6,
                child: Transform.rotate(
                  angle: 8 * math.pi / 180,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: _C.red,
                      border: Border.all(color: _C.ink, width: 2),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$badge',
                      style: const TextStyle(
                        fontFamily: 'PermanentMarker',
                        fontSize: 11,
                        color: _C.white,
                        height: 1.3,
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
}

class _SketchModal extends StatelessWidget {
  final String? title;
  final Widget? child;
  final Color tapeColor;
  const _SketchModal({this.title, required this.tapeColor, this.child});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Transform.rotate(
        angle: -0.6 * math.pi / 180,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              constraints: BoxConstraints.loose(const Size.fromWidth(350)),
              decoration: ShapeDecoration(
                color: _C.paper,
                shadows: const [BoxShadow(color: _C.ink, offset: Offset(6, 7))],
                shape: _SketchBoardBorder(borderWidth: 3),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null) ...[
                    Text(title!, textAlign: TextAlign.center, style: _marker(19)),
                    const SizedBox(height: 16),
                  ],
                  if (child != null) child!,
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Center(
                child: Transform.rotate(
                  angle: -2.5 * math.pi / 180,
                  child: _WashiTape(
                    width: 105,
                    height: 22,
                    colors: [tapeColor, tapeColor.withOpacity(0.75)],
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

class _SketchToast extends StatelessWidget {
  final String msg;
  const _SketchToast({required this.msg});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: Transform.rotate(
              angle: -1.5 * math.pi / 180,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                decoration: ShapeDecoration(
                  color: _C.yellow,
                  shadows: const [
                    BoxShadow(color: _C.ink, offset: Offset(3.5, 4)),
                  ],
                  shape: _SketchBoardBorder(borderWidth: 2.5),
                ),
                child: Text(
                  '✎ $msg',
                  style: _patrick(15, weight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DashedDivider extends StatelessWidget {
  const DashedDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, cons) {
        return SizedBox(
          height: 2,
          child: CustomPaint(
            size: Size(cons.maxWidth, 2),
            painter: _DashedLinePainter(color: _C.ink.withOpacity(0.45)),
          ),
        );
      },
    );
  }
}

// ─── Mini bar chart (widget USERS: tinggi 11, 16, 14, 22) ───
class _MiniBars extends StatelessWidget {
  const _MiniBars();

  @override
  Widget build(BuildContext context) {
    const heights = [11.0, 16.0, 14.0, 22.0];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(heights.length, (i) {
        final h = heights[i];
        return Container(
          width: 5,
          height: h,
          margin: EdgeInsets.only(left: i == 0 ? 0 : 3),
          decoration: BoxDecoration(
            color: i == 3 ? _C.yellow : _C.green,
            border: Border.all(color: _C.ink, width: 1.5),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(3),
            ),
          ),
        );
      }),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// FONT HELPERS (PermanentMarker / GochiHand / PatrickHand)
// ═══════════════════════════════════════════════════════════════════════════
TextStyle _marker(
  double size, {
  Color color = _C.ink,
  double spacing = 0,
  double? height,
  List<Shadow>? shadow,
  FontWeight? weight,
}) {
  return TextStyle(
    fontFamily: 'PermanentMarker',
    fontSize: size,
    color: color,
    fontWeight: weight,
    letterSpacing: spacing,
    height: height,
    shadows: shadow,
  );
}

TextStyle _gochi(
  double size, {
  Color color = _C.ink,
  double spacing = 0,
  double? height,
  FontWeight? weight,
}) {
  return TextStyle(
    fontFamily: 'GochiHand',
    fontSize: size,
    color: color,
    fontWeight: weight,
    letterSpacing: spacing,
    height: height,
  );
}

TextStyle _patrick(
  double size, {
  Color color = _C.ink,
  double spacing = 0,
  double? height,
  FontWeight? weight,
}) {
  return TextStyle(
    fontFamily: 'PatrickHand',
    fontSize: size,
    color: color,
    fontWeight: weight,
    letterSpacing: spacing,
    height: height,
  );
}

// ═══════════════════════════════════════════════════════════════════════════
// INLINE STORY VIEWER (logika video & timer dipertahankan, UI disketsakan)
// ═══════════════════════════════════════════════════════════════════════════
class _InlineStoryViewer extends StatefulWidget {
  final List<Map<String, dynamic>> stories;
  final int index;
  final VoidCallback onClose;
  final String username;
  const _InlineStoryViewer({
    required this.stories,
    required this.index,
    required this.onClose,
    required this.username,
  });
  @override
  State<_InlineStoryViewer> createState() => _InlineStoryViewerState();
}

class _InlineStoryViewerState extends State<_InlineStoryViewer> {
  late int i;
  VideoPlayerController? video;
  VoidCallback? _videoListener;
  Timer? _progressTimer;
  double _progress = 0;
  Duration _duration = const Duration(seconds: 10);
  DateTime? _startedAt;
  bool _isAdvancing = false;
  bool _isClosed = false;

  @override
  void initState() {
    super.initState();
    i = widget.index;
    _prepare();
  }

  void _detachVideo() {
    final ctrl = video;
    final listener = _videoListener;
    if (ctrl != null && listener != null) {
      ctrl.removeListener(listener);
    }
    _videoListener = null;
    ctrl?.dispose();
    video = null;
  }

  @override
  void dispose() {
    _isClosed = true;
    _progressTimer?.cancel();
    _detachVideo();
    super.dispose();
  }

  Future<void> _prepare() async {
    _progressTimer?.cancel();
    _detachVideo();
    _isAdvancing = false;
    _progress = 0;
    _startedAt = DateTime.now();
    final story = widget.stories[i];
    if (story['mediaType'] == 'video') {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(story['url']),
      );
      try {
        await controller.initialize();
        if (_isClosed || !mounted) {
          controller.dispose();
          return;
        }
        await controller.setLooping(false);
        await controller.play();
        _duration =
            controller.value.duration.isNegative ||
                    controller.value.duration == Duration.zero
                ? const Duration(seconds: 10)
                : controller.value.duration;
        void onTick() {
          if (!mounted || _isClosed || _isAdvancing || video != controller) {
            return;
          }
          final pos = controller.value.position;
          if (controller.value.isCompleted) {
            _isAdvancing = true;
            controller.removeListener(onTick);
            _next();
          } else {
            setState(
              () => _progress = _duration.inMilliseconds == 0
                  ? 0
                  : (pos.inMilliseconds / _duration.inMilliseconds).clamp(
                      0.0,
                      1.0,
                    ),
            );
          }
        }

        _videoListener = onTick;
        controller.addListener(onTick);
        if (mounted) setState(() => video = controller);
      } catch (_) {
        controller.dispose();
        if (mounted && !_isClosed) {
          setState(() => video = null);
          _startImageTimer();
        }
      }
    } else {
      _duration = const Duration(seconds: 10);
      _startImageTimer();
    }
  }

  void _startImageTimer() {
    _progressTimer?.cancel();
    _startedAt = DateTime.now();
    _progressTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted || _isClosed || _isAdvancing) {
        timer.cancel();
        return;
      }
      final elapsed = DateTime.now().difference(_startedAt!).inMilliseconds;
      final value = (elapsed / _duration.inMilliseconds).clamp(0.0, 1.0);
      setState(() => _progress = value);
      if (value >= 1) {
        _isAdvancing = true;
        timer.cancel();
        _next();
      }
    });
  }

  void _closeSafely() {
    if (_isClosed) return;
    _isClosed = true;
    _progressTimer?.cancel();
    _detachVideo();
    widget.onClose();
  }

  void _next() {
    if (_isClosed) return;
    if (i < widget.stories.length - 1) {
      setState(() => i++);
      _prepare();
    } else {
      _closeSafely();
    }
  }

  void _prev() {
    if (_isClosed) return;
    if (i > 0) {
      setState(() => i--);
      _prepare();
    }
  }

  Widget _progressBars() {
    return Row(
      children: List.generate(widget.stories.length, (index) {
        final value = index < i
            ? 1.0
            : index == i
                ? _progress
                : 0.0;
        return Expanded(
          child: Container(
            height: 8,
            margin: EdgeInsets.only(left: index == 0 ? 0 : 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.25),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _C.white, width: 2),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value,
              child: Container(color: _C.yellow),
            ),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.stories[i];
    return Material(
      color: Colors.transparent,
      child: GestureDetector(
        onTapUp: (details) {
          if (details.localPosition.dx <
              MediaQuery.of(context).size.width * .35) {
            _prev();
          } else {
            _next();
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (story['mediaType'] == 'image')
              Image.network(story['url'], fit: BoxFit.contain)
            else if (video?.value.isInitialized == true)
              Center(
                child: AspectRatio(
                  aspectRatio: video!.value.aspectRatio,
                  child: VideoPlayer(video!),
                ),
              )
            else
              const Center(child: CircularProgressIndicator(color: _C.yellow)),
            Positioned(
              top: 48,
              left: 16,
              right: 16,
              child: Column(
                children: [
                  _progressBars(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: ShapeDecoration(
                          color: _C.yellow,
                          shape: _WobblyCircleBorder(borderWidth: 2.5),
                        ),
                        child: Center(
                          child: Text(
                            (story['username'] ?? 'U')
                                .toString()[0]
                                .toUpperCase(),
                            style: _marker(18),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          '${story['username']} • ${story['mediaType'] == 'video' ? 'VIDEO' : 'FOTO'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _gochi(18, color: _C.white),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: _closeSafely,
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Text(
                  '~ Ketuk kiri/kanan untuk pindah story • tombol X untuk menutup ~',
                  textAlign: TextAlign.center,
                  style: _gochi(15, color: Colors.white.withOpacity(0.75)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// NEWS MEDIA (gambar / video autoplay untuk top banner)
// ═══════════════════════════════════════════════════════════════════════════
class NewsMedia extends StatefulWidget {
  final String url;
  const NewsMedia({super.key, required this.url});
  @override
  State<NewsMedia> createState() => _NewsMediaState();
}

class _NewsMediaState extends State<NewsMedia> {
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();
    if (_isVideo(widget.url)) {
      _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
        ..initialize().then((_) {
          if (!mounted) return;
          setState(() {});
          _controller?.setLooping(true);
          _controller?.setVolume(0.0);
          _controller?.play();
        });
    }
  }

  bool _isVideo(String url) =>
      url.endsWith('.mp4') ||
      url.endsWith('.webm') ||
      url.endsWith('.mov') ||
      url.endsWith('.mkv');

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isVideo(widget.url)) {
      if (_controller != null && _controller!.value.isInitialized) {
        return FittedBox(
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: _controller!.value.size.width,
            height: _controller!.value.size.height,
            child: VideoPlayer(_controller!),
          ),
        );
      }
      return const SizedBox.shrink();
    }
    return Image.network(
      widget.url,
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CUSTOM PAINTERS (dioptimalkan dengan batch GPU draw calls)
// ═══════════════════════════════════════════════════════════════════════════

// ─── Latar kertas sketchbook: polka dots tinta dalam 1 batch GPU drawPoints ───
class _SketchPaperPainter extends CustomPainter {
  final double step;
  const _SketchPaperPainter({this.step = 20.0});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x241E1E24)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    final points = <Offset>[];
    for (double x = 0; x < size.width; x += step) {
      for (double y = 0; y < size.height; y += step) {
        points.add(Offset(x, y));
      }
    }
    canvas.drawPoints(ui.PointMode.points, points, paint);
  }

  @override
  bool shouldRepaint(covariant _SketchPaperPainter old) => old.step != step;
}

// ─── Kisi kertas milimeter (telemetry-board) ───
class _GraphPaperGridPainter extends CustomPainter {
  final Color lineColor;
  final double step;
  const _GraphPaperGridPainter({
    required this.lineColor,
    this.step = 16.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.0;
    for (double x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GraphPaperGridPainter old) =>
      old.lineColor != lineColor || old.step != step;
}

// ─── Garis horizontal buku tulis (calendar-body & wheel-active-note) ───
class _RuledLinesPainter extends CustomPainter {
  final Color lineColor;
  final double step;
  const _RuledLinesPainter({
    required this.lineColor,
    required this.step,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.0;
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RuledLinesPainter old) =>
      old.lineColor != lineColor || old.step != step;
}

// ─── Garis diagonal latar "Buat Story" ───
class _DiagonalStripePainter extends CustomPainter {
  final Color stripeColor;
  final double step;
  const _DiagonalStripePainter({
    required this.stripeColor,
    this.step = 12.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = stripeColor
      ..strokeWidth = step / 2;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DiagonalStripePainter old) =>
      old.stripeColor != stripeColor || old.step != step;
}

// ─── Garis coretan bawah judul (scribble) ───
class _ScribbleLinePainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  _ScribbleLinePainter({required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final path = Path();
    path.moveTo(size.width * 0.011, size.height * 0.6);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height * 0.1,
      size.width * 0.5,
      size.height * 0.6,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height * 1.1,
      size.width * 0.99,
      size.height * 0.5,
    );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ScribbleLinePainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

// ─── Washi tape: strip warna diagonal dengan tepi dashed ───
class _WashiTapePainter extends CustomPainter {
  final List<Color> colors;
  const _WashiTapePainter({required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final paint = Paint();
    const stripe = 10.0;
    int i = 0;
    for (double x = -size.height; x < size.width + size.height; x += stripe) {
      paint.color = colors[i % colors.length];
      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x + stripe, 0)
        ..lineTo(x + stripe + size.height, size.height)
        ..lineTo(x + size.height, size.height)
        ..close();
      canvas.drawPath(path, paint);
      i++;
    }
    canvas.restore();

    final edge = Paint()
      ..color = const Color(0x591E1E24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    _dashedLine(canvas, Offset.zero, Offset(0, size.height), edge);
    _dashedLine(
      canvas,
      Offset(size.width, 0),
      Offset(size.width, size.height),
      edge,
    );
  }

  static void _dashedLine(Canvas canvas, Offset from, Offset to, Paint p) {
    const dash = 4.0, gap = 3.0;
    final dx = to.dx - from.dx, dy = to.dy - from.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    final n = (len / (dash + gap)).floor();
    for (var i = 0; i < n; i++) {
      final start = i * (dash + gap);
      final end = (start + dash).clamp(0, len);
      canvas.drawLine(
        Offset(from.dx + dx * start / len, from.dy + dy * start / len),
        Offset(from.dx + dx * end / len, from.dy + dy * end / len),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WashiTapePainter old) => false;
}

// ─── Jam jarum analog ───
class _AnalogClockPainter extends CustomPainter {
  final DateTime now;
  final Color faceColor;
  final Color ringColor;
  final Color secondHandColor;
  final Color hubColor;
  _AnalogClockPainter({
    required this.now,
    required this.faceColor,
    required this.ringColor,
    required this.secondHandColor,
    required this.hubColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final c = Offset(s / 2, s / 2);
    final scale = s / 100.0;

    final inkPaint = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2 * scale
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(
      Offset(s * 0.52, s * 0.52),
      43 * scale,
      Paint()..color = _C.desk,
    );
    canvas.drawCircle(c, 43 * scale, Paint()..color = faceColor);
    canvas.drawCircle(c, 43 * scale, inkPaint);

    final ring = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8 * scale;
    _dashedCircle(canvas, c, 37 * scale, ring, dash: 4 * scale, gap: 3 * scale);

    void marker(double angleDeg) {
      final a = angleDeg * math.pi / 180;
      canvas.drawLine(
        Offset(
          c.dx + 39 * scale * math.sin(a),
          c.dy - 39 * scale * math.cos(a),
        ),
        Offset(
          c.dx + 33 * scale * math.sin(a),
          c.dy - 33 * scale * math.cos(a),
        ),
        inkPaint,
      );
    }

    marker(0);
    marker(90);
    marker(180);
    marker(270);

    final dot = Paint()..color = _C.ink;
    for (final angleDeg in [30, 60, 120, 150, 210, 240, 300, 330]) {
      final a = angleDeg * math.pi / 180;
      canvas.drawCircle(
        Offset(
          c.dx + 37 * scale * math.sin(a),
          c.dy - 37 * scale * math.cos(a),
        ),
        1.8 * scale,
        dot,
      );
    }

    final hourDeg = ((now.hour % 12) + now.minute / 60) * 30;
    final minDeg = now.minute * 6 + now.second * 0.1;
    final secDeg = now.second * 6;

    void hand(double angleDeg, double len, double width, Color color) {
      final a = angleDeg * math.pi / 180;
      canvas.drawLine(
        c,
        Offset(
          c.dx + len * scale * math.sin(a),
          c.dy - len * scale * math.cos(a),
        ),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * scale
          ..strokeCap = StrokeCap.round,
      );
    }

    hand(hourDeg, 23, 4, _C.ink);
    hand(minDeg, 32, 2.8, _C.ink);
    final secA = secDeg * math.pi / 180;
    canvas.drawLine(
      Offset(
        c.dx - 6 * scale * math.sin(secA),
        c.dy + 6 * scale * math.cos(secA),
      ),
      Offset(
        c.dx + 35 * scale * math.sin(secA),
        c.dy - 35 * scale * math.cos(secA),
      ),
      Paint()
        ..color = secondHandColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 * scale
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(c, 4 * scale, Paint()..color = hubColor);
    canvas.drawCircle(
      c,
      4 * scale,
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * scale,
    );
  }

  static void _dashedCircle(
    Canvas canvas,
    Offset c,
    double r,
    Paint p, {
    required double dash,
    required double gap,
  }) {
    final circumference = 2 * math.pi * r;
    final n = (circumference / (dash + gap)).floor();
    final step = 2 * math.pi / n;
    for (var i = 0; i < n; i++) {
      final a1 = i * step;
      final a2 = a1 + (dash / circumference) * 2 * math.pi;
      final path = Path()
        ..addArc(Rect.fromCircle(center: c, radius: r), a1, a2 - a1);
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant _AnalogClockPainter old) =>
      old.now.second != now.second || old.now.minute != now.minute;
}

// ─── Lengkungan roda + pointer pill (wheel-arc-svg) ───
class _ArcWheelPainter extends CustomPainter {
  final double circleCenterX;
  final double centerY;
  final double arcRadius;
  final double startAngle;
  final double endAngle;
  final Color pointerColor;
  _ArcWheelPainter({
    required this.circleCenterX,
    required this.centerY,
    required this.arcRadius,
    required this.startAngle,
    required this.endAngle,
    required this.pointerColor,
  });

  Offset _pointOnArc(double angle, double radius) {
    return Offset(
      circleCenterX - radius * math.cos(angle),
      centerY + radius * math.sin(angle),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final guide = Paint()
      ..color = const Color(0x381E1E24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    _drawArcPath(canvas, arcRadius + 10, guide, dashed: true);

    final main = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    _drawArcPath(canvas, arcRadius, main, dashed: false);

    final apexX = circleCenterX - arcRadius;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(apexX, centerY), width: 16, height: 8),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = pointerColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _drawArcPath(
    Canvas canvas,
    double radius,
    Paint p, {
    required bool dashed,
  }) {
    final p1 = _pointOnArc(startAngle, radius);
    final p2 = _pointOnArc(endAngle, radius);
    if (!dashed) {
      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..arcToPoint(
          p2,
          radius: Radius.circular(radius),
          clockwise: false,
          largeArc: false,
        );
      canvas.drawPath(path, p);
    } else {
      const seg = 5.0;
      final totalAngle = endAngle - startAngle;
      final arcLen = totalAngle * radius;
      final n = (arcLen / seg).floor();
      for (var i = 0; i < n; i += 2) {
        final a1 = startAngle + totalAngle * i / n;
        final a2 = startAngle + totalAngle * (i + 1) / n;
        final path = Path()
          ..moveTo(_pointOnArc(a1, radius).dx, _pointOnArc(a1, radius).dy)
          ..arcToPoint(
            _pointOnArc(a2, radius),
            radius: Radius.circular(radius),
            clockwise: false,
          );
        canvas.drawPath(path, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ArcWheelPainter old) =>
      old.pointerColor != pointerColor || old.circleCenterX != circleCenterX;
}

// ─── Gauge mini (widget BUG MOD) ───
class _GaugePainter extends CustomPainter {
  final double value;
  final Color fillColor;
  _GaugePainter({required this.value, required this.fillColor});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.36;
    final bg = Paint()
      ..color = _C.paperDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.14
      ..strokeCap = StrokeCap.butt;
    final fill = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.14
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      math.pi * 2,
      false,
      bg,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      fill,
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) => old.value != value;
}

// ─── Isi belang-belang (repeating-linear-gradient) ───
class _HatchFillPainter extends CustomPainter {
  final Color color;
  final bool dark;
  _HatchFillPainter({required this.color, this.dark = false});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
    final alt = Paint()
      ..color = (dark ? const Color(0xFF9D4EDD) : const Color(0xFF52B788))
      ..strokeWidth = 3.0;
    const stripe = 8.0;
    for (double x = -size.height; x < size.width + size.height; x += stripe) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), alt);
    }
  }

  @override
  bool shouldRepaint(covariant _HatchFillPainter old) => false;
}

// ─── Polka dots mini di kotak preview story (1 batch GPU drawPoints) ───
class _PolkaDotsPainter extends CustomPainter {
  const _PolkaDotsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x291E1E24)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    const step = 7.0;
    final points = <Offset>[];
    for (double x = 0; x < size.width; x += step) {
      for (double y = 0; y < size.height; y += step) {
        points.add(Offset(x, y));
      }
    }
    canvas.drawPoints(ui.PointMode.points, points, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ─── Garis putus-putus horizontal ───
class _DashedLinePainter extends CustomPainter {
  final Color color;
  _DashedLinePainter({this.color = _C.ink});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    const dash = 5.0, gap = 4.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dash, 0), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter old) => old.color != color;
}

// ─── Border bawah putus-putus (AppBar & Drawer Header) ───
class _DashedBottomBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  const _DashedBottomBorderPainter({
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    const dash = 6.0, gap = 4.0;
    double x = 0;
    final y = size.height - strokeWidth / 2;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + dash).clamp(0, size.width), y),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBottomBorderPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

// ─── Border atas & bawah putus-putus (Rotary Wheel Stage) ───
class _DashedTopBottomBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  const _DashedTopBottomBorderPainter({
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    const dash = 7.0, gap = 5.0;
    double x = 0;
    while (x < size.width) {
      final end = (x + dash).clamp(0.0, size.width);
      canvas.drawLine(Offset(x, 0), Offset(end, 0), paint);
      canvas.drawLine(Offset(x, size.height), Offset(end, size.height), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedTopBottomBorderPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

// ═══════════════════════════════════════════════════════════════════════════
// SHAPE PATHS (organik ala gambar tangan tanpa pinching bug)
// ═══════════════════════════════════════════════════════════════════════════

Path _wobblyCirclePath(Rect rect) {
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final rx = rect.width / 2;
  final ry = rect.height / 2;
  const c = 0.551915;

  final top = Offset(cx, cy - ry * 0.97);
  final right = Offset(cx + rx * 1.02, cy);
  final bottom = Offset(cx, cy + ry * 0.98);
  final left = Offset(cx - rx * 1.01, cy);

  return Path()
    ..moveTo(top.dx, top.dy)
    ..cubicTo(
      top.dx + rx * c,
      top.dy,
      right.dx,
      right.dy - ry * c,
      right.dx,
      right.dy,
    )
    ..cubicTo(
      right.dx,
      right.dy + ry * c,
      bottom.dx + rx * c,
      bottom.dy,
      bottom.dx,
      bottom.dy,
    )
    ..cubicTo(
      bottom.dx - rx * c,
      bottom.dy,
      left.dx,
      left.dy + ry * c,
      left.dx,
      left.dy,
    )
    ..cubicTo(
      left.dx,
      left.dy - ry * c,
      top.dx - rx * c,
      top.dy,
      top.dx,
      top.dy,
    )
    ..close();
}

Path _squircleSketchPath(Rect rect) {
  final rrect = RRect.fromRectAndCorners(
    rect,
    topLeft: Radius.elliptical(rect.width * 0.44, rect.height * 0.48),
    topRight: Radius.elliptical(rect.width * 0.48, rect.height * 0.42),
    bottomRight: Radius.elliptical(rect.width * 0.42, rect.height * 0.48),
    bottomLeft: Radius.elliptical(rect.width * 0.48, rect.height * 0.44),
  );
  return Path()..addRRect(rrect);
}

Path _sketchPillPath(Rect rect) {
  final r = math.min(rect.height * 0.48, rect.width * 0.45);
  final rrect = RRect.fromRectAndCorners(
    rect,
    topLeft: Radius.elliptical(r * 1.05, r * 0.92),
    topRight: Radius.elliptical(r * 0.85, r * 1.04),
    bottomRight: Radius.elliptical(r * 1.05, r * 0.88),
    bottomLeft: Radius.elliptical(r * 0.88, r * 1.02),
  );
  return Path()..addRRect(rrect);
}

Path _sketchBarPath(Rect rect) {
  final rrect = RRect.fromRectAndCorners(
    rect,
    topLeft: const Radius.circular(6),
    topRight: const Radius.circular(3),
    bottomRight: const Radius.circular(6),
    bottomLeft: const Radius.circular(3.5),
  );
  return Path()..addRRect(rrect);
}

Path _sketchBoardPath(Rect rect) {
  final rrect = RRect.fromRectAndCorners(
    rect,
    topLeft: const Radius.elliptical(22, 14),
    topRight: const Radius.elliptical(14, 20),
    bottomRight: const Radius.elliptical(20, 14),
    bottomLeft: const Radius.elliptical(14, 22),
  );
  return Path()..addRRect(rrect);
}

Path _sketchRadiusAltPath(Rect rect) {
  final rrect = RRect.fromRectAndCorners(
    rect,
    topLeft: const Radius.elliptical(15, 20),
    topRight: const Radius.elliptical(22, 14),
    bottomRight: const Radius.elliptical(14, 21),
    bottomLeft: const Radius.elliptical(20, 15),
  );
  return Path()..addRRect(rrect);
}

Path _calendarBoxPath(Rect rect) {
  final rrect = RRect.fromRectAndCorners(
    rect,
    topLeft: const Radius.elliptical(20, 15),
    topRight: const Radius.elliptical(15, 20),
    bottomRight: const Radius.elliptical(20, 15),
    bottomLeft: const Radius.elliptical(15, 20),
  );
  return Path()..addRRect(rrect);
}

// ═══════════════════════════════════════════════════════════════════════════
// OUTLINEDBORDERS ORGANIK (dipakai bersama ShapeDecoration)
// ═══════════════════════════════════════════════════════════════════════════

class _SketchPillBorder extends OutlinedBorder {
  final double borderWidth;
  const _SketchPillBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _sketchPillPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _sketchPillPath(rect),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _SketchPillBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _SketchPillBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _SketchBarBorder extends OutlinedBorder {
  final double borderWidth;
  const _SketchBarBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _sketchBarPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _sketchBarPath(rect),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _SketchBarBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _SketchBarBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _WobblyCircleBorder extends OutlinedBorder {
  final double borderWidth;
  const _WobblyCircleBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _wobblyCirclePath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _wobblyCirclePath(rect),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _WobblyCircleBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _WobblyCircleBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _SquircleSketchBorder extends OutlinedBorder {
  final double borderWidth;
  const _SquircleSketchBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _squircleSketchPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _squircleSketchPath(rect),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _SquircleSketchBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _SquircleSketchBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _SketchBoardBorder extends OutlinedBorder {
  final double borderWidth;
  const _SketchBoardBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _sketchBoardPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _sketchBoardPath(rect),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _SketchBoardBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _SketchBoardBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _SketchRadiusAltBorder extends OutlinedBorder {
  final double borderWidth;
  const _SketchRadiusAltBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _sketchRadiusAltPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _sketchRadiusAltPath(rect),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _SketchRadiusAltBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _SketchRadiusAltBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _PolaroidBorder extends OutlinedBorder {
  final double borderWidth;
  const _PolaroidBorder({required this.borderWidth});

  Path _path(Rect rect) {
    final rrect = RRect.fromRectAndCorners(
      rect,
      topLeft: const Radius.elliptical(15, 17),
      topRight: const Radius.elliptical(17, 14),
      bottomRight: const Radius.elliptical(14, 18),
      bottomLeft: const Radius.elliptical(18, 15),
    );
    return Path()..addRRect(rrect);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _path(rect),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _PolaroidBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) => _PolaroidBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _PolaroidAddBorder extends _PolaroidBorder {
  const _PolaroidAddBorder({required super.borderWidth});

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final path = _path(rect);
    final border = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    for (final m in path.computeMetrics()) {
      double dist = 0;
      const dash = 7.0, gap = 5.0;
      bool draw = true;
      while (dist < m.length) {
        final next = dist + (draw ? dash : gap);
        if (draw) {
          canvas.drawPath(m.extractPath(dist, next.clamp(0, m.length)), border);
        }
        dist = next;
        draw = !draw;
      }
    }
  }
}

class _RoundedAddPreviewBorder extends OutlinedBorder {
  final double borderWidth;
  const _RoundedAddPreviewBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    return Path()..addRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(10)),
    );
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final path = getOuterPath(rect);
    final border = Paint()
      ..color = const Color(0x731E1E24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    for (final m in path.computeMetrics()) {
      double dist = 0;
      const dash = 5.0, gap = 4.0;
      bool draw = true;
      while (dist < m.length) {
        final next = dist + (draw ? dash : gap);
        if (draw) {
          canvas.drawPath(m.extractPath(dist, next.clamp(0, m.length)), border);
        }
        dist = next;
        draw = !draw;
      }
    }
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _RoundedAddPreviewBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _RoundedAddPreviewBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => const BorderSide(color: Color(0x731E1E24));
}

class _ClockBoxBorder extends OutlinedBorder {
  final double borderWidth;
  const _ClockBoxBorder({required this.borderWidth});

  Path _path(Rect rect) {
    final rrect = RRect.fromRectAndCorners(
      rect,
      topLeft: const Radius.elliptical(16, 20),
      topRight: const Radius.elliptical(22, 16),
      bottomRight: const Radius.elliptical(16, 22),
      bottomLeft: const Radius.elliptical(20, 16),
    );
    return Path()..addRRect(rrect);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _path(rect),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _ClockBoxBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) => _ClockBoxBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _CalendarBoxBorder extends OutlinedBorder {
  final double borderWidth;
  const _CalendarBoxBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _calendarBoxPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _calendarBoxPath(rect),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _CalendarBoxBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _CalendarBoxBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _MiniWidgetBorder extends OutlinedBorder {
  final double borderWidth;
  const _MiniWidgetBorder({required this.borderWidth});

  Path _path(Rect rect) {
    final rrect = RRect.fromRectAndCorners(
      rect,
      topLeft: const Radius.elliptical(14, 18),
      topRight: const Radius.elliptical(19, 14),
      bottomRight: const Radius.elliptical(15, 19),
      bottomLeft: const Radius.elliptical(18, 14),
    );
    return Path()..addRRect(rrect);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _path(rect),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _MiniWidgetBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _MiniWidgetBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _NodeIconBorder extends OutlinedBorder {
  final double borderWidth;
  const _NodeIconBorder({required this.borderWidth});

  Path _path(Rect rect) {
    final rrect = RRect.fromRectAndCorners(
      rect,
      topLeft: const Radius.elliptical(15, 17),
      topRight: const Radius.elliptical(18, 14),
      bottomRight: const Radius.elliptical(14, 18),
      bottomLeft: const Radius.elliptical(17, 15),
    );
    return Path()..addRRect(rrect);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _path(rect),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _NodeIconBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) => _NodeIconBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _DashedBoxBorder extends OutlinedBorder {
  final double borderWidth;
  const _DashedBoxBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _sketchRadiusAltPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final path = _sketchRadiusAltPath(rect);
    final border = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    for (final m in path.computeMetrics()) {
      double dist = 0;
      const dash = 8.0, gap = 5.0;
      bool draw = true;
      while (dist < m.length) {
        final next = dist + (draw ? dash : gap);
        if (draw) {
          canvas.drawPath(m.extractPath(dist, next.clamp(0, m.length)), border);
        }
        dist = next;
        draw = !draw;
      }
    }
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _DashedBoxBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) => _DashedBoxBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _VipMeterBorder extends OutlinedBorder {
  final double borderWidth;
  const _VipMeterBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    return Path()..addRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
    );
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _VipMeterBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) => _VipMeterBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}