// dashboard_page.dart — NEO-BRUTALISM (FULL)
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:ui' as ui;
import 'dart:async';
import 'dart:math' as math;
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'package:battery_plus/battery_plus.dart';

// ─── Core / Theme ───
import 'fa_icon_ext.dart';
import 'glass_theme.dart';
import 'urlpanel/constants.dart';

// ─── Feature Pages ───
import 'apk_phishing_page.dart';
import 'alight_motion_page.dart';
import 'admin_panel_page.dart';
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
import 'wa_launcher_page.dart';
import 'WhatsApp.dart';
import 'xenogram.dart';

class _C {
  static const bg = Color(0xFFF4F4F0);
  static const black = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);
  static const yellow = Color(0xFFFFD600);
  static const green = Color(0xFF00E676);
  static const pink = Color(0xFFFF4081);
  static const purple = Color(0xFF7C4DFF);
  static const blue = Color(0xFF2979FF);
  static const orange = Color(0xFFFF9100);
  static const cyan = Color(0xFF00E5FF);
  static const red = Color(0xFFFF1744);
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
  final bool isVerified;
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
    this.isVerified = false,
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
late bool isVerified;
late bool isVipUser; // member premium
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

  bool _roleIn(List<String> roles) => roles.contains(role.toLowerCase());

  // ═══ SISTEM ROLE BARU: owner / admin / member (VIP = flag) ═══
  bool get isOwnerRole    => _roleIn(['owner']);
  bool get isAdminRole    => _roleIn(['admin', 'owner']);   // admin panel: admin + owner
  bool get isMemberRole   => _roleIn(['member']);
  bool get canViewOwnerPanel => isOwnerRole;               // Owner Panel: khusus owner
  bool get canViewAdminPanel => isAdminRole;               // Admin Panel: admin + owner
  
// ═══ LOGIKA VERIFIKASI (FINAL) ═══
// Role DEV otomatis terverifikasi. Role lain harus isVerified == true.
bool get isVerifiedUser {
  return role.toLowerCase() == 'owner' || isVerified;
}

  @override
  void initState() {
    super.initState();
    sessionKey  = widget.sessionKey;
    username    = widget.username;
    password    = widget.password;
    role        = widget.role;
    expiredDate = widget.expiredDate;
    isVerified  = widget.isVerified;
    isVipUser = widget.isVip; // 🆕 TAMBAHKAN INI
    listBug     = widget.listBug;
    listDoos    = widget.listDoos;
    newsList    = widget.news;

    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart);
    _controller.forward();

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
      if (mounted && (_batteryLevel != newLevel || _chargingState != newState.toString())) {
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
          '$kServerBaseUrl/xenogram/chat-unread?key=${Uri.encodeComponent(sessionKey)}');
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
    channel = WebSocketChannel.connect(Uri.parse('wss://ws-dark.darkverse.my.id'));
    channel.sink.add(jsonEncode({"type": "stats"}));
    channel.stream.listen((event) {
      final data = jsonDecode(event);
      if (data['type'] == 'stats') {
        if (mounted) {
          setState(() {
            onlineUsers = data['onlineUsers'] ?? 0;
            activeConnections = data['activeConnections'] ?? 0;
            totalGlobalUsers = data['totalUsers'] ?? 0; // ═══ TAMBAHKAN BARIS INI ═══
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
      final r = await http.get(Uri.parse(
              '$kServerBaseUrl/xenogram/stories?key=${Uri.encodeComponent(sessionKey)}'))
          .timeout(const Duration(seconds: 10));
      if (r.statusCode == 200 && mounted) {
        final d = jsonDecode(r.body);
        setState(() => _stories =
            List<Map<String, dynamic>>.from(d['stories'] ?? []));
      }
    } catch (_) {}
  }

  Future<void> _addStory() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _C.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: _C.black, width: 4),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('BUAT STORY BARU',
                  style: TextStyle(
                      color: _C.black,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Orbitron')),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => Navigator.pop(context, 'image'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: _C.yellow,
                    border: Border.all(color: _C.black, width: 3),
                    boxShadow: const [
                      BoxShadow(color: _C.black, offset: Offset(4, 4))
                    ],
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.photo_rounded, color: _C.black),
                      SizedBox(width: 10),
                      Text('FOTO',
                          style: TextStyle(
                              color: _C.black,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Orbitron')),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () => Navigator.pop(context, 'video'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: _C.pink,
                    border: Border.all(color: _C.black, width: 3),
                    boxShadow: const [
                      BoxShadow(color: _C.black, offset: Offset(4, 4))
                    ],
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.videocam_rounded, color: _C.white),
                      SizedBox(width: 10),
                      Text('VIDEO',
                          style: TextStyle(
                              color: _C.white,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Orbitron')),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null) return;

    XFile? f = choice == 'image'
        ? await _storyPicker.pickImage(
            source: ImageSource.gallery, imageQuality: 90)
        : await _storyPicker.pickVideo(
            source: ImageSource.gallery,
            maxDuration: const Duration(minutes: 2));

    if (f == null) return;

    final req = http.MultipartRequest(
        'POST', Uri.parse('$kServerBaseUrl/xenogram/upload'));
    req.fields['key'] = sessionKey;
    req.fields['type'] = choice;
    req.files.add(await http.MultipartFile.fromPath('file', f.path));

    try {
      final r = await req.send();
      if (r.statusCode == 200) {
        _fetchStories();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Story berhasil dibuat!',
                style: TextStyle(
                    fontFamily: 'ShareTechMono',
                    fontWeight: FontWeight.bold)),
            backgroundColor: _C.green,
          ));
        }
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

  Future<void> _openUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception("Could not launch $uri");
    }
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
      builder: (_) => AlertDialog(
        backgroundColor: _C.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(0),
          side: const BorderSide(color: _C.red, width: 4),
        ),
        title: Text(
          'AKSES DITOLAK',
          style: const TextStyle(
            fontFamily: 'ShareTechMono',
            fontWeight: FontWeight.bold,
            color: _C.red,
            fontSize: 16,
          ),
        ),
        content: Text(
          '$panelName khusus role $requiredRole.\n'
          'Role kamu sekarang: ${role.toUpperCase()}'
          '${role.toLowerCase() == 'member' && (isVerified || isVipUser) ? ' (VIP)' : ''}.\n'
          'Hubungi Owner untuk upgrade akses.',
          style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'MENGERTI',
              style: TextStyle(
                  color: _C.black,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'ShareTechMono'),
            ),
          ),
        ],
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
    // GUARD: Admin Panel (index 2) hanya admin & owner
    if (index == 2 && !canViewAdminPanel) {
      Navigator.pop(context);
      _showRoleDenied('Admin Panel', 'ADMIN');
      return;
    }
    setState(() {
      if (index == 1) {
        _selectedPage = OwnerPanelPage(
          username: username,
          sessionKey: sessionKey,
          role: role,
        );
      } else if (index == 2) {
        _selectedPage = AdminPanelPage(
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
        builder: (_) => AlertDialog(
          backgroundColor: _C.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(0),
            side: const BorderSide(color: _C.red, width: 4),
          ),
          title: const Text(
            'AKSES DITOLAK',
            style: TextStyle(
              color: _C.black,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              fontFamily: 'Orbitron',
            ),
          ),
          content: const Text(
            'Fitur APK RAT / PHISING hanya tersedia untuk role tertentu.\n\n'
            'Hubungi admin untuk upgrade role.',
            style: TextStyle(
              color: _C.black,
              fontSize: 12,
              height: 1.5,
              fontFamily: 'ShareTechMono',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(
                backgroundColor: _C.red,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(0)),
              ),
              child: const Text(
                'TUTUP',
                style: TextStyle(
                  color: _C.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Orbitron',
                ),
              ),
            ),
          ],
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

  Widget _buildHomePage() {
  return Container(
    color: _C.bg,
    child: SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 130, top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBrutalHeaderCard(),

          // ═══ TOMBOL MINTA VERIFIKASI ═══
          _buildVerificationRequest(),
          // ══════════════════════════════

          const SizedBox(height: 24),

          // ─── SYAHIDGRAM STORY ───
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'SYAHIDGRAM STORY',
                  style: TextStyle(
                    color: _C.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                    fontFamily: 'Orbitron',
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => XenogramPage(
                          username: username,
                          role: role,
                          sessionKey: sessionKey,
                        ),
                      ),
                    ).then((_) => _fetchStories());
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _C.purple,
                      border: Border.all(color: _C.black, width: 2),
                      boxShadow: const [
                        BoxShadow(color: _C.black, offset: Offset(2, 2)),
                      ],
                    ),
                    child: const Text(
                      'LIHAT SEMUA',
                      style: TextStyle(
                        color: _C.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Orbitron',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          
          // ─── LIST STORY ───
          SizedBox(
            height: 110,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                GestureDetector(
                  onTap: _addStory,
                  child: Column(
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _C.white,
                          border: Border.all(color: _C.black, width: 4),
                          boxShadow: const [
                            BoxShadow(
                                color: _C.black, offset: Offset(4, 4)),
                          ],
                        ),
                        child: const Center(
                          child: Icon(Icons.add_rounded,
                              color: _C.black, size: 36),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Buat Story',
                        style: TextStyle(
                          color: _C.black,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'ShareTechMono',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                if (_stories.isEmpty)
                  const Center(
                    child: Text(
                      'Belum ada story',
                      style: TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                          fontFamily: 'ShareTechMono'),
                    ),
                  )
                else
                  ..._groupStories().map((group) {
                    final first = group.first;
                    return GestureDetector(
                      onTap: () => _openStoryViewer(group),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: Column(
                          children: [
                            Container(
                              width: 76,
                              height: 76,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _C.white,
                                border:
                                    Border.all(color: _C.blue, width: 4),
                                boxShadow: const [
                                  BoxShadow(
                                      color: _C.black,
                                      offset: Offset(4, 4)),
                                ],
                              ),
                              child: ClipOval(
                                child: first['mediaType'] == 'image'
                                    ? Image.network(first['url'],
                                        fit: BoxFit.cover)
                                    : Container(
                                        color: _C.black,
                                        child: const Icon(
                                            Icons.play_arrow_rounded,
                                            color: _C.white,
                                            size: 30),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: 76,
                              child: Text(
                                (first['username'] ?? 'User').toString(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: _C.black,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'ShareTechMono',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ─── QUICK ACTION CARDS ───
Padding(
  padding: const EdgeInsets.symmetric(horizontal: 16),
  child: SizedBox(
    height: 300,
    child: ListView(
      scrollDirection: Axis.horizontal,
      children: [
        // ── Card 1: Bug Nomor ──
        _gojoActionCard(
          title: 'Bug Nomor',
          subtitle: 'Menu Bug Nomor',
          badge: 'Nomor',
          bgImage: 'assets/images/bg_bug_number.jpg',
          accentColor: _C.blue,
          icon: Icons.settings,
          features: const [
            'Pengaturan Mudah',
            'Support Multi Bug',
            'Bebas Spam',
          ],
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
        const SizedBox(width: 16),

        // ── Card 2: Manage Sender ──
        _gojoActionCard(
          title: 'MANAGE SENDER',
          subtitle: 'Kelola sender WhatsApp',
          badge: 'SENDER',
          bgImage: 'assets/images/bg_manage_sender.jpg',
          accentColor: _C.green,
          icon: Icons.grid_view,
          features: const [
            'Pairing Otomatis',
            'Multi Device',
            'Real-time',
          ],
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
        const SizedBox(width: 16),

        // ── Card 3: Group Raid ──
        _gojoActionCard(
          title: 'GROUP RAID',
          subtitle: 'Raid grup WhatsApp',
          badge: 'GROUP',
          bgImage: 'assets/images/bg_bug_group.jpg',
          accentColor: _C.pink,
          icon: Icons.groups,
          features: const [
            'Support Link',
            'Massal',
            'Anti Delay',
          ],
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
        const SizedBox(width: 16),

        // ── Card 4: RAT Control ──
        _gojoActionCard(
          title: 'RAT CONTROL',
          subtitle: 'Remote Access Tool',
          badge: 'RAT',
          bgImage: 'assets/images/bg_rat_control.jpg',
          accentColor: _C.purple,
          icon: Icons.computer,
          features: const [
            'Live Cam',
            'File Manager',
            'Screen Capture',
          ],
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RatPage(
                onBack: () => Navigator.pop(context),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),

        // ── Card 5: APK Phising ──
        _gojoActionCard(
          title: 'APK PHISING',
          subtitle: 'Download APK + Video',
          badge: 'PHISING',
          bgImage: 'assets/images/bg_apk_rat.jpg',
          accentColor: _C.red,
          icon: Icons.android,
          features: const [
            'Script Siap',
            'Tutorial',
            'MediaFire',
          ],
          onTap: _openRatPhising,
        ),
        const SizedBox(width: 16),

        // ── Card 6: Alight Motion ──
        _gojoActionCard(
          title: 'ALIGHT MOTION',
          subtitle: 'Verifikasi Premium',
          badge: 'AMPREM',
          bgImage: 'assets/images/bg_apk_rat.jpg',
          accentColor: _C.cyan,
          icon: Icons.movie_filter_rounded,
          features: const [
            'Email Verif',
            'Link Verif',
            'Otomatis',
          ],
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
        const SizedBox(width: 16),

        // ── Card 7: Web Phishing (KHUSUS ROLE) ──
        if (_roleIn(['owner']))
          _gojoActionCard(
            title: 'WEB PHISHING',
            subtitle: 'Buat web download palsu',
            badge: 'OWNER ONLY',
            bgImage: 'assets/images/bg_apk_rat.jpg',
            accentColor: _C.orange,
            icon: Icons.phishing_rounded,
            features: const [
              'Custom App Name',
              'APK Redirect',
              'Auto Redirect',
            ],
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ApkPhishingPage(
                  sessionKey: sessionKey,
                ),
              ),
            ),
          ),
        const SizedBox(width: 16),
      ],        // ✅ tutup children ListView
    ),          // ✅ tutup ListView
  ),            // ✅ tutup SizedBox
),              // ✅ tutup Padding

const SizedBox(height: 24),

// ─── LATEST NEWS ───
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: const [
                    Icon(Icons.newspaper_rounded, color: _C.blue, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'LATEST NEWS',
                      style: TextStyle(
                        color: _C.black,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Orbitron',
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _C.blue,
                    border: Border.all(color: _C.black, width: 2),
                  ),
                  child: Text(
                    '${newsList.length} ITEM',
                    style: const TextStyle(
                      color: _C.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Orbitron',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (newsList.isNotEmpty)
            SizedBox(
              height: 190,
              child: PageView.builder(
                controller: PageController(viewportFraction: 0.9),
                itemCount: newsList.length,
                itemBuilder: (ctx, i) {
                  final item = newsList[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Container(
                      decoration: BoxDecoration(
                        color: _C.white,
                        border: Border.all(color: _C.black, width: 4),
                        boxShadow: const [
                          BoxShadow(
                              color: _C.black, offset: Offset(6, 6)),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(0),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (item['image'] != null &&
                                item['image'].toString().isNotEmpty)
                              NewsMedia(url: item['image']),
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.black.withOpacity(0.8),
                                    Colors.transparent
                                  ],
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 16,
                              left: 16,
                              right: 16,
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: _C.yellow,
                                      border: Border.all(
                                          color: _C.black, width: 2),
                                    ),
                                    child: const Text(
                                      'NEWS',
                                      style: TextStyle(
                                        color: _C.black,
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'Orbitron',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    item['title'] ?? '',
                                    style: const TextStyle(
                                      color: _C.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'Orbitron',
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

          const SizedBox(height: 32),
        ],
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

  Widget _gojoActionCard({
    required String title,
    required String subtitle,
    required String badge,
    required String bgImage,
    required Color accentColor,
    required IconData icon,
    required List<String> features,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 270,
        decoration: BoxDecoration(
          color: _C.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _C.black, width: 4),
          boxShadow: [
            BoxShadow(
              color: accentColor,
              offset: const Offset(6, 6),
              blurRadius: 0,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 70,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: accentColor,
                  border: const Border(
                    bottom: BorderSide(color: _C.black, width: 4),
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -10,
                      top: -10,
                      child: Icon(icon,
                          size: 90, color: Colors.white.withOpacity(0.18)),
                    ),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _C.white,
                          border:
                              Border.all(color: _C.black, width: 3),
                        ),
                        child: Icon(icon, color: _C.black, size: 22),
                      ),
                    ),
                    Positioned(
                      right: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _C.black,
                          border:
                              Border.all(color: _C.white, width: 2),
                        ),
                        child: Text(
                          badge,
                          style: const TextStyle(
                            color: _C.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'Orbitron',
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: _C.black,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Orbitron',
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 10,
                          fontFamily: 'ShareTechMono',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(height: 2, color: _C.black),
                      const SizedBox(height: 8),
                      ...features.map((f) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle_outline,
                                    color: _C.black, size: 14),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    f,
                                    style: const TextStyle(
                                      color: _C.black,
                                      fontSize: 11,
                                      fontFamily: 'ShareTechMono',
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )),
                      const Spacer(),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _C.yellow,
                          border:
                              Border.all(color: _C.black, width: 3),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'START MODULE',
                              style: TextStyle(
                                color: _C.black,
                                fontWeight: FontWeight.w900,
                                fontSize: 11,
                                fontFamily: 'Orbitron',
                                letterSpacing: 1,
                              ),
                            ),
                            SizedBox(width: 6),
                            Icon(Icons.arrow_forward_ios,
                                color: _C.black, size: 12),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBrutalHeaderCard() {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Container(
      decoration: BoxDecoration(
        color: _C.white,
        border: Border.all(color: _C.black, width: 4),
        boxShadow: const [
          BoxShadow(color: _C.purple, offset: Offset(8, 8)),
        ],
      ),
      child: SizedBox(
        height: 265, // Sedikit lebih tinggi agar lega
        child: ClipRRect(
          borderRadius: BorderRadius.zero,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ─── GAMBAR RANGERS.PNG ───
              Image.asset(
                'assets/images/Rangers.png',
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
              ),
              
              // ─── OVERLAY GRADIENT ───
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.9),
                    ],
                  ),
                ),
              ),
              
              // ─── KONTEN ───
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // ─── PROFILE & BATERAI ROW ───
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Foto Profil
                        Container(
                          width: 55,
                          height: 55,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _C.white,
                            border: Border.all(color: _C.black, width: 3),
                            boxShadow: const [
                              BoxShadow(color: _C.black, offset: Offset(3, 3))
                            ],
                          ),
                          child: _profileImage != null
                              ? ClipOval(
                                  child: Image.file(_profileImage!, fit: BoxFit.cover))
                              : const Icon(Icons.person_rounded, color: _C.black, size: 30),
                        ),
                        const SizedBox(width: 12),
                        
                        // Username & Role (DIPERBAIKI)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "WELCOME BACK,",
                                style: TextStyle(
                                  color: _C.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'ShareTechMono',
                                ),
                              ),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      username.toUpperCase(),
                                      style: const TextStyle(
                                        color: _C.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                        fontFamily: 'Orbitron',
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isVerifiedUser) _buildVerifiedIcon(),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  _buildBadge(role.toUpperCase(), _C.yellow),
                                  const SizedBox(width: 6),
                                  _buildBadge("ONLINE", _C.green),
                                ],
                              ),
                            ],
                          ),
                        ),
                        
                        // Baterai Real-Time
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: _chargingState == "Charging" ? _C.green : _C.white,
                                border: Border.all(color: _C.black, width: 2),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _chargingState == "Charging" 
                                      ? Icons.battery_charging_full_rounded 
                                      : Icons.battery_full_rounded,
                                    color: _C.black, 
                                    size: 14
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    "$_batteryLevel%",
                                    style: const TextStyle(
                                      color: _C.black,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      fontFamily: 'Orbitron',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: 55,
                              height: 6,
                              decoration: BoxDecoration(
                                color: _C.white,
                                border: Border.all(color: _C.black, width: 1),
                              ),
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: _batteryLevel / 100,
                                child: Container(
                                  color: _batteryLevel <= 20 ? _C.red : _C.green,
                                ),
                              ),
                            ),
                          ],
                        )
                      ],
                    ),
                    const Spacer(),
                    
                    // ─── STATISTIK (ONLINE & CONN) ───
                    Row(
                      children: [
                        _brutalStatItem(
                          icon: Icons.group,
                          label: "ONLINE",
                          value: "$onlineUsers",
                          color: _C.cyan,
                        ),
                        const SizedBox(width: 10),
                        _brutalStatItem(
                          icon: Icons.cable,
                          label: "CONN",
                          value: "$activeConnections",
                          color: _C.orange,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    
                    // ─── INFO BAR (BUG, USERS, EXP) ───
                    Row(
                      children: [
                        _brutalInfoBar(
                          icon: Icons.bug_report,
                          label: "BUG",
                          value: "${listBug.length}",
                          color: _C.red,
                        ),
                        const SizedBox(width: 8),
                        _brutalInfoBar(
                          icon: Icons.public,
                          label: "USERS",
                          value: "$totalGlobalUsers",
                          color: _C.blue,
                        ),
                        const SizedBox(width: 8),
                        _brutalInfoBar(
                          icon: Icons.timer,
                          label: "EXP",
                          value: expiredDate,
                          color: _C.green,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
Widget _buildVerificationRequest() {
  // Jika user sudah verified ATAU role-nya dev, sembunyikan tombol ini
  if (isVerifiedUser) return const SizedBox.shrink();

  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: GestureDetector(
      onTap: () async {
        // Tampilkan loading sebentar
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mengirim permintaan verifikasi...', style: TextStyle(fontFamily: 'ShareTechMono')),
            backgroundColor: _C.orange,
          ),
        );

        try {
          // ═══ ENDPOINT BACKEND ANDA ═══
          // Sesuaikan URL endpoint ini dengan yang ada di backend Node.js Anda
          final res = await http.get(Uri.parse('$kServerBaseUrl/requestVerification?key=$sessionKey'));
          final data = jsonDecode(res.body);

          if (data['valid'] == true) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Berhasil! Tunggu ACC dari Owner.', style: TextStyle(fontFamily: 'ShareTechMono')),
                  backgroundColor: _C.green,
                ),
              );
            }
          } else {
            throw Exception(data['message'] ?? 'Gagal mengirim.');
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Gagal: ${e.toString()}', style: const TextStyle(fontFamily: 'ShareTechMono')),
                backgroundColor: _C.red,
              ),
            );
          }
        }
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: _C.blue,
          border: Border.all(color: _C.black, width: 3),
          boxShadow: const [
            BoxShadow(color: _C.black, offset: Offset(4, 4)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.verified_rounded, color: _C.white, size: 20),
            const SizedBox(width: 8),
            const Text(
              'MINTA VERIFIKASI CENTANG BIRU',
              style: TextStyle(
                color: _C.white,
                fontSize: 12,
                fontWeight: FontWeight.w900,
                fontFamily: 'Orbitron',
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
// ═══ FUNGSI BANTU BADGE ═══
Widget _buildBadge(String text, Color color) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: _C.black, width: 2),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: _C.black,
        fontSize: 9,
        fontWeight: FontWeight.bold,
        fontFamily: 'Orbitron',
      ),
    ),
  );
}
  // ═══ WIDGET IKON CENTANG BIRU ═══
Widget _buildVerifiedIcon() {
  return Container(
    margin: const EdgeInsets.only(left: 6),
    decoration: const BoxDecoration(
      color: _C.blue, // Warna biru khas centang
      shape: BoxShape.circle,
    ),
    child: const Padding(
      padding: EdgeInsets.all(2.0),
      child: Icon(
        Icons.check_rounded, 
        color: _C.white, 
        size: 12
      ),
    ),
  );
}
  Widget _brutalStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: _C.black, width: 3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: _C.black, size: 14),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: const TextStyle(
                    color: _C.black,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Orbitron',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: _C.black,
                fontSize: 12,
                fontWeight: FontWeight.w900,
                fontFamily: 'Orbitron',
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _brutalInfoBar({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: _C.white,
          border: Border.all(color: color, width: 3),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 5),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Orbitron',
                    ),
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      color: _C.black,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Orbitron',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomDrawer() {
  return Drawer(
    backgroundColor: _C.bg,
    child: Container(
      decoration: const BoxDecoration(
        border: Border(
          right: BorderSide(color: _C.black, width: 4),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // ─── HEADER DRAWER ───
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: _C.black, width: 4),
                ),
              ),
              child: Row(
                children: [
                  // Foto Profil
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _C.white,
                      border: Border.all(color: _C.black, width: 3),
                    ),
                    child: ClipOval(
                      child: _profileImage != null
                          ? Image.file(_profileImage!, fit: BoxFit.cover)
                          : const Icon(Icons.person_rounded,
                              color: _C.black, size: 30),
                    ),
                  ),
                  const SizedBox(width: 16),
                  
                  // Username & Role
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                username,
                                style: const TextStyle(
                                  color: _C.black,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Orbitron',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isVerifiedUser) _buildVerifiedIcon(),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _C.yellow,
                            border: Border.all(color: _C.black, width: 2),
                          ),
                          child: Text(
                            role.toUpperCase(),
                            style: const TextStyle(
                              color: _C.black,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Orbitron',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // ─── MENU LIST ───
            Expanded(
              child: ListView(
                children: [
                  if (canViewOwnerPanel)
                    _drawerItem(Icons.workspace_premium_rounded, "Owner Panel",
                        () => _onSidebarTabSelected(1)),
                  if (canViewAdminPanel)
                    _drawerItem(Icons.admin_panel_settings_rounded,
                        "Admin Panel", () => _onSidebarTabSelected(2)),
                  _drawerItem(Icons.shopping_cart_outlined, "Toko Akun", () {
                    Navigator.pop(context);
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                TokoAkunPage(sessionKey: sessionKey)));
                  }),
                  _drawerItem(Icons.upgrade_rounded, "Up Role", () {
                    Navigator.pop(context);
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => UpRolePage(
                                  username: username,
                                  sessionKey: sessionKey,
                                  currentRole: role,
                                  expiredDate: expiredDate,
                                )));
                  }),
                  _drawerItem(Icons.history_rounded, "Riwayat Aktivitas", () {
                    Navigator.pop(context);
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => RiwayatPage(
                                sessionKey: sessionKey, role: role)));
                  }),
                  _drawerItem(Icons.lock_outline_rounded, "Ganti Password", () {
                    Navigator.pop(context);
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ChangePasswordPage(
                                username: username, sessionKey: sessionKey)));
                  }),
                  const SizedBox(height: 10),
                  const Divider(color: _C.black, thickness: 2, height: 2),
                  const SizedBox(height: 10),
                  _drawerItem(Icons.logout_rounded, "Log Out", () async {
                    Navigator.pop(context);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.clear();
                    if (!mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginPage()),
                        (route) => false);
                  }, isDanger: true),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _drawerItem(IconData icon, String label, VoidCallback onTap,
      {bool isDanger = false}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: isDanger ? _C.red : _C.white,
        border: Border.all(color: _C.black, width: 3),
        boxShadow: [
          BoxShadow(
              color: isDanger ? _C.white : _C.black,
              offset: const Offset(2, 2)),
        ],
      ),
      child: ListTile(
        leading: Icon(icon, color: isDanger ? _C.white : _C.black, size: 20),
        title: Text(
          label,
          style: TextStyle(
            color: isDanger ? _C.white : _C.black,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            fontFamily: 'ShareTechMono',
          ),
        ),
        trailing: Icon(Icons.arrow_forward_ios,
            color: isDanger ? _C.white : _C.black, size: 14),
        dense: true,
        onTap: onTap,
      ),
    );
  }

  Widget _buildBrutalAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: _C.bg,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => _scaffoldKey.currentState?.openDrawer(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _C.white,
                border: Border.all(color: _C.black, width: 3),
                boxShadow: const [
                  BoxShadow(color: _C.black, offset: Offset(3, 3))
                ],
              ),
              child:
                  const Icon(Icons.menu_rounded, color: _C.black, size: 24),
            ),
          ),
          Expanded(
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: _C.yellow,
                  border: Border.all(color: _C.black, width: 3),
                  boxShadow: const [
                    BoxShadow(color: _C.black, offset: Offset(3, 3))
                  ],
                ),
                child: const Text(
                  "SYAHID V5",
                  style: TextStyle(
                    color: _C.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    fontFamily: 'Orbitron',
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const ContactPage())),
                child: Container(
                  width: 44,
                  height: 44,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    color: _C.cyan,
                    border: Border.all(color: _C.black, width: 3),
                    boxShadow: const [
                      BoxShadow(color: _C.black, offset: Offset(3, 3))
                    ],
                  ),
                  child: const Icon(Icons.headset_mic_outlined,
                      color: _C.black, size: 22),
                ),
              ),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ProfilePage(
                                username: username,
                                password: password,
                                role: role,
                                expiredDate: expiredDate,
                                sessionKey: sessionKey))),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _C.pink,
                        border: Border.all(color: _C.black, width: 3),
                        boxShadow: const [
                          BoxShadow(
                              color: _C.black, offset: Offset(3, 3))
                        ],
                      ),
                      child: Icon(FontAwesomeIcons.userCircle.toIcon(),
                          size: 22, color: _C.white),
                    ),
                  ),
                  if (_xenoUnreadCount > 0)
                    Positioned(
                      right: -6,
                      top: -6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: _C.red,
                          border: Border.all(color: _C.black, width: 2),
                        ),
                        child: Text(
                          '$_xenoUnreadCount',
                          style: const TextStyle(
                              color: _C.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Orbitron'),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBrutalBottomNav() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: BoxDecoration(
        color: _C.white,
        border: Border.all(color: _C.black, width: 4),
        boxShadow: const [
          BoxShadow(color: _C.black, offset: Offset(6, 6)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.zero,
        child: BottomNavigationBar(
          currentIndex: _bottomNavIndex,
          onTap: _onBottomNavTapped,
          backgroundColor: _C.white,
          selectedItemColor: _C.black,
          unselectedItemColor: Colors.black54,
          selectedLabelStyle: const TextStyle(
              fontFamily: 'Orbitron',
              fontWeight: FontWeight.bold,
              fontSize: 10),
          unselectedLabelStyle:
              const TextStyle(fontFamily: 'Orbitron', fontSize: 10),
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.home_rounded, size: 26), label: 'Home'),
            BottomNavigationBarItem(
                icon: Icon(Icons.computer, size: 26), label: 'RAT'),
            BottomNavigationBarItem(
                icon: FaIcon(FontAwesomeIcons.whatsapp, size: 26),
                label: 'WA'),
            BottomNavigationBarItem(
                icon: Icon(Icons.notifications_none_rounded, size: 26),
                label: 'Info'),
            BottomNavigationBarItem(
                icon: Icon(Icons.wifi_off, size: 26), label: 'WiFi'),
          ],
        ),
      ),
    );
  }
  @override
Widget build(BuildContext context) {
  return Scaffold(
    key: _scaffoldKey,
    backgroundColor: _C.bg,
    extendBody: true,
    extendBodyBehindAppBar: true,
    drawer: _buildCustomDrawer(),
    body: Stack(
      children: [
        SafeArea(
          bottom: false,
          child: Column(
            children: [
              const SizedBox(height: 70),
              Expanded(
                child: FadeTransition(
                  opacity: _animation,
                  child: _selectedPage,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: _buildBrutalAppBar(),
          ),
        ),
        
        // ═══════════════════════════════════════════════════════════════
        // TAMBAHKAN WIDGET INI UNTUK FITUR AI AVATAR
        // ═══════════════════════════════════════════════════════════════
        FloatingAiAvatar(
          sessionKey: sessionKey,
          username: username,
        ),
        // ═══════════════════════════════════════════════════════════════

      ],
    ),
    bottomNavigationBar: _buildBrutalBottomNav(),
  );
}
  @override
void dispose() {
  _xenoUnreadTimer?.cancel();
  _storyTimer?.cancel();
  _batteryTimer?.cancel(); // ═══ TAMBAHKAN BARIS INI ═══
  channel.sink.close(status.goingAway);
  _controller.dispose();
  super.dispose();
}
}

// ═══════════════════════════════════════════════════════════════════════════
// INLINE STORY VIEWER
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
      final controller =
          VideoPlayerController.networkUrl(Uri.parse(story['url']));
      try {
        await controller.initialize();
        await controller.setLooping(false);
        await controller.play();
        _duration = controller.value.duration.isNegative ||
                controller.value.duration == Duration.zero
            ? const Duration(seconds: 10)
            : controller.value.duration;
        controller.addListener(() {
          if (!mounted || video != controller) return;
          final pos = controller.value.position;
          if (controller.value.isCompleted) {
            _next();
          } else {
            setState(() => _progress = _duration.inMilliseconds == 0
                ? 0
                : (pos.inMilliseconds / _duration.inMilliseconds)
                    .clamp(0.0, 1.0));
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
        final value = index < i ? 1.0 : index == i ? _progress : 0.0;
        return Expanded(
          child: Container(
            height: 4,
            margin: EdgeInsets.only(left: index == 0 ? 0 : 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.3),
              borderRadius: BorderRadius.zero,
              border: Border.all(color: _C.black, width: 1),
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
        child: Stack(fit: StackFit.expand, children: [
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
            const Center(
                child: CircularProgressIndicator(color: _C.yellow)),
          Positioned(
            top: 48,
            left: 16,
            right: 16,
            child: Column(children: [
              _progressBars(),
              const SizedBox(height: 12),
              Row(children: [
                CircleAvatar(
                  backgroundColor: _C.yellow,
                  child: Text(
                    (story['username'] ?? 'U')
                        .toString()[0]
                        .toUpperCase(),
                    style: const TextStyle(
                        color: _C.black, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  (story['username'] ?? 'User').toString(),
                  style: const TextStyle(
                    color: _C.white,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'ShareTechMono',
                    shadows: [Shadow(color: _C.black, blurRadius: 4)],
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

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
      return const Center(
          child: CircularProgressIndicator(color: _C.yellow));
    }
    return Image.network(
      widget.url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: _C.black,
        child: const Center(
            child: Icon(Icons.broken_image, color: Colors.white54)),
      ),
    );
  }
}