// info_page.dart — NEO-BRUTALISM COLORFUL (FULL)
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'urlpanel/constants.dart';

class _C {
  static const bg         = Color(0xFFF4F4F0);
  static const white      = Color(0xFFFFFFFF);
  static const black      = Color(0xFF000000);
  static const yellow     = Color(0xFFFFD600);
  static const green      = Color(0xFF00E676);
  static const pink       = Color(0xFFFF4081);
  static const blue       = Color(0xFF2979FF);
  static const red        = Color(0xFFFF1744);
  static const orange     = Color(0xFFFF9100);
}

class InfoPage extends StatefulWidget {
  final String sessionKey;
  const InfoPage({super.key, required this.sessionKey});

  @override
  State<InfoPage> createState() => _InfoPageState();
}

class _InfoPageState extends State<InfoPage> {
  bool isLoading = true;
  bool isApiOnline = false;
  int apiPingMs = 0;
  Color apiStatusColor = Colors.black54;
  String apiStatusText = "Checking...";
  Timer? _pingTimer;

  @override
  void initState() {
    super.initState();
    _fetchServerInfo();
    _startApiPingLoop();
  }

  @override
  void dispose() {
    _pingTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchServerInfo() async {
    try {
      await http.get(Uri.parse(
          '$kServerBaseUrl/getServerInfo?key=${widget.sessionKey}'));
      if (mounted) setState(() => isLoading = false);
    } catch (_) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _startApiPingLoop() {
    _checkApiPing();
    _pingTimer =
        Timer.periodic(const Duration(seconds: 5), (_) => _checkApiPing());
  }

  Future<void> _checkApiPing() async {
    final start = DateTime.now();
    try {
      final res = await http
          .get(Uri.parse('$kServerBaseUrl/ping?key=${widget.sessionKey}'))
          .timeout(const Duration(seconds: 3));
      final duration = DateTime.now().difference(start).inMilliseconds;
      if (res.statusCode == 200) {
        if (mounted) {
          setState(() {
            isApiOnline = true;
            apiPingMs = duration;
            apiStatusColor = duration < 200
                ? _C.green
                : (duration < 500 ? _C.yellow : _C.orange);
            apiStatusText = "Online (${duration}ms)";
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          isApiOnline = false;
          apiPingMs = 0;
          apiStatusColor = _C.red;
          apiStatusText = "Offline";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        backgroundColor: _C.bg,
        body: Center(child: CircularProgressIndicator(color: _C.black)),
      );
    }

    final rulesList = [
      {
        "title": "Larangan Barter Akun",
        "desc": "Akun tidak boleh ditukar dengan barang, jasa, atau akun lain."
      },
      {
        "title": "Larangan Membagikan Akun",
        "desc":
            "Setiap akun bersifat pribadi dan hanya boleh digunakan oleh pemiliknya."
      },
      {
        "title": "Larangan Menjual Akun",
        "desc": "Member TIDAK diperbolehkan menjual akun."
      },
      {
        "title": "Larangan Jual Durasi Ilegal",
        "desc": "Dilarang menjual akses harian di luar ketentuan SYAHID."
      },
      {
        "title": "Larangan Banting Harga",
        "desc": "Dilarang merusak atau menurunkan harga di bawah ketentuan."
      },
    ];

    return Scaffold(
      backgroundColor: _C.bg,
      appBar: AppBar(
        backgroundColor: _C.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: true,
        shape: const Border(bottom: BorderSide(color: _C.black, width: 4)),
        title: const Text(
          "PERATURAN & INFO",
          style: TextStyle(
            color: _C.black,
            fontFamily: 'Orbitron',
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _C.white,
                border: Border.all(color: _C.black, width: 3),
                boxShadow: [
                  BoxShadow(color: apiStatusColor, offset: const Offset(4, 4))
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: apiStatusColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: _C.black, width: 2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "SYSTEM: ${apiStatusText.toUpperCase()}",
                    style: const TextStyle(
                      color: _C.black,
                      fontSize: 12,
                      fontFamily: 'ShareTechMono',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _C.yellow,
                    border: Border.all(color: _C.black, width: 3),
                  ),
                  child: const Icon(Icons.gavel, color: _C.black, size: 22),
                ),
                const SizedBox(width: 12),
                const Text(
                  "PERATURAN PENGGUNA",
                  style: TextStyle(
                    color: _C.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Orbitron',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...rulesList.asMap().entries.map((entry) {
              int index = entry.key + 1;
              Map<String, String> rule = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _C.white,
                    border: Border.all(color: _C.black, width: 3),
                    boxShadow: const [
                      BoxShadow(color: _C.blue, offset: Offset(4, 4))
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _C.pink,
                          border: Border.all(color: _C.black, width: 2),
                        ),
                        child: Text(
                          "RULE $index",
                          style: const TextStyle(
                            color: _C.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Orbitron',
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        rule['title']!,
                        style: const TextStyle(
                          color: _C.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          fontFamily: 'Orbitron',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        rule['desc']!,
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 13,
                          height: 1.4,
                          fontFamily: 'ShareTechMono',
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _C.red,
                border: Border.all(color: _C.black, width: 4),
                boxShadow: const [
                  BoxShadow(color: _C.black, offset: Offset(6, 6))
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.warning_amber_rounded,
                          color: _C.white, size: 28),
                      const SizedBox(width: 10),
                      const Text(
                        "SANKSI",
                        style: TextStyle(
                          color: _C.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Orbitron',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "Jika melanggar, akun akan DIHAPUS PERMANEN",
                    style: TextStyle(
                      color: _C.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'ShareTechMono',
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    "Tanpa pengembalian akun, saldo, atau kompensasi apapun!",
                    style: TextStyle(
                      color: _C.yellow,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'ShareTechMono',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _C.white,
                  border: Border.all(color: _C.black, width: 3),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.shield_moon_rounded,
                        color: _C.black, size: 30),
                    SizedBox(height: 8),
                    Text(
                      "Dengan menggunakan aplikasi ini, pengguna dianggap telah menyetujui seluruh peraturan di atas.",
                      style: TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        fontFamily: 'ShareTechMono',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}