import 'dart:ui' as ui;
import 'dart:math' as math;
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'fa_icon_ext.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';

import 'developer_page.dart';
import 'moderator_page.dart';
import 'tk_page.dart';
import 'nik_check.dart';
import 'admin_page.dart';
import 'partner_page.dart';
import 'owner_page.dart';
import 'home_page.dart';
import 'seller_page.dart';
import 'change_password_page.dart';
import 'tools_gateway.dart';
import 'login_page.dart';
import 'bug_sender.dart';
import 'contact_page.dart';
import 'profile_page.dart';
import 'riwayat_page.dart';
import 'info_page.dart';
import 'anime_home.dart';
import 'spotify_page.dart';
import 'ai_page.dart';
import 'comic_page.dart';
import 'al_quran.dart';
import 'sholat_tools_page.dart';
import 'hijri_doa_page.dart';
import 'tiktok_booster.dart';
import 'admin_control.dart';
import 'hoxten_controller.dart';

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

  VideoPlayerController? _menuVideoController;

  int _bottomNavIndex = 0;
  Widget _selectedPage = const Placeholder();

  int onlineUsers = 0;
  int activeConnections = 0;

  // ===== WEATHER =====
  String _weatherTemp = '--';
  String _weatherCity = 'Memuat...';
  String _weatherDesc = '';
  String _weatherHumidity = '--';
  String _weatherWind = '--';
  bool _weatherLoading = true;
  IconData _weatherIcon = Icons.wb_sunny_rounded;

  // ===== COLOR PALETTE (INDICTIVE CORE - RED THEME) =====
  final Color primary = const Color(0xFFFF3B3B);
  final Color primaryDark = const Color(0xFF8B1A1A);
  final Color accentOrange = const Color(0xFFF97316);

  final Color bgMain = const Color(0xFF050505);
  final Color bgCard = const Color(0xE0141417); // 88% opacity
  final Color bgCardHover = const Color(0xFF1F1F23);
  final Color borderColor = const Color(0xFF27272A);
  final Color borderActive = const Color(0xFF3F3F46);

  final Color textWhite = Colors.white;
  final Color textMuted = const Color(0xFFA1A1AA);
  final Color textFaint = const Color(0xFF71717A);

  final Color redStatus = const Color(0xFFFF1744);

  @override
  void initState() {
    super.initState();
    sessionKey = widget.sessionKey;
    username = widget.username;
    password = widget.password;
    role = widget.role;
    expiredDate = widget.expiredDate;
    listBug = widget.listBug;
    listDoos = widget.listDoos;
    newsList = widget.news;

    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _animation =
        CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart);
    _controller.forward();

    _selectedPage = _buildNewsPage();
    _initAndroidIdAndConnect();
    _loadProfileImage();
    _fetchWeather();
  }

  Future<void> _loadProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    final imagePath = prefs.getString('profile_image_$username');
    if (imagePath != null && imagePath.isNotEmpty) {
      setState(() => _profileImage = File(imagePath));
    }
  }

  Future<void> _initAndroidIdAndConnect() async {
    final deviceInfo = await DeviceInfoPlugin().androidInfo;
    androidId = deviceInfo.id;
    _connectToWebSocket();
  }

  void _connectToWebSocket() {
    try {
      channel =
          WebSocketChannel.connect(Uri.parse('wss://ws-dark.darkverse.my.id'));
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
        if (mounted)
          setState(() {
            _weatherTemp = '--';
            _weatherCity = 'GPS Mati';
            _weatherDesc = 'Aktifkan lokasi';
            _weatherLoading = false;
          });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted)
            setState(() {
              _weatherTemp = '--';
              _weatherCity = 'Izin Ditolak';
              _weatherDesc = 'Izinkan lokasi';
              _weatherLoading = false;
            });
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        if (mounted)
          setState(() {
            _weatherTemp = '--';
            _weatherCity = 'Izin Diblokir';
            _weatherDesc = 'Buka Settings';
            _weatherLoading = false;
          });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      ).timeout(const Duration(seconds: 15));

      final lat = position.latitude;
      final lon = position.longitude;

      final response = await http.get(
        Uri.parse('https://wttr.in/$lat,$lon?format=j1'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final current = data['current_condition'][0];
        final nearest = data['nearest_area'][0];
        final cityName = nearest['areaName'][0]['value'] ?? 'Lokasimu';
        final tempC = current['temp_C'] ?? '--';
        final humidity = current['humidity'] ?? '--';
        final windKmph = current['windspeedKmph'] ?? '--';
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
            _weatherWind = '$windKmph m/s';
            _weatherIcon = icon;
            _weatherLoading = false;
          });
        }
      } else {
        throw Exception('HTTP ${response.statusCode}');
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
          _selectedPage =
              HoxtenRatPage(onBack: () => _onBottomNavTapped(0));
          break;
        case 2:
          _selectedPage = HomePage(
            username: username,
            password: password,
            listBug: listBug,
            role: role,
            expiredDate: expiredDate,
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
      if (index == 1)
        _selectedPage = SellerPage(keyToken: sessionKey);
      else if (index == 3)
        _selectedPage = AdminPage(sessionKey: sessionKey, username: username);
      else if (index == 4)
        _selectedPage = OwnerPage(sessionKey: sessionKey, username: username);
      else if (index == 5)
        _selectedPage =
            PartnerPage(sessionKey: sessionKey, username: username);
      else if (index == 6)
        _selectedPage = TkPage(sessionKey: sessionKey, username: username);
      else if (index == 7)
        _selectedPage =
            ModeratorPage(sessionKey: sessionKey, username: username);
      else if (index == 8)
        _selectedPage =
            DeveloperPage(sessionKey: sessionKey, username: username);
    });
    Navigator.pop(context);
  }

  // ===== DIAMOND PATTERN PAINTER (Netherite Style) =====
  void _paintDiamondPattern(Canvas canvas, Size size) {
    final double cell = 300;
    for (double x = -cell; x < size.width + cell; x += cell) {
      for (double y = -cell; y < size.height + cell; y += cell) {
        // Outer diamond
        final outer = Path()
          ..moveTo(x + cell / 2, y)
          ..lineTo(x + cell, y + cell / 2)
          ..lineTo(x + cell / 2, y + cell)
          ..lineTo(x, y + cell / 2)
          ..close();
        canvas.drawPath(
            outer,
            Paint()
              ..color = const Color(0x80FF1744)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2);

        // Inner diamond
        final inner = Path()
          ..moveTo(x + cell / 2, y + 60)
          ..lineTo(x + 240, y + 150)
          ..lineTo(x + cell / 2, y + 240)
          ..lineTo(x + 60, y + 150)
          ..close();
        canvas.drawPath(
            inner,
            Paint()
              ..color = const Color(0xB38B0000)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2);

        // Cross lines
        canvas.drawLine(Offset(x + cell / 2, y + 60),
            Offset(x + cell / 2, y + 240), Paint()..color = const Color(0x66FF5252)..strokeWidth = 1.2);
        canvas.drawLine(Offset(x + 60, y + 150),
            Offset(x + 240, y + 150), Paint()..color = const Color(0x66FF5252)..strokeWidth = 1.2);
      }
    }
  }

  Widget _buildNewsPage() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),

          // ===== DASHBOARD 2 COLUMNS =====
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // COL LEFT
                Expanded(
                  child: Column(
                    children: [
                      // Status Server Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: bgCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: borderColor),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withOpacity(0.4),
                                blurRadius: 25,
                                offset: const Offset(0, 10)),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "STATUS SERVER",
                              style: TextStyle(
                                color: Color(0xFF71717A),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 10),
                            GridView.count(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisCount: 2,
                              mainAxisSpacing: 8,
                              crossAxisSpacing: 8,
                              childAspectRatio: 1.6,
                              children: [
                                _statBox(
                                  icon: Icons.group,
                                  value: "$onlineUsers/1500",
                                  label: "Users",
                                  color: primary,
                                ),
                                _statBox(
                                  icon: Icons.power,
                                  value: "$activeConnections",
                                  label: "Active",
                                  color: primary,
                                ),
                                _statBox(
                                  icon: Icons.bug_report,
                                  value: "${listBug.length}",
                                  label: "Bug",
                                  color: const Color(0xFFFF5252),
                                  bgOpacity: 0.05,
                                ),
                                _statBox(
                                  icon: Icons.flash_on,
                                  value: "4",
                                  label: "DDoS",
                                  color: const Color(0xFFFFAB40),
                                  bgOpacity: 0.05,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Benefit Wrapper (Information)
                      GestureDetector(
                        onTap: _showInfoDialog,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                primary.withOpacity(0.15),
                                bgCard,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              stops: const [0.0, 0.6],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                                color: primary.withOpacity(0.3)),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withOpacity(0.4),
                                  blurRadius: 25,
                                  offset: const Offset(0, 10)),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "INFORMATION",
                                style: TextStyle(
                                  color: Color(0xFF71717A),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: primary.withOpacity(0.15),
                                      border: Border.all(
                                          color: primary.withOpacity(0.3)),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(Icons.notifications_none,
                                        color: primary, size: 14),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Info Penggunaan",
                                          style: TextStyle(
                                              color: textFaint,
                                              fontSize: 9),
                                        ),
                                        Text(
                                          "Mulai Baca",
                                          style: TextStyle(
                                            color: textWhite,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            fontFamily: 'Orbitron',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(Icons.chevron_right,
                                      color: primary, size: 14),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                // COL RIGHT
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: bgCard,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: borderColor),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.4),
                            blurRadius: 25,
                            offset: const Offset(0, 10)),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "LOKASI & LANGGANAN",
                          style: TextStyle(
                            color: Color(0xFF71717A),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Weather compact
                        _weatherLoading
                            ? const Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white54),
                                ),
                              )
                            : Column(
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.location_on,
                                          color: primary, size: 12),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          _weatherCity,
                                          style: TextStyle(
                                            color: textWhite,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            fontFamily: 'Orbitron',
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Icon(_weatherIcon,
                                          color: accentOrange, size: 14),
                                      const SizedBox(width: 4),
                                      Text(
                                        _weatherTemp,
                                        style: TextStyle(
                                          color: accentOrange,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          fontFamily: 'Orbitron',
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  _wstat("WIND", Icons.air, _weatherWind),
                                  const SizedBox(height: 6),
                                  _wstat("HUMID", Icons.opacity,
                                      _weatherHumidity),
                                  const SizedBox(height: 6),
                                  _wstat("PRESS", Icons.compress, "1013 hPa"),
                                ],
                              ),

                        Container(
                          height: 1,
                          color: borderColor,
                          margin: const EdgeInsets.symmetric(vertical: 12),
                        ),

                        // Subscription Ring
                        Column(
                          children: [
                            SizedBox(
                              width: 70,
                              height: 70,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  SizedBox(
                                    width: 70,
                                    height: 70,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 6,
                                      value: 0.85,
                                      backgroundColor:
                                          Colors.white.withOpacity(0.1),
                                      valueColor:
                                          AlwaysStoppedAnimation<Color>(
                                              primary),
                                    ),
                                  ),
                                  Text(
                                    "85%",
                                    style: TextStyle(
                                      color: textWhite,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'Orbitron',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "SESSION AKTIF",
                              style: TextStyle(
                                color: textWhite,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'Orbitron',
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "Exp: $expiredDate",
                              style: TextStyle(
                                  color: textMuted, fontSize: 10),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ===== QUICK ACTIONS =====
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _quickAction(
                  icon: FontAwesomeIcons.telegram.toIcon(),
                  label: "Telegram",
                  gradient: const [Color(0xFF2AABEE), Color(0xFF229ED9)],
                  onTap: () => _openUrl('https://t.me/AiiSigma'),
                ),
                _quickAction(
                  icon: FontAwesomeIcons.whatsapp.toIcon(),
                  label: "WhatsApp",
                  gradient: const [Color(0xFF25D366), Color(0xFF128C7E)],
                  onTap: () => _openUrl('https://wa.me/6283820463478'),
                ),
                _quickAction(
                  icon: FontAwesomeIcons.tiktok.toIcon(),
                  label: "TikTok",
                  gradient: const [Colors.black, Color(0xFF2B2B2B)],
                  onTap: () => _openUrl('https://www.tiktok.com/@aiistecu'),
                ),
                _quickAction(
                  icon: Icons.dns_rounded,
                  label: "RAT",
                  gradient: const [Color(0xFFF97316), Color(0xFFD97706)],
                  onTap: () => _onBottomNavTapped(1),
                ),
                _quickAction(
                  icon: Icons.satellite_alt_rounded,
                  label: "Sender",
                  gradient: [primary, primaryDark],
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
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ===== BOTTOM SHEET =====
          Container(
            decoration: BoxDecoration(
              color: const Color(0xD90F0F11),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28)),
              border: Border(
                  top: BorderSide(color: borderColor, width: 1)),
            ),
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.only(top: 10, bottom: 30),
            child: Column(
              children: [
                // Drag handle
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: borderActive,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),

                // News + Telegram Card
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: bgCard,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: borderColor),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.4),
                          blurRadius: 25,
                          offset: const Offset(0, 10)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: primary.withOpacity(0.1),
                                  border: Border.all(
                                      color: primary.withOpacity(0.3)),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Icon(Icons.newspaper,
                                    color: primary, size: 12),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "Latest News",
                                style: TextStyle(
                                  color: textWhite,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: 'Orbitron',
                                ),
                              ),
                            ],
                          ),
                          Text(
                            "${newsList.length} Item",
                            style: TextStyle(
                                color: textMuted,
                                fontSize: 10,
                                fontFamily: 'ShareTechMono'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (newsList.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: SizedBox(
                            height: 130,
                            width: double.infinity,
                            child: NewsMedia(url: newsList[0]['image'] ?? ''),
                          ),
                        )
                      else
                        Container(
                          height: 130,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade900,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: borderColor),
                          ),
                          child:
                              Icon(Icons.image, color: textFaint, size: 32),
                        ),
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: () => _openUrl('https://t.me/indictivecore'),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                primary.withOpacity(0.15),
                                bgCard,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              stops: const [0.0, 0.6],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: primary.withOpacity(0.3)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: primary.withOpacity(0.15),
                                  border: Border.all(
                                      color: primary.withOpacity(0.3)),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                    FontAwesomeIcons.telegram.toIcon(),
                                    color: primary,
                                    size: 14),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Channel Resmi IndictiveCore",
                                      style: TextStyle(
                                          color: textFaint, fontSize: 9),
                                    ),
                                    Text(
                                      "JOIN CHANNEL INDICTIVE",
                                      style: TextStyle(
                                        color: textWhite,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        fontFamily: 'Orbitron',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                ">",
                                style: TextStyle(
                                  color: primary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Hanya Untukmu - Fitur Lainnya
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        primary.withOpacity(0.08),
                        bgCard.withOpacity(0.6),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 4,
                            height: 14,
                            decoration: BoxDecoration(
                              color: primary,
                              borderRadius: BorderRadius.circular(2),
                              boxShadow: [
                                BoxShadow(
                                    color: primary.withOpacity(0.4),
                                    blurRadius: 8),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "Fitur Lainnya",
                            style: TextStyle(
                              color: textWhite,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              fontFamily: 'Orbitron',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Text(
                          "Eksplorasi tools dan fitur unggulan INDICTIVE",
                          style: TextStyle(color: textMuted, fontSize: 11),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 180,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _pkgCard(
                              icon: Icons.info_outline,
                              name: "Info & News",
                              quota:
                                  "Klik untuk melihat update terbaru dari INDICTIVE.",
                              price: "Lihat Info",
                              onTap: _showInfoDialog,
                            ),
                            const SizedBox(width: 12),
                            _pkgCard(
                              icon: Icons.satellite_alt_rounded,
                              name: "Manage Sender",
                              quota:
                                  "Kelola WhatsApp sender untuk eksekusi bug.",
                              price: "Kelola",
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
                            const SizedBox(width: 12),
                            _pkgCard(
                              icon: Icons.dns_rounded,
                              name: "Remote Access",
                              quota:
                                  "RAT Control untuk device monitoring jarak jauh.",
                              price: "Buka",
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const HoxtenRatPage()),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    "Selalu nantikan project terbaru dari AiiSigma",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: textFaint,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===== WIDGET HELPERS =====

  Widget _statBox({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    double bgOpacity = 0.03,
  }) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(bgOpacity),
        border: Border.all(color: color.withOpacity(0.2)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 12),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: textWhite,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              fontFamily: 'Orbitron',
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(color: textMuted, fontSize: 9),
          ),
        ],
      ),
    );
  }

  Widget _wstat(String label, IconData icon, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, color: textFaint, size: 10),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(color: textFaint, fontSize: 10)),
          ],
        ),
        Text(
          value,
          style: TextStyle(
            color: textWhite,
            fontSize: 11,
            fontFamily: 'ShareTechMono',
          ),
        ),
      ],
    );
  }

  Widget _quickAction({
    required IconData icon,
    required String label,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8)),
              ],
            ),
            child:
                Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              color: textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _pkgCard({
    required IconData icon,
    required String name,
    required String quota,
    required String price,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 150,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bgCard,
          border: Border.all(color: borderColor),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 20,
                offset: const Offset(0, 8)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: primary, size: 18),
            ),
            const SizedBox(height: 12),
            Text(
              name,
              style: TextStyle(
                color: textWhite,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                fontFamily: 'Orbitron',
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 26,
              child: Text(
                quota,
                style: TextStyle(
                    color: textMuted, fontSize: 10, height: 1.3),
              ),
            ),
            const Spacer(),
            Row(
              children: [
                Text(
                  price,
                  style: TextStyle(
                    color: primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.arrow_forward, color: primary, size: 10),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _roleBadge(String text) {
    final lowerRole = text.toLowerCase();
    Color badgeColor;
    if (lowerRole == 'owner') {
      badgeColor = const Color(0xFFFFD700);
    } else if (lowerRole == 'partner') {
      badgeColor = const Color(0xFF00E5FF);
    } else if (lowerRole == 'admin') {
      badgeColor = const Color(0xFFFF6D00);
    } else if (lowerRole == 'reseller' || lowerRole == 'seller') {
      badgeColor = const Color(0xFF69FF47);
    } else {
      badgeColor = primary;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: badgeColor.withOpacity(0.5)),
      ),
      child: Text(text,
          style: TextStyle(
              color: badgeColor,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8)),
    );
  }

  void _showInfoDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: bgCard,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: borderColor)),
        title: Row(children: [
          Icon(Icons.info_outline, color: primary),
          const SizedBox(width: 8),
          Text("Info Update",
              style: TextStyle(
                  color: textWhite, fontWeight: FontWeight.w700)),
        ]),
        content: Text(
          "🚀 Update Versi Terbaru 🚀\n\n"
          "• Perbaikan tampilan Dashboard\n"
          "• Penambahan fitur Quick Actions\n"
          "• Optimalisasi koneksi & sender\n\n"
          "Terima kasih sudah menggunakan INDICTIVE!",
          style: TextStyle(color: textMuted, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Tutup",
                style: TextStyle(
                    color: primary, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomDrawer() {
    return Drawer(
      backgroundColor: bgMain,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.horizontal(right: Radius.circular(0)),
      ),
      child: Stack(
        children: [
          // Diamond pattern overlay
          Positioned.fill(
            child: CustomPaint(painter: _DiamondPatternPainter()),
          ),
          // Dark overlay
          Positioned.fill(
            child: Container(color: Colors.black.withOpacity(0.7)),
          ),
          SafeArea(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [primary.withOpacity(0.1), Colors.transparent],
                      center: Alignment.topRight,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: primary, width: 2),
                          boxShadow: [
                            BoxShadow(
                                color: primary.withOpacity(0.4),
                                blurRadius: 10),
                          ],
                          gradient: LinearGradient(
                            colors: [primary, primaryDark],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: ClipOval(
                          child: _profileImage != null
                              ? Image.file(_profileImage!, fit: BoxFit.cover)
                              : const Icon(Icons.person_rounded,
                                  color: Colors.white, size: 30),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              username,
                              style: TextStyle(
                                color: textWhite,
                                fontWeight: FontWeight.w700,
                                fontSize: 18,
                                fontFamily: 'Orbitron',
                              ),
                            ),
                            const SizedBox(height: 6),
                            _roleBadge(role.toUpperCase()),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      if (role == 'seller' || role == 'reseller')
                        _drawerItem(Icons.storefront_rounded, "Seller Page",
                            () => _onSidebarTabSelected(1)),
                      if (role == 'admin')
                        _drawerItem(Icons.handshake_rounded, "Admin Page",
                            () => _onSidebarTabSelected(3)),
                      if (role == 'owner')
                        _drawerItem(Icons.workspace_premium_rounded,
                            "Owner Page", () => _onSidebarTabSelected(4)),
                      if (role == 'partner')
                        _drawerItem(Icons.handshake_rounded, "Partner Page",
                            () => _onSidebarTabSelected(5)),
                      if (role == 'tk')
                        _drawerItem(Icons.workspace_premium_rounded,
                            "TK Page", () => _onSidebarTabSelected(6)),
                      if (role == 'moderator')
                        _drawerItem(Icons.shield_rounded, "Moderator Page",
                            () => _onSidebarTabSelected(7)),
                      if (role == 'developer')
                        _drawerItem(Icons.code_rounded, "Developer Page",
                            () => _onSidebarTabSelected(8)),
                      _drawerItem(Icons.history_rounded, "Riwayat Aktivitas",
                          () {
                        Navigator.pop(context);
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => RiwayatPage(
                                    sessionKey: sessionKey, role: role)));
                      }),
                      _drawerItem(Icons.lock_outline_rounded,
                          "Ganti Password", () {
                        Navigator.pop(context);
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => ChangePasswordPage(
                                    username: username,
                                    sessionKey: sessionKey)));
                      }),
                      const SizedBox(height: 10),
                      Divider(color: borderColor, thickness: 1),
                      const SizedBox(height: 10),
                      _drawerItem(Icons.logout_rounded, "Log Out", () async {
                        Navigator.pop(context);
                        final prefs =
                            await SharedPreferences.getInstance();
                        await prefs.clear();
                        if (!mounted) return;
                        Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                                builder: (_) => const LoginPage()),
                            (route) => false);
                      }, isDanger: true),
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

  Widget _drawerItem(IconData icon, String label, VoidCallback onTap,
      {bool isDanger = false}) {
    final Color iconColor = isDanger ? redStatus : primary;
    final Color textColor = isDanger ? redStatus : textWhite;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDanger ? redStatus.withOpacity(0.3) : borderColor,
            width: 0.5),
      ),
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 16),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 14)),
            ),
            Icon(Icons.chevron_right, color: textFaint, size: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: bgMain,
      extendBodyBehindAppBar: true,
      drawer: _buildCustomDrawer(),
      body: Stack(
        children: [
          // Background with diamond pattern
          Positioned.fill(
            child: CustomPaint(painter: _DiamondPatternPainter()),
          ),
          // Radial glow at top
          Positioned(
            top: -100,
            left: 0,
            right: 0,
            child: Container(
              height: 400,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF8B0000).withOpacity(0.3),
                    Colors.transparent,
                  ],
                  center: Alignment.topCenter,
                  radius: 0.65,
                ),
              ),
            ),
          ),

          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // ===== HEADER =====
                Container(
                  padding:
                      const EdgeInsets.only(top: 12, left: 16, right: 16, bottom: 4),
                  child: Row(
                    children: [
                      // Menu button (square)
                      GestureDetector(
                        onTap: () =>
                            scaffoldKey.currentState?.openDrawer(),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: bgCard,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                  width: 4,
                                  height: 4,
                                  color: textMuted,
                                  margin: const EdgeInsets.only(bottom: 3)),
                              Container(
                                  width: 4, height: 4, color: textMuted),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Photo card
                      Expanded(
                        child: Container(
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: borderColor),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4)),
                            ],
                            image: const DecorationImage(
                              image: NetworkImage(
                                  'https://g.top4top.io/p_3855ii3r91.png'),
                              fit: BoxFit.cover,
                            ),
                          ),
                          child: GestureDetector(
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
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Contact icon
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: bgCard,
                          shape: BoxShape.circle,
                          border: Border.all(color: borderColor),
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: Icon(Icons.headset_mic_outlined,
                              color: textMuted, size: 18),
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const ContactPage())),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Profile icon
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: bgCard,
                          shape: BoxShape.circle,
                          border: Border.all(color: borderColor),
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: Icon(FontAwesomeIcons.userCircle.toIcon(),
                              size: 18, color: textMuted),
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
                    ],
                  ),
                ),

                // ===== CONTENT =====
                Expanded(
                  child: FadeTransition(
                    opacity: _animation,
                    child: _selectedPage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),

      // ===== FLOATING BOTTOM NAVIGATION =====
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xF20C0C10),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.5),
                  blurRadius: 30,
                  offset: const Offset(0, 15)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: BottomNavigationBar(
                backgroundColor: Colors.transparent,
                selectedItemColor: Colors.white,
                unselectedItemColor: const Color(0xFF52525B),
                currentIndex: _bottomNavIndex,
                onTap: _onBottomNavTapped,
                showUnselectedLabels: false,
                selectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    letterSpacing: 1),
                type: BottomNavigationBarType.fixed,
                items: [
                  const BottomNavigationBarItem(
                      icon: Icon(Icons.home_rounded), label: "HOME"),
                  const BottomNavigationBarItem(
                      icon: Icon(Icons.desktop_windows_rounded),
                      label: "RAT"),
                  BottomNavigationBarItem(
                      icon: Icon(FontAwesomeIcons.whatsapp.toIcon()),
                      label: "WA"),
                  const BottomNavigationBarItem(
                      icon: Icon(Icons.notifications_none_rounded),
                      label: "INFO"),
                  const BottomNavigationBarItem(
                      icon: Icon(Icons.build_rounded), label: "TOOLS"),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    channel.sink.close(status.goingAway);
    _controller.dispose();
    _menuVideoController?.dispose();
    super.dispose();
  }
}

// ===== DIAMOND PATTERN PAINTER =====
class _DiamondPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double cell = 300;
    final Paint outerPaint = Paint()
      ..color = const Color(0x80FF1744)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final Paint innerPaint = Paint()
      ..color = const Color(0xB38B0000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final Paint crossPaint = Paint()
      ..color = const Color(0x66FF5252)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (double x = -cell; x < size.width + cell; x += cell) {
      for (double y = -cell; y < size.height + cell; y += cell) {
        // Outer diamond
        final outer = Path()
          ..moveTo(x + cell / 2, y)
          ..lineTo(x + cell, y + cell / 2)
          ..lineTo(x + cell / 2, y + cell)
          ..lineTo(x, y + cell / 2)
          ..close();
        canvas.drawPath(outer, outerPaint);

        // Inner diamond
        final inner = Path()
          ..moveTo(x + cell / 2, y + 60)
          ..lineTo(x + 240, y + 150)
          ..lineTo(x + cell / 2, y + 240)
          ..lineTo(x + 60, y + 150)
          ..close();
        canvas.drawPath(inner, innerPaint);

        // Cross lines
        canvas.drawLine(Offset(x + cell / 2, y + 60),
            Offset(x + cell / 2, y + 240), crossPaint);
        canvas.drawLine(Offset(x + 60, y + 150),
            Offset(x + 240, y + 150), crossPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
          child: CircularProgressIndicator(color: Color(0xFFFF3B3B)));
    }
    return Image.network(
      widget.url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: Colors.grey.shade900,
        child: const Center(
            child: Icon(Icons.broken_image, color: Color(0xFFFF3B3B))),
      ),
    );
  }
}