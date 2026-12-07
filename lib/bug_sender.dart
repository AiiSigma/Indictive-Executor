// bug_sender.dart — NEO-BRUTALISM THEME (FULL)
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'fa_icon_ext.dart';
import 'urlpanel/constants.dart';

// ─── Palette Neo-Brutalism ───────────────────────────────────────────────────
class _C {
  static const bg         = Color(0xFFF4F4F0);
  static const surface    = Color(0xFFFFFFFF);
  static const black      = Color(0xFF000000);
  static const white      = Color(0xFFFFFFFF);
  static const black54    = Color(0x8A000000); // ✅ FIX: ditambahkan

  static const blue       = Color(0xFF2979FF);
  static const cyan       = Color(0xFF00E5FF);
  static const green      = Color(0xFF00E676);
  static const yellow     = Color(0xFFFFD600);
  static const pink       = Color(0xFFFF4081);
  static const red        = Color(0xFFFF1744);

  static const text       = Color(0xFF000000);
  static const textSub    = Color(0xFF444444);
}

class BugSenderPage extends StatefulWidget {
  final String sessionKey;
  final String username;
  final String role;

  const BugSenderPage({
    super.key,
    required this.sessionKey,
    required this.username,
    required this.role,
  });

  @override
  State<BugSenderPage> createState() => _BugSenderPageState();
}

class _BugSenderPageState extends State<BugSenderPage>
    with TickerProviderStateMixin {
  List<dynamic> senderList = [];
  bool isLoading = false;
  bool isRefreshing = false;
  String? errorMessage;

  late AnimationController _fabPulseCtrl;
  late Animation<double> _fabScale;

  @override
  void initState() {
    super.initState();
    _fabPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _fabScale = Tween<double>(begin: 1.0, end: 1.08)
        .animate(CurvedAnimation(parent: _fabPulseCtrl, curve: Curves.easeInOut));

    _fetchSenders();
  }

  @override
  void dispose() {
    _fabPulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchSenders() async {
    setState(() { isLoading = true; errorMessage = null; });
    try {
      final res = await http.get(
        Uri.parse("$kServerBaseUrl/mySender?key=${widget.sessionKey}"),
        headers: {'Content-Type': 'application/json'},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["valid"] == true) {
          setState(() => senderList = data["connections"] ?? []);
        } else {
          setState(() => errorMessage = data["message"] ?? "Failed to fetch");
        }
      } else {
        setState(() => errorMessage = "Server error: ${res.statusCode}");
      }
    } catch (e) {
      setState(() => errorMessage = "Connection failed");
    } finally {
      setState(() { isLoading = false; isRefreshing = false; });
    }
  }

  Future<void> _addSender(String number) async {
    setState(() => isLoading = true);
    try {
      final res = await http.get(Uri.parse(
          "$kServerBaseUrl/getPairing?key=${widget.sessionKey}&number=$number"));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["valid"] == true) {
          _showPairingCodeDialog(number, data['pairingCode']);
        } else {
          _toast(data['message'] ?? "Failed to generate pairing code", error: true);
        }
      } else {
        _toast("Server error: ${res.statusCode}", error: true);
      }
    } catch (_) {
      _toast("Connection failed", error: true);
    } finally {
      setState(() => isLoading = false);
      _fetchSenders();
    }
  }

  Future<void> _deleteSender(String senderId) async {
    setState(() => isLoading = true);
    try {
      final res = await http.delete(Uri.parse(
          "$kServerBaseUrl/deleteSender?key=${widget.sessionKey}&id=$senderId"));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["valid"] == true) {
          _toast("Sender deleted successfully");
          _fetchSenders();
        } else {
          _toast(data["message"] ?? "Failed", error: true);
        }
      } else {
        _toast("Server error: ${res.statusCode}", error: true);
      }
    } catch (_) {
      _toast("Connection failed", error: true);
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _toast(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(error ? Icons.error_outline : Icons.check_circle_outline,
            color: _C.white, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(msg,
            style: const TextStyle(color: _C.white, fontWeight: FontWeight.bold, fontFamily: 'ShareTechMono'))),
      ]),
      backgroundColor: error ? _C.red : _C.green,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: const BorderSide(color: _C.black, width: 3),
      ),
      duration: const Duration(seconds: 3),
    ));
  }

  void _showAddSenderDialog() {
    final phoneCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _C.white,
            border: Border.all(color: _C.black, width: 4),
            boxShadow: const [BoxShadow(color: _C.cyan, offset: Offset(8, 8))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Tambah Sender',
                  style: TextStyle(color: _C.black, fontSize: 18, fontWeight: FontWeight.w900, fontFamily: 'Orbitron')),
              const SizedBox(height: 20),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                style: const TextStyle(color: _C.black, fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold),
                decoration: const InputDecoration(
                  labelText: 'Nomor Telepon',
                  labelStyle: TextStyle(color: _C.black, fontFamily: 'Orbitron', fontWeight: FontWeight.bold),
                  hintText: '628xxx',
                  filled: true,
                  fillColor: _C.white,
                  border: OutlineInputBorder(borderSide: BorderSide(color: _C.black, width: 3)),
                  enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: _C.black, width: 3)),
                  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: _C.cyan, width: 3)),
                ),
              ),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(child: GestureDetector(
                  onTap: () => Navigator.pop(ctx),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(color: _C.white, border: Border.all(color: _C.black, width: 3)),
                    child: const Center(child: Text('Batal', style: TextStyle(color: _C.black, fontWeight: FontWeight.bold, fontFamily: 'Orbitron'))),
                  ),
                )),
                const SizedBox(width: 12),
                Expanded(child: GestureDetector(
                  onTap: () {
                    final num = phoneCtrl.text.trim();
                    if (num.isEmpty) {
                      _toast('Masukkan nomor telepon', error: true);
                      return;
                    }
                    Navigator.pop(ctx);
                    _addSender(num);
                  },
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(color: _C.green, border: Border.all(color: _C.black, width: 3)),
                    child: const Center(child: Text('Generate', style: TextStyle(color: _C.black, fontWeight: FontWeight.bold, fontFamily: 'Orbitron'))),
                  ),
                )),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  void _showPairingCodeDialog(String number, String code) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _C.white,
            border: Border.all(color: _C.black, width: 4),
            boxShadow: const [BoxShadow(color: _C.cyan, offset: Offset(8, 8))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.phonelink_lock_rounded, color: _C.cyan, size: 48),
              const SizedBox(height: 12),
              const Text('KODE PAIRING', style: TextStyle(color: _C.black, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Orbitron')),
              const SizedBox(height: 8),
              Text('Nomor: $number', style: const TextStyle(color: _C.black54, fontFamily: 'ShareTechMono')),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 22),
                decoration: BoxDecoration(
                  color: _C.yellow,
                  border: Border.all(color: _C.black, width: 4),
                ),
                child: Text(
                  code,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _C.black, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 10, fontFamily: 'monospace'),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: code));
                  _toast('Kode disalin!');
                },
                child: Container(
                  width: double.infinity,
                  height: 44,
                  decoration: BoxDecoration(color: _C.white, border: Border.all(color: _C.black, width: 2)),
                  child: const Center(child: Text('Salin Kode', style: TextStyle(color: _C.black, fontWeight: FontWeight.bold, fontFamily: 'Orbitron'))),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () { Navigator.pop(ctx); _fetchSenders(); },
                child: Container(
                  width: double.infinity,
                  height: 50,
                  decoration: BoxDecoration(color: _C.blue, border: Border.all(color: _C.black, width: 3)),
                  child: const Center(child: Text('SELESAI', style: TextStyle(color: _C.white, fontWeight: FontWeight.bold, fontFamily: 'Orbitron'))),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDeleteConfirm(Map<String, dynamic> sender) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _C.white,
            border: Border.all(color: _C.black, width: 4),
            boxShadow: const [BoxShadow(color: _C.red, offset: Offset(8, 8))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.delete_forever_rounded, color: _C.red, size: 48),
              const SizedBox(height: 16),
              const Text('Hapus Sender?', style: TextStyle(color: _C.black, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Orbitron')),
              const SizedBox(height: 10),
              Text("Sender '${sender['sessionName'] ?? sender['id']}' akan dihapus permanen.", textAlign: TextAlign.center, style: const TextStyle(color: _C.black54, fontFamily: 'ShareTechMono')),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(child: GestureDetector(
                  onTap: () => Navigator.pop(ctx, false),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(color: _C.white, border: Border.all(color: _C.black, width: 3)),
                    child: const Center(child: Text('Batal', style: TextStyle(color: _C.black, fontWeight: FontWeight.bold, fontFamily: 'Orbitron'))),
                  ),
                )),
                const SizedBox(width: 12),
                Expanded(child: GestureDetector(
                  onTap: () => Navigator.pop(ctx, true),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(color: _C.red, border: Border.all(color: _C.black, width: 3)),
                    child: const Center(child: Text('Hapus', style: TextStyle(color: _C.white, fontWeight: FontWeight.bold, fontFamily: 'Orbitron'))),
                  ),
                )),
              ]),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true) _deleteSender(sender['id']);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      appBar: AppBar(
        backgroundColor: _C.white,
        elevation: 0,
        shape: const Border(bottom: BorderSide(color: _C.black, width: 4)),
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _C.black), onPressed: () => Navigator.pop(context)),
        title: const Text('Bug Sender', style: TextStyle(color: _C.black, fontWeight: FontWeight.w900, fontFamily: 'Orbitron')),
        actions: [
          IconButton(
            onPressed: isLoading ? null : _fetchSenders,
            icon: const Icon(Icons.refresh_rounded, color: _C.black),
          ),
        ],
      ),
      body: isLoading && senderList.isEmpty
          ? const Center(child: CircularProgressIndicator(color: _C.black))
          : errorMessage != null && senderList.isEmpty
              ? Center(child: Text(errorMessage!, style: const TextStyle(color: _C.red, fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)))
              : senderList.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.sensors_off_rounded, color: _C.black54, size: 64),
                          const SizedBox(height: 16),
                          const Text('Belum Ada Sender', style: TextStyle(color: _C.black, fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Orbitron')),
                          const SizedBox(height: 24),
                          GestureDetector(
                            onTap: _showAddSenderDialog,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              decoration: BoxDecoration(color: _C.green, border: Border.all(color: _C.black, width: 3), boxShadow: const [BoxShadow(color: _C.black, offset: Offset(4, 4))]),
                              child: const Text('Tambah Sender', style: TextStyle(color: _C.black, fontWeight: FontWeight.bold, fontFamily: 'Orbitron')),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: senderList.length,
                      itemBuilder: (context, index) {
                        final sender = Map<String, dynamic>.from(senderList[index]);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _C.white,
                            border: Border.all(color: _C.black, width: 4),
                            boxShadow: const [BoxShadow(color: _C.cyan, offset: Offset(6, 6))],
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(color: _C.yellow, border: Border.all(color: _C.black, width: 3)),
                                    child: Icon(FontAwesomeIcons.whatsapp.toIcon(), color: _C.black, size: 24),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(sender['sessionName'] ?? 'WhatsApp Sender', style: const TextStyle(color: _C.black, fontWeight: FontWeight.bold, fontFamily: 'Orbitron')),
                                        const SizedBox(height: 4),
                                        const Text('Connected', style: TextStyle(color: _C.green, fontWeight: FontWeight.bold, fontFamily: 'ShareTechMono', fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => _showDeleteConfirm(sender),
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(color: _C.red, border: Border.all(color: _C.black, width: 2)),
                                      child: const Icon(Icons.delete_outline_rounded, color: _C.white, size: 20),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              const Divider(color: _C.black, thickness: 2, height: 2),
                              const SizedBox(height: 16),
                              GestureDetector(
                                onTap: _fetchSenders,
                                child: Container(
                                  width: double.infinity,
                                  height: 44,
                                  decoration: BoxDecoration(color: _C.cyan, border: Border.all(color: _C.black, width: 3)),
                                  child: const Center(child: Text('REFRESH', style: TextStyle(color: _C.black, fontWeight: FontWeight.bold, fontFamily: 'Orbitron'))),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
      floatingActionButton: AnimatedBuilder(
        animation: _fabPulseCtrl,
        builder: (_, child) => Transform.scale(
          scale: _fabScale.value,
          child: GestureDetector(
            onTap: _showAddSenderDialog,
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: _C.pink,
                shape: BoxShape.circle,
                border: Border.all(color: _C.black, width: 4),
                boxShadow: const [BoxShadow(color: _C.black, offset: Offset(4, 4))],
              ),
              child: const Icon(Icons.add_rounded, color: _C.white, size: 32),
            ),
          ),
        ),
      ),
    );
  }
}