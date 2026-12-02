// dashboard_page.dart — GLASS THEME + XENOGRAM + PRIVATE CHAT + BUG CARDS + APK RAT
// ✅ Font diseragamkan: Orbitron (heading) + ShareTechMono (body/mono)
// ✅ Card APK RAT / PHISING ditambah (role guard)
// ✅ Semua fungsi, WebSocket, timer, video, drawer, bottom nav UTUH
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
import 'package:geolocator/geolocator.dart';

import 'fa_icon_ext.dart';
import 'glass_theme.dart';
import 'urlpanel/constants.dart';
import 'xenogram.dart';
import 'WhatsApp.dart';

import 'developer_page.dart';
import 'moderator_page.dart';
import 'admin_page.dart';
import 'partner_page.dart';
import 'owner_page.dart';
import 'home_page.dart';
import 'wa_launcher_page.dart';
import 'seller_page.dart';
import 'toko_akun_page.dart';
import 'change_password_page.dart';
import 'tools_gateway.dart';
import 'login_page.dart';
import 'bug_sender.dart';
import 'contact_page.dart';
import 'profile_page.dart';
import 'riwayat_page.dart';
import 'info_page.dart';
import 'hoxten_controller.dart';
import 'rat_phising_page.dart';

const String _kDashboardBg = 'assets/images/bg_glass.jpg';

class DashboardPage extends StatefulWidget {
  final String username;
  final String password;
  final String role;
  final String expiredDate;
  final String sessionKey;
  final List<Map<String, dynamic>> listBug;
  final List<Map<String, dynamic>> listDoos;
  final List<dynamic> news;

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
  late List<Map<String, dynamic>> listBug;
  late List<Map<String, dynamic>> listDoos;
  late List<dynamic> newsList;

  String androidId = "unknown";
  File? _profileImage;

  VideoPlayerController? _headerVideoController;

  int _bottomNavIndex = 0;
  Widget _selectedPage = const Placeholder();

  int onlineUsers = 0;
  int activeConnections = 0;

  int _xenoUnreadCount = 0;
  Timer? _xenoUnreadTimer;

  String _weatherTemp = '--';
  String _weatherCity = 'Memuat...';
  String _weatherDesc = '';
  String _weatherHumidity = '--';
  String _weatherWind = '--';
  bool _weatherLoading = true;
  IconData _weatherIcon = Icons.wb_sunny_rounded;

  bool _roleIn(List<String> roles) => roles.contains(role.toLowerCase());

  bool get canViewSeller    => _roleIn(['reseller']);
  bool get canViewOwner     => _roleIn(['owner', 'highowner', 'dev']);
  bool get canViewPartner   => _roleIn(['partner', 'moderator', 'owner', 'highowner', 'dev']);
  bool get canViewModerator => _roleIn(['moderator', 'owner', 'highowner', 'dev']);
  bool get canViewAdmin     => _roleIn(['owner', 'highowner', 'dev']);
  bool get canViewDeveloper => _roleIn(['dev']);
  bool get canViewHighOwner => _roleIn(['highowner', 'dev']);

  @override
  void initState() {
    super.initState();
    sessionKey  = widget.sessionKey;
    username    = widget.username;
    password    = widget.password;
    role        = widget.role;
    expiredDate = widget.expiredDate;
    listBug     = widget.listBug;
    listDoos    = widget.listDoos;
    newsList    = widget.news;

    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart);
    _controller.forward();

    _selectedPage = _buildNewsPage();
    _initAndroidIdAndConnect();
    _loadProfileImage();
    _initHeaderVideo();
    _fetchWeather();

    _loadXenoUnread();
    _xenoUnreadTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _loadXenoUnread(),
    );
  }

  Future<void> _loadProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    final imagePath = prefs.getString('profile_image_$username');
    if (imagePath != null && imagePath.isNotEmpty) {
      setState(() => _profileImage = File(imagePath));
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

  void _initHeaderVideo() {
    try {
      _headerVideoController =
          VideoPlayerController.asset('assets/videos/landing.mp4')
            ..initialize().then((_) {
              setState(() {});
              _headerVideoController?.setLooping(true);
              _headerVideoController?.setVolume(0.0);
              _headerVideoController?.play();
            }).catchError((e) {
              debugPrint("Header Video error: $e");
            });
    } catch (e) {
      debugPrint("Header Video init catch: $e");
    }
  }

  Future<void> _initAndroidIdAndConnect() async {
    final deviceInfo = await DeviceInfoPlugin().androidInfo;
    androidId = deviceInfo.id;
    _connectToWebSocket();
  }

  void _connectToWebSocket() {
    try {
      channel = WebSocketChannel.connect(
          Uri.parse('wss://ws-dark.darkverse.my.id'));
      channel.sink.add(jsonEncode({"type": "stats"}));
      channel.stream.listen((event) {
        final data = jsonDecode(event);
        if (data['type'] == 'stats') {
          setState(() {
            onlineUsers = data['onlineUsers'] ?? 0;
            activeConnections = data['activeConnections'] ?? 0;
          });
        }
      }, onError: (e) => debugPrint("WS error: $e"));
    } catch (e) {
      debugPrint("WS Connect error: $e");
    }
  }

  Future<void> _fetchWeather() async {
    if (!mounted) return;
    setState(() => _weatherLoading = true);

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _weatherTemp = '--';
            _weatherCity = 'GPS Mati';
            _weatherDesc = 'Aktifkan lokasi';
            _weatherLoading = false;
          });
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            setState(() {
              _weatherTemp = '--';
              _weatherCity = 'Izin Ditolak';
              _weatherDesc = 'Izinkan lokasi';
              _weatherLoading = false;
            });
          }
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _weatherTemp = '--';
            _weatherCity = 'Izin Diblokir';
            _weatherDesc = 'Buka Settings';
            _weatherLoading = false;
          });
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      ).timeout(const Duration(seconds: 15));

      final response = await http.get(
        Uri.parse(
            'https://wttr.in/${position.latitude},${position.longitude}?format=j1'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final current = data['current_condition'][0];
        final nearest = data['nearest_area'][0];
        final cityName = nearest['areaName'][0]['value'] ?? 'Lokasimu';
        final tempC = current['temp_C'] ?? '--';
        final humidity = current['humidity'] ?? '--';
        final windKmph = current['windspeedKmph'] ?? '--';
        final windDir = current['winddirDegree'] ?? '--';
        final desc = current['weatherDesc'][0]['value'] ?? '';
        final weatherCode =
            int.tryParse(current['weatherCode'].toString()) ?? 113;

        IconData icon;
        if (weatherCode == 113) {
          icon = Icons.wb_sunny_rounded;
        } else if (weatherCode <= 119) {
          icon = Icons.wb_cloudy_rounded;
        } else if (weatherCode <= 176) {
          icon = Icons.cloud_rounded;
        } else if (weatherCode <= 263) {
          icon = Icons.grain_rounded;
        } else if (weatherCode <= 389) {
          icon = Icons.thunderstorm_rounded;
        } else {
          icon = Icons.ac_unit_rounded;
        }

        if (mounted) {
          setState(() {
            _weatherTemp = '$tempC°C';
            _weatherCity = cityName.toUpperCase();
            _weatherDesc = desc;
            _weatherHumidity = '$humidity%';
            _weatherWind = '$windKmph m/s $windDir°';
            _weatherIcon = icon;
            _weatherLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _weatherTemp = '--';
            _weatherCity = 'Gagal';
            _weatherDesc = 'Cek koneksi';
            _weatherLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _weatherTemp = '--';
          _weatherCity = 'Gagal memuat';
          _weatherDesc = 'Cek koneksi';
          _weatherLoading = false;
        });
      }
    }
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
          _selectedPage = _buildNewsPage();
          break;
        case 1:
          _selectedPage = HoxtenRatPage(onBack: () => _onBottomNavTapped(0));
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
          _selectedPage = ToolsPage(
              sessionKey: sessionKey, userRole: role, listDoos: listDoos);
          break;
      }
    });
  }

  void _onSidebarTabSelected(int index) {
    setState(() {
      if (index == 1) _selectedPage = SellerPage(keyToken: sessionKey);
      else if (index == 2) _selectedPage = AdminPage(sessionKey: sessionKey, username: username);
      else if (index == 3) _selectedPage = OwnerPage(sessionKey: sessionKey, username: username);
      else if (index == 4) _selectedPage = PartnerPage(sessionKey: sessionKey, username: username);
      else if (index == 5) _selectedPage = ModeratorPage(sessionKey: sessionKey, username: username);
      else if (index == 6) _selectedPage = DeveloperPage(sessionKey: sessionKey, username: username);
    });
    Navigator.pop(context);
  }

  // ═════════════════════════════════════════════════════════════════════════
  // ROLE GUARD UNTUK APK RAT
  // ═════════════════════════════════════════════════════════════════════════
  void _openRatPhising() {
    if (!canAccessRat(role)) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: GlassPalette.bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
                color: GlassPalette.red.withOpacity(0.6), width: 1.5),
          ),
          title: const Text(
            'AKSES DITOLAK',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              fontFamily: 'Orbitron',
            ),
          ),
          content: const Text(
            'Fitur APK RAT / PHISING hanya tersedia untuk role:\n'
            'VIP, Reseller, Partner, Moderator, Owner, HighOwner, Dev.\n\n'
            'Hubungi admin untuk upgrade role.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              height: 1.5,
              fontFamily: 'ShareTechMono',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'TUTUP',
                style: TextStyle(
                  color: GlassPalette.red,
                  fontSize: 11,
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
        ),
      ),
    );
  }

  Widget _buildNewsPage() {
    return GlassBg(
      bgAsset: _kDashboardBg,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 130, top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildGlassHeaderCard(),

            const SizedBox(height: 16),

            // XENOGRAM + PRIVATE CHAT
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(child: _buildXenogramEntryCard()),
                  const SizedBox(width: 14),
                  Expanded(child: _buildPrivateChatEntryCard()),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // MANAGE SENDER + RAT CONTROL
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _glassFeatureCard(
                      title: "Manage Sender",
                      subtitle: "Kelola Sender",
                      badgeText: "SENDER",
                      icon: Icons.sensors,
                      accent: GlassPalette.red,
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
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _glassFeatureCard(
                      title: "RAT Control",
                      subtitle: "Remote Access",
                      badgeText: "CONTROL",
                      icon: Icons.dns_rounded,
                      accent: GlassPalette.purple,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => HoxtenRatPage(
                              onBack: () => Navigator.pop(context),
                            )),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // BUG NUMBER + BUG GROUP
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _glassFeatureCard(
                      title: "Bug Number",
                      subtitle: "Kirim bug ke nomor",
                      badgeText: "NUMBER",
                      icon: Icons.phone_android_rounded,
                      accent: GlassPalette.orange,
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
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _glassFeatureCard(
                      title: "Bug Group",
                      subtitle: "Raid grup WA",
                      badgeText: "GROUP",
                      icon: Icons.groups_rounded,
                      accent: GlassPalette.red,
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
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ═══ APK RAT / PHISING — FULL WIDTH CARD ═══
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GestureDetector(
                onTap: _openRatPhising,
                child: GlassCard(
                  padding: const EdgeInsets.all(18),
                  borderWidth: 1.5,
                  radius: 20,
                  bgColor: GlassPalette.purple.withOpacity(0.12),
                  borderColor: GlassPalette.purple.withOpacity(0.55),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: GlassPalette.purple.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: GlassPalette.purple.withOpacity(0.6),
                              width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: GlassPalette.purple.withOpacity(0.4),
                              blurRadius: 14,
                            ),
                          ],
                        ),
                        child: const Icon(Icons.android_rounded,
                            color: GlassPalette.white, size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'APK RAT / PHISING',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Orbitron',
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Download APK + video tutorial',
                              style: TextStyle(
                                color: GlassPalette.textSub,
                                fontSize: 10,
                                fontFamily: 'ShareTechMono',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: GlassPalette.purple.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                              color: GlassPalette.purple.withOpacity(0.7),
                              width: 1.2),
                        ),
                        child: const Text(
                          'PREMIUM',
                          style: TextStyle(
                            color: GlassPalette.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Orbitron',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 18),

            // LATEST NEWS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.fiber_new_rounded,
                          color: GlassPalette.blue, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Latest News',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Orbitron',
                        ),
                      ),
                    ],
                  ),
                  GlassBadge(
                    text: '${newsList.length} item',
                    bgColor: GlassPalette.blue,
                    textColor: GlassPalette.white,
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
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: GlassCard(
                        padding: EdgeInsets.zero,
                        borderWidth: 1.5,
                        radius: 22,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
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
                                      Colors.black.withOpacity(0.85),
                                      Colors.transparent,
                                    ],
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 12,
                                left: 12,
                                child: GlassBadge(
                                  text: 'NEWS',
                                  bgColor: GlassPalette.blue,
                                  textColor: GlassPalette.white,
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
                                    Text(
                                      item['title'] ?? '',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'Orbitron',
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item['desc'] ?? '',
                                      style: TextStyle(
                                        color: GlassPalette.textSub,
                                        fontSize: 11,
                                        fontFamily: 'ShareTechMono',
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

            const SizedBox(height: 22),

            // JOIN CHANNEL
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GestureDetector(
                onTap: () => _openUrl('https://t.me/TESTIALLTEAMNEW'),
                child: GlassCard(
                  borderWidth: 1.5,
                  radius: 18,
                  bgColor: GlassPalette.blue.withOpacity(0.15),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(FontAwesomeIcons.telegram.toIcon(),
                          color: GlassPalette.blue, size: 22),
                      const SizedBox(width: 12),
                      const Flexible(
                        child: Text(
                          "JOIN CHANNEL SYAHID",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                            fontFamily: 'Orbitron',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded,
                          color: GlassPalette.blue, size: 18),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 18),

            // INFO & PENGUMUMAN
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GestureDetector(
                onTap: _showInfoDialog,
                child: GlassCard(
                  borderWidth: 1.5,
                  radius: 18,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: GlassPalette.blue.withOpacity(0.25),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: GlassPalette.blue.withOpacity(0.6),
                            width: 1.2,
                          ),
                        ),
                        child: const Icon(Icons.info_outline,
                            color: GlassPalette.white, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Info & Pengumuman",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Orbitron',
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              "Klik untuk melihat update terbaru",
                              style: TextStyle(
                                color: GlassPalette.textDim,
                                fontSize: 10,
                                fontFamily: 'ShareTechMono',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios,
                          color: GlassPalette.textDim, size: 14),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // CUACA DETAIL
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildGlassWeatherCard(),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildXenogramEntryCard() {
    return GestureDetector(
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
        ).then((_) => _loadXenoUnread());
      },
      child: GlassCard(
        borderWidth: 1.5,
        radius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        bgColor: GlassPalette.blue.withOpacity(0.12),
        borderColor: GlassPalette.blue.withOpacity(0.55),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [GlassPalette.blue, GlassPalette.purple],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: GlassPalette.blue.withOpacity(0.4),
                        blurRadius: 14,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.auto_stories_rounded,
                    color: GlassPalette.white,
                    size: 22,
                  ),
                ),
                if (_xenoUnreadCount > 0)
                  _XenoUnreadBadge(count: _xenoUnreadCount),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'SYAHIDGRAM',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                fontFamily: 'Orbitron',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Story foto & video',
              style: TextStyle(
                color: GlassPalette.textSub,
                fontSize: 10,
                fontFamily: 'ShareTechMono',
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrivateChatEntryCard() {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => WhatsAppPage(
              username: username,
              role: role,
              sessionKey: sessionKey,
            ),
          ),
        ).then((_) => _loadXenoUnread());
      },
      child: GlassCard(
        borderWidth: 1.5,
        radius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        bgColor: GlassPalette.green.withOpacity(0.12),
        borderColor: GlassPalette.green.withOpacity(0.55),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [GlassPalette.green, GlassPalette.teal],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: GlassPalette.green.withOpacity(0.4),
                        blurRadius: 14,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.chat_bubble_rounded,
                    color: GlassPalette.white,
                    size: 22,
                  ),
                ),
                if (_xenoUnreadCount > 0)
                  _XenoUnreadBadge(count: _xenoUnreadCount),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'PRIVATE CHAT',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                fontFamily: 'Orbitron',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Chat & call 1-on-1',
              style: TextStyle(
                color: GlassPalette.textSub,
                fontSize: 10,
                fontFamily: 'ShareTechMono',
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassHeaderCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassCard(
        padding: EdgeInsets.zero,
        borderWidth: 1.5,
        radius: 24,
        child: SizedBox(
          height: 250,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_headerVideoController != null &&
                    _headerVideoController!.value.isInitialized)
                  FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: _headerVideoController!.value.size.width,
                      height: _headerVideoController!.value.size.height,
                      child: VideoPlayer(_headerVideoController!),
                    ),
                  )
                else
                  Container(color: GlassPalette.surfaceAlt),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.55),
                        Colors.black.withOpacity(0.85),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 45,
                            height: 45,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF8E9EAB), Color(0xFFECEFF1)],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: GlassPalette.white.withOpacity(0.3),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: _profileImage != null
                                ? ClipOval(
                                    child: Image.file(_profileImage!,
                                        fit: BoxFit.cover))
                                : const Icon(Icons.person_rounded,
                                    color: Colors.black87, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Welcome Back.",
                                  style: TextStyle(
                                    color: GlassPalette.textSub,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    fontFamily: 'ShareTechMono',
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  username.toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    fontFamily: 'Orbitron',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(
                                      role.toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'Orbitron',
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      width: 4,
                                      height: 4,
                                      decoration: const BoxDecoration(
                                        color: GlassPalette.textSub,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Text(
                                      "ONLINE",
                                      style: TextStyle(
                                        color: GlassPalette.green,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'Orbitron',
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: GlassPalette.blue.withOpacity(0.25),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: GlassPalette.blue.withOpacity(0.7),
                                width: 1.2,
                              ),
                            ),
                            child: const Text(
                              "SESSION AKTIF",
                              style: TextStyle(
                                color: GlassPalette.blue,
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Orbitron',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          _glassStatItem(
                            icon: Icons.group,
                            label: "Online Users",
                            value: "$onlineUsers / 1500",
                            color: GlassPalette.cyan,
                          ),
                          const SizedBox(width: 10),
                          _glassStatItem(
                            icon: Icons.cable,
                            label: "Connections",
                            value: "$activeConnections",
                            color: GlassPalette.orange,
                          ),
                        ],
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          _glassInfoBar(
                            icon: Icons.bug_report,
                            label: "BUG",
                            value: "${listBug.length}",
                            color: GlassPalette.red,
                          ),
                          const SizedBox(width: 8),
                          _glassInfoBar(
                            icon: Icons.flash_on,
                            label: "DDOS",
                            value: "4",
                            color: GlassPalette.orange,
                          ),
                          const SizedBox(width: 8),
                          _glassInfoBar(
                            icon: Icons.timer,
                            label: "EXP",
                            value: expiredDate,
                            color: GlassPalette.green,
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

  Widget _glassStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.4), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 13),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Orbitron',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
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

  Widget _glassInfoBar({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.35), width: 1),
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
                      fontSize: 7,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Orbitron',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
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

  Widget _glassFeatureCard({
    required String title,
    required String subtitle,
    required String badgeText,
    required IconData icon,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        borderWidth: 1.5,
        radius: 20,
        bgColor: accent.withOpacity(0.12),
        borderColor: accent.withOpacity(0.55),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: accent.withOpacity(0.6), width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withOpacity(0.4),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: Icon(icon, color: GlassPalette.white, size: 22),
                ),
                GlassBadge(
                  text: badgeText,
                  bgColor: accent,
                  textColor: GlassPalette.white,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                fontFamily: 'Orbitron',
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: GlassPalette.textSub,
                fontSize: 10,
                fontFamily: 'ShareTechMono',
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassWeatherCard() {
    if (_weatherLoading) {
      return GlassCard(
        borderWidth: 1.5,
        radius: 20,
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: GlassPalette.white,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Mendeteksi lokasi...',
              style: TextStyle(
                color: GlassPalette.textDim,
                fontSize: 12,
                fontFamily: 'ShareTechMono',
              ),
            ),
          ],
        ),
      );
    }

    return GlassCard(
      borderWidth: 1.5,
      radius: 20,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            height: 100,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 100,
                  height: 100,
                  child: CircularProgressIndicator(
                    strokeWidth: 4,
                    value: 0.7,
                    backgroundColor: Colors.white.withOpacity(0.08),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        GlassPalette.cyan),
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _weatherTemp.replaceAll('°C', ''),
                      style: const TextStyle(
                        color: GlassPalette.cyan,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Orbitron',
                      ),
                    ),
                    const Text(
                      "°C",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'ShareTechMono',
                      ),
                    ),
                  ],
                ),
                Positioned(
                  bottom: 4,
                  right: 4,
                  child: Icon(_weatherIcon,
                      color: GlassPalette.white, size: 18),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on_rounded,
                        color: GlassPalette.textSub, size: 14),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        _weatherCity,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                          fontFamily: 'Orbitron',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                Text(
                  _weatherDesc,
                  style: TextStyle(
                    color: GlassPalette.cyan.withOpacity(0.85),
                    fontSize: 10,
                    fontFamily: 'ShareTechMono',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.air,
                                  color: GlassPalette.textDim, size: 12),
                              SizedBox(width: 4),
                              Text(
                                "WIND",
                                style: TextStyle(
                                  color: GlassPalette.textDim,
                                  fontSize: 7,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Orbitron',
                                ),
                              ),
                            ],
                          ),
                          Text(
                            _weatherWind,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'ShareTechMono',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.opacity,
                                  color: GlassPalette.textDim, size: 12),
                              SizedBox(width: 4),
                              Text(
                                "HUMIDITY",
                                style: TextStyle(
                                  color: GlassPalette.textDim,
                                  fontSize: 7,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Orbitron',
                                ),
                              ),
                            ],
                          ),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (double.tryParse(
                                          _weatherHumidity.replaceAll('%', '')) ??
                                      0.0) /
                                  100,
                              backgroundColor: Colors.white10,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                  GlassPalette.blue),
                              minHeight: 4,
                            ),
                          ),
                          Text(
                            _weatherHumidity,
                            style: const TextStyle(
                              color: GlassPalette.blue,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'ShareTechMono',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showInfoDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: GlassPalette.bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: GlassPalette.borderLit, width: 1.2),
        ),
        title: const Row(children: [
          Icon(Icons.info_outline, color: GlassPalette.white),
          SizedBox(width: 8),
          Text(
            "Info Update",
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              fontFamily: 'Orbitron',
            ),
          ),
        ]),
        content: const Text(
          "🚀 Update Versi Terbaru 🚀\n\n"
          "• Role baru: VIP, HighOwner, Dev\n"
          "• Bug Group pakai link\n"
          "• Sender Global untuk VIP+\n"
          "• Optimalisasi performa\n\n"
          "Terima kasih sudah menggunakan SYAHID!",
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            height: 1.5,
            fontFamily: 'ShareTechMono',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              "Tutup",
              style: TextStyle(
                color: GlassPalette.blue,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                fontFamily: 'Orbitron',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roleBadge(String text) {
    final lowerRole = text.toLowerCase();
    Color badgeColor;
    if (lowerRole == 'dev') {
      badgeColor = const Color(0xFFEC4899);
    } else if (lowerRole == 'highowner') {
      badgeColor = GlassPalette.purple;
    } else if (lowerRole == 'owner') {
      badgeColor = GlassPalette.amber;
    } else if (lowerRole == 'moderator') {
      badgeColor = GlassPalette.cyan;
    } else if (lowerRole == 'partner') {
      badgeColor = GlassPalette.blue;
    } else if (lowerRole == 'reseller') {
      badgeColor = GlassPalette.green;
    } else if (lowerRole == 'vip') {
      badgeColor = GlassPalette.amber;
    } else {
      badgeColor = GlassPalette.textSub;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: badgeColor.withOpacity(0.6), width: 1.2),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: badgeColor,
          fontSize: 8,
          fontWeight: FontWeight.bold,
          fontFamily: 'Orbitron',
        ),
      ),
    );
  }

  Widget _buildCustomDrawer() {
    return Drawer(
      backgroundColor: Colors.transparent,
      child: ClipRRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 25, sigmaY: 25),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              border: Border(
                right: BorderSide(
                  color: GlassPalette.borderLit,
                  width: 1.2,
                ),
              ),
            ),
            child: SafeArea(
              child: Column(children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: GlassPalette.border,
                        width: 1.2,
                      ),
                    ),
                  ),
                  child: Row(children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: GlassPalette.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: GlassPalette.blue.withOpacity(0.3),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: _profileImage != null
                            ? Image.file(_profileImage!, fit: BoxFit.cover)
                            : const Icon(Icons.person_rounded,
                                color: GlassPalette.white, size: 30),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            username,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Orbitron',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          _roleBadge(role.toUpperCase()),
                        ],
                      ),
                    ),
                  ]),
                ),
                Expanded(
                  child: ListView(children: [
                    if (canViewSeller)
                      _drawerItem(Icons.storefront_rounded, "Seller Page",
                          () => _onSidebarTabSelected(1)),
                    if (canViewAdmin)
                      _drawerItem(Icons.admin_panel_settings_rounded,
                          "Admin Page", () => _onSidebarTabSelected(2)),
                    if (canViewOwner)
                      _drawerItem(Icons.workspace_premium_rounded,
                          "Owner Page", () => _onSidebarTabSelected(3)),
                    if (canViewPartner)
                      _drawerItem(Icons.handshake_rounded, "Partner Page",
                          () => _onSidebarTabSelected(4)),
                    if (canViewModerator)
                      _drawerItem(Icons.shield_rounded, "Moderator Page",
                          () => _onSidebarTabSelected(5)),
                    if (canViewDeveloper)
                      _drawerItem(Icons.code_rounded, "Developer Page",
                          () => _onSidebarTabSelected(6)),
                    _drawerItem(Icons.shopping_cart_outlined, "Toko Akun", () {
                      Navigator.pop(context);
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  TokoAkunPage(sessionKey: sessionKey)));
                    }),
                    _drawerItem(Icons.history_rounded, "Riwayat Aktivitas", () {
                      Navigator.pop(context);
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => RiwayatPage(
                                  sessionKey: sessionKey, role: role)));
                    }),
                    _drawerItem(Icons.lock_outline_rounded, "Ganti Password",
                        () {
                      Navigator.pop(context);
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => ChangePasswordPage(
                                  username: username,
                                  sessionKey: sessionKey)));
                    }),
                    const SizedBox(height: 10),
                    Divider(
                        color: GlassPalette.border, thickness: 1, height: 1),
                    const SizedBox(height: 10),
                    _drawerItem(Icons.logout_rounded, "Log Out", () async {
                      Navigator.pop(context);
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.clear();
                      if (!mounted) return;
                      Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                              builder: (_) => const LoginPage()),
                          (route) => false);
                    }, isDanger: true),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _drawerItem(IconData icon, String label, VoidCallback onTap,
      {bool isDanger = false}) {
    final Color iconColor =
        isDanger ? GlassPalette.red : GlassPalette.blue;
    final Color textColor =
        isDanger ? GlassPalette.red : GlassPalette.white;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDanger
              ? GlassPalette.red.withOpacity(0.3)
              : GlassPalette.border,
          width: 1,
        ),
      ),
      child: ListTile(
        leading: Icon(icon, color: iconColor, size: 20),
        title: Text(
          label,
          style: TextStyle(
            color: textColor,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            fontFamily: 'ShareTechMono',
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios,
            color: GlassPalette.textDim, size: 12),
        dense: true,
        onTap: onTap,
      ),
    );
  }

  Widget _buildGlassAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.transparent,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => _scaffoldKey.currentState?.openDrawer(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: GlassPalette.borderLit, width: 1.2),
              ),
              child: const Icon(Icons.menu_rounded,
                  color: GlassPalette.white, size: 20),
            ),
          ),
          Expanded(
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withOpacity(0.8),
                      Colors.black.withOpacity(0.5),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(50),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.15), width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.4),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _weatherLoading
                              ? Icons.hourglass_empty_rounded
                              : _weatherIcon,
                          color: GlassPalette.cyan,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _weatherLoading ? '...' : _weatherTemp,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Orbitron',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 1,
                      height: 14,
                      color: Colors.white.withOpacity(0.25),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      "SYAHID",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        fontFamily: 'Orbitron',
                        shadows: [
                          Shadow(
                              color: Colors.black54,
                              blurRadius: 4,
                              offset: Offset(0, 2)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.1),
                  border: Border.all(
                      color: GlassPalette.borderLit, width: 1.2),
                ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.headset_mic_outlined,
                      color: GlassPalette.white, size: 20),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ContactPage()),
                  ),
                ),
              ),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.1),
                      border: Border.all(
                          color: GlassPalette.borderLit, width: 1.2),
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: Icon(FontAwesomeIcons.userCircle.toIcon(),
                          size: 22, color: GlassPalette.white),
                      onPressed: () => Navigator.push(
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
                  ),
                  if (_xenoUnreadCount > 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: _XenoUnreadBadge(count: _xenoUnreadCount),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGlassBottomNav() {
    return GlassLiquidNav(
      currentIndex: _bottomNavIndex,
      onTap: _onBottomNavTapped,
      items: [
        const GlassLiquidNavItem(icon: Icons.home_rounded, label: 'Home'),
        const GlassLiquidNavItem(
            icon: Icons.computer, label: 'RAT', isCentral: true),
        GlassLiquidNavItem(
            icon: FontAwesomeIcons.whatsapp.toIcon(), label: 'WA'),
        const GlassLiquidNavItem(
            icon: Icons.notifications_none_rounded, label: 'Info'),
        const GlassLiquidNavItem(
            icon: Icons.build_circle_outlined, label: 'Tools'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: GlassPalette.bg,
      extendBody: true,
      extendBodyBehindAppBar: true,
      drawer: _buildCustomDrawer(),
      body: Stack(
        children: [
          Container(
              width: double.infinity,
              height: double.infinity,
              color: GlassPalette.bg),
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
              child: _buildGlassAppBar(),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildGlassBottomNav(),
    );
  }

  @override
  void dispose() {
    _xenoUnreadTimer?.cancel();
    channel.sink.close(status.goingAway);
    _controller.dispose();
    _headerVideoController?.dispose();
    super.dispose();
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// XENOGRAM UNREAD BADGE
// ═══════════════════════════════════════════════════════════════════════════
class _XenoUnreadBadge extends StatelessWidget {
  final int count;
  const _XenoUnreadBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    final label = count > 99 ? '99+' : '$count';
    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: GlassPalette.red,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: GlassPalette.bg, width: 2),
        boxShadow: [
          BoxShadow(
            color: GlassPalette.red.withOpacity(0.5),
            blurRadius: 8,
          ),
        ],
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 8,
          fontWeight: FontWeight.w900,
          fontFamily: 'Orbitron',
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// NewsMedia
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
      return const Center(
        child: CircularProgressIndicator(color: GlassPalette.white),
      );
    }
    return Image.network(
      widget.url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: GlassPalette.surfaceAlt,
        child: const Center(
          child: Icon(Icons.broken_image, color: GlassPalette.textDim),
        ),
      ),
    );
  }
}