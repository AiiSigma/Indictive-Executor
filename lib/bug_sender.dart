// bug_sender.dart — HAND-DRAWN SKETCHBOOK EDITION
// ═══════════════════════════════════════════════════════════════════════════
// Redesain 1:1 dengan bahasa desain landing.dart (Hand-Drawn Clean Anime).
// Logika (fetch sender, pairing code, hapus sender) tidak berubah.
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'fa_icon_ext.dart';
import 'sketchbook.dart';
import 'urlpanel/constants.dart';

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
    if (!mounted) return;
    showSkToast(context, msg, isError: error);
  }

  void _showAddSenderDialog() {
    final phoneCtrl = TextEditingController();
    showSketchDialog(
      context: context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Tambah Sender', style: skTitle(18)),
          const SizedBox(height: 6),
          Text('Masukkan nomor WhatsApp yang ingin dipasangkan.',
              style: skBody(12.5, color: Sk.inkSoft)),
          const SizedBox(height: 18),
          SketchField(
            controller: phoneCtrl,
            keyboard: TextInputType.phone,
            hint: '628xxx',
            icon: Icons.phone_iphone_rounded,
          ),
          const SizedBox(height: 22),
          Row(children: [
            Expanded(
              child: SketchButton(
                bg: Sk.paperTint,
                label: 'Batal',
                fontSize: 12.5,
                onTap: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SketchButton(
                bg: Sk.green,
                label: 'Generate',
                fontSize: 12.5,
                onTap: () {
                  final num = phoneCtrl.text.trim();
                  if (num.isEmpty) {
                    _toast('Masukkan nomor telepon', error: true);
                    return;
                  }
                  Navigator.pop(context);
                  _addSender(num);
                },
              ),
            ),
          ]),
        ],
      ),
    );
  }

  void _showPairingCodeDialog(String number, String code) {
    showSketchDialog(
      context: context,
      barrierDismissible: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: ShapeDecoration(
              color: Sk.blueSoft,
              shape: SkBorder.pill(2.6),
              shadows: const [
                BoxShadow(color: Sk.ink, offset: Offset(2.5, 3)),
              ],
            ),
            child: const Icon(
              Icons.phonelink_lock_rounded,
              color: Sk.ink,
              size: 30,
            ),
          ),
          const SizedBox(height: 14),
          Text('KODE PAIRING', style: skTitle(18)),
          const SizedBox(height: 5),
          Text('Nomor: $number',
              style: skMono(12, color: Sk.inkSoft, weight: FontWeight.w700)),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: ShapeDecoration(
              color: Sk.yellow,
              shape: SkBorder.pill(3.0),
              shadows: const [BoxShadow(color: Sk.ink, offset: Offset(4, 5))],
            ),
            child: Text(
              code,
              textAlign: TextAlign.center,
              style: skMono(26, weight: FontWeight.w700, spacing: 8),
            ),
          ),
          const SizedBox(height: 14),
          SketchButton(
            bg: Sk.paperTint,
            icon: Icons.copy_rounded,
            label: 'SALIN KODE',
            fontSize: 12.5,
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: code));
              _toast('Kode disalin!');
            },
          ),
          const SizedBox(height: 10),
          SketchButton(
            bg: Sk.blue,
            textColor: Sk.paperSolid,
            iconColor: Sk.paperSolid,
            icon: Icons.check_rounded,
            label: 'SELESAI',
            fontSize: 12.5,
            onTap: () {
              Navigator.pop(context);
              _fetchSenders();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showDeleteConfirm(Map<String, dynamic> sender) async {
    final confirmed = await showSketchDialog<bool>(
      context: context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: ShapeDecoration(
              color: Sk.coral,
              shape: SkBorder.pill(2.6),
              shadows: const [
                BoxShadow(color: Sk.ink, offset: Offset(2.5, 3)),
              ],
            ),
            child: const Icon(
              Icons.delete_forever_rounded,
              color: Sk.paperSolid,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text('Hapus Sender?', style: skTitle(18)),
          const SizedBox(height: 8),
          Text(
            "Sender '${sender['sessionName'] ?? sender['id']}' akan dihapus permanen.",
            textAlign: TextAlign.center,
            style: skBody(13, color: Sk.inkSoft, height: 1.4),
          ),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
              child: SketchButton(
                bg: Sk.paperTint,
                label: 'Batal',
                fontSize: 12.5,
                onTap: () => Navigator.pop(context, false),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SketchButton(
                bg: Sk.coral,
                textColor: Sk.paperSolid,
                iconColor: Sk.paperSolid,
                label: 'Hapus',
                fontSize: 12.5,
                onTap: () => Navigator.pop(context, true),
              ),
            ),
          ]),
        ],
      ),
    );
    if (confirmed == true) _deleteSender(sender['id']);
  }

  @override
  Widget build(BuildContext context) {
    return SketchScaffold(
      title: 'BUG SENDER',
      actions: [
        GestureDetector(
          onTap: isLoading ? null : _fetchSenders,
          child: Container(
            width: 40,
            height: 40,
            decoration: ShapeDecoration(
              color: Sk.paperSolid,
              shape: SkBorder.pill(2.2),
              shadows: const [BoxShadow(color: Sk.ink, offset: Offset(2, 2.5))],
            ),
            child: const Icon(Icons.refresh_rounded, color: Sk.ink, size: 19),
          ),
        ),
        const SizedBox(width: 6),
      ],
      fab: AnimatedBuilder(
        animation: _fabPulseCtrl,
        builder: (_, child) => Transform.scale(
          scale: _fabScale.value,
          child: child,
        ),
        child: GestureDetector(
          onTap: _showAddSenderDialog,
          child: Container(
            width: 60,
            height: 60,
            decoration: ShapeDecoration(
              color: Sk.yellow,
              shape: SkBorder.pill(3.0),
              shadows: const [BoxShadow(color: Sk.ink, offset: Offset(4, 5))],
            ),
            child: const Icon(Icons.add_rounded, color: Sk.ink, size: 30),
          ),
        ),
      ),
      body: isLoading && senderList.isEmpty
          ? const Center(
              child: SizedBox(
                width: 30,
                height: 30,
                child: CircularProgressIndicator(
                  color: Sk.ink,
                  strokeWidth: 3,
                ),
              ),
            )
          : errorMessage != null && senderList.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      errorMessage!,
                      textAlign: TextAlign.center,
                      style: skBody(14, color: Sk.inkSoft, height: 1.5),
                    ),
                  ),
                )
              : senderList.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: ShapeDecoration(
                                color: Sk.paperSolid,
                                shape: SkBorder.pill(2.8),
                                shadows: const [
                                  BoxShadow(color: Sk.ink, offset: Offset(4, 5)),
                                ],
                              ),
                              child: const Icon(
                                Icons.sensors_off_rounded,
                                color: Sk.inkSoft,
                                size: 40,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text('Belum Ada Sender', style: skTitle(18)),
                            const SizedBox(height: 24),
                            SketchButton(
                              bg: Sk.green,
                              icon: Icons.add_rounded,
                              label: 'TAMBAH SENDER',
                              onTap: _showAddSenderDialog,
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                      itemCount: senderList.length,
                      itemBuilder: (context, index) {
                        final sender = Map<String, dynamic>.from(senderList[index]);
                        return SketchCard(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: ShapeDecoration(
                                      color: Sk.yellow,
                                      shape: SkBorder.pill(2.6),
                                    ),
                                    child: Icon(
                                      FontAwesomeIcons.whatsapp.toIcon(),
                                      color: Sk.ink,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 13),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          sender['sessionName'] ?? 'WhatsApp Sender',
                                          style: skTitle(13.5, height: 1.2),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          'Connected',
                                          style: skMono(
                                            11,
                                            color: Sk.green,
                                            weight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () => _showDeleteConfirm(sender),
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: ShapeDecoration(
                                        color: Sk.coral,
                                        shape: SkBorder.pill(2.0),
                                        shadows: const [
                                          BoxShadow(color: Sk.ink, offset: Offset(2, 2.5)),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: Sk.paperSolid,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              SketchButton(
                                bg: Sk.blueSoft,
                                icon: Icons.refresh_rounded,
                                label: 'REFRESH',
                                fontSize: 12,
                                onTap: _fetchSenders,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
    );
  }
}
