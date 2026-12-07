// home_page.dart — NEO-BRUTALISM (FULL)
// ✅ Logika API, Validasi, Animasi, Orbit UTUH 100%
// ✅ Validasi SENDER PRIVATE & GLOBAL via /checkSender
// ✅ Notifikasi eksplisit jika sender belum aktif
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'fa_icon_ext.dart';
import 'urlpanel/constants.dart';
import 'glass_theme.dart';

class _C {
  static const bg          = Color(0xFFF4F4F0);
  static const surface     = Color(0xFFFFFFFF);
  static const black       = Color(0xFF000000);
  static const white       = Color(0xFFFFFFFF);
  static const yellow      = Color(0xFFFFD600);
  static const green       = Color(0xFF00E676);
  static const pink        = Color(0xFFFF4081);
  static const purple      = Color(0xFF7C4DFF);
  static const blue        = Color(0xFF2979FF);
  static const orange      = Color(0xFFFF9100);
  static const cyan        = Color(0xFF00E5FF);
  static const red         = Color(0xFFFF1744);
  static const text        = Color(0xFF000000);
  static const textSub     = Color(0xFF444444);
  static const textDim     = Color(0xFF888888);
}
// ═══ NEW ═══ LOG ENTRY — untuk console panel
class LogEntry {
  final DateTime time;
  final String level; // INFO | OK | WARN | ERROR | DEBUG
  final String message;
  const LogEntry({required this.time, required this.level, required this.message});
}
Color _roleColor(String role) {
  switch (role.toLowerCase()) {
    case 'dev':        return _C.pink;
    case 'highowner':  return _C.purple;
    case 'owner':      return _C.orange;
    case 'moderator':  return _C.cyan;
    case 'partner':    return _C.blue;
    case 'reseller':   return _C.green;
    case 'vip':        return _C.yellow;
    case 'member':     return _C.black;
    default:           return _C.black;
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

  const HomePage({
    super.key,
    required this.username,
    required this.password,
    required this.sessionKey,
    required this.listBug,
    required this.role,
    required this.expiredDate,
    this.initialBugMode = 'number',
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  final targetCtrl = TextEditingController();
  final groupLinkCtrl = TextEditingController();

  String selectedBugId = '';
  String _bugMode    = 'number';
  String _senderType = 'private';
  bool   _isSending  = false;
  String? _responseMsg;
  
  // NEW: mode tampilan pemilih bug ('orbit' | 'cards')
String _bugPickerMode = 'orbit';
// ═══ NEW ═══ Console panel state
final List<LogEntry> _logs = [];
bool _consoleExpanded = true;
final ScrollController _consoleScrollCtrl = ScrollController();
final GlobalKey _consoleKey = GlobalKey();
static const int _maxLogs = 100;
  List<String> _globalSenders    = [];
  bool         _isLoadingSenders = false;
  bool         _sendersLoaded    = false;
  bool         _sendersLoadError = false;

  bool _showProgress = false;
  String _progressMsg = '';
  String _progressType = 'success';

  late AnimationController _entranceCtrl;
  late AnimationController _resultCtrl;
  late AnimationController _waveCtrl;
  late AnimationController _orbitCtrl;
  late Animation<double> _entrance;
  late Animation<double> _resultFade;
  late Animation<Offset> _resultSlide;

  bool get canAccessGlobalSender {
    final r = widget.role.toLowerCase();
    return ['vip', 'owner', 'highowner', 'dev'].contains(r);
  }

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
    selectedBugId = filtered.isNotEmpty ? filtered[0]['bug_id'] : '';
  }

  @override
  void initState() {
    super.initState();
    _bugMode = widget.initialBugMode;
    final targetBugs = _filteredBugs;
    if (targetBugs.isNotEmpty) {
      selectedBugId = targetBugs[0]['bug_id'];
    }

    if (!canAccessGlobalSender) {
      _senderType = 'private';
    }

    _entranceCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200),
    );
    _entrance = CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOutQuart);

    _resultCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 400),
    );
    _resultFade = CurvedAnimation(parent: _resultCtrl, curve: Curves.easeOut);
    _resultSlide = Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(
      CurvedAnimation(parent: _resultCtrl, curve: Curves.easeOutCubic),
    );

    _waveCtrl = AnimationController(
      vsync: this, duration: const Duration(seconds: 3),
    )..repeat();

    _orbitCtrl = AnimationController(
      vsync: this, duration: const Duration(seconds: 25),
    )..repeat();

    _entranceCtrl.forward();

      if (canAccessGlobalSender) _loadGlobalSenders();
} // ═══ FIX ═══ kurung tutup initState()

@override
void dispose() {
    _entranceCtrl.dispose();
    _resultCtrl.dispose();
    _waveCtrl.dispose();
    _orbitCtrl.dispose();
    targetCtrl.dispose();
    groupLinkCtrl.dispose();
    _consoleScrollCtrl.dispose(); // ═══ NEW ═══
    super.dispose();
  }
// ═══ NEW ═══ LOG HELPERS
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
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      alignment: 0.05,
    );
  });
}
  // ═══════════════════════════════════════════════════════════════════════════
  // LOAD GLOBAL SENDERS (untuk display subtitle "X Active")
  // ═══════════════════════════════════════════════════════════════════════════
  Future<void> _loadGlobalSenders() async {
    if (!canAccessGlobalSender) return;
    setState(() {
      _isLoadingSenders = true;
      _sendersLoadError = false;
    });
    try {
      final res = await http.get(Uri.parse(
        '$kServerBaseUrl/getActiveSenders?key=${widget.sessionKey}',
      )).timeout(const Duration(seconds: 10));
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['senders'] != null) {
        if (mounted) {
          setState(() {
            _globalSenders = List<String>.from(data['senders']);
            _sendersLoaded = true;
            _sendersLoadError = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _globalSenders = [];
            _sendersLoaded = true;
            _sendersLoadError = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _globalSenders = [];
          _sendersLoaded = true;
          _sendersLoadError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _isLoadingSenders = false);
    }
  }

// ═══════════════════════════════════════════════════════════════════════════
// VALIDASI SENDER — PRIVATE via /checkSender, GLOBAL via /getActiveSenders
// ═══════════════════════════════════════════════════════════════════════════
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
    final res = await http.get(Uri.parse(
      '$kServerBaseUrl/checkSender?key=$key',
    )).timeout(const Duration(seconds: 10));

    // Fallback jika endpoint belum ada di backend
    if (res.statusCode == 404) {
      if (key.length < 8) {
        _log('ERROR', '✗ Session key tidak valid (fallback 404)');
        _showAlert(
          'SESSION TIDAK VALID',
          'Session key terlihat tidak valid.\n'
          'Silakan login ulang.',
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
        'Server tidak mengenali session kamu.\n'
        'Silakan login ulang.',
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
        'Silakan pairing terlebih dahulu melalui menu Pairing / Scan QR, '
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
      'Role kamu tidak bisa menggunakan Global Sender.\n'
      'Gunakan mode PRIVATE.',
    );
    return false;
  }

  setState(() => _isLoadingSenders = true);
  try {
    _log('DEBUG', 'GET /getActiveSenders?key=${_redactKey(widget.sessionKey)}');
    final res = await http.get(Uri.parse(
      '$kServerBaseUrl/getActiveSenders?key=${widget.sessionKey}',
    )).timeout(const Duration(seconds: 10));
    final data = jsonDecode(res.body);
    final senders = (data['valid'] == true && data['senders'] != null)
        ? List<String>.from(data['senders'])
        : <String>[];

    if (mounted) {
      setState(() {
        _globalSenders = senders;
        _sendersLoaded = true;
        _sendersLoadError = false;
      });
    }

    if (senders.isEmpty) {
      _log('ERROR', '✗ Sender global tidak aktif (0 sender)');
      _showAlert(
        'SENDER GLOBAL TIDAK AKTIF',
        'Belum ada sender global yang aktif saat ini.\n\n'
        'Silakan hubungi admin untuk mengaktifkan sender, '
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
        _sendersLoaded = true;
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

  // ═══════════════════════════════════════════════════════════════════════════
  // KIRIM BUG
  // ═══════════════════════════════════════════════════════════════════════════
  Future<void> _sendBug() async {
  final rawInput = targetCtrl.text.trim();
  final rawLink  = groupLinkCtrl.text.trim();
  final key = widget.sessionKey;
  final isGroup = _bugMode == 'group';

  // ═══ NEW ═══ log awal + auto scroll ke console
  _log('INFO', '→ Mengirim bug "$selectedBugId" '
      '(${isGroup ? 'GROUP' : 'NUMBER'}) '
      '${isGroup ? rawLink : rawInput}');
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
    if (!RegExp(r'chat\.whatsapp\.com/[A-Za-z0-9]{20,}').hasMatch(rawLink)) {
      _log('WARN', '⚠ Link grup tidak valid: $rawLink');
      _showAlert('Link Grup Tidak Valid', 'Format: https://chat.whatsapp.com/xxxxx');
      return;
    }
    _log('OK', '✓ Link grup valid');
  } else {
    if (formatPhone(rawInput) == null) {
      _log('WARN', '⚠ Nomor tidak valid: $rawInput');
      _showAlert('Nomor Tidak Valid', 'Gunakan format internasional.\nContoh: +62812xxxxxxxx');
      return;
    }
    _log('OK', '✓ Nomor valid: $rawInput');
  }

  if (selectedBugId.isEmpty) {
    _log('WARN', '⚠ Belum ada bug dipilih');
    _showAlert('Pilih Bug', 'Silakan pilih bug terlebih dahulu.');
    return;
  }

  _log('INFO', '→ Validasi sender (${_senderType})...');
  final senderValid = await _validateSender();
  if (!senderValid) {
    _log('WARN', '⚠ Sender tidak valid — dibatalkan');
    return;
  }

  setState(() { _isSending = true; _responseMsg = null; });
  _resultCtrl.reset();

  setState(() {
    _showProgress = true;
    _progressMsg = 'MENGIRIM ${isGroup ? 'GROUP ATTACK' : 'NUMBER ATTACK'}...';
    _progressType = 'success';
  });

  try {
    final params = <String, String>{
      'key': key,
      'bug': selectedBugId,
      'senderMode': (canAccessGlobalSender && _senderType == 'global')
          ? 'global'
          : 'private',
    };

    if (isGroup) {
      params['grouplink'] = rawLink;
    } else {
      params['target'] = rawInput;
    }

    final url = Uri.parse('$kServerBaseUrl/sendBug').replace(queryParameters: params);
    _log('DEBUG', 'GET /sendBug?bug=$selectedBugId'
        '&key=${_redactKey(key)}'
        '&senderMode=${params['senderMode']}');
    final sw = Stopwatch()..start();
    final res = await http.get(url).timeout(const Duration(seconds: 20));
    sw.stop();
    _log('INFO', '← ${res.statusCode} (${sw.elapsedMilliseconds}ms)');
    final data = jsonDecode(res.body);

    // ── Tangani senderNotReady dari backend (double-check) ─────────────
    if (data['senderNotReady'] == true) {
      final stype = (data['senderType'] ?? 'private').toString();
      final msgNotReady = data['message']?.toString() ??
          (stype == 'global'
              ? 'Sender global belum aktif.'
              : 'Sender private belum aktif. Silakan pairing terlebih dahulu.');
      _log('ERROR', '✗ Sender $stype belum aktif');
      if (mounted) {
        setState(() {
          _isSending = false;
          _showProgress = false;
          _progressMsg = msgNotReady;
          _progressType = 'error';
        });
      }
      _setResponse('error', msgNotReady);
      _showAlert(
        stype == 'global'
            ? 'SENDER GLOBAL BELUM AKTIF'
            : 'SENDER PRIVATE BELUM AKTIF',
        msgNotReady,
      );
      return;
    }

    String msg;
    if (data['valid'] == false) {
      _log('ERROR', '✗ ${data['message'] ?? 'Gagal mengirim.'}');
      _setResponse('error', data['message'] ?? 'Gagal mengirim.');
      msg = data['message'] ?? 'Gagal mengirim.';
      if (mounted) setState(() {
        _progressMsg = msg;
        _progressType = 'error';
      });
    } else if (data['sended'] == true) {
      final label = isGroup ? 'grup target' : rawInput;
      _log('OK', '✓ Bug "$selectedBugId" terkirim ke $label');
      _setResponse('success', 'Bug "$selectedBugId" dikirim ke $label [${data['role'] ?? widget.role}]');
      if (!isGroup) targetCtrl.clear();
      if (isGroup) groupLinkCtrl.clear();
      if (mounted) setState(() {
        _progressMsg = 'BUG "$selectedBugId" TERKIRIM KE $label';
        _progressType = 'success';
      });
    } else {
      _log('ERROR', '✗ Server maintenance / response tidak dikenali');
      _setResponse('error', 'Gagal mengirim. Server maintenance.');
      if (mounted) setState(() {
        _progressMsg = 'Gagal mengirim. Server maintenance.';
        _progressType = 'error';
      });
    }
  } on Exception catch (e) {
    String msg;
    if (e.toString().contains('TimeoutException')) {
      msg = 'Request timeout. Periksa koneksi internet.';
      _log('ERROR', '✗ TimeoutException');
    } else {
      msg = 'Koneksi error. Periksa jaringan dan coba lagi.';
      _log('ERROR', '✗ ${e.runtimeType}: $e');
    }
    _setResponse('error', msg);
    if (mounted) setState(() {
      _progressMsg = msg;
      _progressType = 'error';
    });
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

void _showAlert(String title, String msg) {
  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: '',
    barrierColor: Colors.black87,
    transitionDuration: const Duration(milliseconds: 300),
    transitionBuilder: (_, anim, __, child) => ScaleTransition(
      scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
      child: FadeTransition(opacity: anim, child: child),
    ),
    pageBuilder: (ctx, _, __) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Container(
        decoration: BoxDecoration(
          color: _C.surface,
          borderRadius: BorderRadius.zero,
          border: Border.all(color: _C.black, width: 4),
          boxShadow: const [
            BoxShadow(color: _C.red, offset: Offset(8, 8)),
          ],
        ),
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _C.red,
              border: Border.all(color: _C.black, width: 3),
            ),
            child: const Icon(Icons.warning_amber_rounded, color: _C.white, size: 32),
          ),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(
            color: _C.black, fontSize: 18, fontWeight: FontWeight.w900,
            fontFamily: 'Orbitron',
          )),
          const SizedBox(height: 8),
          Text(msg, textAlign: TextAlign.center,
              style: const TextStyle(
                color: _C.textSub, fontSize: 13, height: 1.5,
                fontFamily: 'ShareTechMono',
              )),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: _GradBtn(label: 'OK', fullWidth: true, onTap: () => Navigator.pop(ctx)),
          ),
        ]),
      ),
    ),
  );
}

@override
Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      body: Stack(
        children: [
          SafeArea(
            child: FadeTransition(
              opacity: _entrance,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 34),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 16),
                    _buildModeToggle(),
const SizedBox(height: 16),
_buildTargetOnlyCard(),
const SizedBox(height: 20),
_buildBugPicker(),
const SizedBox(height: 20),
                    if (showSenderTypeSection) _buildSenderCard(),
                    if (showSenderTypeSection) const SizedBox(height: 20),
                    if (_responseMsg != null) _buildResultBanner(),
const SizedBox(height: 16),
// ═══ NEW ═══ Console panel di atas tombol LAUNCH
Container(
  key: _consoleKey,
  child: _buildConsolePanel(),
),
const SizedBox(height: 16),
_buildLaunchButton(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
          if (_showProgress) _buildProgressOverlay(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final rColor = _roleColor(widget.role);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.surface,
        border: Border.all(color: _C.black, width: 4),
        boxShadow: const [
          BoxShadow(color: _C.cyan, offset: Offset(6, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: rColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: _C.black, width: 3),
                ),
                child: const Icon(Icons.person_rounded, color: _C.black, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.username,
                      style: const TextStyle(
                        color: _C.black, fontSize: 16, fontWeight: FontWeight.w900,
                        letterSpacing: 0.5, fontFamily: 'Orbitron',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _buildTag(widget.role.toUpperCase(), rColor),
                        const SizedBox(width: 8),
                        _buildTag('SECURE', _C.green),
                      ],
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: _C.white,
                    border: Border.all(color: _C.black, width: 3),
                    boxShadow: const [BoxShadow(color: _C.black, offset: Offset(2, 2))],
                  ),
                  child: const Icon(Icons.close_rounded, color: _C.black, size: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.access_time_rounded, color: _C.textSub, size: 14),
              const SizedBox(width: 6),
              Text(
                'EXPIRED: ${widget.expiredDate}',
                style: const TextStyle(
                  color: _C.textSub, fontSize: 11, letterSpacing: 0.5,
                  fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: _C.black, width: 2),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: _C.black, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.8,
          fontFamily: 'Orbitron',
        ),
      ),
    );
  }


  Widget _buildModeToggle() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _C.surface,
        border: Border.all(color: _C.black, width: 4),
      ),
      child: Row(
        children: [
          _buildModeChip('NUMBER', _bugMode == 'number', Icons.phone_android_rounded, () {
            setState(() {
              _bugMode = 'number';
              targetCtrl.clear();
              groupLinkCtrl.clear();
              _resetSelectedBug();
            });
          }),
          _buildModeChip('GROUP', _bugMode == 'group', Icons.group_rounded, () {
            setState(() {
              _bugMode = 'group';
              targetCtrl.clear();
              groupLinkCtrl.clear();
              _resetSelectedBug();
            });
          }),
        ],
      ),
    );
  }

  Widget _buildModeChip(String label, bool active, IconData icon, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: active ? _C.yellow : _C.surface,
            borderRadius: BorderRadius.zero,
            border: active ? Border.all(color: _C.black, width: 3) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: _C.black, size: 16),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: _C.black,
                  fontSize: 11, fontWeight: FontWeight.w900,
                  letterSpacing: 1.2, fontFamily: 'Orbitron',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTargetOnlyCard() {
    final isGroup = _bugMode == 'group';
    final modeLabel = isGroup ? 'GROUP ATTACK' : 'NUMBER ATTACK';
    final modeColor = isGroup ? _C.blue : _C.red;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _C.surface,
        border: Border.all(color: _C.black, width: 4),
        boxShadow: [
          BoxShadow(color: modeColor, offset: const Offset(6, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10, height: 10,
                decoration: BoxDecoration(
                  color: modeColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: _C.black, width: 1),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'ATTACK SEQUENCE',
                style: TextStyle(
                  color: _C.black, fontSize: 13, fontWeight: FontWeight.w900,
                  letterSpacing: 1.5, fontFamily: 'Orbitron',
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: modeColor,
                  border: Border.all(color: _C.black, width: 2),
                ),
                child: Text(
                  modeLabel,
                  style: const TextStyle(
                    color: _C.white, fontSize: 9, fontWeight: FontWeight.w900,
                    letterSpacing: 1, fontFamily: 'Orbitron',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Divider(color: _C.black, height: 20, thickness: 2),
          _buildFieldLabel(isGroup ? 'GROUP LINK' : 'TARGET'),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: _C.white,
              border: Border.all(color: _C.black, width: 3),
            ),
            child: TextField(
              controller: isGroup ? groupLinkCtrl : targetCtrl,
              keyboardType: isGroup ? TextInputType.url : TextInputType.phone,
              style: const TextStyle(
                color: _C.black, fontSize: 14, fontWeight: FontWeight.w600,
                fontFamily: 'ShareTechMono',
              ),
              cursorColor: _C.black,
              decoration: InputDecoration(
                hintText: isGroup
                    ? 'https://chat.whatsapp.com/xxxxx'
                    : 'contoh : +628**',
                hintStyle: const TextStyle(
                  color: _C.textDim, fontSize: 12,
                  fontFamily: 'ShareTechMono',
                ),
                prefixIcon: Icon(
                  isGroup ? Icons.link_rounded : Icons.phone_android_rounded,
                  color: _C.black,
                  size: 20,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isGroup
                ? (groupLinkCtrl.text.isEmpty ? 'awaiting group link' : 'group: ${groupLinkCtrl.text}')
                : (targetCtrl.text.isEmpty ? 'awaiting target input' : 'target: ${targetCtrl.text}'),
            style: TextStyle(
              color: (isGroup ? groupLinkCtrl.text.isEmpty : targetCtrl.text.isEmpty)
                  ? _C.textDim
                  : _C.green,
              fontSize: 11, letterSpacing: 0.5, fontStyle: FontStyle.italic,
              fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String text) {
    return Row(
      children: [
        Container(
          width: 4, height: 14,
          decoration: BoxDecoration(
            color: _C.black, borderRadius: BorderRadius.zero,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            color: _C.black, fontSize: 11, fontWeight: FontWeight.w900,
            letterSpacing: 1.5, fontFamily: 'Orbitron',
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
// BUG PICKER — 2 MODE: ORBIT RING & HORIZONTAL CARDS
// ═══════════════════════════════════════════════════════════════════════════
Widget _buildBugPicker() {
  final bugs = _filteredBugs;
  final isGroup = _bugMode == 'group';

  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: _C.surface,
      border: Border.all(color: _C.black, width: 4),
      boxShadow: const [
        BoxShadow(color: _C.green, offset: Offset(6, 6)),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 10, height: 10,
              decoration: BoxDecoration(
                color: _C.red,
                shape: BoxShape.circle,
                border: Border.all(color: _C.black, width: 1),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isGroup ? 'PAYLOAD PICKER (GROUP)' : 'PAYLOAD PICKER (NUMBER)',
                style: const TextStyle(
                  color: _C.black, fontSize: 13, fontWeight: FontWeight.w900,
                  letterSpacing: 1.5, fontFamily: 'Orbitron',
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _C.white,
                border: Border.all(color: _C.black, width: 2),
              ),
              child: Text(
                '${bugs.length} BUG',
                style: const TextStyle(
                  color: _C.black, fontSize: 9, fontWeight: FontWeight.w900,
                  letterSpacing: 1, fontFamily: 'Orbitron',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Divider(color: _C.black, height: 20, thickness: 2),
        // Toggle tampilan: ORBIT | CARDS
        Row(
          children: [
            _buildPickerChip('ORBIT', _bugPickerMode == 'orbit',
                Icons.blur_circular_rounded, () {
              setState(() => _bugPickerMode = 'orbit');
            }),
            const SizedBox(width: 8),
            _buildPickerChip('CARDS', _bugPickerMode == 'cards',
                Icons.view_carousel_rounded, () {
              setState(() => _bugPickerMode = 'cards');
            }),
          ],
        ),
        const SizedBox(height: 12),
        if (bugs.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Text(
                'NO PAYLOAD AVAILABLE',
                style: TextStyle(
                  color: _C.textSub, fontSize: 11, letterSpacing: 1,
                  fontFamily: 'Orbitron', fontWeight: FontWeight.bold
                ),
              ),
            ),
          )
        else
          _bugPickerMode == 'orbit'
              ? _buildBugOrbitView(bugs)
              : _buildBugCardsView(bugs),
        const SizedBox(height: 12),
        if (bugs.isNotEmpty) _buildSelectedBugBadge(bugs),
      ],
    ),
  );
}

Widget _buildPickerChip(String label, bool active, IconData icon, VoidCallback onTap) {
  return Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? _C.cyan : _C.white,
          border: Border.all(color: _C.black, width: 3),
          boxShadow: active
              ? const [BoxShadow(color: _C.black, offset: Offset(3, 3))]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _C.black, size: 14),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: _C.black,
                fontSize: 10, fontWeight: FontWeight.w900,
                letterSpacing: 1.2, fontFamily: 'Orbitron',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ── ORBIT RING VIEW (dirapikan) ────────────────────────────────────────────
Widget _buildBugOrbitView(List<Map<String, dynamic>> bugs) {
  return SizedBox(
    height: 340,
    width: double.infinity,
    child: AnimatedBuilder(
      animation: _orbitCtrl,
      builder: (_, __) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final size = math.min(constraints.maxWidth, 340.0);
            final center = size / 2;
            // planet lebih kecil + radius aman agar tidak clipping
            const planetSize = 52.0;
            final orbitRadius = (size / 2) - (planetSize / 2) - 12;
            final n = bugs.length;

            return Center(
              child: SizedBox(
                width: size,
                height: size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // ring orbit
                    Container(
                      width: orbitRadius * 2,
                      height: orbitRadius * 2,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black38, width: 2),
                      ),
                    ),
                    // planet pusat
                    Container(
                      width: 64, height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _C.yellow,
                        border: Border.all(color: _C.black, width: 4),
                        boxShadow: const [
                          BoxShadow(color: _C.black, offset: Offset(4, 4)),
                        ],
                      ),
                      child: const Icon(
                        Icons.rocket_launch_rounded,
                        color: _C.black, size: 32,
                      ),
                    ),
                    // planet bug
                    ...List.generate(n, (i) {
                      final bug = bugs[i];
                      final isSelected = bug['bug_id'] == selectedBugId;
                      final baseAngle = (2 * math.pi / n) * i;
                      final angle = baseAngle + (_orbitCtrl.value * 2 * math.pi);
                      final x = center + orbitRadius * math.cos(angle);
                      final y = center + orbitRadius * math.sin(angle);
                      final isBehind = math.sin(angle) < 0;

                      return Positioned(
                        left: x - planetSize / 2,
                        top: y - planetSize / 2,
                        child: Opacity(
                          opacity: isBehind ? 0.65 : 1.0,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              setState(() => selectedBugId = bug['bug_id']);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: planetSize,
                              height: planetSize,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected ? _C.green : _C.white,
                                border: Border.all(
                                  color: _C.black,
                                  width: isSelected ? 4 : 3,
                                ),
                                boxShadow: isSelected
                                    ? const [
                                        BoxShadow(
                                          color: _C.black,
                                          offset: Offset(3, 3),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      (bug['bug_name'] ?? '?').toString().toUpperCase(),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: _C.black,
                                        fontSize: 9, fontWeight: FontWeight.w900,
                                        fontFamily: 'Orbitron',
                                        height: 1.0,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

// ── HORIZONTAL CARDS VIEW ─────────────────────────────────────────────────
Widget _buildBugCardsView(List<Map<String, dynamic>> bugs) {
  return SizedBox(
    height: 130,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 2),
      itemCount: bugs.length,
      separatorBuilder: (_, __) => const SizedBox(width: 12),
      itemBuilder: (context, i) {
        final bug = bugs[i];
        final isSelected = bug['bug_id'] == selectedBugId;
        return GestureDetector(
          onTap: () => setState(() => selectedBugId = bug['bug_id']),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 140,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected ? _C.green : _C.white,
              border: Border.all(color: _C.black, width: 3),
              boxShadow: isSelected
                  ? const [BoxShadow(color: _C.black, offset: Offset(4, 4))]
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 10, height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected ? _C.black : _C.red,
                        border: Border.all(color: _C.black, width: 1),
                      ),
                    ),
                    const Spacer(),
                    if (isSelected)
                      const Icon(Icons.check_circle_rounded,
                          color: _C.black, size: 16),
                  ],
                ),
                const Spacer(),
                Text(
                  (bug['bug_name'] ?? '?').toString().toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _C.black, fontSize: 12, fontWeight: FontWeight.w900,
                    fontFamily: 'Orbitron', height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  (bug['bug_id'] ?? '').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _C.textSub, fontSize: 9,
                    fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

Widget _buildSelectedBugBadge(List<Map<String, dynamic>> bugs) {
  final selected = bugs.firstWhere(
    (b) => b['bug_id'] == selectedBugId,
    orElse: () => {'bug_name': '-'},
  );
  return Center(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _C.white,
        border: Border.all(color: _C.black, width: 3),
        boxShadow: const [BoxShadow(color: _C.black, offset: Offset(2, 2))],
      ),
      child: Text(
        'SELECTED: ${selected['bug_name'] ?? '-'}',
        style: const TextStyle(
          color: _C.black, fontSize: 10, letterSpacing: 1,
          fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}

  Widget _buildSenderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _C.surface,
        border: Border.all(color: _C.black, width: 4),
        boxShadow: const [
          BoxShadow(color: _C.yellow, offset: Offset(6, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10, height: 10,
                decoration: BoxDecoration(
                  color: _C.cyan,
                  shape: BoxShape.circle,
                  border: Border.all(color: _C.black, width: 1),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'SENDER TYPE',
                style: TextStyle(
                  color: _C.black, fontSize: 13, fontWeight: FontWeight.w900,
                  letterSpacing: 1.5, fontFamily: 'Orbitron',
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Divider(color: _C.black, height: 20, thickness: 2),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _senderType = 'private'),
                  child: _buildTransmitOption(
                    label: 'PRIVATE',
                    icon: FontAwesomeIcons.userSecret.toIcon(),
                    active: _senderType == 'private',
                    subtitle: 'My Session',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (!canAccessGlobalSender) {
                      _showAlert('Locked', 'Fitur ini khusus VIP/Owner/HighOwner/Dev.');
                      return;
                    }
                    setState(() => _senderType = 'global');
                    _loadGlobalSenders();
                  },
                  child: _buildTransmitOption(
                    label: 'GLOBAL',
                    icon: FontAwesomeIcons.globe.toIcon(),
                    active: _senderType == 'global',
                    subtitle: !canAccessGlobalSender
                        ? 'VIP Only'
                        : _isLoadingSenders
                            ? '...'
                            : _sendersLoadError
                                ? 'Load Error'
                                : '${_globalSenders.length} Active',
                    disabled: !canAccessGlobalSender,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTransmitOption({
    required String label,
    required IconData icon,
    required bool active,
    required String subtitle,
    bool disabled = false,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: disabled
            ? _C.bg
            : (active ? _C.cyan : _C.surface),
        borderRadius: BorderRadius.zero,
        border: Border.all(
          color: _C.black,
          width: 3,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: disabled ? _C.textDim : _C.black,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: disabled ? _C.textDim : _C.black,
                  fontSize: 11, fontWeight: FontWeight.w900,
                  letterSpacing: 1, fontFamily: 'Orbitron',
                ),
              ),
              if (disabled) ...[
                const SizedBox(width: 4),
                const Icon(Icons.lock, color: _C.textDim, size: 12),
              ],
            ],
          ),
          const SizedBox(height: 6),
          if (active)
            Container(
              width: 16, height: 16,
              decoration: const BoxDecoration(
                color: _C.green,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, color: _C.black, size: 12),
            )
          else
            Container(
              width: 16, height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _C.black, width: 2),
              ),
            ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              color: disabled ? _C.textDim : Colors.black87,
              fontSize: 9, letterSpacing: 0.5, fontWeight: FontWeight.bold,
              fontFamily: 'ShareTechMono',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLaunchButton() {
    return GestureDetector(
      onTap: _isSending ? null : _sendBug,
      child: Container(
        width: double.infinity,
        height: 60,
        decoration: BoxDecoration(
          color: _isSending ? _C.textDim : _C.green,
          borderRadius: BorderRadius.zero,
          border: Border.all(color: _C.black, width: 4),
          boxShadow: [
            BoxShadow(
              color: _isSending ? Colors.transparent : _C.black,
              offset: const Offset(6, 6),
            ),
          ],
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _isSending
                ? const SizedBox(
                    key: ValueKey('loading'),
                    height: 24, width: 24,
                    child: CircularProgressIndicator(strokeWidth: 3, color: _C.black),
                  )
                : Row(
                    key: const ValueKey('send'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _bugMode == 'group' ? Icons.group_rounded : Icons.send_rounded,
                        color: _C.black, size: 24,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _bugMode == 'group' ? 'LAUNCH GROUP ATTACK' : 'LAUNCH ATTACK',
                        style: const TextStyle(
                          color: _C.black, fontWeight: FontWeight.w900,
                          fontSize: 15, letterSpacing: 1.2,
                          fontFamily: 'Orbitron',
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultBanner() {
    if (_responseMsg == null) return const SizedBox();
    final parts = _responseMsg!.split('|');
    final type = parts[0];
    final msg = parts.length > 1 ? parts[1] : '';

    Color color;
    IconData icon;
    switch (type) {
      case 'success':
        color = _C.green;
        icon = Icons.check_circle_rounded;
        break;
      case 'warning':
        color = _C.orange;
        icon = Icons.warning_rounded;
        break;
      default:
        color = _C.red;
        icon = Icons.error_rounded;
    }

    return FadeTransition(
      opacity: _resultFade,
      child: SlideTransition(
        position: _resultSlide,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _C.surface,
            border: Border.all(color: _C.black, width: 4),
            boxShadow: [
              BoxShadow(color: color, offset: const Offset(6, 6)),
            ],
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  msg,
                  style: const TextStyle(
                    color: _C.black, fontSize: 13, fontWeight: FontWeight.bold,
                    height: 1.4, fontFamily: 'ShareTechMono',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

    Widget _buildProgressOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withOpacity(0.85),
        child: Center(
          child: _ProgressCard(
            message: _progressMsg,
            type: _progressType,
            isSending: _isSending,
            onDone: () {
              if (mounted) setState(() => _showProgress = false);
            },
          ),
        ),
      ),
    );
  }
  // ═══ NEW ═══ CONSOLE PANEL
  Widget _buildConsolePanel() {
    Color colorFor(String level) {
      switch (level) {
        case 'OK':    return _C.green;
        case 'WARN':  return _C.orange;
        case 'ERROR': return _C.red;
        case 'DEBUG': return _C.purple;
        default:      return _C.blue;
      }
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _C.black,
        border: Border.all(color: _C.black, width: 4),
        boxShadow: const [BoxShadow(color: _C.cyan, offset: Offset(6, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => setState(() => _consoleExpanded = !_consoleExpanded),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              color: _C.cyan,
              child: Row(
                children: [
                  const Icon(Icons.terminal_rounded, color: _C.black, size: 16),
                  const SizedBox(width: 8),
                  const Text(
                    'CONSOLE PANEL',
                    style: TextStyle(
                      color: _C.black, fontSize: 11, fontWeight: FontWeight.w900,
                      letterSpacing: 1.2, fontFamily: 'Orbitron',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _C.black,
                      border: Border.all(color: _C.black, width: 1),
                    ),
                    child: Text(
                      '${_logs.length}',
                      style: const TextStyle(
                        color: _C.cyan, fontSize: 9, fontWeight: FontWeight.w900,
                        fontFamily: 'ShareTechMono',
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (_logs.isNotEmpty)
                    GestureDetector(
                      onTap: () => setState(() => _logs.clear()),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _C.white,
                          border: Border.all(color: _C.black, width: 2),
                        ),
                        child: const Text(
                          'CLEAR',
                          style: TextStyle(
                            color: _C.black, fontSize: 9, fontWeight: FontWeight.w900,
                            letterSpacing: 1, fontFamily: 'Orbitron',
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(width: 6),
                  Icon(
                    _consoleExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: _C.black, size: 18,
                  ),
                ],
              ),
            ),
          ),
          if (_consoleExpanded)
            Container(
              height: 200,
              padding: const EdgeInsets.all(10),
              child: _logs.isEmpty
                  ? const Center(
                      child: Text(
                        '// no logs yet — press LAUNCH to start',
                        style: TextStyle(
                          color: _C.textDim, fontSize: 11,
                          fontFamily: 'ShareTechMono', fontStyle: FontStyle.italic,
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _consoleScrollCtrl,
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
                              style: const TextStyle(
                                fontFamily: 'ShareTechMono',
                                fontSize: 10, height: 1.4,
                              ),
                              children: [
                                TextSpan(
                                  text: '$time  ',
                                  style: const TextStyle(color: _C.textDim),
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
                                  style: const TextStyle(color: _C.white),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
        ],
      ),
    );
  }
} // ← tutup class _HomePageState

// ═══════════════════════════════════════════════════════════════════════════
// PROGRESS CARD
// ═══════════════════════════════════════════════════════════════════════════
class _ProgressCard extends StatefulWidget {
  final String message;
  final String type;
  final bool isSending;
  final VoidCallback onDone;

  const _ProgressCard({
    required this.message,
    required this.type,
    required this.isSending,
    required this.onDone,
  });

  @override
  State<_ProgressCard> createState() => _ProgressCardState();
}

class _ProgressCardState extends State<_ProgressCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _spinCtrl;
  int _countdown = 5;
  bool _showDone = false;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _startCountdown();
  }

  void _startCountdown() {
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      if (_countdown > 1) {
        setState(() => _countdown--);
        _startCountdown();
      } else {
        if (!mounted) return;
        setState(() => _showDone = true);
      }
    });
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSuccess = widget.type == 'success';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 360),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: _C.black, width: 4),
        boxShadow: [
          BoxShadow(
            color: isSuccess ? _C.green : _C.red,
            offset: const Offset(8, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isSuccess ? _C.green : _C.red,
                border: Border.all(color: _C.black, width: 3),
              ),
              child: Text(
                isSuccess ? 'ATTACK STATUS' : 'ATTACK ERROR',
                style: const TextStyle(
                  color: _C.black,
                  fontSize: 12, fontWeight: FontWeight.w900,
                  letterSpacing: 2, fontFamily: 'Orbitron',
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: 130, height: 130,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 130, height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.black12,
                        width: 4,
                      ),
                    ),
                  ),
                  if (widget.isSending)
                    RotationTransition(
                      turns: _spinCtrl,
                      child: CustomPaint(
                        size: const Size(130, 130),
                        painter: _SpinnerArcPainter(
                          color: isSuccess ? _C.green : _C.red,
                        ),
                      ),
                    ),
                  if (!_showDone)
                    Text(
                      '$_countdown',
                      style: const TextStyle(
                        color: _C.black,
                        fontSize: 44, fontWeight: FontWeight.w900,
                        fontFamily: 'Orbitron',
                      ),
                    )
                  else
                    Icon(
                      isSuccess ? Icons.check_circle_rounded : Icons.error_rounded,
                      color: isSuccess ? _C.green : _C.red,
                      size: 64,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _C.white,
                border: Border.all(color: _C.black, width: 3),
              ),
              child: Text(
                widget.message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _C.black, fontSize: 12, height: 1.4,
                  fontWeight: FontWeight.bold, fontFamily: 'ShareTechMono',
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (_showDone)
              SizedBox(
                width: double.infinity,
                height: 54,
                child: GestureDetector(
                  onTap: widget.onDone,
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSuccess ? _C.green : _C.red,
                      border: Border.all(color: _C.black, width: 3),
                      boxShadow: const [
                        BoxShadow(color: _C.black, offset: Offset(4, 4)),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        isSuccess ? 'SUKSES' : 'TUTUP',
                        style: const TextStyle(
                          color: _C.black, fontSize: 16,
                          fontWeight: FontWeight.w900, letterSpacing: 2,
                          fontFamily: 'Orbitron',
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SpinnerArcPainter extends CustomPainter {
  final Color color;
  _SpinnerArcPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      0, math.pi * 1.4, false, paint,
    );
  }

  @override
  bool shouldRepaint(_SpinnerArcPainter old) => old.color != color;
}

class _GradBtn extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final bool fullWidth;
  const _GradBtn({required this.label, required this.onTap, this.fullWidth = false});

  @override
  State<_GradBtn> createState() => _GradBtnState();
}

class _GradBtnState extends State<_GradBtn> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          height: 50,
          width: widget.fullWidth ? double.infinity : null,
          decoration: BoxDecoration(
            color: _C.yellow,
            borderRadius: BorderRadius.zero,
            border: Border.all(color: _C.black, width: 3),
            boxShadow: _down
                ? []
                : const [
                    BoxShadow(
                      color: _C.black,
                      offset: Offset(4, 4),
                    ),
                  ],
          ),
          child: Center(
            child: Text(
              widget.label,
              style: const TextStyle(
                color: _C.black, fontWeight: FontWeight.w900, fontSize: 15,
                fontFamily: 'Orbitron',
              ),
            ),
          ),
        ),
      ),
    );
  }
}