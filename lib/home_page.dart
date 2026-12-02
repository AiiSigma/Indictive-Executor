// home_page.dart — GLASS THEME + ORBIT BUG CAROUSEL + PROGRESS CARD
// ✅ Background pakai GlassBg
// ✅ Bug carousel → ORBIT (roket di tengah, planet muter, TAP TETAP WORKS)
// ✅ Ukuran planet SAMA SEMUA & posisi rapi
// ✅ Progress card kirim bug PAKAI GAMBAR ASSET (assets/images/parchment.jpg)
// ✅ Semua fungsi existing UTUH 100%
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'fa_icon_ext.dart';
import 'urlpanel/constants.dart';
import 'glass_theme.dart';

// ─── Palette ──────────────────────────────────────────────────────────────
class _C {
  static const bg          = Color(0xFF020305);
  static const surface     = Color(0xFF0A0F1C);
  static const card        = Color(0xFF141B2D);
  static const cardHover   = Color(0xFF1E293B);
  static const border      = Color(0xFF334155);
  static const borderLit   = Color(0xFF475569);
  static const silverBase  = Color(0xFF94A3B8);
  static const silverMid   = Color(0xFFCBD5E1);
  static const silverLit   = Color(0xFFF1F5F9);
  static const silverFrost = Color(0xFFE2E8F0);
  static const green       = Color(0xFF22C55E);
  static const greenDim    = Color(0xFF16A34A);
  static const red         = Color(0xFFEF4444);
  static const text        = Color(0xFFE2EDF9);
  static const textSub     = Color(0xFF94A3B8);
  static const textDim     = Color(0xFF64748B);

  static const LinearGradient silverGrad = LinearGradient(
    colors: [silverBase, silverMid, silverLit],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

Color _roleColor(String role) {
  switch (role.toLowerCase()) {
    case 'dev':        return const Color(0xFFEC4899);
    case 'highowner':  return const Color(0xFFA855F7);
    case 'owner':      return const Color(0xFFF59E0B);
    case 'moderator':  return const Color(0xFF06B6D4);
    case 'partner':    return const Color(0xFF3B82F6);
    case 'reseller':   return const Color(0xFF22C55E);
    case 'vip':        return const Color(0xFFEAB308);
    case 'member':     return _C.silverLit;
    default:           return _C.silverLit;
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

  List<String> _globalSenders    = [];
  bool         _isLoadingSenders = false;

  // Progress overlay state
  bool _showProgress = false;
  String _progressMsg = '';
  String _progressType = 'success';

  late AnimationController _entranceCtrl;
  late AnimationController _sendBtnCtrl;
  late AnimationController _resultCtrl;
  late AnimationController _waveCtrl;
  late AnimationController _orbitCtrl;
  late Animation<double> _entrance;
  late Animation<double> _sendPulse;
  late Animation<double> _sendGlow;
  late Animation<double> _resultFade;
  late Animation<Offset> _resultSlide;

  late VideoPlayerController _hoxenVideoCtrl;
  ChewieController? _hoxenChewieCtrl;
  bool _hoxenReady = false;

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

    _sendBtnCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _sendPulse = Tween<double>(begin: 1.0, end: 1.02).animate(
      CurvedAnimation(parent: _sendBtnCtrl, curve: Curves.easeInOut),
    );
    _sendGlow = Tween<double>(begin: 0.15, end: 0.5).animate(
      CurvedAnimation(parent: _sendBtnCtrl, curve: Curves.easeInOut),
    );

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

    _hoxenVideoCtrl = VideoPlayerController.asset('assets/videos/hoxten.mp4');
    _hoxenVideoCtrl.initialize().then((_) {
      if (!mounted) return;
      _hoxenVideoCtrl.setLooping(true);
      _hoxenVideoCtrl.setVolume(0);
      _hoxenVideoCtrl.play();
      setState(() {
        _hoxenReady = true;
        _hoxenChewieCtrl = ChewieController(
          videoPlayerController: _hoxenVideoCtrl,
          autoPlay: true,
          looping: true,
          showControls: false,
        );
      });
    }).catchError((_) {
      if (mounted) setState(() => _hoxenReady = false);
    });
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _sendBtnCtrl.dispose();
    _resultCtrl.dispose();
    _waveCtrl.dispose();
    _orbitCtrl.dispose();
    targetCtrl.dispose();
    groupLinkCtrl.dispose();
    _hoxenVideoCtrl.dispose();
    _hoxenChewieCtrl?.dispose();
    super.dispose();
  }

  Future<void> _loadGlobalSenders() async {
    if (!canAccessGlobalSender) return;
    setState(() => _isLoadingSenders = true);
    try {
      final res = await http.get(Uri.parse(
        '$kServerBaseUrl/getActiveSenders?key=${widget.sessionKey}',
      )).timeout(const Duration(seconds: 10));
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['senders'] != null) {
        if (mounted) setState(() => _globalSenders = List<String>.from(data['senders']));
      } else {
        if (mounted) setState(() => _globalSenders = []);
      }
    } catch (_) {
      if (mounted) setState(() => _globalSenders = []);
    } finally {
      if (mounted) setState(() => _isLoadingSenders = false);
    }
  }

  Future<void> _sendBug() async {
    final rawInput = targetCtrl.text.trim();
    final rawLink  = groupLinkCtrl.text.trim();
    final key = widget.sessionKey;
    final isGroup = _bugMode == 'group';

    if (isGroup) {
      if (!RegExp(r'chat\.whatsapp\.com/[A-Za-z0-9]{20,}').hasMatch(rawLink)) {
        _showAlert('Link Grup Tidak Valid', 'Format: https://chat.whatsapp.com/xxxxx');
        return;
      }
    } else {
      if (formatPhone(rawInput) == null) {
        _showAlert('Nomor Tidak Valid', 'Gunakan format internasional.\nContoh: +62812xxxxxxxx');
        return;
      }
    }

    if (selectedBugId.isEmpty) {
      _showAlert('Pilih Bug', 'Silakan pilih bug terlebih dahulu.');
      return;
    }

    setState(() { _isSending = true; _responseMsg = null; });
    _resultCtrl.reset();

    setState(() {
      _showProgress = true;
      _progressMsg = 'MENGIRIM ${isGroup ? 'GROUP ATTACK' : 'NUMBER ATTACK'}...';
    });

    try {
      final params = <String, String>{
        'key': key,
        'bug': selectedBugId,
      };

      if (isGroup) {
        params['grouplink'] = rawLink;
        if (canAccessGlobalSender && _senderType == 'global') {
          params['senderMode'] = 'global';
        }
      } else {
        params['target'] = rawInput;
        if (canAccessGlobalSender && _senderType == 'global') {
          params['senderMode'] = 'global';
        }
      }

      final url = Uri.parse('$kServerBaseUrl/sendBug').replace(queryParameters: params);
      final res = await http.get(url).timeout(const Duration(seconds: 20));
      final data = jsonDecode(res.body);

      String msg;
      if (data['valid'] == false) {
        _setResponse('error', data['message'] ?? 'Gagal mengirim.');
        msg = data['message'] ?? 'Gagal mengirim.';
        if (mounted) setState(() {
          _progressMsg = msg;
          _progressType = 'error';
        });
      } else if (data['sended'] == true) {
        final label = isGroup ? 'grup target' : rawInput;
        _setResponse('success', 'Bug "${selectedBugId}" dikirim ke $label [${data['role'] ?? widget.role}]');
        if (!isGroup) targetCtrl.clear();
        if (isGroup) groupLinkCtrl.clear();
        if (mounted) setState(() {
          _progressMsg = 'BUG "${selectedBugId}" TERKIRIM KE $label';
          _progressType = 'success';
        });
      } else {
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
      } else {
        msg = 'Koneksi error. Periksa jaringan dan coba lagi.';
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
            color: _C.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _C.silverBase.withOpacity(0.3), width: 1),
            boxShadow: [BoxShadow(color: _C.silverBase.withOpacity(0.1), blurRadius: 40)],
          ),
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _C.silverBase.withOpacity(0.1),
                border: Border.all(color: _C.silverBase.withOpacity(0.3)),
              ),
              child: const Icon(Icons.warning_amber_rounded, color: _C.silverBase, size: 24),
            ),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(
              color: _C.text, fontSize: 16, fontWeight: FontWeight.w800,
              fontFamily: 'Orbitron',
            )),
            const SizedBox(height: 6),
            Text(msg, textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _C.textSub, fontSize: 13, height: 1.5,
                  fontFamily: 'ShareTechMono',
                )),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 44,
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
      backgroundColor: GlassPalette.bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: GlassBg(bgAsset: 'assets/images/bg_glass.jpg', child: const SizedBox()),
          ),
          Positioned.fill(child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.55),
                  Colors.black.withOpacity(0.72),
                  Colors.black.withOpacity(0.88),
                ],
              ),
            ),
          )),
          SafeArea(
            child: FadeTransition(
              opacity: _entrance,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 34),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 14),
                    _buildVideoCard(),
                    const SizedBox(height: 14),
                    _buildModeToggle(),
                    const SizedBox(height: 14),
                    _buildTargetOnlyCard(),
                    const SizedBox(height: 18),
                    _buildBugOrbitCarousel(),
                    const SizedBox(height: 18),
                    if (showSenderTypeSection) _buildSenderCard(),
                    if (showSenderTypeSection) const SizedBox(height: 18),
                    if (_responseMsg != null) _buildResultBanner(),
                    const SizedBox(height: 12),
                    _buildLaunchButton(),
                    const SizedBox(height: 18),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border.withOpacity(0.6), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: rColor.withOpacity(0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: rColor.withOpacity(0.5), width: 1.5),
                ),
                child: Icon(Icons.person_rounded, color: rColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.username,
                      style: const TextStyle(
                        color: _C.text, fontSize: 16, fontWeight: FontWeight.w900,
                        letterSpacing: 0.5, fontFamily: 'Orbitron',
                      ),
                    ),
                    const SizedBox(height: 4),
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _C.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _C.green.withOpacity(0.3), width: 0.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5, height: 5,
                      decoration: const BoxDecoration(color: _C.green, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 5),
                    const Text('ONLINE', style: TextStyle(
                      color: _C.green, fontSize: 9, fontWeight: FontWeight.w800,
                      letterSpacing: 0.5, fontFamily: 'Orbitron',
                    )),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(
                    color: _C.silverBase.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _C.border.withOpacity(0.5), width: 0.8),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, color: _C.silverBase, size: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.access_time_rounded, color: _C.textDim, size: 11),
              const SizedBox(width: 4),
              Text(
                'EXPIRED: ${widget.expiredDate}',
                style: const TextStyle(
                  color: _C.textDim, fontSize: 11, letterSpacing: 0.5,
                  fontFamily: 'ShareTechMono',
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
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withOpacity(0.3), width: 0.6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color, fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 0.8,
          fontFamily: 'Orbitron',
        ),
      ),
    );
  }

  Widget _buildVideoCard() {
    return Container(
      width: double.infinity,
      height: 200,
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border.withOpacity(0.5), width: 0.8),
        boxShadow: [BoxShadow(color: _C.silverBase.withOpacity(0.05), blurRadius: 12)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: _hoxenReady && _hoxenChewieCtrl != null
            ? Chewie(controller: _hoxenChewieCtrl!)
            : const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _DotsLoader(),
                    SizedBox(height: 8),
                    Text(
                      'Memuat video...',
                      style: TextStyle(
                        color: _C.textDim, fontSize: 12, letterSpacing: 0.5,
                        fontFamily: 'ShareTechMono',
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildModeToggle() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.border.withOpacity(0.5), width: 0.8),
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
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? _C.silverBase.withOpacity(0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: active ? Border.all(color: _C.silverBase.withOpacity(0.4), width: 0.8) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: active ? _C.silverLit : _C.textDim, size: 14),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: active ? _C.silverLit : _C.textDim,
                  fontSize: 10, fontWeight: FontWeight.w800,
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
    final modeColor = isGroup ? const Color(0xFF3B82F6) : _C.red;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border.withOpacity(0.5), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8, height: 8,
                decoration: BoxDecoration(
                  color: modeColor,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: modeColor.withOpacity(0.5), blurRadius: 6)],
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'ATTACK SEQUENCE',
                style: TextStyle(
                  color: _C.text, fontSize: 13, fontWeight: FontWeight.w800,
                  letterSpacing: 1.5, fontFamily: 'Orbitron',
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: modeColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: modeColor.withOpacity(0.4), width: 0.8),
                ),
                child: Text(
                  modeLabel,
                  style: TextStyle(
                    color: modeColor, fontSize: 8, fontWeight: FontWeight.w900,
                    letterSpacing: 1, fontFamily: 'Orbitron',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Divider(color: _C.border.withOpacity(0.4), height: 16),
          _buildFieldLabel(isGroup ? 'GROUP LINK' : 'TARGET'),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.4),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _C.border.withOpacity(0.5), width: 0.8),
            ),
            child: TextField(
              controller: isGroup ? groupLinkCtrl : targetCtrl,
              keyboardType: isGroup ? TextInputType.url : TextInputType.phone,
              style: const TextStyle(
                color: _C.text, fontSize: 14, fontWeight: FontWeight.w600,
                fontFamily: 'ShareTechMono',
              ),
              cursorColor: _C.silverLit,
              decoration: InputDecoration(
                hintText: isGroup
                    ? 'https://chat.whatsapp.com/xxxxx'
                    : 'contoh : +628**',
                hintStyle: TextStyle(
                  color: _C.textDim.withOpacity(0.6), fontSize: 12,
                  fontFamily: 'ShareTechMono',
                ),
                prefixIcon: Icon(
                  isGroup ? Icons.link_rounded : Icons.phone_android_rounded,
                  color: _C.textDim,
                  size: 18,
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
                  ? _C.textDim.withOpacity(0.5)
                  : _C.green.withOpacity(0.7),
              fontSize: 10, letterSpacing: 0.5, fontStyle: FontStyle.italic,
              fontFamily: 'ShareTechMono',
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
          width: 3, height: 12,
          decoration: BoxDecoration(
            color: _C.red, borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            color: _C.textSub, fontSize: 10, fontWeight: FontWeight.w700,
            letterSpacing: 1.5, fontFamily: 'Orbitron',
          ),
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  // BUG ORBIT CAROUSEL — UKURAN SAMA, POSISI TENGAH RAPI
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildBugOrbitCarousel() {
    final bugs = _filteredBugs;
    final isGroup = _bugMode == 'group';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border.withOpacity(0.5), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8, height: 8,
                decoration: BoxDecoration(
                  color: _C.red,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: _C.red.withOpacity(0.5), blurRadius: 6)],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isGroup ? 'PAYLOAD ORBIT (GROUP)' : 'PAYLOAD ORBIT (NUMBER)',
                style: const TextStyle(
                  color: _C.text, fontSize: 13, fontWeight: FontWeight.w800,
                  letterSpacing: 1.5, fontFamily: 'Orbitron',
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _C.silverBase.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _C.silverBase.withOpacity(0.4), width: 0.8),
                ),
                child: Text(
                  '${bugs.length} BUG',
                  style: const TextStyle(
                    color: _C.silverBase, fontSize: 8, fontWeight: FontWeight.w900,
                    letterSpacing: 1, fontFamily: 'Orbitron',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Divider(color: _C.border.withOpacity(0.4), height: 16),
          if (bugs.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Text(
                  'NO PAYLOAD AVAILABLE',
                  style: TextStyle(
                    color: _C.textDim, fontSize: 11, letterSpacing: 1,
                    fontFamily: 'Orbitron',
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height: 300,
              width: double.infinity,
              child: AnimatedBuilder(
                animation: _orbitCtrl,
                builder: (_, __) {
                  const size = 300.0;
                  const center = size / 2;
                  const orbitRadius = 115.0;
                  final n = bugs.length;

                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(size, size),
                        painter: _OrbitRingPainter(),
                      ),
                      Container(
                        width: 64, height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const RadialGradient(
                            colors: [Color(0xFFFF6B35), Color(0xFFDC2626)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFF6B35).withOpacity(0.5),
                              blurRadius: 20, spreadRadius: 2,
                            ),
                          ],
                          border: Border.all(color: Colors.white.withOpacity(0.7), width: 1.5),
                        ),
                        child: const Icon(
                          Icons.rocket_launch_rounded,
                          color: Colors.white, size: 32,
                        ),
                      ),
                      ...List.generate(n, (i) {
                        final bug = bugs[i];
                        final isSelected = bug['bug_id'] == selectedBugId;
                        final baseAngle = (2 * math.pi / n) * i;
                        final angle = baseAngle + (_orbitCtrl.value * 2 * math.pi);
                        final x = center + orbitRadius * math.cos(angle);
                        final y = center + orbitRadius * math.sin(angle);
                        final isBehind = math.sin(angle) < 0;
                        const planetSize = 52.0;

                        return Positioned(
                          left: x - planetSize / 2,
                          top: y - planetSize / 2,
                          child: Opacity(
                            opacity: isBehind ? 0.75 : 1.0,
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
                                  gradient: LinearGradient(
                                    colors: isSelected
                                        ? [_C.green, _C.greenDim]
                                        : [_C.silverBase, _C.silverLit],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  border: Border.all(
                                    color: isSelected ? Colors.white : Colors.white.withOpacity(0.3),
                                    width: isSelected ? 2.5 : 1.2,
                                  ),
                                  boxShadow: [
                                    if (isSelected)
                                      BoxShadow(
                                        color: _C.green.withOpacity(0.7),
                                        blurRadius: 16, spreadRadius: 2,
                                      ),
                                  ],
                                ),
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Text(
                                      (bug['bug_name'] ?? '?').toString().toUpperCase(),
                                      textAlign: TextAlign.center,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isSelected ? Colors.black : Colors.black87,
                                        fontSize: 8, fontWeight: FontWeight.w900,
                                        letterSpacing: 0.2, fontFamily: 'Orbitron',
                                        height: 1.0,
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
                  );
                },
              ),
            ),
          const SizedBox(height: 8),
          if (bugs.isNotEmpty)
            Center(
              child: Text(
                'SELECTED: ${(bugs.firstWhere((b) => b['bug_id'] == selectedBugId, orElse: () => {'bug_name': '-'})['bug_name'] ?? '-')}',
                style: const TextStyle(
                  color: _C.green, fontSize: 10, letterSpacing: 1,
                  fontFamily: 'ShareTechMono',
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSenderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _C.border.withOpacity(0.5), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8, height: 8,
                decoration: BoxDecoration(
                  color: _C.silverBase,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: _C.silverBase.withOpacity(0.3), blurRadius: 4)],
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'SENDER TYPE',
                style: TextStyle(
                  color: _C.text, fontSize: 13, fontWeight: FontWeight.w800,
                  letterSpacing: 1.5, fontFamily: 'Orbitron',
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Divider(color: _C.border.withOpacity(0.4), height: 16),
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
              const SizedBox(width: 10),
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
            ? Colors.black.withOpacity(0.5)
            : (active ? _C.silverBase.withOpacity(0.1) : Colors.black.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: disabled
              ? _C.border.withOpacity(0.2)
              : (active ? _C.silverBase.withOpacity(0.4) : _C.border.withOpacity(0.3)),
          width: active ? 1 : 0.5,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: disabled
                    ? _C.textDim.withOpacity(0.4)
                    : (active ? _C.silverLit : _C.textDim),
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: disabled
                      ? _C.textDim.withOpacity(0.4)
                      : (active ? _C.silverLit : _C.textDim),
                  fontSize: 11, fontWeight: FontWeight.w800,
                  letterSpacing: 1, fontFamily: 'Orbitron',
                ),
              ),
              if (disabled) ...[
                const SizedBox(width: 4),
                const Icon(Icons.lock, color: _C.textDim, size: 12),
              ],
            ],
          ),
          const SizedBox(height: 4),
          if (disabled)
            Container(
              width: 16, height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _C.textDim.withOpacity(0.2), width: 1),
              ),
              child: const Icon(Icons.lock_outline, color: _C.textDim, size: 9),
            )
          else if (active)
            Container(
              width: 16, height: 16,
              decoration: BoxDecoration(
                color: _C.green,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: _C.green.withOpacity(0.4), blurRadius: 4)],
              ),
              child: const Icon(Icons.check, color: Colors.white, size: 10),
            )
          else
            Container(
              width: 16, height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _C.textDim.withOpacity(0.4), width: 1),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: disabled ? _C.textDim.withOpacity(0.5) : _C.textDim,
              fontSize: 9, letterSpacing: 0.5,
              fontFamily: 'ShareTechMono',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLaunchButton() {
    return AnimatedBuilder(
      animation: _sendBtnCtrl,
      builder: (_, __) => GestureDetector(
        onTap: _isSending ? null : _sendBug,
        child: Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            gradient: _C.silverGrad,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: _C.silverMid.withOpacity(_isSending ? 0.15 : _sendGlow.value),
                blurRadius: 24, offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (_isSending)
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: AnimatedBuilder(
                      animation: _waveCtrl,
                      builder: (_, __) => CustomPaint(
                        painter: _WavePainter(_waveCtrl.value),
                        size: const Size(double.infinity, 56),
                      ),
                    ),
                  ),
                ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _isSending
                    ? const SizedBox(
                        key: ValueKey('loading'),
                        height: 22, width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.black87),
                      )
                    : Row(
                        key: const ValueKey('send'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _bugMode == 'group' ? Icons.group_rounded : Icons.send_rounded,
                            color: Colors.black87, size: 22,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _bugMode == 'group' ? 'LAUNCH GROUP ATTACK' : 'LAUNCH ATTACK',
                            style: const TextStyle(
                              color: Colors.black87, fontWeight: FontWeight.w900,
                              fontSize: 15, letterSpacing: 1.2,
                              fontFamily: 'Orbitron',
                            ),
                          ),
                        ],
                      ),
              ),
            ],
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
        color = _C.silverBase;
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
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.4), width: 0.8),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  msg,
                  style: const TextStyle(
                    color: _C.text, fontSize: 12, fontWeight: FontWeight.w600,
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
        color: Colors.black.withOpacity(0.78),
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
}

// ═══════════════════════════════════════════════════════════════════════════
// PROGRESS CARD — pakai GAMBAR ASSET (assets/images/parchment.jpg)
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
  bool _countdownFinished = false;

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
        setState(() {
          _countdownFinished = true;
          _showDone = true;
        });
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
      margin: const EdgeInsets.symmetric(horizontal: 28),
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 360),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: (isSuccess ? const Color(0xFF6B4F2A) : const Color(0xFF7A2E2E))
              .withOpacity(0.7),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.6),
            blurRadius: 30, spreadRadius: 2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // ✅ BACKGROUND DARI ASSET
            Positioned.fill(
              child: Image.asset(
                'assets/images/parchment.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFE8D5B7), Color(0xFFC9B08E)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.15),
                      Colors.black.withOpacity(0.45),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: (isSuccess ? Colors.amberAccent : Colors.redAccent)
                            .withOpacity(0.7),
                        width: 1.2,
                      ),
                    ),
                    child: Text(
                      isSuccess ? 'ATTACK STATUS' : 'ATTACK ERROR',
                      style: TextStyle(
                        color: isSuccess ? Colors.amberAccent : Colors.redAccent,
                        fontSize: 11, fontWeight: FontWeight.w900,
                        letterSpacing: 2, fontFamily: 'Orbitron',
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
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
                              color: Colors.black.withOpacity(0.25),
                              width: 3,
                            ),
                          ),
                        ),
                        if (widget.isSending)
                          RotationTransition(
                            turns: _spinCtrl,
                            child: CustomPaint(
                              size: const Size(130, 130),
                              painter: _SpinnerArcPainter(
                                color: isSuccess
                                    ? const Color(0xFFD97706)
                                    : const Color(0xFFDC2626),
                              ),
                            ),
                          ),
                        if (!_showDone)
                          Text(
                            '$_countdown',
                            style: const TextStyle(
                              color: Color(0xFF3E2A14),
                              fontSize: 44, fontWeight: FontWeight.w900,
                              fontFamily: 'Orbitron',
                              shadows: [
                                Shadow(color: Colors.white54, blurRadius: 4),
                              ],
                            ),
                          )
                        else
                          Icon(
                            isSuccess ? Icons.check_circle_rounded : Icons.error_rounded,
                            color: isSuccess ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                            size: 60,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white24, width: 1),
                    ),
                    child: Text(
                      widget.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white, fontSize: 12, height: 1.4,
                        fontWeight: FontWeight.w600, fontFamily: 'ShareTechMono',
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (_showDone)
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: GestureDetector(
                        onTap: widget.onDone,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: isSuccess
                                ? const LinearGradient(
                                    colors: [Color(0xFF22C55E), Color(0xFF16A34A)],
                                  )
                                : const LinearGradient(
                                    colors: [Color(0xFFEF4444), Color(0xFFB91C1C)],
                                  ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: (isSuccess ? Colors.green : Colors.red)
                                    .withOpacity(0.5),
                                blurRadius: 16, offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              isSuccess ? 'SUKSES' : 'TUTUP',
                              style: const TextStyle(
                                color: Colors.white, fontSize: 15,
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
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ORBIT RING PAINTER
// ═══════════════════════════════════════════════════════════════════════════
class _OrbitRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = 115.0;

    final paint = Paint()
      ..color = _C.silverBase.withOpacity(0.25)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    const dashCount = 48;
    const dashRatio = 0.5;
    final total = 2 * math.pi;
    for (int i = 0; i < dashCount; i++) {
      final start = (total / dashCount) * i;
      final sweep = (total / dashCount) * dashRatio;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start, sweep, false, paint,
      );
    }

    canvas.drawCircle(
      center, 50,
      Paint()
        ..color = _C.silverBase.withOpacity(0.15)
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_OrbitRingPainter old) => false;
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
      ..strokeWidth = 5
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

class _WavePainter extends CustomPainter {
  final double t;
  _WavePainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.15)..style = PaintingStyle.fill;
    final path = Path();
    path.moveTo(0, size.height);
    for (double x = 0; x <= size.width; x++) {
      final y = size.height * 0.5 +
          math.sin((x / size.width * 4 * math.pi) + (t * math.pi * 2)) * size.height * 0.2;
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.t != t;
}

class _DotsLoader extends StatefulWidget {
  const _DotsLoader();

  @override
  State<_DotsLoader> createState() => _DotsLoaderState();
}

class _DotsLoaderState extends State<_DotsLoader> with SingleTickerProviderStateMixin {
  late AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          final t = ((_c.value - i / 3) % 1.0).clamp(0.0, 1.0);
          final s = math.sin(t * math.pi);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Transform.scale(
              scale: 0.5 + s * 0.5,
              child: Container(
                width: 10, height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _C.silverMid.withOpacity(0.4 + s * 0.6),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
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
          height: 48,
          width: widget.fullWidth ? double.infinity : null,
          decoration: BoxDecoration(
            gradient: _C.silverGrad,
            borderRadius: BorderRadius.circular(14),
            boxShadow: _down
                ? []
                : [
                    BoxShadow(
                      color: _C.silverMid.withOpacity(0.3),
                      blurRadius: 12, offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Center(
            child: Text(
              widget.label,
              style: const TextStyle(
                color: Colors.black87, fontWeight: FontWeight.w800, fontSize: 15,
                fontFamily: 'Orbitron',
              ),
            ),
          ),
        ),
      ),
    );
  }
}