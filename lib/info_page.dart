import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class InfoPage extends StatefulWidget {
  final String sessionKey;

  const InfoPage({super.key, required this.sessionKey});

  @override
  State<InfoPage> createState() => _InfoPageState();
}

class _InfoPageState extends State<InfoPage> with TickerProviderStateMixin {
  // --- State Data ---
  bool isLoading = true;

  // API Status State
  bool isApiOnline = false;
  int apiPingMs = 0;
  Color apiStatusColor = Colors.grey;
  String apiStatusText = "Checking...";
  Timer? _pingTimer;

  // Carousel Controller
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Animation Controller for Scary Effect
  late AnimationController _scaryController;

  // --- TEMA WARNA MERAH (Consistent with HTML) ---
  final Color bgDark = const Color(0xFF050505);
  final Color primaryRed = const Color(0xFFFF3B3B);
  final Color primaryDark = const Color(0xFF8B1A1A);
  final Color accentGold = const Color(0xFFF97316);
  final Color textWhite = Colors.white;
  final Color textGrey = Colors.grey.shade400;
  final Color textFaint = Colors.grey.shade600;
  final Color cardGlass = const Color(0xFF141417); // Mendekati rgba(20,20,23,0.88)
  final Color borderGlass = const Color(0xFF27272A);

  // Data Peraturan
  final List<Map<String, dynamic>> rulesList = [
    {
      "tag": "KEPEMILIKAN",
      "type": "ownership",
      "title": "Larangan Barter Akun",
      "desc": "Akun tidak boleh ditukar dengan barang, jasa, atau akun lain dalam bentuk apa pun."
    },
    {
      "tag": "KEPEMILIKAN",
      "type": "ownership",
      "title": "Larangan Membagikan Akun",
      "desc": "Setiap akun bersifat pribadi dan hanya boleh digunakan oleh pemilik akun yang terdaftar."
    },
    {
      "tag": "TRANSAKSI",
      "type": "transaction",
      "title": "Larangan Menjual Akun",
      "desc": "Member TIDAK diperbolehkan menjual akun. Penjualan akun hanya boleh dilakukan oleh role yang diizinkan secara resmi."
    },
    {
      "tag": "TRANSAKSI",
      "type": "transaction",
      "title": "Larangan Jual Durasi Ilegal",
      "desc": "Dilarang menjual akses harian, mingguan, trial, atau sejenisnya di luar ketentuan yang telah ditetapkan."
    },
    {
      "tag": "TRANSAKSI",
      "type": "transaction",
      "title": "Larangan Banting Harga",
      "desc": "Dilarang merusak atau menurunkan harga yang telah ditentukan di bawah ketentuan INDICTIVE."
    },
  ];

  @override
  void initState() {
    super.initState();
    _startApiPingLoop();

    _scaryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pingTimer?.cancel();
    _pageController.dispose();
    _scaryController.dispose();
    super.dispose();
  }

  // Loop Ping API setiap 5 detik
  void _startApiPingLoop() {
    _checkApiPing();
    _pingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _checkApiPing();
    });
  }

  Future<void> _checkApiPing() async {
    final start = DateTime.now();
    try {
      final res = await http.get(
        Uri.parse('http://hoxtenhafz.jscloud.my.id:2004/ping?key=${widget.sessionKey}'),
      ).timeout(const Duration(seconds: 3));

      final end = DateTime.now();
      final duration = end.difference(start).inMilliseconds;

      if (res.statusCode == 200) {
        setState(() {
          isApiOnline = true;
          apiPingMs = duration;
          if (duration < 200) {
            apiStatusColor = const Color(0xFF34D399); // Green
          } else if (duration < 500) {
            apiStatusColor = const Color(0xFFF97316); // Amber
          } else {
            apiStatusColor = Colors.orangeAccent; // Orange
          }
          apiStatusText = "Online (${duration}ms)";
        });
      } else {
        throw Exception("Failed");
      }
    } catch (e) {
      setState(() {
        isApiOnline = false;
        apiPingMs = 0;
        apiStatusColor = primaryRed;
        apiStatusText = "Offline";
      });
    }
  }

  void _changePage(int delta) {
    int nextPage = _currentPage + delta;
    if (nextPage >= 0 && nextPage <= rulesList.length) {
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    int totalPages = rulesList.length + 1; // 5 Rules + 1 Sanksi

    return Scaffold(
      backgroundColor: bgDark,
      body: SafeArea(
        child: Column(
          children: [
            // 1. Top Bar
            _buildTopBar(),
            
            // 2. Hero Header
            _buildHero(),
            
            // 3. Progress Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: (_currentPage + 1) / totalPages,
                        minHeight: 4,
                        backgroundColor: cardGlass,
                        valueColor: AlwaysStoppedAnimation<Color>(primaryRed),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    "${_currentPage + 1}/$totalPages",
                    style: TextStyle(color: textGrey, fontSize: 12, fontFamily: 'ShareTechMono'),
                  )
                ],
              ),
            ),

            // 4. Slides (PageView)
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(), // Wajib pakai tombol
                itemCount: totalPages,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemBuilder: (context, index) {
                  if (index < rulesList.length) {
                    return _buildRuleCard(index);
                  } else {
                    return _buildSanksiCard();
                  }
                },
              ),
            ),

            // 5. Navigation Buttons
            if (_currentPage < rulesList.length)
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  children: [
                    if (_currentPage > 0)
                      Expanded(
                        child: _buildNavButton(
                          text: "KEMBALI",
                          icon: Icons.arrow_back,
                          isPrimary: false,
                          onTap: () => _changePage(-1),
                        ),
                      )
                    else
                      const Spacer(),
                    if (_currentPage > 0) const SizedBox(width: 12),
                    Expanded(
                      child: _buildNavButton(
                        text: "LANJUT",
                        icon: Icons.arrow_forward,
                        isPrimary: true,
                        onTap: () => _changePage(1),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [primaryRed, primaryDark]),
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: [BoxShadow(color: primaryRed.withOpacity(0.4), blurRadius: 12)],
                ),
                child: const Icon(Icons.grid_view, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 11),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("INDICTIVE", style: TextStyle(fontFamily: 'Orbitron', fontWeight: FontWeight.w800, fontSize: 16, color: textWhite, letterSpacing: 2.5)),
                  Text("PLATFORM", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 9, color: textFaint, letterSpacing: 2)),
                ],
              )
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: cardGlass,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: borderGlass),
            ),
            child: Row(
              children: [
                Container(
                  width: 7, height: 7,
                  decoration: BoxDecoration(
                    color: apiStatusColor,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: apiStatusColor.withOpacity(0.6), blurRadius: 8)],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  apiStatusText.toUpperCase(),
                  style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: textGrey, letterSpacing: 1),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildHero() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
            decoration: BoxDecoration(
              color: primaryRed.withOpacity(0.15),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: primaryRed.withOpacity(0.3)),
            ),
            child: Text("VERIFIED GUIDELINES", style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: primaryRed, letterSpacing: 2)),
          ),
          const SizedBox(height: 18),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: TextStyle(fontFamily: 'Orbitron', fontWeight: FontWeight.w800, fontSize: 28, letterSpacing: 2, height: 1.1),
              children: [
                TextSpan(text: "PERATURAN ", style: TextStyle(color: textWhite)),
                TextSpan(text: "& INFO", style: TextStyle(color: accentGold)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            "Pedoman resmi yang mengatur penggunaan layanan INDICTIVE. Wajib dibaca dan dipahami sebelum melanjutkan.",
            textAlign: TextAlign.center,
            style: TextStyle(color: textGrey, fontSize: 14, height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _buildRuleCard(int index) {
    Map<String, dynamic> rule = rulesList[index];
    Color tagColor = rule['type'] == 'ownership' ? Colors.blue : (rule['type'] == 'transaction' ? accentGold : primaryRed);

    return Center(
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: cardGlass,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderGlass),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 25, spreadRadius: 2)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "${String(index + 1).padLeft(2, '0')} / ${rulesList.length.toString().padLeft(2, '0')}",
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 40,
                fontWeight: FontWeight.w900,
                color: Colors.white.withOpacity(0.05),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: tagColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: tagColor.withOpacity(0.25)),
              ),
              child: Text(
                rule['tag'],
                style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, color: tagColor, letterSpacing: 1.2, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 15),
            Text(
              rule['title'],
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Orbitron', fontSize: 18, fontWeight: FontWeight.w700, color: textWhite, height: 1.3),
            ),
            const SizedBox(height: 12),
            Text(
              rule['desc'],
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: textGrey, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSanksiCard() {
    return Center(
      child: AnimatedBuilder(
        animation: _scaryController,
        builder: (context, child) {
          double glow = 0.3 + (_scaryController.value * 0.4);
          return Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF0A0202),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: primaryRed.withOpacity(glow), width: 2),
              boxShadow: [
                BoxShadow(color: primaryRed.withOpacity(glow * 0.5), blurRadius: 30, spreadRadius: 5),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: primaryRed,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 25),
                Icon(Icons.warning_amber_rounded, color: primaryRed, size: 60, shadows: [
                  Shadow(color: primaryRed.withOpacity(0.8), blurRadius: 20)
                ]),
                const SizedBox(height: 15),
                Text(
                  "SANKSI",
                  style: TextStyle(
                    fontFamily: 'Orbitron',
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                    color: Colors.white,
                    shadows: [
                      Shadow(color: primaryRed, blurRadius: 10),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  "Jika pengguna terbukti melanggar salah satu peraturan di atas:",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: textGrey, fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 20),
                _buildSanksiListItem(icon: Icons.person_off, text: "AKUN DIHAPUS PERMANEN 🚫"),
                const SizedBox(height: 10),
                _buildSanksiListItem(icon: Icons.block, text: "TANPA KOMPENSASI SALDO ‼️"),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade700,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 5,
                      shadowColor: Colors.blue.shade700.withOpacity(0.5),
                    ),
                    onPressed: () {
                      Navigator.pop(context); // Kembali ke dashboard
                    },
                    icon: const Icon(Icons.chevron_left, color: Colors.white),
                    label: const Text(
                      "KEMBALI KE DASHBOARD",
                      style: TextStyle(fontFamily: 'Orbitron', fontWeight: FontWeight.w800, fontSize: 13, color: Colors.white, letterSpacing: 1),
                    ),
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSanksiListItem({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: primaryRed.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: primaryRed.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: primaryRed, size: 16),
          const SizedBox(width: 10),
          Text(
            text,
            style: TextStyle(fontFamily: 'Orbitron', fontSize: 12, fontWeight: FontWeight.w700, color: primaryRed),
          ),
        ],
      ),
    );
  }

  Widget _buildNavButton({required String text, required IconData icon, required bool isPrimary, required VoidCallback onTap}) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: isPrimary ? primaryRed : cardGlass,
        foregroundColor: isPrimary ? Colors.white : textGrey,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: isPrimary ? BorderSide(color: primaryRed.withOpacity(0.5)) : BorderSide(color: borderGlass),
        ),
        elevation: isPrimary ? 4 : 0,
        shadowColor: isPrimary ? primaryRed.withOpacity(0.3) : Colors.transparent,
      ),
      onPressed: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (!isPrimary) ...[
            Icon(icon, size: 18),
            const SizedBox(width: 8),
          ],
          Text(
            text,
            style: TextStyle(fontFamily: 'Orbitron', fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.5),
          ),
          if (isPrimary) ...[
            const SizedBox(width: 8),
            Icon(icon, size: 18),
          ],
        ],
      ),
    );
  }
}