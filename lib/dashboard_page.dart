import 'dart:ui' as ui;
import 'dart:math' as math;
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'fa_icon_ext.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';

// Import halaman lain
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

  int _bottomNavIndex = 0;
  late final List<Widget> _pages;

  int onlineUsers = 0;
  int activeConnections = 0;

  // ===== WEATHER =====
  String _weatherTemp = '--';
  String _weatherCity = 'Memuat...';
  String _weatherDesc = '';
  String _weatherHumidity = '--';
  String _weatherWind = '--';
  String _weatherPressure = '1013 hPa';
  bool _weatherLoading = true;
  bool _weatherError = false;
  IconData _weatherIcon = Icons.wb_sunny_rounded;

  // ===== ANIME LATEST DATA =====
  List<dynamic> _latestAnime = [];
  bool _animeLoading = true;
  bool _animeError = false;

  // ===== COLOR PALETTE (INDICTIVE CORE - RED THEME) =====
  final Color primary = const Color(0xFFFF3B3B);
  final Color primaryDark = const Color(0xFF8B1A1A);
  final Color accentOrange = const Color(0xFFF97316);

  final Color bgMain = const Color(0xFF050505);
  final Color bgCard = const Color(0xE0141417);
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

    _pages = [
      _buildNewsPage(),
      _buildOtherPageWrapper(HoxtenRatPage(onBack: () => _onBottomNavTapped(0))),
      _buildOtherPageWrapper(HomePage(
        username: username, password: password,
        listBug: listBug, role: role,
        expiredDate: expiredDate, sessionKey: sessionKey,
      )),
      _buildOtherPageWrapper(InfoPage(sessionKey: sessionKey)),
      _buildOtherPageWrapper(ToolsPage(
          sessionKey: sessionKey, userRole: role, listDoos: listDoos)),
    ];

    _initAndroidIdAndConnect();
    _loadProfileImage();
    _fetchWeather();
    _fetchLatestAnime();
  }

  Widget _buildOtherPageWrapper(Widget child) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 100),
      child: child,
    );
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
    setState(() {
      _weatherLoading = true;
      _weatherError = false;
    });

    double lat = -6.2088;  // Default Jakarta
    double lon = 106.8456;
    bool usedFallbackLocation = false;

    try {
      // Step 1: Coba ambil GPS, tapi jangan block cuaca kalau GPS gagal
      try {
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (serviceEnabled) {
          LocationPermission permission = await Geolocator.checkPermission();
          if (permission == LocationPermission.denied) {
            permission = await Geolocator.requestPermission();
          }
          if (permission != LocationPermission.denied &&
              permission != LocationPermission.deniedForever) {
            final position = await Geolocator.getCurrentPosition(
              desiredAccuracy: LocationAccuracy.low,
            ).timeout(const Duration(seconds: 8));
            lat = position.latitude;
            lon = position.longitude;
          } else {
            usedFallbackLocation = true;
          }
        } else {
          usedFallbackLocation = true;
        }
      } catch (gpsErr) {
        debugPrint("GPS error (akan pakai fallback Jakarta): $gpsErr");
        usedFallbackLocation = true;
      }

      // Step 2: Coba wttr.in dulu
      bool weatherOk = false;
      try {
        final response = await http.get(
          Uri.parse('https://wttr.in/$lat,$lon?format=j1'),
          headers: {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
          },
        ).timeout(const Duration(seconds: 8));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final current = data['current_condition']?[0];
          final nearest = data['nearest_area']?[0];
          if (current != null) {
            final cityName = (nearest != null
                ? (nearest['areaName']?[0]?['value'] ?? 'Lokasimu')
                : 'Lokasimu');
            final tempC = current['temp_C'] ?? '--';
            final humidity = current['humidity'] ?? '--';
            final windKmph = current['windspeedKmph'] ?? '--';
            final pressure = current['pressure'] ?? '1013';
            final desc = current['weatherDesc']?[0]?['value'] ?? '';
            final weatherCode = int.tryParse(current['weatherCode'].toString()) ?? 113;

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
                _weatherCity = (usedFallbackLocation ? 'Jakarta (default)' : cityName.toString().toUpperCase());
                _weatherDesc = desc;
                _weatherHumidity = '$humidity%';
                _weatherWind = '$windKmph m/s';
                _weatherPressure = '$pressure hPa';
                _weatherIcon = icon;
                _weatherLoading = false;
                _weatherError = false;
              });
              weatherOk = true;
            }
          }
        }
      } catch (wttrErr) {
        debugPrint("wttr.in gagal, coba fallback Open-Meteo: $wttrErr");
      }

      // Step 3: Fallback ke Open-Meteo kalau wttr.in gagal
      if (!weatherOk) {
        final response = await http.get(
          Uri.parse('https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code,surface_pressure&timezone=auto'),
        ).timeout(const Duration(seconds: 8));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final current = data['current'];
          if (current != null) {
            final tempC = current['temperature_2m']?.toString() ?? '--';
            final humidity = current['relative_humidity_2m']?.toString() ?? '--';
            final windKmh = current['wind_speed_10m']?.toString() ?? '--';
            final pressure = current['surface_pressure']?.toStringAsFixed(0) ?? '1013';
            final wmoCode = current['weather_code'] ?? 0;

            // WMO weather code mapping
            IconData icon;
            String desc;
            int code = (wmoCode is int) ? wmoCode : int.tryParse(wmoCode.toString()) ?? 0;
            if (code == 0) {
              icon = Icons.wb_sunny_rounded;
              desc = 'Cerah';
            } else if (code <= 3) {
              icon = Icons.wb_cloudy_rounded;
              desc = 'Berawan';
            } else if (code <= 48) {
              icon = Icons.blur_on_rounded;
              desc = 'Berkabut';
            } else if (code <= 67) {
              icon = Icons.grain_rounded;
              desc = 'Hujan';
            } else if (code <= 77) {
              icon = Icons.ac_unit_rounded;
              desc = 'Salju';
            } else if (code <= 82) {
              icon = Icons.grain_rounded;
              desc = 'Hujan gerimis';
            } else if (code <= 99) {
              icon = Icons.thunderstorm_rounded;
              desc = 'Badai';
            } else {
              icon = Icons.wb_sunny_rounded;
              desc = 'Cerah';
            }

            if (mounted) {
              setState(() {
                _weatherTemp = '$tempC°C';
                _weatherCity = usedFallbackLocation ? 'JAKARTA (default)' : 'LOKASI ANDA';
                _weatherDesc = desc;
                _weatherHumidity = '$humidity%';
                _weatherWind = '$windKmh m/s';
                _weatherPressure = '$pressure hPa';
                _weatherIcon = icon;
                _weatherLoading = false;
                _weatherError = false;
              });
              weatherOk = true;
            }
          }
        }
      }

      if (!weatherOk && mounted) {
        setState(() {
          _weatherTemp = '--';
          _weatherCity = 'Gagal memuat';
          _weatherDesc = 'Coba lagi';
          _weatherLoading = false;
          _weatherError = true;
        });
      }
    } catch (e) {
      debugPrint("Weather Fetch Error: $e");
      if (mounted) {
        setState(() {
          _weatherTemp = '--';
          _weatherCity = 'Gagal memuat';
          _weatherDesc = 'Coba lagi';
          _weatherLoading = false;
          _weatherError = true;
        });
      }
    }
  }

  // ===== FETCH ANIME =====
  Future<void> _fetchLatestAnime() async {
    if (!mounted) return;
    setState(() {
      _animeLoading = true;
      _animeError = false;
    });
    try {
      // FIX: Domain .com ke-301 redirect ke .web.id (Cloudflare).
      // Pakai langsung domain .web.id supaya gak ada masalah cross-domain redirect.
      // Kalau gagal, coba fallback ke .com yang akan otomatis di-redirect.
      final urls = [
        'https://www.sankavollerei.web.id/anime/home',
        'https://sankavollerei.web.id/anime/home',
        'https://www.sankavollerei.com/anime/home',
      ];

      http.Response? response;
      for (final url in urls) {
        try {
          response = await http.get(
            Uri.parse(url),
            headers: {
              'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
              'Accept': 'application/json',
            },
          ).timeout(const Duration(seconds: 12));
          if (response.statusCode == 200) break;
        } catch (e) {
          debugPrint("Anime fetch attempt gagal ($url): $e");
        }
      }

      if (response == null || response.statusCode != 200) {
        throw Exception('Failed to load anime: ${response?.statusCode ?? "no response"}');
      }

      final jsonData = jsonDecode(response.body);
      final ongoingList = jsonData['data']?['ongoing']?['animeList'] ?? [];
      final completedList = jsonData['data']?['completed']?['animeList'] ?? [];

      final List<dynamic> combined = [];
      combined.addAll(ongoingList.take(10));
      combined.addAll(completedList.take(5));

      if (combined.isEmpty) {
        throw Exception('Anime list kosong');
      }

      if (mounted) {
        setState(() {
          _latestAnime = combined;
          _animeLoading = false;
          _animeError = false;
        });
      }
    } catch (e) {
      debugPrint("Anime Fetch Error: $e");
      if (mounted) {
        setState(() {
          _animeLoading = false;
          _animeError = true;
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
    HapticFeedback.lightImpact();
    setState(() => _bottomNavIndex = index);
  }

  void _onSidebarTabSelected(int index) {
    setState(() {
      Widget selected;
      if (index == 1)
        selected = SellerPage(keyToken: sessionKey);
      else if (index == 3)
        selected = AdminPage(sessionKey: sessionKey, username: username);
      else if (index == 4)
        selected = OwnerPage(sessionKey: sessionKey, username: username);
      else if (index == 5)
        selected = PartnerPage(sessionKey: sessionKey, username: username);
      else if (index == 6)
        selected = TkPage(sessionKey: sessionKey, username: username);
      else if (index == 7)
        selected = ModeratorPage(sessionKey: sessionKey, username: username);
      else if (index == 8)
        selected = DeveloperPage(sessionKey: sessionKey, username: username);
      else
        selected = Container(); 
      
      _pages[_bottomNavIndex] = _buildOtherPageWrapper(selected);
    });
    Navigator.pop(context);
  }

  Widget _buildNewsPage() {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          // ===== HEADER (Hanya ada di Tab Home) =====
          Container(
            padding: const EdgeInsets.only(top: 12, left: 16, right: 16, bottom: 4),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => _scaffoldKey.currentState?.openDrawer(),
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
                        Container(width: 4, height: 4, color: textMuted, margin: const EdgeInsets.only(bottom: 3)),
                        Container(width: 4, height: 4, color: textMuted),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: borderColor),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4)),
                      ],
                      image: const DecorationImage(
                        image: NetworkImage('https://g.top4top.io/p_3855ii3r91.png'),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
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
                    icon: Icon(Icons.headset_mic_outlined, color: textMuted, size: 18),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactPage())),
                  ),
                ),
                const SizedBox(width: 8),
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
                    icon: Icon(FontAwesomeIcons.userCircle.toIcon(), size: 18, color: textMuted),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProfilePage(
                          username: username, password: password,
                          role: role, expiredDate: expiredDate,
                          sessionKey: sessionKey,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ===== CONTENT HOME =====
          Expanded(
            child: FadeTransition(
              opacity: _animation,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 120),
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
                                      BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 25, offset: const Offset(0, 10)),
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
                                      SizedBox(
                                        height: 130,
                                        child: Column(
                                          children: [
                                            Expanded(
                                              child: Row(
                                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                                children: [
                                                  Expanded(child: _statBox(icon: Icons.group, value: "$onlineUsers", label: "Users", color: primary)),
                                                  const SizedBox(width: 8),
                                                  Expanded(child: _statBox(icon: Icons.power, value: "$activeConnections", label: "Active", color: primary)),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Expanded(
                                              child: Row(
                                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                                children: [
                                                  Expanded(child: _statBox(icon: Icons.bug_report, value: "${listBug.length}", label: "Bug", color: const Color(0xFFFF5252), bgOpacity: 0.05)),
                                                  const SizedBox(width: 8),
                                                  Expanded(child: _statBox(icon: Icons.flash_on, value: "4", label: "DDoS", color: const Color(0xFFFFAB40), bgOpacity: 0.05)),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 12),

                                // Benefit Wrapper
                                GestureDetector(
                                  onTap: _showInfoDialog,
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [primary.withOpacity(0.15), bgCard],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        stops: const [0.0, 0.6],
                                      ),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: primary.withOpacity(0.3)),
                                      boxShadow: [
                                        BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 25, offset: const Offset(0, 10)),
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
                                                border: Border.all(color: primary.withOpacity(0.3)),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Icon(Icons.notifications_none, color: primary, size: 14),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text("Info Penggunaan", style: TextStyle(color: textFaint, fontSize: 9)),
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
                                            Icon(Icons.chevron_right, color: primary, size: 14),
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
                                  BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 25, offset: const Offset(0, 10)),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                      if (_weatherError)
                                        GestureDetector(
                                          onTap: () => _fetchWeather(),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: primary.withOpacity(0.15),
                                              borderRadius: BorderRadius.circular(12),
                                              border: Border.all(color: primary.withOpacity(0.4)),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.refresh, color: primary, size: 11),
                                                const SizedBox(width: 4),
                                                Text("Retry", style: TextStyle(color: primary, fontSize: 10, fontWeight: FontWeight.w700)),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),

                                  _weatherLoading
                                      ? const Center(
                                          child: SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54),
                                          ),
                                        )
                                      : Column(
                                          children: [
                                            Row(
                                              children: [
                                                Icon(Icons.location_on, color: primary, size: 12),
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
                                                Icon(_weatherIcon, color: accentOrange, size: 14),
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
                                            _wstat("HUMID", Icons.opacity, _weatherHumidity),
                                            const SizedBox(height: 6),
                                            _wstat("PRESS", Icons.compress, _weatherPressure),
                                          ],
                                        ),

                                  Container(
                                    height: 1,
                                    color: borderColor,
                                    margin: const EdgeInsets.symmetric(vertical: 12),
                                  ),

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
                                                backgroundColor: Colors.white.withOpacity(0.1),
                                                valueColor: AlwaysStoppedAnimation<Color>(primary),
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
                                        style: TextStyle(color: textMuted, fontSize: 10),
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
                            onTap: () => _openUrl('https://t.me/hafz_reals'),
                          ),
                          _quickAction(
                            icon: FontAwesomeIcons.whatsapp.toIcon(),
                            label: "WhatsApp",
                            gradient: const [Color(0xFF25D366), Color(0xFF128C7E)],
                            onTap: () => _openUrl('https://wa.me/6282313734893'),
                          ),
                          _quickAction(
                            icon: FontAwesomeIcons.tiktok.toIcon(),
                            label: "TikTok",
                            gradient: const [Colors.black, Color(0xFF2B2B2B)],
                            onTap: () => _openUrl('https://www.tiktok.com/@Hafz_111'),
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
                                  sessionKey: sessionKey, username: username, role: role,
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
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                        border: Border(top: BorderSide(color: borderColor, width: 1)),
                      ),
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.only(top: 10, bottom: 30),
                      child: Column(
                        children: [
                          Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(color: borderActive, borderRadius: BorderRadius.circular(2)),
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
                                BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 25, offset: const Offset(0, 10)),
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
                                            border: Border.all(color: primary.withOpacity(0.3)),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Icon(Icons.newspaper, color: primary, size: 12),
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
                                      style: TextStyle(color: textMuted, fontSize: 10, fontFamily: 'ShareTechMono'),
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
                                    child: Icon(Icons.image, color: textFaint, size: 32),
                                  ),
                                const SizedBox(height: 12),
                                GestureDetector(
                                  onTap: () => _openUrl('https://t.me/ProjectHoxten'),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [primary.withOpacity(0.15), bgCard],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        stops: const [0.0, 0.6],
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: primary.withOpacity(0.3)),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            color: primary.withOpacity(0.15),
                                            border: Border.all(color: primary.withOpacity(0.3)),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Icon(FontAwesomeIcons.telegram.toIcon(), color: primary, size: 14),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text("Channel Resmi IndictiveCore", style: TextStyle(color: textFaint, fontSize: 9)),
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
                                        Text(">", style: TextStyle(color: primary, fontSize: 16, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          // ===== LATEST ANIME =====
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
                                        boxShadow: [BoxShadow(color: primary.withOpacity(0.4), blurRadius: 8)],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      "Latest Anime",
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
                                    "Nonton anime ongoing & completed",
                                    style: TextStyle(color: textMuted, fontSize: 11),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                if (_animeLoading)
                                  SizedBox(
                                    height: 240,
                                    child: ListView.builder(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: 5,
                                      itemBuilder: (_, __) => Container(
                                        width: 128,
                                        margin: const EdgeInsets.only(right: 12),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 128,
                                              height: 175,
                                              decoration: BoxDecoration(
                                                color: bgCard,
                                                borderRadius: BorderRadius.circular(14),
                                                border: Border.all(color: borderColor),
                                              ),
                                              child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: primary.withOpacity(0.5)))),
                                            ),
                                            const SizedBox(height: 8),
                                            Container(width: 128, height: 12, decoration: BoxDecoration(color: bgCard, borderRadius: BorderRadius.circular(4))),
                                          ],
                                        ),
                                      ),
                                    ),
                                  )
                                else if (_animeError || _latestAnime.isEmpty)
                                  SizedBox(
                                    height: 120,
                                    child: Center(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.error_outline, color: textMuted, size: 28),
                                          const SizedBox(height: 6),
                                          Text("Gagal memuat anime", style: TextStyle(color: textMuted, fontSize: 12)),
                                          const SizedBox(height: 8),
                                          GestureDetector(
                                            onTap: () => _fetchLatestAnime(),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: primary.withOpacity(0.15),
                                                borderRadius: BorderRadius.circular(20),
                                                border: Border.all(color: primary.withOpacity(0.4)),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.refresh, color: primary, size: 14),
                                                  const SizedBox(width: 6),
                                                  Text("Coba lagi", style: TextStyle(color: primary, fontSize: 12, fontWeight: FontWeight.w700)),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                else
                                  SizedBox(
                                    height: 240,
                                    child: ListView.builder(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: _latestAnime.length,
                                      itemBuilder: (context, index) {
                                        final anime = _latestAnime[index];
                                        final String title = anime['title'] ?? 'Unknown';
                                        final String poster = anime['poster'] ?? '';
                                        final String? episodes = anime['episodes']?.toString();
                                        final String? status = anime['status'];
                                        final String? score = anime['score'];
                                        final bool isOngoing = status?.toLowerCase() == 'ongoing';

                                        return Container(
                                          width: 128,
                                          margin: const EdgeInsets.only(right: 12),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Stack(
                                                children: [
                                                  ClipRRect(
                                                    borderRadius: BorderRadius.circular(14),
                                                    child: Container(
                                                      width: 128,
                                                      height: 175,
                                                      decoration: BoxDecoration(
                                                        color: bgCard,
                                                        borderRadius: BorderRadius.circular(14),
                                                        border: Border.all(color: borderColor),
                                                      ),
                                                      child: poster.isNotEmpty
                                                          ? Image.network(poster, width: 128, height: 175, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Center(child: Icon(Icons.image_not_supported, color: textFaint, size: 28)))
                                                          : Center(child: Icon(Icons.movie, color: textFaint, size: 28)),
                                                    ),
                                                  ),
                                                  if (score != null && score.isNotEmpty)
                                                    Positioned(
                                                      top: 8, left: 8,
                                                      child: Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                                        decoration: BoxDecoration(color: accentOrange.withOpacity(0.9), borderRadius: BorderRadius.circular(6)),
                                                        child: Row(
                                                          mainAxisSize: MainAxisSize.min,
                                                          children: [
                                                            const Icon(Icons.star, color: Colors.black87, size: 10),
                                                            const SizedBox(width: 3),
                                                            Text(score, style: const TextStyle(color: Colors.black87, fontSize: 10, fontWeight: FontWeight.bold, fontFamily: 'ShareTechMono')),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  Positioned(
                                                    top: 8, right: 8,
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                                      decoration: BoxDecoration(color: isOngoing ? primary.withOpacity(0.85) : const Color(0xFF34D399).withOpacity(0.85), borderRadius: BorderRadius.circular(6)),
                                                      child: Text((status ?? '?').toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                                                    ),
                                                  ),
                                                  Positioned.fill(
                                                    child: Container(
                                                      decoration: BoxDecoration(
                                                        borderRadius: BorderRadius.circular(14),
                                                        gradient: LinearGradient(
                                                          begin: Alignment.topCenter, end: Alignment.bottomCenter,
                                                          colors: [Colors.transparent, Colors.transparent, Colors.black.withOpacity(0.6)],
                                                          stops: const [0.5, 0.7, 1.0],
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  if (episodes != null)
                                                    Positioned(
                                                      bottom: 8, left: 8, right: 8,
                                                      child: Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                        decoration: BoxDecoration(color: Colors.black.withOpacity(0.55), borderRadius: BorderRadius.circular(6)),
                                                        child: Row(
                                                          mainAxisAlignment: MainAxisAlignment.center,
                                                          children: [
                                                            Icon(Icons.play_circle_outline, color: primary, size: 12),
                                                            const SizedBox(width: 4),
                                                            Text('$episodes Eps', style: const TextStyle(color: Colors.white, fontSize: 10, fontFamily: 'ShareTechMono')),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              const SizedBox(height: 8),
                                              SizedBox(
                                                width: 128,
                                                child: Text(
                                                  title,
                                                  style: TextStyle(color: textWhite, fontSize: 11, fontWeight: FontWeight.w600, height: 1.3),
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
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
                              style: TextStyle(color: textFaint, fontSize: 11, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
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
        mainAxisAlignment: MainAxisAlignment.center,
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
          Text(label, style: TextStyle(color: textMuted, fontSize: 9)),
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
            Text(label, style: TextStyle(color: textFaint, fontSize: 10)),
          ],
        ),
        Text(
          value,
          style: TextStyle(color: textWhite, fontSize: 11, fontFamily: 'ShareTechMono'),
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
              gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8)),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(color: textMuted, fontSize: 10, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
        ],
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
              color: badgeColor, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
    );
  }

  void _showInfoDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: bgCard,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18), side: BorderSide(color: borderColor)),
        title: Row(children: [
          Icon(Icons.info_outline, color: primary),
          const SizedBox(width: 8),
          Text("Info Update", style: TextStyle(color: textWhite, fontWeight: FontWeight.w700)),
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
            child: Text("Tutup", style: TextStyle(color: primary, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomDrawer() {
    return Drawer(
      backgroundColor: bgMain,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _DiamondPatternPainter())),
          Positioned.fill(child: Container(color: Colors.black.withOpacity(0.7))),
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
                          boxShadow: [BoxShadow(color: primary.withOpacity(0.4), blurRadius: 10)],
                          gradient: LinearGradient(
                            colors: [primary, primaryDark],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: ClipOval(
                          child: _profileImage != null
                              ? Image.file(_profileImage!, fit: BoxFit.cover)
                              : const Icon(Icons.person_rounded, color: Colors.white, size: 30),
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
                        _drawerItem(Icons.storefront_rounded, "Seller Page", () => _onSidebarTabSelected(1)),
                      if (role == 'admin')
                        _drawerItem(Icons.handshake_rounded, "Admin Page", () => _onSidebarTabSelected(3)),
                      if (role == 'owner')
                        _drawerItem(Icons.workspace_premium_rounded, "Owner Page", () => _onSidebarTabSelected(4)),
                      if (role == 'partner')
                        _drawerItem(Icons.handshake_rounded, "Partner Page", () => _onSidebarTabSelected(5)),
                      if (role == 'tk')
                        _drawerItem(Icons.workspace_premium_rounded, "TK Page", () => _onSidebarTabSelected(6)),
                      if (role == 'moderator')
                        _drawerItem(Icons.shield_rounded, "Moderator Page", () => _onSidebarTabSelected(7)),
                      if (role == 'developer')
                        _drawerItem(Icons.code_rounded, "Developer Page", () => _onSidebarTabSelected(8)),
                      _drawerItem(Icons.history_rounded, "Riwayat Aktivitas", () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => RiwayatPage(sessionKey: sessionKey, role: role)));
                      }),
                      _drawerItem(Icons.lock_outline_rounded, "Ganti Password", () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => ChangePasswordPage(username: username, sessionKey: sessionKey)));
                      }),
                      const SizedBox(height: 10),
                      Divider(color: borderColor, thickness: 1),
                      const SizedBox(height: 10),
                      _drawerItem(Icons.logout_rounded, "Log Out", () async {
                        Navigator.pop(context);
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.clear();
                        if (!mounted) return;
                        Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginPage()), (route) => false);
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

  Widget _drawerItem(IconData icon, String label, VoidCallback onTap, {bool isDanger = false}) {
    final Color iconColor = isDanger ? redStatus : primary;
    final Color textColor = isDanger ? redStatus : textWhite;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDanger ? redStatus.withOpacity(0.3) : borderColor, width: 0.5),
      ),
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 16),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: TextStyle(color: textColor, fontWeight: FontWeight.w600, fontSize: 14)),
            ),
            Icon(Icons.chevron_right, color: textFaint, size: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: bgMain,
      extendBodyBehindAppBar: true,
      drawer: _buildCustomDrawer(),
      body: Stack(
        children: [
          // Background Pattern
          Positioned.fill(child: CustomPaint(painter: _DiamondPatternPainter())),
          
          // Radial Glow
          Positioned(
            top: -100,
            left: 0,
            right: 0,
            child: Container(
              height: 400,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [const Color(0xFF8B0000).withOpacity(0.3), Colors.transparent],
                  center: Alignment.topCenter,
                  radius: 0.65,
                ),
              ),
            ),
          ),

          // Pages with IndexedStack
          IndexedStack(
            index: _bottomNavIndex,
            children: _pages,
          ),

          // Floating Bottom Nav
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _FloatingBottomNav(
              activeIndex: _bottomNavIndex,
              onTap: _onBottomNavTapped,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    channel.sink.close(status.goingAway);
    _controller.dispose();
    super.dispose();
  }
}

// ===== FLOATING BOTTOM NAV =====
class _FloatingBottomNav extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int> onTap;
  const _FloatingBottomNav({required this.activeIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xD90F0F11).withOpacity(0.95),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF27272A)),
            boxShadow: const [
              BoxShadow(color: Color(0x80000000), blurRadius: 30, offset: Offset(0, 15)),
            ],
          ),
          child: Row(
            children: [
              _NavItem(icon: Icons.home_rounded, label: 'HOME', isActive: activeIndex == 0, onTap: () => onTap(0)),
              _NavItem(icon: Icons.desktop_windows_rounded, label: 'RAT', isActive: activeIndex == 1, onTap: () => onTap(1)),
              _NavItem(icon: FontAwesomeIcons.whatsapp.toIcon(), label: 'WA', isActive: activeIndex == 2, onTap: () => onTap(2)),
              _NavItem(icon: Icons.notifications_none_rounded, label: 'INFO', isActive: activeIndex == 3, onTap: () => onTap(3)),
              _NavItem(icon: Icons.build_rounded, label: 'TOOLS', isActive: activeIndex == 4, onTap: () => onTap(4)),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _p = false;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: widget.isActive ? 3 : 2,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _p = true),
        onTapUp: (_) => setState(() => _p = false),
        onTapCancel: () => setState(() => _p = false),
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _p ? 0.95 : 1.0,
          duration: const Duration(milliseconds: 120),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: const Cubic(0.16, 1, 0.3, 1),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: widget.isActive
                ? BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFFF3B3B).withOpacity(0.2),
                        const Color(0x99140005),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFF3B3B).withOpacity(0.4), width: 1),
                    boxShadow: const [
                      BoxShadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 4)),
                      BoxShadow(color: Color(0x0DFFFFFF), blurRadius: 0, offset: Offset(0, 1)),
                    ],
                  )
                : BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  widget.icon,
                  color: widget.isActive ? Colors.white : const Color(0xFF52525B),
                  size: 18,
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 300),
                  curve: const Cubic(0.16, 1, 0.3, 1),
                  child: widget.isActive
                      ? Row(
                          children: [
                            const SizedBox(width: 8),
                            Text(
                              widget.label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        )
                      : const SizedBox(width: 0),
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
        final outer = Path()
          ..moveTo(x + cell / 2, y)
          ..lineTo(x + cell, y + cell / 2)
          ..lineTo(x + cell / 2, y + cell)
          ..lineTo(x, y + cell / 2)
          ..close();
        canvas.drawPath(outer, outerPaint);

        final inner = Path()
          ..moveTo(x + cell / 2, y + 60)
          ..lineTo(x + 240, y + 150)
          ..lineTo(x + cell / 2, y + 240)
          ..lineTo(x + 60, y + 150)
          ..close();
        canvas.drawPath(inner, innerPaint);

        canvas.drawLine(Offset(x + cell / 2, y + 60), Offset(x + cell / 2, y + 240), crossPaint);
        canvas.drawLine(Offset(x + 60, y + 150), Offset(x + 240, y + 150), crossPaint);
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
      url.endsWith('.mp4') || url.endsWith('.webm') ||
      url.endsWith('.mov') || url.endsWith('.mkv');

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
      return const Center(child: CircularProgressIndicator(color: Color(0xFFFF3B3B)));
    }
    return Image.network(
      widget.url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: Colors.grey.shade900,
        child: const Center(child: Icon(Icons.broken_image, color: Color(0xFFFF3B3B))),
      ),
    );
  }
}