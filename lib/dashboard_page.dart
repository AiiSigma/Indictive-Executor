// dashboard_page.dart — INDICTIVE CORE (HAND-DRAWN SKETCHBOOK EDITION)
// ═══════════════════════════════════════════════════════════════════════════
// Porting 1:1 dari mockup HTML "SYAHID V5 — Hand-Drawn Sketchbook Edition".
// Palet: kertas sketchbook + spidol (marker) & stabilo (highlighter).
// Font : PermanentMarker (judul), GochiHand (label), PatrickHand (body).
// Semua logika (WebSocket stats, battery, story, role guard, navigasi modul)
// dipertahankan persis dari versi sebelumnya — HANYA tampilannya yang berubah.
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:async';
import 'dart:math' as math;
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
import 'package:battery_plus/battery_plus.dart';

// ─── Core / Theme ───
import 'fa_icon_ext.dart';
import 'urlpanel/constants.dart';

// ─── Feature Pages ───
import 'apk_phishing_page.dart';
import 'alight_motion_page.dart';
import 'verified_badge.dart';
import 'bug_sender.dart';
import 'change_password_page.dart';
import 'contact_page.dart';
import 'floating_ai_avatar.dart';
import 'home_page.dart';
import 'rat_controller.dart';
import 'info_page.dart';
import 'login_page.dart';
import 'owner_panel_page.dart';
import 'profile_page.dart';
import 'rat_phising_page.dart';
import 'riwayat_page.dart';
import 'toko_akun_page.dart';
import 'wifi_internal.dart';
import 'up_role_page.dart';
import 'WhatsApp.dart';
import 'xenogram.dart';

// ═══════════════════════════════════════════════════════════════════════════
// SKETCH PALETTE — persis dari :root CSS mockup HTML
// ═══════════════════════════════════════════════════════════════════════════
class _C {
  static const paper = Color(0xFFFDFBF7); // --paper
  static const paperDark = Color(0xFFF3EFE6); // --paper-dark
  static const desk = Color(0xFFE5DEC9); // --desk (latar meja)
  static const ink = Color(0xFF1E1E24); // --ink (tinta hitam)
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
  final IconData icon;
  final List<String> features;
  final VoidCallback? onTap; // null berarti perlu guard khusus

  const _ModuleCard({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.category,
    required this.color,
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
  final bool isVip; // member premium (flag, bukan role)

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

  int _bottomNavIndex = 0;
  Widget _selectedPage = const Placeholder();

  int onlineUsers = 0;
  // ═══ VARIABEL BATERAI & TOTAL USER ═══
  final Battery _battery = Battery();
  int _batteryLevel = 0;
  String _chargingState = "Discharging";
  Timer? _batteryTimer;
  int totalGlobalUsers = 0;
  int activeConnections = 0;
  int _xenoUnreadCount = 0;
  Timer? _xenoUnreadTimer;

  final ImagePicker _storyPicker = ImagePicker();
  List<Map<String, dynamic>> _stories = [];
  Timer? _storyTimer;

  // ═══ JAM & KALENDER SKETSA ═══
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  bool _roleIn(List<String> roles) => roles.contains(role.toLowerCase());

  // ═══ SISTEM ROLE: owner / member (VIP = flag). Role admin dihapus. ═══
  bool get isOwnerRole => _roleIn(['owner']);
  bool get canViewOwnerPanel => isOwnerRole;

  // ═══ LOGIKA VERIFIKASI: centang biru hanya untuk OWNER ═══
  bool get isVerifiedUser => role.toLowerCase() == 'owner';

  // ─── Roda lengkung modul: state & animasi ───
  late AnimationController _wheelAnim;
  double _wheelCurrent = 1.0; // posisi lerp (halus)
  double _wheelTarget = 1.0; // posisi target (snap ke index)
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

    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.forward();

    // Roda modul: animasi halus 60fps
    _wheelAnim = AnimationController(
      duration: const Duration(milliseconds: 16),
      vsync: this,
    )..repeat();

    _buildModules();

    _selectedPage = _buildHomePage();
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

    // Jam analog + kalender real-time
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  // Daftar modul sesuai role (WEB PHISHING khusus owner, persis HTML)
  void _buildModules() {
    _modules = [
      _ModuleCard(
        title: 'Bug Nomor',
        subtitle: 'Menu Bug Nomor',
        badge: 'NOMOR',
        category: 'WA',
        color: _C.blue,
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
        title: 'APK PHISHING',
        subtitle: 'Download APK + Video',
        badge: 'PHISHING',
        category: 'REMOTE',
        color: _C.red,
        icon: Icons.android,
        features: const ['Script Siap', 'Tutorial', 'MediaFire'],
        onTap: _openRatPhising, // guard role/VIP dipertahankan
      ),
      _ModuleCard(
        title: 'ALIGHT MOTION',
        subtitle: 'Verifikasi Premium',
        badge: 'AMPREM',
        category: 'PREMIUM',
        color: _C.cyan,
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
          icon: Icons.phishing_rounded,
          features: const ['Custom App Name', 'APK Redirect', 'Auto Redirect'],
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ApkPhishingPage(sessionKey: sessionKey),
            ),
          ),
        ),
    ];
  }

  Future<void> _loadProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    final imagePath = prefs.getString('profile_image_$username');
    if (imagePath != null && imagePath.isNotEmpty) {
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
    final deviceInfo = await DeviceInfoPlugin().androidInfo;
    androidId = deviceInfo.id;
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
  // TOAST GAYA STICKY NOTE (menggantikan showToast() dari HTML)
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
              onTap: () => Navigator.pop(context, 'image'),
            ),
            const SizedBox(height: 12),
            _SketchPillButton(
              label: 'KLIP VIDEO',
              icon: Icons.videocam_rounded,
              bg: _C.pink,
              onTap: () => Navigator.pop(context, 'video'),
            ),
          ],
        ),
      ),
    );
    if (choice == null) return;

    XFile? f = choice == 'image'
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
        if (mounted) _showToast('Story ($choice) berhasil ditambahkan!');
      }
    } catch (_) {}
  }

  void _openStoryViewer(List<Map<String, dynamic>> userStories) {
    showGeneralDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(.96),
      barrierDismissible: true,
      pageBuilder: (_, a, b) => _InlineStoryViewer(
        stories: userStories,
        index: 0,
        onClose: () => Navigator.pop(context),
        username: username,
      ),
    );
  }

  void _onBottomNavTapped(int index) {
    setState(() {
      _bottomNavIndex = index;
      switch (index) {
        case 0:
          _selectedPage = _buildHomePage();
          break;
        case 1:
          _selectedPage = RatPage(onBack: () => _onBottomNavTapped(0));
          break;
        case 2:
          _selectedPage = WhatsAppPage(
            username: username,
            role: role,
            sessionKey: sessionKey,
          );
          break;
        case 3:
          _selectedPage = InfoPage(sessionKey: sessionKey);
          break;
        case 4:
          _selectedPage = const WifiKillerPage();
          break;
      }
    });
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
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _onSidebarTabSelected(int index) {
    // GUARD: Owner Panel (index 1) hanya owner
    if (index == 1 && !canViewOwnerPanel) {
      Navigator.pop(context);
      _showRoleDenied('Owner Panel', 'OWNER');
      return;
    }
    setState(() {
      if (index == 1) {
        _selectedPage = OwnerPanelPage(
          username: username,
          sessionKey: sessionKey,
          role: role,
        );
      }
    });
    Navigator.pop(context);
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

  // ═════════════════════════════════════════════════════════════════════════
  // HALAMAN UTAMA (HOME) — struktur persis <main class="main-content">
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildHomePage() {
    return Container(
      color: _C.paper,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(top: 14, bottom: 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ═══ 1. PROFIL TERPECAH (TANPA CARD PEMBUNGKUS) ═══
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: _buildHeroRow(),
            ),

            // ═══ 2. SYAHIDGRAM STORY (MINI POLAROID SKETCH CARDS) ═══
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildStorySection(),
            ),
            const SizedBox(height: 24),

            // ═══ 3. PANEL STATISTIK, JAM & KALENDER SKETSA ═══
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: _buildTelemetryBoard(),
            ),

            const SizedBox(height: 22),

            // ═══ 4. 3 MINI WIDGET VISUAL ═══
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: _buildVisualWidgetsRow(),
            ),

            const SizedBox(height: 30),

            // ═══ 5. CURVED ROTARY ARC WHEEL (MODUL & TOOLS) ═══
            _buildRotaryWheelSection(),
          ],
        ),
      ),
    );
  }

  // ─── Baris profil: avatar bulat sketsa + welcome pill + baterai ───
  Widget _buildHeroRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // Avatar sketsa (rotate -3deg, border tinta 3px + shadow offset)
            Transform.rotate(
              angle: -3 * math.pi / 180,
              child: Container(
                width: 52,
                height: 52,
                decoration: ShapeDecoration(
                  color: _C.yellow,
                  shadows: const [
                    BoxShadow(color: _C.ink, offset: Offset(3, 3.5)),
                  ],
                  shape: _WobblyCircleBorder(borderWidth: 3),
                ),
                child: _profileImage != null
                    ? ClipPath(
                        clipper: _WobblyCircleClipper(),
                        child: Image.file(_profileImage!, fit: BoxFit.cover),
                      )
                    : const Icon(Icons.face, size: 28, color: _C.ink),
              ),
            ),
            const SizedBox(width: 12),

            // Username & badge
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ~ WELCOME BACK ~
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 1,
                    ),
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
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          username.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          // Persis .username-text HTML: putih + stroke tinta
                          // (-webkit-text-stroke) + bayangan offset.
                          style: _marker(
                            18,
                            color: _C.white,
                            spacing: 0.5,
                            foreground: Paint()
                              ..style = PaintingStyle.stroke
                              ..strokeWidth = 1
                              ..color = _C.ink,
                            shadow: [
                              Shadow(color: _C.ink, offset: Offset(2, 2.5)),
                              Shadow(
                                color: Colors.black.withOpacity(0.45),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (isVerifiedUser) ...[
                        const SizedBox(width: 6),
                        const VerifiedBadge(size: 22),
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
        ),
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
          width: 52,
          height: 9,
          decoration: ShapeDecoration(
            color: _C.paper,
            shadows: const [BoxShadow(color: _C.ink, offset: Offset(1.5, 1.5))],
            shape: _SketchRadiusAltBorder(borderWidth: 2),
          ),
          child: ClipPath(
            clipper: _SketchBarClipper(),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: _SectionTitle(
                title: 'SYAHIDGRAM STORY',
                underlineColor: _C.pink,
              ),
            ),
            const SizedBox(width: 8),
            _SketchPillButton(
              label: 'SEMUA →',
              bg: _C.purple,
              fontSize: 10.5,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 124,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _buildAddStoryCard(),
              const SizedBox(width: 14),
              if (_stories.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40, horizontal: 8),
                  child: Text(
                    'Belum ada story',
                    style: TextStyle(
                      color: _C.inkSoft,
                      fontSize: 12,
                      fontFamily: 'PatrickHand',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                ..._groupStories().asMap().entries.map((entry) {
                  final i = entry.key;
                  final group = entry.value;
                  final first = group.first;
                  final isVideo = first['mediaType'] == 'video';
                  return Padding(
                    padding: EdgeInsets.only(
                      right: i == _groupStories().length - 1 ? 0 : 14,
                    ),
                    child: _buildStoryPolaroid(
                      username: (first['username'] ?? 'User').toString(),
                      isVideo: isVideo,
                      imageUrl: isVideo ? null : first['url'],
                      onTap: () => _openStoryViewer(group),
                      angle: i.isEven ? 1.3 : -1.1,
                      avatarColor:
                          _polarAvatarColors[i % _polarAvatarColors.length],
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

  // ─── Kartu "Buat Story" (polaroid kosong, border putus-putus) ───
  Widget _buildAddStoryCard() {
    return SizedBox(
      width: 92,
      height: 124,
      child: Transform.rotate(
        angle: -1.4 * math.pi / 180,
        child: GestureDetector(
          onTap: _addStory,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: ShapeDecoration(
              color: _C.paper,
              shadows: const [BoxShadow(color: _C.ink, offset: Offset(3, 3.5))],
              shape: _PolaroidAddBorder(borderWidth: 2.5),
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
                      height: 70,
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
                    // washi tape mini di atas kartu
                    Positioned(
                      top: -6,
                      left: 27,
                      child: Transform.rotate(
                        angle: -3 * math.pi / 180,
                        child: _WashiTape(
                          width: 38,
                          height: 11,
                          colors: const [_C.blue],
                          stripe: 60,
                          alpha: 0.85,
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
    );
  }

  // ─── Kartu polaroid story pengguna ───
  Widget _buildStoryPolaroid({
    required String username,
    required bool isVideo,
    String? imageUrl,
    required VoidCallback onTap,
    required double angle,
    required Color avatarColor,
  }) {
    return SizedBox(
      width: 92,
      height: 124,
      child: Transform.rotate(
        angle: angle * math.pi / 180,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            height: double.infinity,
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
                    // Kotak preview story
                    Container(
                      width: double.infinity,
                      height: 70,
                      decoration: ShapeDecoration(
                        color: _C.paperDark,
                        shape: _SketchRadiusAltBorder(borderWidth: 2),
                      ),
                      child: ClipPath(
                        clipper: _StoryPreviewClipper(),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (!isVideo && imageUrl != null)
                              Image.network(
                                imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: avatarColor,
                                  child: const Icon(
                                    Icons.person_rounded,
                                    size: 30,
                                    color: _C.ink,
                                  ),
                                ),
                              )
                            else
                              Container(
                                color: avatarColor,
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 30,
                                  color: _C.ink,
                                ),
                              ),
                            // polka dots overlay halus
                            CustomPaint(painter: _PolkaDotsPainter()),
                          ],
                        ),
                      ),
                    ),
                    // washi tape mini
                    Positioned(
                      top: -6,
                      left: 27,
                      child: Transform.rotate(
                        angle: -3 * math.pi / 180,
                        child: _WashiTape(
                          width: 38,
                          height: 11,
                          colors: const [_C.yellow],
                          stripe: 60,
                          alpha: 0.85,
                        ),
                      ),
                    ),
                    // status pill FOTO/VIDEO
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
                    // avatar huruf pertama di pojok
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
                            username.isNotEmpty
                                ? username[0].toUpperCase()
                                : 'U',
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
      ),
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
          padding: const EdgeInsets.fromLTRB(15, 18, 15, 15),
          decoration: ShapeDecoration(
            color: _C.white,
            shadows: const [BoxShadow(color: _C.ink, offset: Offset(4.5, 5.5))],
            shape: _SketchBoardBorder(borderWidth: 3),
          ),
          child: Stack(
            children: [
              // Latar kisi milimeter (background-image .telemetry-board HTML)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _GridLinesPainter()),
                ),
              ),
              Column(
                children: [
                  const SizedBox(height: 2),

                  // ─── 2 Kartu Metrik Utama ───
                  Row(
                    children: [
                      Expanded(
                        child: _metricPillCard(
                          title: 'ONLINE USERS',
                          dotColor: const Color(0xFF00B4D8),
                          value: '$onlineUsers',
                          trend: '+LIVE',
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
                          trend: 'LIVE',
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
                  // (tanpa stretch: konten dalam scroll view unbounded-h)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildSketchClock()),
                      const SizedBox(width: 12),
                      Expanded(child: _buildSketchCalendar()),
                    ],
                  ),
                ],
              ),
            ],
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
              child: _WashiTape.tape(
                width: 84,
                height: 18,
                stripes: const [
                  Color(0xC7FF85A1),
                  Color(0xC7FF85A1),
                  Color(0xC7FFE66D),
                  Color(0xC7FFE66D),
                ],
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

  // ─── Jam jarum analog sketsa + waktu digital ───
  Widget _buildSketchClock() {
    return GestureDetector(
      onTap: () => _showToast('Waktu Real-Time Perangkat'),
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 11, 8, 10),
        decoration: ShapeDecoration(
          color: _C.paper.withOpacity(0.96),
          shadows: const [BoxShadow(color: _C.ink, offset: Offset(2.5, 3))],
          shape: _ClockBoxBorder(borderWidth: 2.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(
              width: 84,
              height: 84,
              child: CustomPaint(
                painter: _AnalogClockPainter(
                  now: _now,
                  faceColor: _C.white,
                  ringColor: _C.blue,
                  secondHandColor: _C.red,
                  hubColor: _C.yellow,
                ),
              ),
            ),
            const SizedBox(height: 7),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
              decoration: ShapeDecoration(
                color: _C.yellow,
                shadows: const [
                  BoxShadow(color: _C.ink, offset: Offset(1.5, 2)),
                ],
                shape: _SketchPillBorder(borderWidth: 2),
              ),
              child: Text(
                '${_now.hour.toString().padLeft(2, '0')}:'
                '${_now.minute.toString().padLeft(2, '0')}:'
                '${_now.second.toString().padLeft(2, '0')}',
                style: _marker(11.5, spacing: 0.7),
              ),
            ),
          ],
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
    final dayIndex = _now.weekday % 7; // DateTime: 1=Senin..7=Minggu
    return GestureDetector(
      onTap: () => _showToast(
        '${_dayNames[dayIndex]}, ${_now.day} ${_monthNames[_now.month - 1]} ${_now.year}',
      ),
      child: Container(
        decoration: ShapeDecoration(
          color: _C.white,
          shadows: const [BoxShadow(color: _C.ink, offset: Offset(2.5, 3))],
          shape: _CalendarBoxBorder(borderWidth: 2.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Bar atas pink dengan 2 ring binder
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: const BoxDecoration(
                color: _C.pink,
                border: Border(bottom: BorderSide(color: _C.ink, width: 2.5)),
              ),
              child: Row(
                children: [
                  _binderRing(),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${_monthNames[_now.month - 1]} ${_now.year}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _marker(8, spacing: 0.2),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _binderRing(),
                ],
              ),
            ),
            // Badan kalender
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              child: Column(
                children: [
                  Text(
                    '${_now.day}',
                    style: _marker(
                      32,
                      height: 1,
                      shadow: [Shadow(color: _C.yellow, offset: Offset(2, 2))],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _dayNames[dayIndex],
                    style: _gochi(13, weight: FontWeight.w700, spacing: 0.6),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(7, (i) {
                      final isToday = i == dayIndex;
                      return Container(
                        width: 13,
                        height: 13,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: isToday
                            ? BoxDecoration(
                                color: _C.green,
                                shape: BoxShape.circle,
                                border: Border.all(color: _C.ink, width: 1.5),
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
          ],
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
    // Hitung sisa hari masa aktif VIP (untuk meter)
    int vipDaysLeft = 0;
    final exp = DateTime.tryParse(expiredDate);
    if (exp != null) {
      vipDaysLeft = exp.difference(DateTime.now()).inDays;
      if (vipDaysLeft < 0) vipDaysLeft = 0;
    }

    return Row(
      // tanpa stretch: halaman ada di dalam scroll view (unbounded-h)
      crossAxisAlignment: CrossAxisAlignment.start,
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
                          value: (listBug.length / 16).clamp(0.0, 1.0),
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
            angle: 0.4,
            label: 'USERS',
            labelColor: const Color(0xFF2B9348),
            labelIcon: Icons.trending_up,
            onTap: () => _showToast('Total $totalGlobalUsers Member Terdaftar'),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('$totalGlobalUsers', style: _marker(14)),
                    _MiniBars(value: (totalGlobalUsers % 100) / 100),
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
            onTap: () => _showToast('Masa Aktif hingga $expiredDate'),
            child: Column(
              children: [
                Text(expiredDate, style: _marker(12)),
                const SizedBox(height: 5),
                Container(
                  height: 7,
                  decoration: ShapeDecoration(
                    color: _C.paperDark,
                    shape: _VipMeterBorder(borderWidth: 1.5),
                  ),
                  child: ClipPath(
                    clipper: _VipMeterClipper(),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: (vipDaysLeft / 365).clamp(0.02, 1.0),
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
                  vipDaysLeft > 0 ? 'Aktif • $vipDaysLeft hari' : 'Kedaluwarsa',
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _gochi(
                        10.5,
                        color: labelColor,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(labelIcon, size: 13, color: labelColor),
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
  // Porting dari stage 492px HTML: node icon berputar di sepanjang lengkungan
  // di sisi kanan, judul & hint di kiri atas, catatan modul aktif di kiri bawah,
  // tombol CTA besar di bawah.
  // ═════════════════════════════════════════════════════════════════════════
  // CURVED ROTARY ARC WHEEL (MODUL & TOOLS INTERAKTIF)
  // Porting 1:1 dari .rotary-wheel-stage (492px): node berputar di lengkungan
  // kanan. Anchor node = ujung KANAN row (translate -100%,-50% di HTML),
  // stage meng-klip overflow, CTA & note interaktif seperti di HTML.
  // ═════════════════════════════════════════════════════════════════════════
  // CURVED ROTARY ARC WHEEL (MODUL & TOOLS INTERAKTIF)
  // Porting 1:1 dari .rotary-wheel-stage: node berputar di lengkungan kanan.
  // Anchor tiap node = ujung KANAN row di titik lengkung (translate(-100%,-50%)
  // HTML), stage meng-klip overflow, CTA & note tidak menghalangi drag.
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildRotaryWheelSection() {
    // Konstanta geometri — persis updateArcGeometry()/animateRotaryWheel()
    const double stageH = 492; // .rotary-wheel-stage height
    const double centerY = 184;
    const double arcRadius = 175;
    const double iconRadius = 194;
    const double offscreenX = 122; // circleCenterX = w + 122
    const double stepAngle = 0.39;
    final int total = _modules.length;

    return LayoutBuilder(
      builder: (context, cons) {
        final w = cons.maxWidth;
        final circleCenterX = w + offscreenX;

        return Container(
          height: stageH,
          // clip persis "overflow: hidden" stage HTML
          clipBehavior: Clip.hardEdge,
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
            border: Border(
              top: BorderSide(color: Color(0x3D1E1E24), width: 2.5),
              bottom: BorderSide(color: Color(0x3D1E1E24), width: 2.5),
            ),
          ),
          child: AnimatedBuilder(
            animation: _wheelAnim,
            builder: (context, _) {
              // ─── Lerp posisi roda (60fps, = rAF HTML) ───
              _wheelCurrent += (_wheelTarget - _wheelCurrent) * 0.18;
              if ((_wheelTarget - _wheelCurrent).abs() < 0.001) {
                _wheelCurrent = _wheelTarget;
              }
              final int activeIdx = _safeIdx(_wheelCurrent.round());
              final card = _modules[activeIdx];

              return GestureDetector(
                // Drag di area stage; CTA & note tetap bisa ditekan
                behavior: HitTestBehavior.deferToChild,
                onVerticalDragUpdate: (d) =>
                    setState(() => _wheelTarget -= d.primaryDelta! / 60),
                onVerticalDragEnd: (_) =>
                    setState(() => _wheelTarget = _wheelTarget.roundToDouble()),
                onHorizontalDragUpdate: (d) =>
                    setState(() => _wheelTarget += d.primaryDelta! * 0.9 / 60),
                onHorizontalDragEnd: (_) =>
                    setState(() => _wheelTarget = _wheelTarget.roundToDouble()),
                child: Stack(
                  fit: StackFit.passthrough,
                  children: [
                    // ─── 1. Lengkungan SVG (guide + utama + pointer) ───
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _ArcWheelPainter(
                          circleCenterX: circleCenterX,
                          centerY: centerY,
                          arcRadius: arcRadius,
                          startAngle: -0.96,
                          endAngle: 0.96,
                          pointerColor: card.color,
                        ),
                      ),
                    ),

                    // ─── 2. Panel kiri atas: judul & petunjuk (pointer-events none) ───
                    Positioned(
                      top: 18,
                      left: 18,
                      width: 180,
                      child: IgnorePointer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pilih Modul',
                              style: _marker(20, spacing: 0.4, height: 1.1),
                            ),
                            const SizedBox(height: 4),
                            _ScribbleUnderline(
                              width: 125,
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
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.swipe_vertical,
                                  size: 14,
                                  color: _C.ink,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Transform.rotate(
                                    angle: -1.5 * math.pi / 180,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: ShapeDecoration(
                                        color: _C.yellow,
                                        shadows: const [
                                          BoxShadow(
                                            color: _C.ink,
                                            offset: Offset(2, 2),
                                          ),
                                        ],
                                        shape: _SketchPillBorder(
                                          borderWidth: 2,
                                        ),
                                      ),
                                      child: Text(
                                        'GESER / KETUK',
                                        style: _gochi(
                                          10,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ─── 3. Node ikon di sepanjang lengkungan ───
                    ...List.generate(total, (idx) {
                      double diff = idx - _wheelCurrent;
                      while (diff > total / 2) {
                        diff -= total;
                      }
                      while (diff < -total / 2) {
                        diff += total;
                      }

                      final angle = diff * stepAngle;
                      final x = circleCenterX - iconRadius * math.cos(angle);
                      final y = centerY + iconRadius * math.sin(angle);

                      final absDiff = diff.abs();
                      final isCenter = absDiff < 0.42;
                      final opacity = math
                          .max(0.0, 1.0 - math.pow(absDiff / 2.6, 2.3))
                          .toDouble();
                      if (opacity < 0.25) return const SizedBox.shrink();

                      final scale =
                          (isCenter
                                  ? 1.03
                                  : math.max(0.84, 1.0 - absDiff * 0.05))
                              .toDouble();
                      final node = _modules[idx];

                      return Positioned(
                        // HTML: left=x, top=y + translate(-100%,-50%)
                        // → ujung kanan row di x, pusat vertikal di y.
                        right: w - x,
                        top: y - (isCenter ? 24.0 : 20.0),
                        child: Transform.scale(
                          scale: scale,
                          child: Opacity(
                            opacity: opacity,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isCenter)
                                  Transform.rotate(
                                    angle: -1.5 * math.pi / 180,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: ShapeDecoration(
                                        color: Colors.white.withOpacity(0.96),
                                        shadows: const [
                                          BoxShadow(
                                            color: _C.ink,
                                            offset: Offset(2.5, 2.5),
                                          ),
                                        ],
                                        shape: _SketchPillBorder(
                                          borderWidth: 2,
                                        ),
                                      ),
                                      child: Text(
                                        node.title,
                                        style: _marker(13),
                                      ),
                                    ),
                                  )
                                else
                                  Text(
                                    node.title,
                                    style: _patrick(
                                      13.5,
                                      color: _C.inkSoft,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                const SizedBox(width: 9),
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    final activeNow = _safeIdx(
                                      _wheelTarget.round(),
                                    );
                                    if (activeNow == idx) {
                                      _openModuleModal(node);
                                    } else {
                                      double delta = (idx - activeNow)
                                          .toDouble();
                                      while (delta > total / 2) {
                                        delta -= total;
                                      }
                                      while (delta < -total / 2) {
                                        delta += total;
                                      }
                                      setState(() => _wheelTarget += delta);
                                    }
                                  },
                                  child: Transform.rotate(
                                    angle: isCenter ? -4 * math.pi / 180 : 0,
                                    child: Container(
                                      width: isCenter ? 48.0 : 40.0,
                                      height: isCenter ? 48.0 : 40.0,
                                      decoration: ShapeDecoration(
                                        color: isCenter ? node.color : _C.white,
                                        shadows: const [
                                          BoxShadow(
                                            color: _C.ink,
                                            offset: Offset(2, 2.5),
                                          ),
                                        ],
                                        shape: _NodeIconBorder(
                                          borderWidth: isCenter ? 3.0 : 2.5,
                                        ),
                                      ),
                                      child: Icon(
                                        node.icon,
                                        size: 21,
                                        color: _C.ink,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),

                    // ─── 4. Catatan modul aktif (z-6, bottom 78) ───
                    Positioned(
                      bottom: 78,
                      left: 18,
                      right: 18,
                      child: _buildWheelActiveNote(card),
                    ),

                    // ─── 5. Tombol CTA besar (z-8, bottom 16) ───
                    Positioned(
                      bottom: 16,
                      left: 18,
                      right: 18,
                      child: GestureDetector(
                        onTap: () => _openModuleModal(card),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          decoration: ShapeDecoration(
                            color: card.color,
                            shadows: const [
                              BoxShadow(color: _C.ink, offset: Offset(4, 4.5)),
                            ],
                            shape: _SketchPillBorder(borderWidth: 3),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  'BUKA • ${card.title.toUpperCase()}',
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
        );
      },
    );
  }

  // Index aman: pastikan selalu dalam rentang _modules
  int _safeIdx(int idx) {
    if (_modules.isEmpty) return 0;
    return idx % _modules.length;
  }

  // ─── Kartu catatan detail modul aktif ───
  Widget _buildWheelActiveNote(_ModuleCard card) {
    return Transform.rotate(
      angle: -0.4 * math.pi / 180,
      child: Container(
        padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
        decoration: ShapeDecoration(
          color: _C.white,
          shadows: const [BoxShadow(color: _C.ink, offset: Offset(3.5, 4))],
          shape: _SketchRadiusAltBorder(borderWidth: 2.5),
        ),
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
              spacing: 6,
              runSpacing: 4,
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
    );
  }

  // ─── Modal detail modul ───
  void _openModuleModal(_ModuleCard card) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => _SketchModal(
        tapeColor: card.color.withOpacity(0.88),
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
                    child: const Center(
                      child: Text(
                        'X',
                        style: TextStyle(color: _C.white, fontSize: 12),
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
              padding: const EdgeInsets.all(12),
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
              label: 'JALANKAN MODUL',
              bg: _C.green,
              icon: Icons.arrow_forward_rounded,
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
  // TOP HAND-DRAWN APP BAR
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildSketchAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _C.paper.withOpacity(0.94),
        border: const Border(
          bottom: BorderSide(color: Color(0x591E1E24), width: 2.5),
        ),
      ),
      child: Row(
        children: [
          // ─── Tombol menu (buka drawer) ───
          _SketchIconButton(
            bg: _C.white,
            icon: Icons.menu_rounded,
            size: 34,
            iconSize: 19,
            onTap: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          const SizedBox(width: 6),
          // ─── Judul aplikasi "Indictive Core" (klik = kembali ke Home) ───
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (_bottomNavIndex != 0) _onBottomNavTapped(0);
              },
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
                  child: const Text(
                    'Indictive Core',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'PermanentMarker',
                      fontSize: 12.5,
                      letterSpacing: 0.6,
                      color: _C.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          // ─── Tombol kanan: Info/News ───
          _SketchIconButton(
            bg: _C.blue,
            icon: Icons.notifications_active_rounded,
            size: 32,
            iconSize: 17,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => InfoPage(sessionKey: sessionKey),
              ),
            ),
          ),
          const SizedBox(width: 6),
          // ─── Tombol kanan: WhatsApp + badge unread ───
          _SketchIconButton(
            bg: _C.green,
            faIcon: FontAwesomeIcons.whatsapp.toIcon(),
            size: 32,
            iconSize: 17,
            badge: _xenoUnreadCount,
            onTap: () => _onBottomNavTapped(2),
          ),
          const SizedBox(width: 6),
          // ─── Tombol kanan: Support ───
          _SketchIconButton(
            bg: _C.cyan,
            icon: Icons.headset_mic_rounded,
            size: 32,
            iconSize: 17,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ContactPage()),
            ),
          ),
          const SizedBox(width: 6),
          // ─── Tombol kanan: Profile ───
          _SketchIconButton(
            bg: _C.pink,
            faIcon: FontAwesomeIcons.circleUser.toIcon(),
            size: 32,
            iconSize: 16,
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
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // CUSTOM SKETCHBOOK DRAWER (sidebar kiri)
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildCustomDrawer() {
    return Drawer(
      backgroundColor: _C.paper,
      width: 285,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(18)),
      ),
      child: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/Rangers.png'),
            opacity: 0.04,
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ─── HEADER DRAWER ───
              Container(
                padding: const EdgeInsets.all(22),
                decoration: const BoxDecoration(
                  color: _C.paperDark,
                  border: Border(
                    bottom: BorderSide(
                      color: _C.ink,
                      width: 2.5,
                      style: BorderStyle.solid,
                    ),
                  ),
                ),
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
                      child: ClipPath(
                        clipper: _WobblyCircleClipper(),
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
                                  username,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _marker(15),
                                ),
                              ),
                              if (isVerifiedUser) ...[
                                const SizedBox(width: 6),
                                const VerifiedBadge(size: 18),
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
              // ─── MENU LIST ───
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  children: [
                    if (canViewOwnerPanel)
                      _sketchDrawerItem(
                        icon: Icons.workspace_premium_rounded,
                        label: 'Owner Panel',
                        onTap: () => _onSidebarTabSelected(1),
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
                        vertical: 10,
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
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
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
  // BOTTOM NAVIGATION SKETSA (5 tab: Home, RAT, WA, Info, WiFi)
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildSketchBottomNav() {
    final items = [
      _NavItem(Icons.home_rounded, 'Home', _C.yellow),
      _NavItem(Icons.computer_rounded, 'RAT', _C.purple),
      _NavItem(
        null,
        'WA',
        _C.green,
        faIcon: FontAwesomeIcons.whatsapp.toIcon(),
      ),
      _NavItem(Icons.notifications_none_rounded, 'Info', _C.cyan),
      _NavItem(Icons.wifi_off_rounded, 'WiFi', _C.pink),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: ShapeDecoration(
        color: _C.white,
        shadows: const [BoxShadow(color: _C.ink, offset: Offset(4, 5))],
        shape: _SketchBoardBorder(borderWidth: 3),
      ),
      child: Row(
        children: List.generate(items.length, (i) {
          final item = items[i];
          final selected = _bottomNavIndex == i;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _onBottomNavTapped(i),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: selected
                        ? ShapeDecoration(
                            color: item.color,
                            shadows: const [
                              BoxShadow(color: _C.ink, offset: Offset(2, 2)),
                            ],
                            shape: _SketchPillBorder(borderWidth: 2),
                          )
                        : null,
                    child: Icon(
                      item.faIcon ?? item.icon,
                      size: 24,
                      color: selected ? _C.ink : _C.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.label,
                    style: selected
                        ? _gochi(11, weight: FontWeight.w700)
                        : _patrick(
                            11,
                            color: _C.inkSoft,
                            weight: FontWeight.w700,
                          ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // BUILD UTAMA
  // ═════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _C.paper,
      extendBody: true, // konten scroll di belakang bottom nav (gaya HTML)
      drawer: _buildCustomDrawer(),
      drawerEnableOpenDragGesture: true,
      body: Stack(
        children: [
          // Latar kertas sketchbook + polka dots tinta
          Positioned.fill(child: CustomPaint(painter: _SketchPaperPainter())),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Appbar mengikuti alur konten (bukan overlay) —
                // persis <header class="sketch-appbar"> lalu <main>.
                _buildSketchAppBar(),
                Expanded(
                  child: FadeTransition(
                    opacity: _animation,
                    child: _selectedPage,
                  ),
                ),
              ],
            ),
          ),
          // ═══ AI AVATAR MENGAMBANG (fitur tetap dipertahankan) ═══
          FloatingAiAvatar(sessionKey: sessionKey, username: username),
        ],
      ),
      bottomNavigationBar: SafeArea(top: false, child: _buildSketchBottomNav()),
    );
  }

  @override
  void dispose() {
    _xenoUnreadTimer?.cancel();
    _storyTimer?.cancel();
    _batteryTimer?.cancel();
    _clockTimer?.cancel();
    _wheelAnim.dispose();
    channel.sink.close(status.goingAway);
    _controller.dispose();
    super.dispose();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// KELAS KECIL PEMBANTU UI
// ═══════════════════════════════════════════════════════════════════════════
class _NavItem {
  final IconData? icon;
  final IconData? faIcon;
  final String label;
  final Color color;
  const _NavItem(this.icon, this.label, this.color, {this.faIcon});
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final Color underlineColor;
  const _SectionTitle({required this.title, required this.underlineColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: _marker(17, spacing: 0.6)),
        const SizedBox(height: 2),
        _ScribbleUnderline(width: 160, color: underlineColor, strokeWidth: 3.5),
      ],
    );
  }
}

// ─── Garis coretan bawah judul seksi (scribble-underline SVG) ───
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

// ─── Washi tape (selotip washi) ala mockup ───
class _WashiTape extends StatelessWidget {
  final double width;
  final double height;
  final List<Color> colors;
  final double stripe; // lebar strip diagonal (px)
  final double alpha; // opasitas strip
  const _WashiTape({
    required this.width,
    required this.height,
    required this.colors,
    this.stripe = 12,
    this.alpha = 0.82,
  });

  /// Washi tape standar mockup: strip diagonal 45° 6px bergantian + tepi dashed.
  const _WashiTape.tape({
    required this.width,
    required this.height,
    required List<Color> stripes,
  }) : colors = stripes,
       stripe = 6,
       alpha = 0.78;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, height),
      painter: _WashiTapePainter(colors: colors, stripe: stripe, alpha: alpha),
    );
  }
}

// ─── Tombol pill besar gaya sketsa ───
class _SketchPillButton extends StatelessWidget {
  final String label;
  final Color bg;
  final IconData? icon;
  final VoidCallback onTap;
  final double fontSize;
  final EdgeInsetsGeometry padding;
  const _SketchPillButton({
    required this.label,
    required this.bg,
    required this.onTap,
    this.icon,
    this.fontSize = 13,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: padding,
        decoration: ShapeDecoration(
          color: bg,
          shadows: const [BoxShadow(color: _C.ink, offset: Offset(3.5, 4))],
          shape: _SketchPillBorder(borderWidth: 2.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _marker(fontSize, spacing: 0.6),
              ),
            ),
            if (icon != null) ...[
              const SizedBox(width: 8),
              Icon(icon, size: 18, color: _C.ink),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Tombol ikon bulat wobbly di app bar ───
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
    final Widget iconWidget = Icon(
      faIcon ?? icon,
      size: iconSize,
      color: _C.ink,
    );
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
                shape: _WobblyCircleBorder(borderWidth: 2.5),
              ),
              child: Center(child: iconWidget),
            ),
            if (badge > 0)
              Positioned(
                right: -5,
                top: -6,
                child: Transform.rotate(
                  angle: 8 * math.pi / 180,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 0,
                    ),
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

// ─── Modal gaya sketsa (sketch-modal + washi tape) ───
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
                  colors: [tapeColor],
                  stripe: 60,
                  alpha: 0.88,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Toast sticky note ───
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
            padding: const EdgeInsets.only(bottom: 90),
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

// ─── Divider putus-putus ───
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

// ─── Mini bar chart (widget USERS) ───
class _MiniBars extends StatelessWidget {
  final double value; // 0.0 - 1.0
  const _MiniBars({required this.value});

  @override
  Widget build(BuildContext context) {
    final heights = [
      (0.45 + value * 0.55) * 11,
      (0.65 + value * 0.35) * 16,
      (0.55 + value * 0.45) * 14,
      (0.85 + value * 0.15) * 22,
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: heights
          .map(
            (h) => Container(
              width: 5,
              height: h,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: h > 20 ? _C.yellow : _C.green,
                border: Border.all(color: _C.ink, width: 1.5),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(3),
                ),
              ),
            ),
          )
          .toList(),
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
  Paint? foreground,
  FontWeight? weight,
}) {
  return TextStyle(
    fontFamily: 'PermanentMarker',
    fontSize: size,
    // foreground & color tidak boleh bersamaan (assertion Flutter)
    color: foreground == null ? color : null,
    fontWeight: weight,
    letterSpacing: spacing,
    height: height,
    shadows: shadow,
    foreground: foreground,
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
  Timer? _progressTimer;
  double _progress = 0;
  Duration _duration = const Duration(seconds: 10);
  DateTime? _startedAt;

  @override
  void initState() {
    super.initState();
    i = widget.index;
    _prepare();
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    video?.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    _progressTimer?.cancel();
    video?.dispose();
    video = null;
    _progress = 0;
    _startedAt = DateTime.now();
    final story = widget.stories[i];
    if (story['mediaType'] == 'video') {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(story['url']),
      );
      try {
        await controller.initialize();
        await controller.setLooping(false);
        await controller.play();
        _duration =
            controller.value.duration.isNegative ||
                controller.value.duration == Duration.zero
            ? const Duration(seconds: 10)
            : controller.value.duration;
        controller.addListener(() {
          if (!mounted || video != controller) return;
          final pos = controller.value.position;
          if (controller.value.isCompleted) {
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
        });
        if (mounted) setState(() => video = controller);
      } catch (_) {
        if (mounted) setState(() => video = null);
        _startImageTimer();
      }
    } else {
      _duration = const Duration(seconds: 10);
      _startImageTimer();
    }
  }

  void _startImageTimer() {
    _progressTimer?.cancel();
    _startedAt = DateTime.now();
    _progressTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;
      final elapsed = DateTime.now().difference(_startedAt!).inMilliseconds;
      final value = (elapsed / _duration.inMilliseconds).clamp(0.0, 1.0);
      setState(() => _progress = value);
      if (value >= 1) _next();
    });
  }

  void _next() {
    if (i < widget.stories.length - 1) {
      setState(() => i++);
      _prepare();
    } else {
      widget.onClose();
    }
  }

  void _prev() {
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
                        onPressed: widget.onClose,
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Hint bawah, persis mockup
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
// NEWS MEDIA (gambar / video autoplay) — dipertahankan dari versi lama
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
        return AspectRatio(
          aspectRatio: _controller!.value.aspectRatio,
          child: VideoPlayer(_controller!),
        );
      }
      return const Center(child: CircularProgressIndicator(color: _C.yellow));
    }
    return Image.network(
      widget.url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: _C.ink,
        child: const Center(
          child: Icon(Icons.broken_image, color: Colors.white54),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CUSTOM PAINTERS (porting SVG mockup ke Canvas Flutter)
// ═══════════════════════════════════════════════════════════════════════════

// ─── Latar kertas sketchbook: polka dots tinta samar ───
class _SketchPaperPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x241E1E24)
      ..style = PaintingStyle.fill;
    const step = 20.0;
    for (double x = 0; x < size.width; x += step) {
      for (double y = 0; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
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
  final double stripe; // lebar strip diagonal (px)
  final double alpha; // opasitas strip
  _WashiTapePainter({
    required this.colors,
    this.stripe = 12,
    this.alpha = 0.82,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    int i = 0;
    for (double x = -size.height; x < size.width + size.height; x += stripe) {
      paint.color = colors[i % colors.length].withOpacity(alpha);
      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x + stripe, 0)
        ..lineTo(x + stripe + size.height, size.height)
        ..lineTo(x + size.height, size.height)
        ..close();
      canvas.drawPath(path, paint);
      i++;
    }
    // Tepi kiri-kanan putus-putus
    final edge = Paint()
      ..color = const Color(0x591E1E24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    _dashedLine(canvas, Offset(0, 0), Offset(0, size.height), edge);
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
    final s = size.width; // kotak
    final c = Offset(s / 2, s / 2);
    final scale = s / 100.0;

    final inkPaint = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2 * scale
      ..strokeCap = StrokeCap.round;

    // Bayangan wobbly offset (circle cx52 cy52)
    canvas.drawCircle(
      Offset(s * 0.52, s * 0.52),
      43 * scale,
      Paint()..color = _C.desk,
    );
    // Lingkaran utama
    canvas.drawCircle(c, 43 * scale, Paint()..color = faceColor);
    canvas.drawCircle(c, 43 * scale, inkPaint);
    // Ring dashed dalam
    final ring = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8 * scale;
    _dashedCircle(canvas, c, 37 * scale, ring, dash: 4 * scale, gap: 3 * scale);

    // Penanda utama 12/3/6/9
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

    // Titik jam lainnya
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

    // Jarum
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
    // Jarum detik melewati pusat sedikit (y2=56 dari 50)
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

    // Poros tengah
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
    // Guide dashed (radius + 10)
    final guide = Paint()
      ..color = const Color(0x381E1E24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    _drawArcPath(canvas, arcRadius + 10, guide, dashed: true);

    // Lengkungan utama tinta
    final main = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    _drawArcPath(canvas, arcRadius, main, dashed: false);

    // Pointer pill di puncak lengkungan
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
      // bagi arc jadi segmen dashed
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
      old.pointerColor != pointerColor;
}

// ─── Gauge mini (widget BUG MOD) ───
class _GaugePainter extends CustomPainter {
  final double value; // 0..1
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
      ..color = (dark ? _C.ink : const Color(0xFF52B788)).withOpacity(0.35);
    const stripe = 8.0;
    for (double x = -size.height; x < size.width + size.height; x += stripe) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), alt);
    }
  }

  @override
  bool shouldRepaint(covariant _HatchFillPainter old) => false;
}

// ─── Polka dots mini di kotak preview story ───
class _PolkaDotsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x291E1E24)
      ..style = PaintingStyle.fill;
    const step = 7.0;
    for (double x = 0; x < size.width; x += step) {
      for (double y = 0; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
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

// ─── Kisi kertas milimeter 16x16 dua arah (telemetry-board HTML) ───
class _GridLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color =
          const Color(0x2964DFDF) // rgba(100,223,223,0.16)
      ..strokeWidth = 1;
    const step = 16.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ═══════════════════════════════════════════════════════════════════════════
// SHAPE CLIPPER (wajah organik ala gambar tangan)
// ═══════════════════════════════════════════════════════════════════════════

// ─── Lingkaran wobbly: border-radius 52% 48% 54% 46% / 47% 53% 47% 53% ───
Path _wobblyCirclePath(Rect rect) {
  // Lingkaran "digambar tangan": 4 busur, titik sudut bergoyang ±8%.
  // Kontrol bezier DI LUAR titik sudut sepanjang diagonal → busur cembung,
  // mustahil self-intersect (beda dari versi lama yang lobang di tengah).
  final c = rect.center;
  final r = rect.shortestSide / 2;
  final rr = r * 0.94; // radius titik sudut
  final k = r * 0.08; // kegoyangan tiap sudut
  final m = r * 1.12; // kontrol bezier (diagonal, agak keluar)
  final top = Offset(c.dx + k * 0.6, c.dy - rr);
  final right = Offset(c.dx + rr, c.dy + k);
  final bottom = Offset(c.dx - k * 0.8, c.dy + rr);
  final left = Offset(c.dx - rr, c.dy - k * 0.5);
  return Path()
    ..moveTo(top.dx, top.dy)
    ..cubicTo(c.dx + m, c.dy - m, c.dx + m, c.dy + m, right.dx, right.dy)
    ..cubicTo(c.dx + m, c.dy + m, c.dx - m, c.dy + m, bottom.dx, bottom.dy)
    ..cubicTo(c.dx - m, c.dy + m, c.dx - m, c.dy - m, left.dx, left.dy)
    ..cubicTo(c.dx - m, c.dy - m, c.dx + m, c.dy - m, top.dx, top.dy)
    ..close();
}

class _WobblyCircleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _wobblyCirclePath(Offset.zero & size);

  @override
  bool shouldReclip(covariant _WobblyCircleClipper old) => false;
}

// ─── Border pill organik: 120px 25px 140px 20px / 25px 130px 20px 120px ───
Path _sketchPillPath(Rect rect, {double bulge = 1.0}) {
  final w = rect.width, h = rect.height;
  final path = Path();
  // Kapsul bergelombang: lekukan kiri-kanan besar, atas-bawah kecil
  path.moveTo(w * 0.10, 0);
  path.cubicTo(
    w * 0.45,
    -h * 0.05 * bulge,
    w * 0.62,
    h * 0.05 * bulge,
    w * 0.88,
    h * 0.10,
  );
  path.cubicTo(
    w * 1.02 * bulge,
    h * 0.16,
    w * 1.02 * bulge,
    h * 0.72,
    w * 0.90,
    h * 0.92,
  );
  path.cubicTo(
    w * 0.62,
    h * 1.03 * bulge,
    w * 0.45,
    h * 0.98,
    w * 0.12,
    h * 0.94,
  );
  path.cubicTo(
    -w * 0.02 * bulge,
    h * 0.90,
    -w * 0.02 * bulge,
    h * 0.22,
    w * 0.10,
    0,
  );
  path.close();
  // angka di atas hanya perkiraan; hasil: kapsul bergelombang lembut
  return path;
}

// ─── Bar baterai: 10px 4px 12px 5px ───
Path _sketchBarPath(Rect rect) {
  final w = rect.width, h = rect.height;
  final path = Path();
  path.moveTo(w * 0.12, h * 0.10);
  path.quadraticBezierTo(w * 0.9, -h * 0.05, w * 0.96, h * 0.45);
  path.quadraticBezierTo(w * 1.02, h * 0.9, w * 0.88, h * 0.94);
  path.quadraticBezierTo(w * 0.1, h * 1.05, w * 0.05, h * 0.55);
  path.quadraticBezierTo(w * -0.02, h * 0.1, w * 0.12, h * 0.10);
  path.close();
  return path;
}

class _SketchBarClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _sketchBarPath(Offset.zero & size);

  @override
  bool shouldReclip(covariant _SketchBarClipper old) => false;
}

// ─── Kotak preview story: radius 10px, sedikit organik ───
class _StoryPreviewClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final rrect = RRect.fromRectAndCorners(
      Offset.zero & size,
      topLeft: Radius.circular(size.width * 0.11),
      topRight: Radius.circular(size.width * 0.09),
      bottomRight: Radius.circular(size.width * 0.12),
      bottomLeft: Radius.circular(size.width * 0.10),
    );
    return Path()..addRRect(rrect);
  }

  @override
  bool shouldReclip(covariant _StoryPreviewClipper old) => false;
}

// ─── Meter VIP: kapsul 8px ───
class _VipMeterClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 2),
    );
    return Path()..addRRect(rrect);
  }

  @override
  bool shouldReclip(covariant _VipMeterClipper old) => false;
}

// ═══════════════════════════════════════════════════════════════════════════
// OUTLINEDBORDER ORGANIK (dipakai bersama ShapeDecoration)
// ═══════════════════════════════════════════════════════════════════════════

// ─── Border pill sketsa umum (tombol, badge, judul app) ───
class _SketchPillBorder extends OutlinedBorder {
  final double borderWidth;
  const _SketchPillBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _sketchPillPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final border = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    canvas.drawPath(_sketchPillPath(rect), border);
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) {
    return _SketchPillBorder(borderWidth: borderWidth ?? this.borderWidth);
  }

  @override
  ShapeBorder scale(double t) =>
      _SketchPillBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return getOuterPath(
      rect.deflate(borderWidth),
      textDirection: textDirection,
    );
  }

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

// ─── Border lingkaran wobbly ───
class _WobblyCircleBorder extends OutlinedBorder {
  final double borderWidth;
  const _WobblyCircleBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _wobblyCirclePath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final border = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    canvas.drawPath(_wobblyCirclePath(rect), border);
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) {
    return _WobblyCircleBorder(borderWidth: borderWidth ?? this.borderWidth);
  }

  @override
  ShapeBorder scale(double t) =>
      _WobblyCircleBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return getOuterPath(
      rect.deflate(borderWidth),
      textDirection: textDirection,
    );
  }

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

// ─── Border papan besar: 255px 15px 225px 15px / 15px 225px 15px 255px ───
Path _sketchBoardPath(Rect rect) {
  final w = rect.width, h = rect.height;
  final path = Path();
  // TL besar, TR kecil, BR besar, BL kecil (mengikuti CSS sketch-radius)
  path.moveTo(w * 0.30, 0);
  path.quadraticBezierTo(w * 0.02, h * 0.02, w * 0.02, h * 0.12);
  path.quadraticBezierTo(w * 0.0, h * 0.5, w * 0.04, h * 0.86);
  path.quadraticBezierTo(w * 0.05, h * 0.98, w * 0.22, h * 0.99);
  path.quadraticBezierTo(w * 0.6, h * 1.005, w * 0.94, h * 0.97);
  path.quadraticBezierTo(w * 0.99, h * 0.95, w * 0.98, h * 0.78);
  path.quadraticBezierTo(w * 0.965, h * 0.4, w * 0.99, h * 0.14);
  path.quadraticBezierTo(w * 0.985, h * 0.01, w * 0.84, h * 0.005);
  path.quadraticBezierTo(w * 0.6, -h * 0.005, w * 0.30, 0);
  path.close();
  return path;
}

class _SketchBoardBorder extends OutlinedBorder {
  final double borderWidth;
  const _SketchBoardBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _sketchBoardPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final border = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    canvas.drawPath(_sketchBoardPath(rect), border);
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _SketchBoardBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _SketchBoardBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return getOuterPath(
      rect.deflate(borderWidth),
      textDirection: textDirection,
    );
  }

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

// ─── Border alt: 18px 240px 14px 210px / 210px 14px 240px 18px ───
Path _sketchRadiusAltPath(Rect rect) {
  final w = rect.width, h = rect.height;
  final path = Path();
  path.moveTo(w * 0.05, h * 0.07);
  path.quadraticBezierTo(w * 0.04, h * 0.03, w * 0.10, h * 0.02);
  path.quadraticBezierTo(w * 0.55, -h * 0.01, w * 0.90, h * 0.015);
  path.quadraticBezierTo(w * 0.97, h * 0.025, w * 0.965, h * 0.10);
  path.quadraticBezierTo(w * 0.94, h * 0.5, w * 0.97, h * 0.88);
  path.quadraticBezierTo(w * 0.99, h * 0.97, w * 0.90, h * 0.985);
  path.quadraticBezierTo(w * 0.5, h * 1.01, w * 0.09, h * 0.98);
  path.quadraticBezierTo(w * 0.015, h * 0.97, w * 0.02, h * 0.88);
  path.quadraticBezierTo(w * 0.05, h * 0.5, w * 0.05, h * 0.07);
  path.close();
  return path;
}

class _SketchRadiusAltBorder extends OutlinedBorder {
  final double borderWidth;
  const _SketchRadiusAltBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _sketchRadiusAltPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final border = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    canvas.drawPath(_sketchRadiusAltPath(rect), border);
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _SketchRadiusAltBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _SketchRadiusAltBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return getOuterPath(
      rect.deflate(borderWidth),
      textDirection: textDirection,
    );
  }

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

// ─── Border kartu polaroid: 15px 17px 14px 18px (hampir rata) ───
class _PolaroidBorder extends OutlinedBorder {
  final double borderWidth;
  const _PolaroidBorder({required this.borderWidth});

  Path _path(Rect rect) {
    final w = rect.width, h = rect.height;
    final r = Path()
      ..moveTo(w * 0.06, h * 0.012)
      ..quadraticBezierTo(w * 0.5, -h * 0.008, w * 0.93, h * 0.01)
      ..quadraticBezierTo(w * 0.995, h * 0.02, w * 0.99, h * 0.06)
      ..quadraticBezierTo(w * 0.97, h * 0.5, w * 0.99, h * 0.94)
      ..quadraticBezierTo(w * 0.995, h * 0.985, w * 0.95, h * 0.99)
      ..quadraticBezierTo(w * 0.5, h * 1.008, w * 0.06, h * 0.99)
      ..quadraticBezierTo(w * 0.005, h * 0.985, w * 0.008, h * 0.94)
      ..quadraticBezierTo(w * 0.03, h * 0.5, w * 0.008, h * 0.06)
      ..quadraticBezierTo(w * 0.005, h * 0.02, w * 0.06, h * 0.012)
      ..close();
    return r;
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
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return getOuterPath(
      rect.deflate(borderWidth),
      textDirection: textDirection,
    );
  }

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

// ─── Border polaroid tambah story: dashed ───
class _PolaroidAddBorder extends _PolaroidBorder {
  const _PolaroidAddBorder({required super.borderWidth});

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final path = _path(rect);
    final metrics = path.computeMetrics();
    final border = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    for (final m in metrics) {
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

// ─── Border kotak preview "Buat Story" (dashed) ───
class _RoundedAddPreviewBorder extends OutlinedBorder {
  final double borderWidth;
  const _RoundedAddPreviewBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    return Path()..addRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(rect.shortestSide * 0.12)),
    );
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.shortestSide * 0.12),
    );
    final path = Path()..addRRect(rrect);
    final metrics = path.computeMetrics();
    final border = Paint()
      ..color = const Color(0x731E1E24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    for (final m in metrics) {
      double dist = 0;
      const dash = 6.0, gap = 4.0;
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
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return getOuterPath(
      rect.deflate(borderWidth),
      textDirection: textDirection,
    );
  }

  @override
  BorderSide get side => const BorderSide(color: Color(0x731E1E24));
}

// ─── Border kotak jam: 18px 220px 18px 200px / 200px 18px 220px 18px ───
class _ClockBoxBorder extends OutlinedBorder {
  final double borderWidth;
  const _ClockBoxBorder({required this.borderWidth});

  Path _path(Rect rect) {
    final w = rect.width, h = rect.height;
    // kanan-atas cekung besar, kiri-bawah cekung besar (mirip catatan post-it miring)
    return Path()
      ..moveTo(w * 0.015, h * 0.10)
      ..quadraticBezierTo(w * 0.01, h * 0.01, w * 0.10, h * 0.015)
      ..quadraticBezierTo(w * 0.45, -h * 0.005, w * 0.72, h * 0.02)
      ..quadraticBezierTo(w * 0.99, h * 0.06, w * 0.985, h * 0.16)
      ..quadraticBezierTo(w * 0.96, h * 0.5, w * 0.99, h * 0.86)
      ..quadraticBezierTo(w * 0.995, h * 0.985, w * 0.92, h * 0.985)
      ..quadraticBezierTo(w * 0.5, h * 1.005, w * 0.08, h * 0.98)
      ..quadraticBezierTo(w * 0.008, h * 0.975, w * 0.012, h * 0.90)
      ..quadraticBezierTo(w * 0.03, h * 0.5, w * 0.015, h * 0.10)
      ..close();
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
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return getOuterPath(
      rect.deflate(borderWidth),
      textDirection: textDirection,
    );
  }

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

// ─── Border kalender: 200px 18px 220px 18px / 18px 220px 18px 200px ───
class _CalendarBoxBorder extends OutlinedBorder {
  final double borderWidth;
  const _CalendarBoxBorder({required this.borderWidth});

  Path _path(Rect rect) {
    final w = rect.width, h = rect.height;
    return Path()
      ..moveTo(w * 0.08, h * 0.015)
      ..quadraticBezierTo(w * 0.5, -h * 0.008, w * 0.90, h * 0.012)
      ..quadraticBezierTo(w * 0.995, h * 0.02, w * 0.99, h * 0.09)
      ..quadraticBezierTo(w * 0.97, h * 0.5, w * 0.99, h * 0.90)
      ..quadraticBezierTo(w * 0.995, h * 0.98, w * 0.90, h * 0.988)
      ..quadraticBezierTo(w * 0.28, h * 1.01, w * 0.10, h * 0.98)
      ..quadraticBezierTo(w * 0.005, h * 0.975, w * 0.012, h * 0.88)
      ..quadraticBezierTo(w * 0.04, h * 0.45, w * 0.015, h * 0.10)
      ..quadraticBezierTo(w * 0.01, h * 0.02, w * 0.08, h * 0.015)
      ..close();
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
      _CalendarBoxBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _CalendarBoxBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return getOuterPath(
      rect.deflate(borderWidth),
      textDirection: textDirection,
    );
  }

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

// ─── Border mini widget: 16px 210px 18px 200px / 200px 18px 210px 16px ───
class _MiniWidgetBorder extends OutlinedBorder {
  final double borderWidth;
  const _MiniWidgetBorder({required this.borderWidth});

  Path _path(Rect rect) {
    final w = rect.width, h = rect.height;
    return Path()
      ..moveTo(w * 0.07, h * 0.015)
      ..quadraticBezierTo(w * 0.5, -h * 0.01, w * 0.91, h * 0.012)
      ..quadraticBezierTo(w * 0.99, h * 0.02, w * 0.988, h * 0.09)
      ..quadraticBezierTo(w * 0.97, h * 0.5, w * 0.99, h * 0.91)
      ..quadraticBezierTo(w * 0.995, h * 0.985, w * 0.92, h * 0.988)
      ..quadraticBezierTo(w * 0.5, h * 1.008, w * 0.09, h * 0.98)
      ..quadraticBezierTo(w * 0.005, h * 0.975, w * 0.01, h * 0.90)
      ..quadraticBezierTo(w * 0.035, h * 0.45, w * 0.012, h * 0.10)
      ..quadraticBezierTo(w * 0.008, h * 0.02, w * 0.07, h * 0.015)
      ..close();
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
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return getOuterPath(
      rect.deflate(borderWidth),
      textDirection: textDirection,
    );
  }

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

// ─── Border ikon node roda: 15px 18px 14px 17px ───
class _NodeIconBorder extends OutlinedBorder {
  final double borderWidth;
  const _NodeIconBorder({required this.borderWidth});

  Path _path(Rect rect) {
    final w = rect.width, h = rect.height;
    return Path()
      ..moveTo(w * 0.09, h * 0.02)
      ..quadraticBezierTo(w * 0.5, -h * 0.015, w * 0.90, h * 0.018)
      ..quadraticBezierTo(w * 0.99, h * 0.03, w * 0.988, h * 0.11)
      ..quadraticBezierTo(w * 0.97, h * 0.5, w * 0.99, h * 0.89)
      ..quadraticBezierTo(w * 0.995, h * 0.98, w * 0.91, h * 0.988)
      ..quadraticBezierTo(w * 0.5, h * 1.01, w * 0.10, h * 0.98)
      ..quadraticBezierTo(w * 0.006, h * 0.975, w * 0.01, h * 0.90)
      ..quadraticBezierTo(w * 0.035, h * 0.5, w * 0.012, h * 0.11)
      ..quadraticBezierTo(w * 0.008, h * 0.025, w * 0.09, h * 0.02)
      ..close();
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
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return getOuterPath(
      rect.deflate(borderWidth),
      textDirection: textDirection,
    );
  }

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

// ─── Border kotak dashed (fitur di modal modul) ───
class _DashedBoxBorder extends OutlinedBorder {
  final double borderWidth;
  const _DashedBoxBorder({required this.borderWidth});

  Path _path(Rect rect) {
    final w = rect.width, h = rect.height;
    return Path()
      ..moveTo(w * 0.05, h * 0.03)
      ..quadraticBezierTo(w * 0.5, -h * 0.01, w * 0.93, h * 0.02)
      ..quadraticBezierTo(w * 0.98, h * 0.03, w * 0.98, h * 0.09)
      ..quadraticBezierTo(w * 0.96, h * 0.5, w * 0.98, h * 0.92)
      ..quadraticBezierTo(w * 0.985, h * 0.98, w * 0.93, h * 0.985)
      ..quadraticBezierTo(w * 0.5, h * 1.01, w * 0.08, h * 0.98)
      ..quadraticBezierTo(w * 0.02, h * 0.975, w * 0.025, h * 0.91)
      ..quadraticBezierTo(w * 0.045, h * 0.5, w * 0.025, h * 0.09)
      ..quadraticBezierTo(w * 0.02, h * 0.03, w * 0.05, h * 0.03)
      ..close();
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final path = _path(rect);
    final metrics = path.computeMetrics();
    final border = Paint()
      ..color = _C.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    for (final m in metrics) {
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
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return getOuterPath(
      rect.deflate(borderWidth),
      textDirection: textDirection,
    );
  }

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

// ─── Border meter VIP: kapsul 8px ───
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
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return getOuterPath(
      rect.deflate(borderWidth),
      textDirection: textDirection,
    );
  }

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}
