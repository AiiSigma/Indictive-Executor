// home_page.dart — INDICTIVE CORE (SKETCHBOOK TACTICAL NOTEBOOK EDITION)
// ═══════════════════════════════════════════════════════════════════════════
// Porting 1:1 dari mockup HTML "SYAHID V5 — Sketchbook Tactical Notebook"
// ✅ Logika API (/checkSender, /getActiveSenders, /sendBug), Validasi & Role UTUH 100%
// ✅ Buku Catatan Payload Flip-Sheet (geser kiri/kanan + indikator halaman)
// ✅ Paraf Otorisasi (Signature Pad) langsung eksekusi saat jari dilepas
// ✅ Dioptimalkan untuk performa 60/120 FPS di perangkat mobile
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;

import 'fa_icon_ext.dart';
import 'urlpanel/constants.dart';

// ═══════════════════════════════════════════════════════════════════════════
// SKETCHBOOK PALETTE — persis dari :root CSS mockup HTML
// ═══════════════════════════════════════════════════════════════════════════
class _C {
  static const paper = Color(0xFFFDFBF7); // --paper
  static const paperDark = Color(0xFFF3EFE6); // --paper-dark
  static const desk = Color(0xFFE5DEC9); // --desk
  static const ink = Color(0xFF1E1E24); // --ink
  static const inkSoft = Color(0xFF4A4A55); // --ink-soft
  static const inkDim = Color(0xFF7C7C8A); // --ink-dim
  static const white = Color(0xFFFFFFFF);

  // Palet Spidol & Stabilo
  static const yellow = Color(0xFFFFE66D);
  static const green = Color(0xFF7AE582);
  static const pink = Color(0xFFFF85A1);
  static const purple = Color(0xFFB388EB);
  static const blue = Color(0xFF64DFDF);
  static const orange = Color(0xFFFFB563);
  static const cyan = Color(0xFF80FFDB);
  static const red = Color(0xFFFF6B6B);
}

// ═══ LOG ENTRY — untuk Chalkboard Console Panel ═══
class LogEntry {
  final DateTime time;
  final String level; // INFO | OK | WARN | ERROR | DEBUG
  final String message;
  const LogEntry({
    required this.time,
    required this.level,
    required this.message,
  });
}

Color _roleColor(String role) {
  switch (role.toLowerCase()) {
    case 'owner':
      return _C.orange;
    case 'vip':
      return _C.yellow;
    default:
      return _C.cyan;
  }
}

class HomePage extends StatefulWidget {
  final String username;
  final String password;
  final String sessionKey;
  final List<Map<String, dynamic>> listBug;
  final String role;
  final String expiredDate;
  final String initialBugMode;
  final bool isVip;

  const HomePage({
    super.key,
    required this.username,
    required this.password,
    required this.sessionKey,
    required this.listBug,
    this.isVip = false,
    required this.role,
    required this.expiredDate,
    this.initialBugMode = 'number',
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _consoleScrollCtrl = ScrollController();
  final GlobalKey _consoleKey = GlobalKey();

  String selectedBugId = '';
  String _bugMode = 'number'; // 'number' | 'group'
  String _senderType = 'private'; // 'private' | 'global'
  bool _isSending = false;
  String? _responseMsg;

  // State buku catatan payload (Flip-Sheet)
  int _currentBookIndex = 0;
  double _sheetDragDx = 0.0;
  bool _isSheetDragging = false;
  int _flipDirection = 0; // 1 = next, -1 = prev, 0 = none

  // Chalkboard Console state
  final List<LogEntry> _logs = [];
  bool _consoleExpanded = true;
  static const int _maxLogs = 100;

  // Global Senders state
  List<String> _globalSenders = [];
  bool _isLoadingSenders = false;
  bool _sendersLoadError = false;

  // Entrance & Result Banner animation
  late AnimationController _entranceCtrl;
  late AnimationController _resultCtrl;
  late Animation<double> _entrance;
  late Animation<double> _resultFade;
  late Animation<Offset> _resultSlide;

  bool get canAccessGlobalSender {
    final r = widget.role.toLowerCase();
    return r == 'owner' || (r == 'member' && widget.isVip);
  }

  bool get isVerifiedUser => widget.role.toLowerCase() == 'owner';

  bool get showSenderTypeSection => true;

  List<Map<String, dynamic>> get _filteredBugs {
    return widget.listBug.where((b) {
      final t = (b['type'] ?? '').toString().toLowerCase();
      final isGrub = b['bug_id'] == 'grub';
      if (_bugMode == 'group') {
        return t == 'group' || isGrub;
      }
      return t == 'number' || (t != 'group' && !isGrub);
    }).toList();
  }

  void _resetSelectedBug() {
    final filtered = _filteredBugs;
    _currentBookIndex = 0;
    _sheetDragDx = 0.0;
    _flipDirection = 0;
    selectedBugId = filtered.isNotEmpty
        ? (filtered[0]['bug_id'] ?? '').toString()
        : '';
  }

  @override
  void initState() {
    super.initState();
    _bugMode = widget.initialBugMode == 'group' ? 'group' : 'number';
    _resetSelectedBug();

    if (!canAccessGlobalSender) {
      _senderType = 'private';
    }

    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _entrance = CurvedAnimation(
      parent: _entranceCtrl,
      curve: Curves.easeOutCubic,
    );

    _resultCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _resultFade = CurvedAnimation(parent: _resultCtrl, curve: Curves.easeOut);
    _resultSlide = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _resultCtrl, curve: Curves.easeOutBack));

    _entranceCtrl.forward();

    if (canAccessGlobalSender) {
      _loadGlobalSenders();
    }
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _resultCtrl.dispose();
    _inputCtrl.dispose();
    _consoleScrollCtrl.dispose();
    super.dispose();
  }

  // ═════════════════════════════════════════════════════════════════════════
  // TOAST STICKY NOTE (persis showToast() di HTML)
  // ═════════════════════════════════════════════════════════════════════════
  void _showToast(String msg) {
    if (!mounted) return;
    final overlay = OverlayEntry(builder: (_) => _SketchToast(msg: msg));
    Overlay.of(context, rootOverlay: true).insert(overlay);
    Future.delayed(const Duration(milliseconds: 2200), overlay.remove);
  }

  // ═════════════════════════════════════════════════════════════════════════
  // LOG HELPERS
  // ═════════════════════════════════════════════════════════════════════════
  void _log(String level, String message) {
    if (!mounted) return;
    setState(() {
      _logs.add(LogEntry(time: DateTime.now(), level: level, message: message));
      if (_logs.length > _maxLogs) _logs.removeAt(0);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_consoleScrollCtrl.hasClients) {
        _consoleScrollCtrl.animateTo(
          _consoleScrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _redactKey(String key) {
    if (key.length <= 6) return '***';
    return '${key.substring(0, 3)}***${key.substring(key.length - 3)}';
  }

  void _scrollToConsole() {
    final ctx = _consoleKey.currentContext;
    if (ctx == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOut,
        alignment: 0.1,
      );
    });
  }

  // ═════════════════════════════════════════════════════════════════════════
  // MODE & INPUT HANDLERS (dengan Auto-Detect NUMBER <-> GROUP seperti HTML)
  // ═════════════════════════════════════════════════════════════════════════
  void _setBugMode(String mode, {bool preserveInput = false}) {
    if (_bugMode == mode && preserveInput) return;
    setState(() {
      _bugMode = mode;
      if (!preserveInput) {
        _inputCtrl.clear();
      }
      _resetSelectedBug();
    });
  }

  void _handleTargetInput(String val) {
    final trimmed = val.trim();
    if (trimmed.contains('chat.whatsapp.com/') && _bugMode != 'group') {
      _setBugMode('group', preserveInput: true);
      _showToast('Auto-deteksi: Beralih ke tab GROUP');
      return;
    } else if (RegExp(r'^\+?\d{8,}$')
            .hasMatch(trimmed.replaceAll(RegExp(r'[\s-]'), '')) &&
        _bugMode != 'number') {
      _setBugMode('number', preserveInput: true);
      _showToast('Auto-deteksi: Beralih ke tab NUMBER');
      return;
    }
    setState(() {});
  }

  Future<void> _pasteFromClipboard() async {
    try {
      final clip = await Clipboard.getData(Clipboard.kTextPlain);
      final text = clip?.text?.trim() ?? '';
      if (text.isNotEmpty) {
        _inputCtrl.text = text;
        _inputCtrl.selection = TextSelection.fromPosition(
          TextPosition(offset: text.length),
        );
        _handleTargetInput(text);
        _showToast('Berhasil menempel target dari clipboard');
        return;
      }
    } catch (_) {}
    _showToast('Clipboard kosong');
  }

  // ═════════════════════════════════════════════════════════════════════════
  // LOAD GLOBAL SENDERS
  // ═════════════════════════════════════════════════════════════════════════
  Future<void> _loadGlobalSenders() async {
    if (!canAccessGlobalSender) return;
    setState(() {
      _isLoadingSenders = true;
      _sendersLoadError = false;
    });
    try {
      final res = await http
          .get(
            Uri.parse(
              '$kServerBaseUrl/getActiveSenders?key=${widget.sessionKey}',
            ),
          )
          .timeout(const Duration(seconds: 10));
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['senders'] != null) {
        if (mounted) {
          setState(() {
            _globalSenders = List<String>.from(data['senders']);
            _sendersLoadError = false;
          });
        }
      } else if (mounted) {
        setState(() {
          _globalSenders = [];
          _sendersLoadError = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _globalSenders = [];
          _sendersLoadError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _isLoadingSenders = false);
    }
  }

  // ═════════════════════════════════════════════════════════════════════════
  // VALIDASI SENDER — PRIVATE via /checkSender, GLOBAL via /getActiveSenders
  // ═════════════════════════════════════════════════════════════════════════
  Future<bool> _validateSender() async {
    if (_senderType == 'private') {
      return _validatePrivateSender();
    }
    return _validateGlobalSender();
  }

  Future<bool> _validatePrivateSender() async {
    final key = widget.sessionKey.trim();

    if (key.isEmpty) {
      _log('ERROR', '✗ Session key kosong');
      _showAlert(
        'SESSION TIDAK VALID',
        'Session key kamu kosong.\n'
            'Silakan login ulang untuk mendapatkan session yang valid.',
      );
      return false;
    }

    try {
      _log('DEBUG', 'GET /checkSender?key=${_redactKey(key)}');
      final res = await http
          .get(Uri.parse('$kServerBaseUrl/checkSender?key=$key'))
          .timeout(const Duration(seconds: 10));

      if (res.statusCode == 404) {
        if (key.length < 8) {
          _log('ERROR', '✗ Session key tidak valid (fallback 404)');
          _showAlert(
            'SESSION TIDAK VALID',
            'Session key terlihat tidak valid.\nSilakan login ulang.',
          );
          return false;
        }
        _log('OK', '✓ Sender private aktif (fallback)');
        return true;
      }

      final data = jsonDecode(res.body);
      if (data['valid'] != true) {
        _log('ERROR', '✗ Session tidak dikenal server');
        _showAlert(
          'SESSION TIDAK VALID',
          'Server tidak mengenali session kamu.\nSilakan login ulang.',
        );
        return false;
      }

      final privateInfo = data['private'] ?? {};
      final paired = privateInfo['paired'] == true;

      if (!paired) {
        _log('ERROR', '✗ Sender private belum pairing');
        _showAlert(
          'SENDER PRIVATE BELUM AKTIF',
          'Session kamu belum ter-pairing dengan WhatsApp.\n\n'
              'Silakan pairing terlebih dahulu melalui menu Manage Sender / Scan QR, '
              'lalu coba kirim bug lagi.',
        );
        return false;
      }
      _log('OK', '✓ Sender private aktif');
      return true;
    } catch (e) {
      _log('ERROR', '✗ Gagal cek sender: ${e.runtimeType}');
      _showAlert(
        'GAGAL CEK SENDER PRIVATE',
        'Tidak bisa memverifikasi status sender.\n'
            'Periksa koneksi internet kamu lalu coba lagi.',
      );
      return false;
    }
  }

  Future<bool> _validateGlobalSender() async {
    if (!canAccessGlobalSender) {
      _log('ERROR', '✗ Role tidak boleh akses sender global');
      _showAlert(
        'AKSES DITOLAK',
        'Role kamu tidak bisa menggunakan Global Sender.\nGunakan mode PRIVATE.',
      );
      return false;
    }

    setState(() => _isLoadingSenders = true);
    try {
      _log(
        'DEBUG',
        'GET /getActiveSenders?key=${_redactKey(widget.sessionKey)}',
      );
      final res = await http
          .get(
            Uri.parse(
              '$kServerBaseUrl/getActiveSenders?key=${widget.sessionKey}',
            ),
          )
          .timeout(const Duration(seconds: 10));
      final data = jsonDecode(res.body);
      final senders = (data['valid'] == true && data['senders'] != null)
          ? List<String>.from(data['senders'])
          : <String>[];

      if (mounted) {
        setState(() {
          _globalSenders = senders;
          _sendersLoadError = false;
        });
      }

      if (senders.isEmpty) {
        _log('ERROR', '✗ Sender global tidak aktif (0 sender)');
        _showAlert(
          'SENDER GLOBAL TIDAK AKTIF',
          'Belum ada sender global yang aktif saat ini.\n\n'
              'Silakan hubungi Owner untuk mengaktifkan sender, '
              'atau ganti ke mode PRIVATE.',
        );
        return false;
      }
      _log('OK', '✓ Sender global aktif (${senders.length} sender)');
      return true;
    } catch (e) {
      if (mounted) {
        setState(() {
          _globalSenders = [];
          _sendersLoadError = true;
        });
      }
      _log('ERROR', '✗ Gagal cek sender global: ${e.runtimeType}');
      _showAlert(
        'GAGAL CEK SENDER GLOBAL',
        'Tidak bisa memverifikasi status sender global.\n'
            'Periksa koneksi internet kamu lalu coba lagi.',
      );
      return false;
    } finally {
      if (mounted) setState(() => _isLoadingSenders = false);
    }
  }

  // ═════════════════════════════════════════════════════════════════════════
  // VALIDASI TARGET -> BUKA LEMBAR PARAF OTORISASI (SIGNATURE PAD)
  // ═════════════════════════════════════════════════════════════════════════
  Future<void> _onLaunchPressed() async {
    if (_isSending) return;

    final rawInput = _inputCtrl.text.trim();
    final key = widget.sessionKey;
    final isGroup = _bugMode == 'group';

    _log(
      'INFO',
      '→ Menyiapkan bug "$selectedBugId" (${isGroup ? 'GROUP' : 'NUMBER'}) $rawInput',
    );
    _scrollToConsole();

    if (key.trim().isEmpty) {
      _log('ERROR', '✗ Session key kosong');
      _showAlert(
        'SESSION TIDAK VALID',
        'Session key kosong. Silakan login ulang.',
      );
      return;
    }

    if (widget.listBug.isEmpty) {
      _log('ERROR', '✗ Tidak ada payload bug');
      _showAlert(
        'PAYLOAD KOSONG',
        'Tidak ada payload bug yang tersedia untuk dikirim.',
      );
      return;
    }

    if (isGroup) {
      if (!RegExp(r'chat\.whatsapp\.com/[A-Za-z0-9]{20,}').hasMatch(rawInput)) {
        _log('WARN', '⚠ Link grup tidak valid: $rawInput');
        _showAlert(
          'Link Grup Tidak Valid',
          'Format yang benar:\nhttps://chat.whatsapp.com/xxxxx',
        );
        return;
      }
      _log('OK', '✓ Link grup valid');
    } else {
      if (formatPhone(rawInput) == null) {
        _log('WARN', '⚠ Nomor tidak valid: $rawInput');
        _showAlert(
          'Nomor Tidak Valid',
          'Gunakan format internasional.\nContoh: +62812xxxxxxxx',
        );
        return;
      }
      _log('OK', '✓ Nomor valid: $rawInput');
    }

    if (selectedBugId.isEmpty) {
      _log('WARN', '⚠ Belum ada bug dipilih');
      _showAlert('Pilih Bug', 'Silakan pilih payload bug terlebih dahulu.');
      return;
    }

    _log('INFO', '→ Validasi sender ($_senderType)...');
    final senderValid = await _validateSender();
    if (!senderValid) {
      _log('WARN', '⚠ Sender tidak valid — dibatalkan');
      return;
    }

    if (!mounted) return;
    final bugs = _filteredBugs;
    final found = bugs.firstWhere(
      (b) => b['bug_id'] == selectedBugId,
      orElse: () => {'bug_name': selectedBugId.toUpperCase()},
    );
    final bugLabel = (found['bug_name'] ?? selectedBugId).toString();
    final shortTarget = isGroup ? 'GRUP WHATSAPP' : rawInput;

    // Tampilkan overlay Paraf Otorisasi; setelah user selesai tanda tangan & lepas jari -> langsung kirim!
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0xB81E1E24),
      builder: (dialogCtx) => _SignatureAuthorizationModal(
        targetSummary: '$bugLabel → $shortTarget',
        onCancel: () {
          Navigator.of(dialogCtx).pop();
          _log('WARN', '⚠ Pengiriman dibatalkan sebelum tanda tangan');
        },
        onSignedAndExecute: () async {
          _log('OK', '✓ Paraf otorisasi diverifikasi');
          await _executeSendBug(rawInput: rawInput, isGroup: isGroup);
          if (dialogCtx.mounted && Navigator.of(dialogCtx).canPop()) {
            Navigator.of(dialogCtx).pop();
          }
        },
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // EKSEKUSI KIRIM BUG KE API /sendBug
  // ═════════════════════════════════════════════════════════════════════════
  Future<void> _executeSendBug({
    required String rawInput,
    required bool isGroup,
  }) async {
    final key = widget.sessionKey;
    setState(() {
      _isSending = true;
      _responseMsg = null;
    });
    _resultCtrl.reset();

    try {
      final params = <String, String>{
        'key': key,
        'bug': selectedBugId,
        'senderMode': (canAccessGlobalSender && _senderType == 'global')
            ? 'global'
            : 'private',
      };

      if (isGroup) {
        params['grouplink'] = rawInput;
      } else {
        params['target'] = rawInput;
      }

      final url = Uri.parse(
        '$kServerBaseUrl/sendBug',
      ).replace(queryParameters: params);
      _log(
        'DEBUG',
        'GET /sendBug?bug=$selectedBugId&key=${_redactKey(key)}&senderMode=${params['senderMode']}',
      );
      final sw = Stopwatch()..start();
      final res = await http.get(url).timeout(const Duration(seconds: 20));
      sw.stop();
      _log('INFO', '← ${res.statusCode} (${sw.elapsedMilliseconds}ms)');
      final data = jsonDecode(res.body);

      if (data['senderNotReady'] == true) {
        final stype = (data['senderType'] ?? 'private').toString();
        final msgNotReady =
            data['message']?.toString() ??
            (stype == 'global'
                ? 'Sender global belum aktif.'
                : 'Sender private belum aktif. Silakan pairing terlebih dahulu.');
        _log('ERROR', '✗ Sender $stype belum aktif');
        _setResponse('error', msgNotReady);
        _showAlert(
          stype == 'global'
              ? 'SENDER GLOBAL BELUM AKTIF'
              : 'SENDER PRIVATE BELUM AKTIF',
          msgNotReady,
        );
        return;
      }

      if (data['valid'] == false) {
        final err = (data['message'] ?? 'Gagal mengirim.').toString();
        _log('ERROR', '✗ $err');
        _setResponse('error', err);
      } else if (data['sended'] == true) {
        final label = isGroup ? 'grup target' : rawInput;
        _log('OK', '✓ Bug "$selectedBugId" terkirim ke $label');
        _setResponse(
          'success',
          'Berhasil! Bug "$selectedBugId" dikirim ke $label [${data['role'] ?? widget.role}]',
        );
        _inputCtrl.clear();
      } else {
        _log('ERROR', '✗ Server maintenance / response tidak dikenali');
        _setResponse('error', 'Gagal mengirim. Server maintenance.');
      }
    } on Exception catch (e) {
      final msg = e.toString().contains('TimeoutException')
          ? 'Request timeout. Periksa koneksi internet.'
          : 'Koneksi error. Periksa jaringan dan coba lagi.';
      _log('ERROR', '✗ ${e.runtimeType}: $e');
      _setResponse('error', msg);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _setResponse(String type, String msg) {
    if (!mounted) return;
    setState(() => _responseMsg = '$type|$msg');
    _resultCtrl.forward(from: 0);
  }

  String? formatPhone(String s) {
    final c = s.replaceAll(RegExp(r'[^\d+]'), '');
    return (c.startsWith('+') && c.length >= 8) ? c : null;
  }

  // ═════════════════════════════════════════════════════════════════════════
  // SKETCHBOOK ALERT DIALOG (persis #alertModal di HTML)
  // ═════════════════════════════════════════════════════════════════════════
  void _showAlert(String title, String msg) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0xB81E1E24),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Transform.rotate(
          angle: -0.8 * math.pi / 180,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                constraints: const BoxConstraints(maxWidth: 340),
                decoration: ShapeDecoration(
                  color: _C.paper,
                  shadows: const [
                    BoxShadow(color: _C.ink, offset: Offset(6, 7)),
                  ],
                  shape: _SketchBoardBorder(borderWidth: 3),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.rotate(
                      angle: 3 * math.pi / 180,
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: ShapeDecoration(
                          color: _C.red,
                          shadows: const [
                            BoxShadow(color: _C.ink, offset: Offset(2.5, 3)),
                          ],
                          shape: _WobblyCircleBorder(borderWidth: 2.5),
                        ),
                        child: const Icon(
                          Icons.warning_amber_rounded,
                          color: _C.white,
                          size: 30,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: _marker(18),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      msg,
                      textAlign: TextAlign.center,
                      style: _patrick(
                        15,
                        color: _C.inkSoft,
                        weight: FontWeight.w700,
                        height: 1.38,
                      ),
                    ),
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(),
                      child: Container(
                        width: double.infinity,
                        height: 48,
                        decoration: ShapeDecoration(
                          color: _C.yellow,
                          shadows: const [
                            BoxShadow(color: _C.ink, offset: Offset(3, 3.5)),
                          ],
                          shape: _SketchPillBorder(borderWidth: 2.5),
                        ),
                        child: Center(
                          child: Text('OK, MENGERTI', style: _marker(15)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Center(
                  child: _WashiTape(
                    width: 92,
                    height: 19,
                    colors: [Color(0xD9FF6B6B), Color(0xD9FFE66D)],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // BUILD UTAMA
  // ═════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.paper,
      body: Stack(
        children: [
          // Latar kertas sketchbook (1 batch drawPoints GPU)
          const Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _SketchPaperPainter()),
            ),
          ),

          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _buildTopNavBar(),
                Expanded(
                  child: FadeTransition(
                    opacity: _entrance,
                    child: SingleChildScrollView(
                      physics: _isSheetDragging
                          ? const NeverScrollableScrollPhysics()
                          : const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildProfileHeader(),
                          const SizedBox(height: 22),
                          _buildTargetAndSenderSection(),
                          const SizedBox(height: 22),
                          _buildPayloadNotebookCard(),
                          if (_responseMsg != null) ...[
                            const SizedBox(height: 20),
                            _buildResultBanner(),
                          ],
                          const SizedBox(height: 20),
                          Container(
                            key: _consoleKey,
                            child: _buildChalkboardConsole(),
                          ),
                          const SizedBox(height: 20),
                          _buildLaunchButton(),
                        ],
                      ),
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

  // ─── 0. TOP STICKY NOTEBOOK BAR ───
  Widget _buildTopNavBar() {
    return CustomPaint(
      painter: const _DashedBottomBorderPainter(
        color: Color(0x521E1E24),
        strokeWidth: 2.5,
      ),
      child: Container(
        color: _C.paper.withOpacity(0.94),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _SketchIconButton(
              bg: _C.white,
              icon: Icons.arrow_back_rounded,
              onTap: () => Navigator.of(context).pop(),
            ),
            Transform.rotate(
              angle: -1.0 * math.pi / 180,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                decoration: ShapeDecoration(
                  color: _C.yellow,
                  shadows: const [
                    BoxShadow(color: _C.ink, offset: Offset(2.5, 3)),
                  ],
                  shape: _SketchPillBorder(borderWidth: 2.5),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      bottom: 1,
                      left: 6,
                      right: 6,
                      height: 5,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0x8C7AE582),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    Text('BUG NOTEBOOK', style: _marker(13.5, spacing: 0.7)),
                  ],
                ),
              ),
            ),
            _SketchIconButton(
              bg: _C.cyan,
              icon: Icons.bolt_rounded,
              onTap: () => _showToast('Semua Payload Siap Digunakan'),
            ),
          ],
        ),
      ),
    );
  }

  // ─── 1. HEADER PROFILE CARD (SKETCHBOOK STYLE) ───
  Widget _buildProfileHeader() {
    final rColor = _roleColor(widget.role);
    return Transform.rotate(
      angle: -0.3 * math.pi / 180,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            decoration: ShapeDecoration(
              color: _C.white,
              shadows: const [BoxShadow(color: _C.ink, offset: Offset(4, 5))],
              shape: _SketchBoardBorder(borderWidth: 3),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Transform.rotate(
                      angle: -3 * math.pi / 180,
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: ShapeDecoration(
                          color: rColor,
                          shadows: const [
                            BoxShadow(color: _C.ink, offset: Offset(2.5, 3)),
                          ],
                          shape: _WobblyCircleBorder(borderWidth: 2.5),
                        ),
                        child: const Icon(
                          Icons.face,
                          size: 26,
                          color: _C.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  widget.username,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _marker(17, spacing: 0.4),
                                ),
                              ),
                              if (isVerifiedUser) ...[
                                const SizedBox(width: 6),
                                Transform.rotate(
                                  angle: 4 * math.pi / 180,
                                  child: const _ScallopedVerifiedBadge(
                                    size: 20,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 7,
                            runSpacing: 4,
                            children: [
                              _sketchTag(
                                widget.role.toUpperCase(),
                                rColor,
                                angle: -1.5,
                              ),
                              _sketchTag('SECURE', _C.green, angle: 1.0),
                              if (widget.isVip && !isVerifiedUser)
                                _sketchTag('VIP', _C.yellow, angle: -1.0),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                const _DashedDivider(color: Color(0x401E1E24)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'STATUS LISENSI AKTIF',
                      style: _gochi(
                        13,
                        color: _C.inkSoft,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _C.paperDark,
                        border: Border.all(color: _C.ink, width: 1.5),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.event_available_rounded,
                            size: 13,
                            color: _C.ink,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'EXP: ${widget.expiredDate}',
                            style: _gochi(
                              12,
                              color: _C.ink,
                              weight: FontWeight.w700,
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
          const Positioned(
            top: -10,
            left: 0,
            right: 0,
            child: Center(
              child: _WashiTape(
                width: 92,
                height: 19,
                colors: [Color(0xD9FFE66D), Color(0xC7FFB563)],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sketchTag(String text, Color bg, {double angle = 0}) {
    return Transform.rotate(
      angle: angle * math.pi / 180,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 1),
        decoration: ShapeDecoration(
          color: bg,
          shadows: const [BoxShadow(color: _C.ink, offset: Offset(1.5, 2))],
          shape: _SketchPillBorder(borderWidth: 2),
        ),
        child: Text(text, style: _marker(10, spacing: 0.5)),
      ),
    );
  }

  // ─── 2 & 3. NOTEBOOK INDEX TABS + LINED TARGET & SENDER CARD ───
  Widget _buildTargetAndSenderSection() {
    final isGroup = _bugMode == 'group';
    final modeColor = isGroup ? _C.blue : _C.red;
    final currentText = _inputCtrl.text.trim();

    return Column(
      children: [
        // Pembatas Buku (Index Tabs: NUMBER | GROUP)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: _buildIndexTab(
                  label: 'NUMBER',
                  icon: Icons.phone_android_rounded,
                  active: !isGroup,
                  activeColor: _C.yellow,
                  onTap: () => _setBugMode('number'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildIndexTab(
                  label: 'GROUP',
                  icon: Icons.groups_rounded,
                  active: isGroup,
                  activeColor: _C.blue,
                  onTap: () => _setBugMode('group'),
                ),
              ),
            ],
          ),
        ),

        // Kartu Target Bergaris Buku Catatan
        Container(
          width: double.infinity,
          decoration: ShapeDecoration(
            color: _C.white,
            shadows: const [BoxShadow(color: _C.ink, offset: Offset(4, 5))],
            shape: _SketchRadiusAltBorder(borderWidth: 3),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.elliptical(18, 22),
              topRight: Radius.elliptical(22, 14),
              bottomRight: Radius.elliptical(14, 22),
              bottomLeft: Radius.elliptical(22, 18),
            ),
            child: CustomPaint(
              painter: const _RuledLinesPainter(
                lineColor: Color(0x3864DFDF),
                step: 24,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Card
                    Row(
                      children: [
                        Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            color: modeColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: _C.ink, width: 2),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ATTACK SEQUENCE',
                              style: _marker(14.5, spacing: 0.6),
                            ),
                            const _ScribbleUnderline(
                              width: 145,
                              color: _C.pink,
                              strokeWidth: 3,
                            ),
                          ],
                        ),
                        const Spacer(),
                        Transform.rotate(
                          angle: 1.5 * math.pi / 180,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 2,
                            ),
                            decoration: ShapeDecoration(
                              color: modeColor,
                              shadows: const [
                                BoxShadow(
                                  color: _C.ink,
                                  offset: Offset(1.5, 2),
                                ),
                              ],
                              shape: _SketchPillBorder(borderWidth: 2),
                            ),
                            child: Text(
                              isGroup ? 'GROUP ATTACK' : 'NUMBER ATTACK',
                              style: _marker(
                                9.5,
                                color: isGroup ? _C.ink : _C.white,
                                spacing: 0.6,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 11),
                      child: _DashedDivider(color: Color(0x591E1E24)),
                    ),

                    // Label Field dengan Stabilo Miring
                    Row(
                      children: [
                        Transform.rotate(
                          angle: -6 * math.pi / 180,
                          child: Container(
                            width: 8,
                            height: 16,
                            decoration: BoxDecoration(
                              color: isGroup ? _C.blue : _C.yellow,
                              border: Border.all(color: _C.ink, width: 1.5),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          isGroup ? 'TARGET GROUP LINK' : 'TARGET NOMOR',
                          style: _marker(12, spacing: 0.8),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Kotak Input + Tombol PASTE
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              decoration: ShapeDecoration(
                                color: _C.paper,
                                shadows: const [
                                  BoxShadow(
                                    color: _C.ink,
                                    offset: Offset(2.5, 3),
                                  ),
                                ],
                                shape: _SketchRadiusAltBorder(borderWidth: 2.5),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isGroup
                                        ? Icons.link_rounded
                                        : Icons.phone_android_rounded,
                                    size: 19,
                                    color: _C.inkSoft,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: TextField(
                                      controller: _inputCtrl,
                                      onChanged: _handleTargetInput,
                                      keyboardType: isGroup
                                          ? TextInputType.url
                                          : TextInputType.phone,
                                      style: _mono(
                                        13.5,
                                        weight: FontWeight.w700,
                                      ),
                                      cursorColor: _C.ink,
                                      decoration: InputDecoration(
                                        hintText: isGroup
                                            ? 'https://chat.whatsapp.com/xxxxx'
                                            : 'Contoh: +62812xxxxxxxx',
                                        hintStyle: _patrick(
                                          14,
                                          color: _C.inkDim,
                                        ),
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              vertical: 11,
                                            ),
                                      ),
                                    ),
                                  ),
                                  if (currentText.isNotEmpty)
                                    GestureDetector(
                                      onTap: () {
                                        _inputCtrl.clear();
                                        setState(() {});
                                      },
                                      child: const Icon(
                                        Icons.cancel_rounded,
                                        size: 18,
                                        color: _C.red,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _pasteFromClipboard,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                              ),
                              decoration: ShapeDecoration(
                                color: _C.cyan,
                                shadows: const [
                                  BoxShadow(
                                    color: _C.ink,
                                    offset: Offset(2.5, 3),
                                  ),
                                ],
                                shape: _NodeIconBorder(borderWidth: 2.5),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.content_paste_rounded,
                                    size: 15,
                                    color: _C.ink,
                                  ),
                                  const SizedBox(width: 4),
                                  Text('PASTE', style: _marker(10.5)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),
                    Text(
                      currentText.isEmpty
                          ? (isGroup
                                ? '✎ menunggu link grup WhatsApp...'
                                : '✎ menunggu input target...')
                          : (isGroup
                                ? '✓ grup siap: $currentText'
                                : '✓ target siap: $currentText'),
                      style: _gochi(
                        13,
                        color: currentText.isEmpty
                            ? _C.inkDim
                            : const Color(0xFF2B9348),
                        weight: FontWeight.w700,
                      ),
                    ),

                    // SENDER TYPE TERGABUNG DI DALAM ATTACK SEQUENCE
                    if (showSenderTypeSection) ...[
                      const SizedBox(height: 14),
                      const _DashedDivider(color: Color(0x521E1E24)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Transform.rotate(
                            angle: -6 * math.pi / 180,
                            child: Container(
                              width: 8,
                              height: 16,
                              decoration: BoxDecoration(
                                color: _C.cyan,
                                border: Border.all(color: _C.ink, width: 1.5),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'SENDER TYPE',
                            style: _marker(12, spacing: 0.8),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _buildSenderOption(
                              label: 'PRIVATE',
                              icon: FontAwesomeIcons.userSecret.toIcon(),
                              active: _senderType == 'private',
                              subtitle: 'My Session',
                              onTap: () =>
                                  setState(() => _senderType = 'private'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildSenderOption(
                              label: 'GLOBAL',
                              icon: FontAwesomeIcons.globe.toIcon(),
                              active: _senderType == 'global',
                              disabled: !canAccessGlobalSender,
                              subtitle: !canAccessGlobalSender
                                  ? 'VIP Only'
                                  : _isLoadingSenders
                                  ? '...'
                                  : _sendersLoadError
                                  ? 'Load Error'
                                  : '${_globalSenders.length} Active',
                              onTap: () {
                                if (!canAccessGlobalSender) {
                                  _showAlert(
                                    'AKSES TERKUNCI',
                                    'Fitur Global Sender khusus VIP / Owner.',
                                  );
                                  return;
                                }
                                setState(() => _senderType = 'global');
                                _loadGlobalSenders();
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIndexTab({
    required String label,
    required IconData icon,
    required bool active,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        transform: Matrix4.translationValues(0, active ? 2 : 5, 0),
        padding: const EdgeInsets.fromLTRB(10, 9, 10, 11),
        decoration: BoxDecoration(
          color: active ? activeColor : _C.paperDark,
          border: const Border(
            top: BorderSide(color: _C.ink, width: 3),
            left: BorderSide(color: _C.ink, width: 3),
            right: BorderSide(color: _C.ink, width: 3),
          ),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.elliptical(16, 18),
            topRight: Radius.elliptical(20, 16),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: active ? _C.ink : _C.inkSoft,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: _marker(
                12.5,
                color: active ? _C.ink : _C.inkSoft,
                spacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSenderOption({
    required String label,
    required IconData icon,
    required bool active,
    required String subtitle,
    required VoidCallback onTap,
    bool disabled = false,
  }) {
    return Transform.rotate(
      angle: active ? -0.8 * math.pi / 180 : 0,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: ShapeDecoration(
            color: disabled
                ? _C.paperDark
                : (active ? _C.cyan : _C.paper),
            shadows: const [BoxShadow(color: _C.ink, offset: Offset(2.5, 3))],
            shape: _SketchRadiusAltBorder(borderWidth: 2.5),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 14,
                    color: disabled ? _C.inkDim : _C.ink,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: _marker(
                      12.5,
                      color: disabled ? _C.inkDim : _C.ink,
                      spacing: 0.6,
                    ),
                  ),
                  if (disabled) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.lock_rounded, size: 12, color: _C.inkDim),
                  ],
                ],
              ),
              const SizedBox(height: 7),
              Container(
                width: 20,
                height: 20,
                decoration: ShapeDecoration(
                  color: active ? _C.green : _C.white,
                  shadows: active
                      ? const [
                          BoxShadow(color: _C.ink, offset: Offset(1.5, 1.5)),
                        ]
                      : null,
                  shape: _WobblyCircleBorder(borderWidth: 2),
                ),
                child: active
                    ? const Icon(Icons.check_rounded, size: 13, color: _C.ink)
                    : null,
              ),
              const SizedBox(height: 7),
              Text(
                subtitle,
                style: _gochi(
                  12.5,
                  color: disabled ? _C.inkDim : _C.inkSoft,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── 4. SKETCHBOOK NOTEBOOK FLIP-SHEET PAYLOAD PICKER ───
  static const List<Color> _tagPalette = [
    _C.pink,
    _C.orange,
    _C.blue,
    _C.purple,
    _C.cyan,
    _C.yellow,
  ];

  void _flipBookPage(int step) {
    final bugs = _filteredBugs;
    if (bugs.length <= 1) return;
    setState(() {
      _flipDirection = step > 0 ? 1 : -1;
      _currentBookIndex = (_currentBookIndex + step + bugs.length) % bugs.length;
      _sheetDragDx = 0.0;
    });
  }

  void _goToBookPage(int idx) {
    if (idx == _currentBookIndex) return;
    setState(() {
      _flipDirection = idx > _currentBookIndex ? 1 : -1;
      _currentBookIndex = idx;
      _sheetDragDx = 0.0;
    });
  }

  void _selectBug(Map<String, dynamic> bug) {
    final id = (bug['bug_id'] ?? '').toString();
    final name = (bug['bug_name'] ?? id).toString();
    setState(() {
      selectedBugId = id;
    });
    _showToast('Payload "$name" dipilih!');
  }

  String _resolveBugTag(Map<String, dynamic> bug, bool isGroup) {
    final customTag = (bug['tag'] ?? '').toString().trim();
    if (customTag.isNotEmpty) return customTag.toUpperCase();
    final name = (bug['bug_name'] ?? '').toString().toUpperCase();
    if (name.contains('DELAY')) return 'HEAVY LAG';
    if (name.contains('FREEZE') || name.contains('UI')) return 'UI LOCK';
    if (name.contains('INVIS')) return 'STEALTH MODE';
    if (name.contains('IOS')) return 'APPLE TARGET';
    if (name.contains('BLANK')) return 'OVERFLOW';
    if (isGroup) return 'MASS RAID';
    return 'CRASH ENGINE';
  }

  String _resolveBugDesc(Map<String, dynamic> bug, bool isGroup) {
    final customDesc = (bug['desc'] ?? bug['description'] ?? '')
        .toString()
        .trim();
    if (customDesc.isNotEmpty) return customDesc;
    final name = (bug['bug_name'] ?? 'Payload').toString();
    return isGroup
        ? 'Mengirimkan paket payload $name ke ruang obrolan grup target untuk melumpuhkan aktivitas.'
        : 'Mengirimkan paket payload $name ke nomor target dengan eksekusi cepat dan stabil.';
  }

  List<String> _resolveBugSpecs(Map<String, dynamic> bug, bool isGroup) {
    if (bug['specs'] is List && (bug['specs'] as List).isNotEmpty) {
      return List<String>.from(bug['specs']);
    }
    return isGroup
        ? const [
            'Target: Grup via Link',
            'Efek: Crash & Heavy Lag',
            'Jangkauan: Massal',
          ]
        : const [
            'Target: Android & iOS',
            'Efek: Force Close / Freeze',
            'Mode: Instan & Stabil',
          ];
  }

  Widget _buildPayloadNotebookCard() {
    final bugs = _filteredBugs;
    final isGroup = _bugMode == 'group';
    if (bugs.isNotEmpty && _currentBookIndex >= bugs.length) {
      _currentBookIndex = 0;
    }

    final selectedBug = bugs.isEmpty
        ? null
        : bugs.firstWhere(
            (b) => b['bug_id'] == selectedBugId,
            orElse: () => bugs.first,
          );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: ShapeDecoration(
            color: _C.white,
            shadows: const [BoxShadow(color: _C.ink, offset: Offset(4, 5))],
            shape: _SketchBoardBorder(borderWidth: 3),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: _C.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: _C.ink, width: 2),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isGroup
                              ? 'BUKU PAYLOAD (GROUP)'
                              : 'BUKU PAYLOAD (NUMBER)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _marker(14.5, spacing: 0.6),
                        ),
                        const _ScribbleUnderline(
                          width: 165,
                          color: _C.green,
                          strokeWidth: 3,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Transform.rotate(
                    angle: -2 * math.pi / 180,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      decoration: ShapeDecoration(
                        color: _C.yellow,
                        shadows: const [
                          BoxShadow(color: _C.ink, offset: Offset(1.5, 2)),
                        ],
                        shape: _SketchPillBorder(borderWidth: 2),
                      ),
                      child: Text(
                        '${bugs.length} HALAMAN',
                        style: _marker(10),
                      ),
                    ),
                  ),
                ],
              ),

              const Padding(
                padding: EdgeInsets.symmetric(vertical: 11),
                child: _DashedDivider(color: Color(0x591E1E24)),
              ),

              // Hint geser
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '✎ Catatan spesifikasi payload:',
                    style: _gochi(12.5, color: _C.inkSoft),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 2,
                    ),
                    decoration: ShapeDecoration(
                      color: _C.paperDark,
                      shape: _DashedPillBorder(borderWidth: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.swipe_rounded,
                          size: 13,
                          color: _C.inkSoft,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Geser Kiri / Kanan',
                          style: _gochi(12, color: _C.inkSoft),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (bugs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Center(
                    child: Text(
                      'TIDAK ADA PAYLOAD TERSEDIA',
                      style: _marker(13, color: _C.inkSoft),
                    ),
                  ),
                )
              else ...[
                // ─── TUMPUKAN LEMBAR BUKU CATATAN (FLIP-SHEET) ───
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (_) {
                    setState(() => _isSheetDragging = true);
                  },
                  onHorizontalDragUpdate: (details) {
                    setState(() {
                      _sheetDragDx += details.delta.dx;
                    });
                  },
                  onHorizontalDragEnd: (_) {
                    final dx = _sheetDragDx;
                    setState(() {
                      _isSheetDragging = false;
                      _sheetDragDx = 0.0;
                    });
                    if (dx < -40) {
                      _flipBookPage(1);
                    } else if (dx > 40) {
                      _flipBookPage(-1);
                    }
                  },
                  onHorizontalDragCancel: () {
                    setState(() {
                      _isSheetDragging = false;
                      _sheetDragDx = 0.0;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Lembar belakang 1 (miring +1.5 deg)
                        Positioned.fill(
                          top: 4,
                          left: 2,
                          right: -2,
                          bottom: -4,
                          child: Transform.rotate(
                            angle: 1.5 * math.pi / 180,
                            child: Container(
                              decoration: ShapeDecoration(
                                color: _C.paperDark,
                                shape: _NotebookSheetBorder(borderWidth: 2.5),
                              ),
                            ),
                          ),
                        ),
                        // Lembar belakang 2 (miring -1.0 deg)
                        Positioned.fill(
                          top: 2,
                          left: 0,
                          right: 0,
                          bottom: -2,
                          child: Transform.rotate(
                            angle: -1.0 * math.pi / 180,
                            child: Container(
                              decoration: ShapeDecoration(
                                color: const Color(0xFFFFFDF8),
                                shape: _NotebookSheetBorder(borderWidth: 2.5),
                              ),
                            ),
                          ),
                        ),
                        // Lembar Aktif (dengan animasi geser & flip)
                        Transform.translate(
                          offset: Offset(_sheetDragDx * 0.5, 0),
                          child: Transform.rotate(
                            angle: (_sheetDragDx * 0.04) * math.pi / 180,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 240),
                              transitionBuilder: (child, anim) {
                                final beginX = _flipDirection >= 0
                                    ? 0.14
                                    : -0.14;
                                return FadeTransition(
                                  opacity: Tween<double>(
                                    begin: 0.45,
                                    end: 1.0,
                                  ).animate(anim),
                                  child: SlideTransition(
                                    position: Tween<Offset>(
                                      begin: Offset(beginX, 0),
                                      end: Offset.zero,
                                    ).animate(anim),
                                    child: child,
                                  ),
                                );
                              },
                              child: _buildActiveNotebookSheet(
                                key: ValueKey(
                                  '${_bugMode}_$_currentBookIndex',
                                ),
                                bug: bugs[_currentBookIndex],
                                pageIndex: _currentBookIndex,
                                totalPages: bugs.length,
                                isGroup: isGroup,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // Indikator Titik Halaman Buku
                Center(
                  child: Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: List.generate(bugs.length, (idx) {
                      final b = bugs[idx];
                      final isViewing = idx == _currentBookIndex;
                      final isChosen = b['bug_id'] == selectedBugId;
                      return GestureDetector(
                        onTap: () => _goToBookPage(idx),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: isViewing ? 13 : 10,
                          height: isViewing ? 13 : 10,
                          decoration: BoxDecoration(
                            color: isChosen
                                ? _C.green
                                : (isViewing ? _C.yellow : _C.white),
                            shape: BoxShape.circle,
                            border: Border.all(color: _C.ink, width: 2),
                          ),
                        ),
                      );
                    }),
                  ),
                ),

                const SizedBox(height: 12),

                // Badge Selected di Bawah Buku
                Center(
                  child: Transform.rotate(
                    angle: -0.6 * math.pi / 180,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 5,
                      ),
                      decoration: ShapeDecoration(
                        color: _C.green,
                        shadows: const [
                          BoxShadow(color: _C.ink, offset: Offset(2.5, 3)),
                        ],
                        shape: _SketchPillBorder(borderWidth: 2.5),
                      ),
                      child: Text(
                        '✓ SELECTED: ${selectedBug?['bug_name'] ?? '-'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _marker(11, spacing: 0.7),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Washi tape hijau-cyan di atas kartu buku
        const Positioned(
          top: -10,
          left: 0,
          right: 0,
          child: Center(
            child: _WashiTape(
              width: 92,
              height: 19,
              colors: [Color(0xD97AE582), Color(0xCC64DFDF)],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveNotebookSheet({
    required Key key,
    required Map<String, dynamic> bug,
    required int pageIndex,
    required int totalPages,
    required bool isGroup,
  }) {
    final bugId = (bug['bug_id'] ?? '').toString();
    final bugName = (bug['bug_name'] ?? '?').toString().toUpperCase();
    final isSelected = bugId == selectedBugId;
    final tagText = _resolveBugTag(bug, isGroup);
    final tagColor = _tagPalette[pageIndex % _tagPalette.length];
    final desc = _resolveBugDesc(bug, isGroup);
    final specs = _resolveBugSpecs(bug, isGroup);
    final pageStr =
        'HAL. ${(pageIndex + 1).toString().padLeft(2, '0')} / ${totalPages.toString().padLeft(2, '0')}';

    return Container(
      key: key,
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 256),
      decoration: ShapeDecoration(
        color: isSelected ? const Color(0xFFF6FFF7) : const Color(0xFFFFFDF7),
        shadows: const [BoxShadow(color: _C.ink, offset: Offset(3.5, 4.5))],
        shape: _NotebookSheetBorder(borderWidth: 3),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.elliptical(14, 14),
          topRight: Radius.elliptical(20, 18),
          bottomRight: Radius.elliptical(18, 20),
          bottomLeft: Radius.elliptical(14, 14),
        ),
        child: CustomPaint(
          painter: const _NotebookPageLinesPainter(),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 14, 15, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Baris stiker kategori + nomor halaman
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Transform.rotate(
                              angle: -1.5 * math.pi / 180,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 1,
                                ),
                                decoration: ShapeDecoration(
                                  color: tagColor,
                                  shadows: const [
                                    BoxShadow(
                                      color: _C.ink,
                                      offset: Offset(1.5, 1.5),
                                    ),
                                  ],
                                  shape: _SketchPillBorder(borderWidth: 2),
                                ),
                                child: Text(
                                  tagText,
                                  style: _marker(9.5, spacing: 0.5),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: _C.paperDark,
                                border: Border.all(color: _C.ink, width: 1.5),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                pageStr,
                                style: _gochi(
                                  12.5,
                                  color: _C.inkSoft,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Nama Payload
                        Padding(
                          padding: EdgeInsets.only(right: isSelected ? 74 : 0),
                          child: Text(
                            bugName,
                            style: _marker(19, height: 1.15),
                          ),
                        ),
                        const SizedBox(height: 3),

                        // ID Payload dengan stabilo kuning
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: const BoxDecoration(
                            color: Color(0x73FFE66D),
                            border: Border(
                              bottom: BorderSide(color: _C.ink, width: 2),
                            ),
                          ),
                          child: Text(
                            'ID: $bugId',
                            style: _mono(
                              11,
                              color: _C.inkSoft,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Deskripsi Payload
                        Text(
                          desc,
                          style: _patrick(
                            15,
                            weight: FontWeight.w700,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Daftar Spesifikasi
                        ...specs.map(
                          (sp) => Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 14,
                                  color: Color(0xFF2B9348),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    sp,
                                    style: _gochi(13, color: _C.inkSoft),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Tombol Pilih Payload di dalam kertas
                    Transform.rotate(
                      angle: isSelected ? -0.6 * math.pi / 180 : 0,
                      child: GestureDetector(
                        onTap: () => _selectBug(bug),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: ShapeDecoration(
                            color: isSelected ? _C.green : _C.yellow,
                            shadows: const [
                              BoxShadow(
                                color: _C.ink,
                                offset: Offset(2.5, 3),
                              ),
                            ],
                            shape: _SketchPillBorder(borderWidth: 2.5),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isSelected
                                    ? Icons.verified_rounded
                                    : Icons.edit_note_rounded,
                                size: 18,
                                color: _C.ink,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                isSelected
                                    ? 'SELECTED (TERPILIH)'
                                    : 'PILIH PAYLOAD INI',
                                style: _marker(12.5, spacing: 0.6),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Cap stempel tinta hijau saat terpilih
              if (isSelected)
                Positioned(
                  top: 38,
                  right: 12,
                  child: IgnorePointer(
                    child: Transform.rotate(
                      angle: 11 * math.pi / 180,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x387AE582),
                          border: Border.all(
                            color: const Color(0xFF1B7A37),
                            width: 2.5,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '✓ SELECTED',
                          style: _marker(
                            10,
                            color: const Color(0xFF1B7A37),
                            spacing: 1.0,
                          ),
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

  // ─── 5. STICKY NOTE RESULT BANNER ───
  Widget _buildResultBanner() {
    if (_responseMsg == null) return const SizedBox.shrink();
    final parts = _responseMsg!.split('|');
    final type = parts[0];
    final msg = parts.length > 1 ? parts[1] : '';

    Color bg;
    IconData icon;
    switch (type) {
      case 'success':
        bg = _C.green;
        icon = Icons.verified_rounded;
        break;
      case 'warning':
        bg = _C.orange;
        icon = Icons.warning_rounded;
        break;
      default:
        bg = _C.red;
        icon = Icons.error_rounded;
    }

    return FadeTransition(
      opacity: _resultFade,
      child: SlideTransition(
        position: _resultSlide,
        child: Transform.rotate(
          angle: -0.5 * math.pi / 180,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: ShapeDecoration(
              color: bg,
              shadows: const [BoxShadow(color: _C.ink, offset: Offset(4, 5))],
              shape: _SketchRadiusAltBorder(borderWidth: 3),
            ),
            child: Row(
              children: [
                Icon(icon, size: 26, color: _C.ink),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    msg,
                    style: _patrick(
                      15,
                      color: _C.ink,
                      weight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── 6. CHALKBOARD CONSOLE PANEL ───
  Widget _buildChalkboardConsole() {
    Color colorFor(String level) {
      switch (level) {
        case 'OK':
          return _C.green;
        case 'WARN':
          return _C.orange;
        case 'ERROR':
          return _C.red;
        case 'DEBUG':
          return _C.purple;
        default:
          return _C.cyan;
      }
    }

    return Container(
      width: double.infinity,
      decoration: ShapeDecoration(
        color: _C.ink,
        shadows: const [BoxShadow(color: _C.ink, offset: Offset(4, 5))],
        shape: _SketchRadiusAltBorder(borderWidth: 3),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.elliptical(18, 22),
          topRight: Radius.elliptical(22, 14),
          bottomRight: Radius.elliptical(14, 22),
          bottomLeft: Radius.elliptical(22, 18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header ungu papan tulis
            GestureDetector(
              onTap: () => setState(() => _consoleExpanded = !_consoleExpanded),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 9,
                ),
                decoration: const BoxDecoration(
                  color: _C.purple,
                  border: Border(
                    bottom: BorderSide(color: _C.ink, width: 2.5),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.terminal_rounded,
                      size: 17,
                      color: _C.ink,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'CHALKBOARD LOG',
                      style: _marker(12, spacing: 0.7),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      decoration: BoxDecoration(
                        color: _C.yellow,
                        border: Border.all(color: _C.ink, width: 1.5),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text('${_logs.length}', style: _marker(10)),
                    ),
                    const Spacer(),
                    if (_logs.isNotEmpty) ...[
                      GestureDetector(
                        onTap: () => setState(() => _logs.clear()),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: _C.white,
                            border: Border.all(color: _C.ink, width: 2),
                            borderRadius: BorderRadius.circular(99),
                            boxShadow: const [
                              BoxShadow(
                                color: _C.ink,
                                offset: Offset(1.5, 1.5),
                              ),
                            ],
                          ),
                          child: Text('CLEAR', style: _marker(9.5)),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Icon(
                      _consoleExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 19,
                      color: _C.ink,
                    ),
                  ],
                ),
              ),
            ),

            // Isi log papan tulis dengan kisi samar
            if (_consoleExpanded)
              RepaintBoundary(
                child: CustomPaint(
                  painter: const _ChalkboardGridPainter(),
                  child: SizedBox(
                    height: 175,
                    width: double.infinity,
                    child: _logs.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Text(
                                '// belum ada log — tekan LAUNCH ATTACK untuk mulai',
                                textAlign: TextAlign.center,
                                style: _gochi(
                                  13.5,
                                  color: Colors.white.withOpacity(0.55),
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: _consoleScrollCtrl,
                            padding: const EdgeInsets.all(11),
                            itemCount: _logs.length,
                            itemBuilder: (context, i) {
                              final e = _logs[i];
                              final time =
                                  '${e.time.hour.toString().padLeft(2, '0')}:'
                                  '${e.time.minute.toString().padLeft(2, '0')}:'
                                  '${e.time.second.toString().padLeft(2, '0')}';
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: RichText(
                                  text: TextSpan(
                                    style: _mono(11, height: 1.48),
                                    children: [
                                      TextSpan(
                                        text: '$time  ',
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.45),
                                        ),
                                      ),
                                      TextSpan(
                                        text: '[${e.level}] ',
                                        style: TextStyle(
                                          color: colorFor(e.level),
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      TextSpan(
                                        text: e.message,
                                        style: const TextStyle(
                                          color: _C.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── 7. STAMP LAUNCH BUTTON ───
  Widget _buildLaunchButton() {
    final isGroup = _bugMode == 'group';
    final bgColor = _isSending
        ? _C.paperDark
        : (isGroup ? _C.blue : _C.green);

    return Transform.rotate(
      angle: -0.5 * math.pi / 180,
      child: GestureDetector(
        onTap: _isSending ? null : _onLaunchPressed,
        child: Container(
          width: double.infinity,
          height: 60,
          decoration: ShapeDecoration(
            color: bgColor,
            shadows: [
              BoxShadow(
                color: _C.ink,
                offset: _isSending ? const Offset(2, 2) : const Offset(4, 5),
              ),
            ],
            shape: _SketchPillBorder(borderWidth: 3),
          ),
          child: Center(
            child: _isSending
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: _C.ink,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isGroup ? Icons.groups_rounded : Icons.send_rounded,
                        size: 24,
                        color: _C.ink,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        isGroup ? 'LAUNCH GROUP ATTACK' : 'LAUNCH ATTACK',
                        style: _marker(16, spacing: 0.9),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SKETCHBOOK SIGNATURE PAD OVERLAY (PARAF OTORISASI — LEPAS JARI LANGSUNG KIRIM)
// ═══════════════════════════════════════════════════════════════════════════
class _SignatureAuthorizationModal extends StatefulWidget {
  final String targetSummary;
  final VoidCallback onCancel;
  final Future<void> Function() onSignedAndExecute;

  const _SignatureAuthorizationModal({
    required this.targetSummary,
    required this.onCancel,
    required this.onSignedAndExecute,
  });

  @override
  State<_SignatureAuthorizationModal> createState() =>
      _SignatureAuthorizationModalState();
}

class _SignatureAuthorizationModalState
    extends State<_SignatureAuthorizationModal> {
  final List<List<Offset>> _strokes = [];
  double _totalLength = 0.0;
  bool _isSigned = false;
  bool _isSubmitting = false;
  String _helperText = '✎ Lepas jari setelah tanda tangan untuk langsung kirim';
  Color _helperColor = _C.inkSoft;

  void _onPanStart(DragStartDetails details) {
    if (_isSubmitting) return;
    setState(() {
      _strokes.add([details.localPosition]);
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_isSubmitting || _strokes.isEmpty) return;
    final pt = details.localPosition;
    final last = _strokes.last.last;
    _totalLength += (pt - last).distance;
    setState(() {
      _strokes.last.add(pt);
    });
  }

  Future<void> _onPanEnd(DragEndDetails details) async {
    if (_isSubmitting) return;
    if (_totalLength < 32.0) {
      setState(() {
        _strokes.clear();
        _totalLength = 0.0;
        _helperText = '⚠ Goreskan tanda tangan lebih panjang lalu lepas jari!';
        _helperColor = _C.red;
      });
      return;
    }

    setState(() {
      _isSigned = true;
      _isSubmitting = true;
      _helperText = '✓ Tanda tangan sah! Mengirim payload...';
      _helperColor = const Color(0xFF2B9348);
    });

    await Future.delayed(const Duration(milliseconds: 220));
    await widget.onSignedAndExecute();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Transform.rotate(
        angle: 0.4 * math.pi / 180,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
              constraints: const BoxConstraints(maxWidth: 350),
              decoration: ShapeDecoration(
                color: _C.paper,
                shadows: const [BoxShadow(color: _C.ink, offset: Offset(6, 7))],
                shape: _SketchBoardBorder(borderWidth: 3),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Badge PARAF OTORISASI
                  Transform.rotate(
                    angle: -1.5 * math.pi / 180,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 4,
                      ),
                      decoration: ShapeDecoration(
                        color: _C.yellow,
                        shadows: const [
                          BoxShadow(color: _C.ink, offset: Offset(2, 2.5)),
                        ],
                        shape: _SketchPillBorder(borderWidth: 2.5),
                      ),
                      child: Text(
                        'PARAF OTORISASI',
                        style: _marker(12, spacing: 0.8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Target pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 3,
                    ),
                    decoration: ShapeDecoration(
                      color: _C.white,
                      shape: _DashedPillBorder(borderWidth: 2),
                    ),
                    child: Text(
                      widget.targetSummary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _gochi(13, weight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Kotak Kanvas Tanda Tangan
                  Container(
                    width: double.infinity,
                    height: 175,
                    decoration: ShapeDecoration(
                      color: _isSigned
                          ? const Color(0xFFF2FFF4)
                          : const Color(0xFFFFFDF8),
                      shadows: const [
                        BoxShadow(color: _C.ink, offset: Offset(3, 4)),
                      ],
                      shape: _SketchRadiusAltBorder(borderWidth: 3),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.elliptical(18, 22),
                        topRight: Radius.elliptical(22, 14),
                        bottomRight: Radius.elliptical(14, 22),
                        bottomLeft: Radius.elliptical(22, 18),
                      ),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanStart: _onPanStart,
                        onPanUpdate: _onPanUpdate,
                        onPanEnd: _onPanEnd,
                        child: CustomPaint(
                          painter: const _RuledLinesPainter(
                            lineColor: Color(0x4064DFDF),
                            step: 24,
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              // Garis panduan tanda tangan "× -------"
                              Positioned(
                                left: 20,
                                right: 20,
                                bottom: 34,
                                child: IgnorePointer(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '×',
                                        style: _marker(
                                          14,
                                          color: const Color(0x661E1E24),
                                        ),
                                      ),
                                      const _DashedDivider(
                                        color: Color(0x591E1E24),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // Placeholder saat belum ada goresan
                              if (_strokes.isEmpty)
                                IgnorePointer(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.draw_rounded,
                                        size: 26,
                                        color: _C.inkDim,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Goreskan tanda tangan di sini...',
                                        style: _gochi(15, color: _C.inkDim),
                                      ),
                                    ],
                                  ),
                                ),

                              // Goresan Tanda Tangan
                              CustomPaint(
                                painter: _SignatureInkPainter(
                                  strokes: _strokes,
                                ),
                              ),

                              // Cap stempel "✓ SIGNED & SENT!"
                              if (_isSigned)
                                Positioned(
                                  top: 12,
                                  right: 14,
                                  child: Transform.rotate(
                                    angle: 9 * math.pi / 180,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _C.green,
                                        border: Border.all(
                                          color: _C.ink,
                                          width: 2.5,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: _C.ink,
                                            offset: Offset(2, 2.5),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        '✓ SIGNED & SENT!',
                                        style: _marker(11, spacing: 0.8),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),
                  Text(
                    _helperText,
                    textAlign: TextAlign.center,
                    style: _gochi(
                      13,
                      color: _helperColor,
                      weight: FontWeight.w700,
                    ),
                  ),

                  if (!_isSubmitting) ...[
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: widget.onCancel,
                      child: Container(
                        width: double.infinity,
                        height: 44,
                        decoration: ShapeDecoration(
                          color: _C.white,
                          shadows: const [
                            BoxShadow(color: _C.ink, offset: Offset(2.5, 3)),
                          ],
                          shape: _SketchPillBorder(borderWidth: 2.5),
                        ),
                        child: Center(
                          child: Text(
                            'BATAL',
                            style: _marker(13, spacing: 0.7),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Washi tape hijau-kuning di atas kartu tanda tangan
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Center(
                child: _WashiTape(
                  width: 92,
                  height: 19,
                  colors: [Color(0xE07AE582), Color(0xD9FFE66D)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignatureInkPainter extends CustomPainter {
  final List<List<Offset>> strokes;
  const _SignatureInkPainter({required this.strokes});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _C.ink
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(stroke.first, 1.7, paint..style = PaintingStyle.fill);
        paint.style = PaintingStyle.stroke;
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (int i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignatureInkPainter old) => true;
}

// ═══════════════════════════════════════════════════════════════════════════
// HELPER UI WIDGETS & PAINTERS
// ═══════════════════════════════════════════════════════════════════════════

// Centang Biru Bergerigi (TikTok Style) persis SVG di HTML
class _ScallopedVerifiedBadge extends StatelessWidget {
  final double size;
  const _ScallopedVerifiedBadge({this.size = 20});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ScallopedVerifiedPainter()),
    );
  }
}

class _ScallopedVerifiedPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final rOuter = size.width * 0.46;
    final rInner = size.width * 0.36;
    const lobes = 8;

    final path = Path();
    for (int i = 0; i < lobes; i++) {
      final a1 = (i * 2 * math.pi / lobes) - math.pi / 2;
      final aMid = ((i + 0.5) * 2 * math.pi / lobes) - math.pi / 2;
      final a2 = ((i + 1) * 2 * math.pi / lobes) - math.pi / 2;

      final p1 = Offset(cx + rInner * math.cos(a1), cy + rInner * math.sin(a1));
      final ctrl = Offset(
        cx + rOuter * 1.15 * math.cos(aMid),
        cy + rOuter * 1.15 * math.sin(aMid),
      );
      final p2 = Offset(cx + rInner * math.cos(a2), cy + rInner * math.sin(a2));

      if (i == 0) path.moveTo(p1.dx, p1.dy);
      path.quadraticBezierTo(ctrl.dx, ctrl.dy, p2.dx, p2.dy);
    }
    path.close();

    // Shadow
    canvas.drawPath(
      path.shift(const Offset(1.3, 1.3)),
      Paint()..color = _C.ink,
    );
    // Cyan fill
    canvas.drawPath(path, Paint()..color = const Color(0xFF20D5EC));
    // Ink outline
    canvas.drawPath(
      path,
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round,
    );
    // White checkmark
    final check = Path()
      ..moveTo(size.width * 0.32, size.height * 0.51)
      ..lineTo(size.width * 0.45, size.height * 0.63)
      ..lineTo(size.width * 0.69, size.height * 0.38);
    canvas.drawPath(
      check,
      Paint()
        ..color = _C.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SketchIconButton extends StatelessWidget {
  final Color bg;
  final IconData icon;
  final VoidCallback onTap;

  const _SketchIconButton({
    required this.bg,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: ShapeDecoration(
          color: bg,
          shadows: const [BoxShadow(color: _C.ink, offset: Offset(2, 2.5))],
          shape: _SquircleSketchBorder(borderWidth: 2.5),
        ),
        child: Center(child: Icon(icon, size: 20, color: _C.ink)),
      ),
    );
  }
}

class _WashiTape extends StatelessWidget {
  final double width;
  final double height;
  final List<Color> colors;
  const _WashiTape({
    required this.width,
    required this.height,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -2 * math.pi / 180,
      child: CustomPaint(
        size: Size(width, height),
        painter: _WashiTapePainter(colors: colors),
      ),
    );
  }
}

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
      height: 7,
      child: CustomPaint(
        painter: _ScribbleLinePainter(color: color, strokeWidth: strokeWidth),
      ),
    );
  }
}

class _DashedDivider extends StatelessWidget {
  final Color color;
  const _DashedDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 2,
      width: double.infinity,
      child: CustomPaint(painter: _DashedLinePainter(color: color)),
    );
  }
}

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
            padding: const EdgeInsets.only(bottom: 24),
            child: Transform.rotate(
              angle: -1.2 * math.pi / 180,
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

// ═══════════════════════════════════════════════════════════════════════════
// FONT HELPERS
// ═══════════════════════════════════════════════════════════════════════════
TextStyle _marker(
  double size, {
  Color color = _C.ink,
  double spacing = 0,
  double? height,
}) {
  return TextStyle(
    fontFamily: 'PermanentMarker',
    fontSize: size,
    color: color,
    letterSpacing: spacing,
    height: height,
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

TextStyle _mono(
  double size, {
  Color color = _C.ink,
  double? height,
  FontWeight? weight,
}) {
  return TextStyle(
    fontFamily: 'ShareTechMono',
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
  );
}

// ═══════════════════════════════════════════════════════════════════════════
// CUSTOM PAINTERS
// ═══════════════════════════════════════════════════════════════════════════
class _SketchPaperPainter extends CustomPainter {
  const _SketchPaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x241E1E24)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    const step = 20.0;
    final points = <Offset>[];
    for (double x = 0; x < size.width; x += step) {
      for (double y = 0; y < size.height; y += step) {
        points.add(Offset(x, y));
      }
    }
    canvas.drawPoints(ui.PointMode.points, points, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RuledLinesPainter extends CustomPainter {
  final Color lineColor;
  final double step;
  const _RuledLinesPainter({required this.lineColor, required this.step});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.0;
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RuledLinesPainter old) =>
      old.lineColor != lineColor || old.step != step;
}

// Halaman buku catatan: garis vertikal merah di kiri (x = 23) + garis horizontal cyan
class _NotebookPageLinesPainter extends CustomPainter {
  const _NotebookPageLinesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final hPaint = Paint()
      ..color = const Color(0x4764DFDF)
      ..strokeWidth = 1.0;
    for (double y = 24; y < size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), hPaint);
    }

    final marginPaint = Paint()
      ..color = const Color(0x59FF6B6B)
      ..strokeWidth = 2.0;
    canvas.drawLine(const Offset(23, 0), Offset(23, size.height), marginPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ChalkboardGridPainter extends CustomPainter {
  const _ChalkboardGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x0AFFFFFF)
      ..strokeWidth = 1.0;
    const step = 16.0;
    for (double x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ScribbleLinePainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  const _ScribbleLinePainter({required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(size.width * 0.01, size.height * 0.6)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height * 0.1,
        size.width * 0.5,
        size.height * 0.6,
      )
      ..quadraticBezierTo(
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

class _WashiTapePainter extends CustomPainter {
  final List<Color> colors;
  const _WashiTapePainter({required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final paint = Paint();
    const stripe = 9.0;
    int i = 0;
    for (double x = -size.height; x < size.width + size.height; x += stripe) {
      paint.color = colors[i % colors.length];
      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x + stripe, 0)
        ..lineTo(x + stripe + size.height, size.height)
        ..lineTo(x + size.height, size.height)
        ..close();
      canvas.drawPath(path, paint);
      i++;
    }
    canvas.restore();

    final edge = Paint()
      ..color = const Color(0x591E1E24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (double y = 0; y < size.height; y += 6) {
      canvas.drawLine(Offset(0, y), Offset(0, (y + 3).clamp(0, size.height)), edge);
      canvas.drawLine(
        Offset(size.width, y),
        Offset(size.width, (y + 3).clamp(0, size.height)),
        edge,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WashiTapePainter old) => false;
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  const _DashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    const dash = 6.0, gap = 4.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, 1),
        Offset((x + dash).clamp(0, size.width), 1),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter old) => old.color != color;
}

class _DashedBottomBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  const _DashedBottomBorderPainter({
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    const dash = 6.0, gap = 4.0;
    double x = 0;
    final y = size.height - strokeWidth / 2;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + dash).clamp(0, size.width), y),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBottomBorderPainter old) => false;
}

// ═══════════════════════════════════════════════════════════════════════════
// ORGANIC SKETCH BORDERS
// ═══════════════════════════════════════════════════════════════════════════
Path _wobblyCirclePath(Rect rect) {
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final rx = rect.width / 2;
  final ry = rect.height / 2;
  const c = 0.551915;
  final top = Offset(cx, cy - ry * 0.97);
  final right = Offset(cx + rx * 1.02, cy);
  final bottom = Offset(cx, cy + ry * 0.98);
  final left = Offset(cx - rx * 1.01, cy);

  return Path()
    ..moveTo(top.dx, top.dy)
    ..cubicTo(top.dx + rx * c, top.dy, right.dx, right.dy - ry * c, right.dx, right.dy)
    ..cubicTo(right.dx, right.dy + ry * c, bottom.dx + rx * c, bottom.dy, bottom.dx, bottom.dy)
    ..cubicTo(bottom.dx - rx * c, bottom.dy, left.dx, left.dy + ry * c, left.dx, left.dy)
    ..cubicTo(left.dx, left.dy - ry * c, top.dx - rx * c, top.dy, top.dx, top.dy)
    ..close();
}

class _WobblyCircleBorder extends OutlinedBorder {
  final double borderWidth;
  const _WobblyCircleBorder({required this.borderWidth});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _wobblyCirclePath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _wobblyCirclePath(rect),
      Paint()
        ..color = _C.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      _WobblyCircleBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _WobblyCircleBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _SquircleSketchBorder extends OutlinedBorder {
  final double borderWidth;
  const _SquircleSketchBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: Radius.elliptical(rect.width * 0.44, rect.height * 0.48),
        topRight: Radius.elliptical(rect.width * 0.48, rect.height * 0.42),
        bottomRight: Radius.elliptical(rect.width * 0.42, rect.height * 0.48),
        bottomLeft: Radius.elliptical(rect.width * 0.48, rect.height * 0.44),
      ),
    );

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
      _SquircleSketchBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _SquircleSketchBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _SketchPillBorder extends OutlinedBorder {
  final double borderWidth;
  const _SketchPillBorder({required this.borderWidth});

  Path _path(Rect rect) {
    final r = math.min(rect.height * 0.48, rect.width * 0.45);
    return Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          rect,
          topLeft: Radius.elliptical(r * 1.05, r * 0.92),
          topRight: Radius.elliptical(r * 0.85, r * 1.04),
          bottomRight: Radius.elliptical(r * 1.05, r * 0.88),
          bottomLeft: Radius.elliptical(r * 0.88, r * 1.02),
        ),
      );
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
      _SketchPillBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _SketchPillBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _SketchBoardBorder extends OutlinedBorder {
  final double borderWidth;
  const _SketchBoardBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.elliptical(22, 14),
        topRight: const Radius.elliptical(14, 20),
        bottomRight: const Radius.elliptical(20, 14),
        bottomLeft: const Radius.elliptical(14, 22),
      ),
    );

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
      _SketchBoardBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _SketchBoardBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _SketchRadiusAltBorder extends OutlinedBorder {
  final double borderWidth;
  const _SketchRadiusAltBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.elliptical(18, 22),
        topRight: const Radius.elliptical(22, 14),
        bottomRight: const Radius.elliptical(14, 22),
        bottomLeft: const Radius.elliptical(22, 18),
      ),
    );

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
      _SketchRadiusAltBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _SketchRadiusAltBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _NotebookSheetBorder extends OutlinedBorder {
  final double borderWidth;
  const _NotebookSheetBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.elliptical(14, 14),
        topRight: const Radius.elliptical(20, 18),
        bottomRight: const Radius.elliptical(18, 20),
        bottomLeft: const Radius.elliptical(14, 14),
      ),
    );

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
      _NotebookSheetBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _NotebookSheetBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _NodeIconBorder extends OutlinedBorder {
  final double borderWidth;
  const _NodeIconBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: const Radius.elliptical(14, 18),
        topRight: const Radius.elliptical(18, 15),
        bottomRight: const Radius.elliptical(15, 16),
        bottomLeft: const Radius.elliptical(16, 14),
      ),
    );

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
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => BorderSide(color: _C.ink, width: borderWidth);
}

class _DashedPillBorder extends OutlinedBorder {
  final double borderWidth;
  const _DashedPillBorder({required this.borderWidth});

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
    );

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final path = _path(rect);
    final border = Paint()
      ..color = const Color(0x731E1E24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    for (final m in path.computeMetrics()) {
      double dist = 0;
      const dash = 5.0, gap = 4.0;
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
      _DashedPillBorder(borderWidth: borderWidth ?? this.borderWidth);

  @override
  ShapeBorder scale(double t) =>
      _DashedPillBorder(borderWidth: borderWidth * t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  BorderSide get side => const BorderSide(color: Color(0x731E1E24));
}