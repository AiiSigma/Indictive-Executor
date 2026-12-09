// admin_panel_page.dart — ADMIN PANEL (Neo-Brutalism)
// ═══════════════════════════════════════════════════════════════
// Panel untuk role ADMIN (tangan kanan owner). 2 tab terpisah:
//   1. BUAT MEMBER    → buat akun member biasa / member VIP
//   2. KELOLA MEMBER  → lihat daftar member + tambah durasi + hapus member
// Guard: selain admin/owner → notifikasi + dilempar keluar.
// Admin hanya bisa membuat & mengelola MEMBER (bukan admin/owner).
// ═══════════════════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'urlpanel/constants.dart';

class _AC {
  static const bg = Color(0xFFF4F4F0);
  static const black = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);
  static const red = Color(0xFFFF3B30);
  static const green = Color(0xFF34C759);
  static const yellow = Color(0xFFFFCC00);
  static const blue = Color(0xFF007AFF);
  static const grey = Color(0xFF8A8A8E);
}

class AdminPanelPage extends StatefulWidget {
  final String username;
  final String sessionKey;
  final String role;

  const AdminPanelPage({
    super.key,
    required this.username,
    required this.sessionKey,
    required this.role,
  });

  @override
  State<AdminPanelPage> createState() => _AdminPanelPageState();
}

class _AdminPanelPageState extends State<AdminPanelPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  // daftar member
  List<Map<String, dynamic>> _members = [];
  bool _loading = false;
  String? _listError;

  // form buat
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _dayCtrl = TextEditingController(text: '30');
  bool _vip = false;
  bool _creating = false;
  String? _createMsg;

  // kelola
  String? _durTarget;
  final _addDayCtrl = TextEditingController(text: '30');
  bool _savingDur = false;
  String? _durMsg;
  bool _deleting = false;
  String? _delMsg;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _tabCtrl.addListener(() {
      if (!_tabCtrl.indexIsChanging && _tabCtrl.index == 1) _loadMembers();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final r = widget.role.toLowerCase();
      if (r != 'admin' && r != 'owner') {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: _AC.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(0),
              side: const BorderSide(color: _AC.red, width: 4),
            ),
            title: const Text('AKSES DITOLAK',
                style: TextStyle(
                    fontFamily: 'ShareTechMono',
                    fontWeight: FontWeight.bold,
                    color: _AC.red)),
            content: const Text(
              'Panel ini khusus role ADMIN.\nHubungi Owner untuk akses lebih.',
              style: TextStyle(fontFamily: 'ShareTechMono'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context)
                  ..pop()
                  ..pop(),
                child: const Text('KEMBALI',
                    style: TextStyle(
                        color: _AC.black, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      } else {
        _loadMembers();
      }
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _dayCtrl.dispose();
    _addDayCtrl.dispose();
    super.dispose();
  }

  // ─── API ────────────────────────────────────────────────────
  Future<void> _loadMembers() async {
    final r = widget.role.toLowerCase();
    if (r != 'admin' && r != 'owner') return;
    setState(() { _loading = true; _listError = null; });
    try {
      final uri =
          Uri.parse('$kServerBaseUrl/listUsers?key=${widget.sessionKey}');
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['authorized'] == true) {
        final list = List<Map<String, dynamic>>.from(data['users'] ?? []);
        // admin hanya melihat member (owner melihat semua di Owner Panel)
        list.sort((a, b) =>
            (a['username'] ?? '').toString().compareTo(b['username'] ?? ''));
        setState(() {
          _members = list
              .where((u) => (u['role'] ?? 'member') == 'member')
              .toList();
          _loading = false;
        });
      } else {
        setState(() {
          _loading = false;
          _listError = data['message'] ?? 'Tidak diizinkan.';
        });
      }
    } catch (e) {
      setState(() { _loading = false; _listError = 'Gagal terhubung server.'; });
    }
  }

  Future<void> _createMember() async {
    final u = _userCtrl.text.trim();
    final p = _passCtrl.text.trim();
    final d = int.tryParse(_dayCtrl.text.trim()) ?? 0;
    if (u.isEmpty || p.isEmpty || d <= 0) {
      setState(() => _createMsg = '⚠️ Username, password, dan durasi wajib diisi.');
      return;
    }
    setState(() { _creating = true; _createMsg = null; });
    try {
      final res = await http
          .post(
            Uri.parse('$kServerBaseUrl/submitPending'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'key': widget.sessionKey,
              'username': u,
              'password': p,
              'day': d,
              'role': 'member',
              'isVip': _vip,
            }),
          )
          .timeout(const Duration(seconds: 20));
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['authorized'] != false) {
        setState(() {
          _creating = false;
          _createMsg = '✅ Member $u${_vip ? ' (VIP)' : ''} dibuat, aktif $d hari.';
          _userCtrl.clear();
          _passCtrl.clear();
        });
        _loadMembers();
      } else {
        setState(() {
          _creating = false;
          _createMsg = '❌ ${data['message'] ?? 'Gagal membuat akun.'}';
        });
      }
    } catch (e) {
      setState(() { _creating = false; _createMsg = '❌ Gagal terhubung server.'; });
    }
  }

  Future<void> _extendDuration(String target) async {
    final d = int.tryParse(_addDayCtrl.text.trim()) ?? 0;
    if (d <= 0) {
      setState(() => _durMsg = '⚠️ Jumlah hari harus lebih dari 0.');
      return;
    }
    setState(() { _savingDur = true; _durMsg = null; });
    try {
      final uri = Uri.parse(
          '$kServerBaseUrl/editUser?key=${widget.sessionKey}&username=${Uri.encodeComponent(target)}&addDays=$d');
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['edited'] == true) {
        final newDate = data['user']?['expiredDate'] ?? '-';
        setState(() {
          _savingDur = false;
          _durMsg = '✅ Masa aktif $target +$d hari (sampai $newDate).';
        });
        _loadMembers();
      } else {
        setState(() {
          _savingDur = false;
          _durMsg = '❌ ${data['message'] ?? 'Gagal memperbarui durasi.'}';
        });
      }
    } catch (e) {
      setState(() { _savingDur = false; _durMsg = '❌ Gagal terhubung server.'; });
    }
  }

  Future<void> _deleteMember(String target) async {
    setState(() { _deleting = true; _delMsg = null; });
    try {
      final uri = Uri.parse(
          '$kServerBaseUrl/deleteUser?key=${widget.sessionKey}&username=${Uri.encodeComponent(target)}');
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['deleted'] == true) {
        setState(() {
          _deleting = false;
          _delMsg = '✅ Member $target dihapus.';
        });
        _loadMembers();
      } else {
        setState(() {
          _deleting = false;
          _delMsg = '❌ ${data['message'] ?? 'Gagal menghapus.'}';
        });
      }
    } catch (e) {
      setState(() { _deleting = false; _delMsg = '❌ Gagal terhubung server.'; });
    }
  }

  // ─── HELPERS ────────────────────────────────────────────────
  int get _memberTotal => _members.length;
  int get _vipTotal =>
      _members.where((m) => m['isVip'] == true).length;

  Widget _neoField(String label, TextEditingController ctrl,
      {bool obscure = false, String hint = '', TextInputType? kb}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontFamily: 'ShareTechMono',
                fontSize: 12,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          obscureText: obscure,
          keyboardType: kb,
          style: const TextStyle(fontFamily: 'ShareTechMono'),
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: _AC.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            enabledBorder:
                Border.all(color: _AC.black, width: 3).createBorder(),
            focusedBorder:
                Border.all(color: _AC.black, width: 3).createBorder(),
          ),
        ),
      ],
    );
  }

  Widget _msgBox(String? msg) {
    if (msg == null) return const SizedBox.shrink();
    final ok = msg.startsWith('✅');
    final warn = msg.startsWith('⚠️');
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _AC.white,
        border: Border.all(
            color: ok ? _AC.green : warn ? _AC.yellow : _AC.red, width: 3),
      ),
      child: Text(msg,
          style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 12)),
    );
  }

  // ─── TAB 1: BUAT MEMBER ────────────────────────────────────
  Widget _buildCreateTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('BUAT AKUN MEMBER',
            style: TextStyle(
                fontFamily: 'ShareTechMono',
                fontSize: 16,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text(
            'Admin hanya bisa membuat akun MEMBER (biasa atau VIP). Untuk membuat admin, hubungi Owner.',
            style: TextStyle(
                fontFamily: 'ShareTechMono', fontSize: 11, color: _AC.grey)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _AC.white,
            border: Border.all(color: _AC.black, width: 3),
            boxShadow: const [
              BoxShadow(color: _AC.black, offset: Offset(4, 4), blurRadius: 0)
            ],
          ),
          child: Column(
            children: [
              _neoField('USERNAME', _userCtrl, hint: 'misal: budi01'),
              const SizedBox(height: 14),
              _neoField('PASSWORD', _passCtrl,
                  obscure: true, hint: 'min 3 karakter'),
              const SizedBox(height: 14),
              _neoField('DURASI (HARI)', _dayCtrl,
                  kb: TextInputType.number, hint: '30'),
              CheckboxListTile(
                value: _vip,
                dense: true,
                activeColor: _AC.black,
                title: const Text('Jadikan MEMBER VIP (fitur premium)',
                    style:
                        TextStyle(fontFamily: 'ShareTechMono', fontSize: 12)),
                onChanged: (v) => setState(() => _vip = v ?? false),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _creating ? null : _createMember,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _AC.black,
                    foregroundColor: _AC.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(0)),
                  ),
                  child: _creating
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                              color: _AC.white, strokeWidth: 2))
                      : const Text('BUAT MEMBER',
                          style: TextStyle(
                              fontFamily: 'ShareTechMono',
                              fontWeight: FontWeight.bold)),
                ),
              ),
              _msgBox(_createMsg),
            ],
          ),
        ),
      ],
    );
  }

  // ─── TAB 2: KELOLA MEMBER ──────────────────────────────────
  Widget _buildManageTab() {
    return RefreshIndicator(
      onRefresh: _loadMembers,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // statistik ringkas
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _AC.white,
                    border: Border.all(color: _AC.black, width: 3),
                    boxShadow: const [
                      BoxShadow(
                          color: _AC.black,
                          offset: Offset(3, 3),
                          blurRadius: 0)
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('TOTAL MEMBER',
                          style: TextStyle(
                              fontFamily: 'ShareTechMono',
                              fontSize: 10,
                              fontWeight: FontWeight.bold)),
                      Text('$_memberTotal',
                          style: const TextStyle(
                              fontFamily: 'ShareTechMono',
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: _AC.blue)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _AC.white,
                    border: Border.all(color: _AC.black, width: 3),
                    boxShadow: const [
                      BoxShadow(
                          color: _AC.black,
                          offset: Offset(3, 3),
                          blurRadius: 0)
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('MEMBER VIP',
                          style: TextStyle(
                              fontFamily: 'ShareTechMono',
                              fontSize: 10,
                              fontWeight: FontWeight.bold)),
                      Text('$_vipTotal',
                          style: const TextStyle(
                              fontFamily: 'ShareTechMono',
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: _AC.yellow)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text('DAFTAR MEMBER',
                    style: TextStyle(
                        fontFamily: 'ShareTechMono',
                        fontSize: 14,
                        fontWeight: FontWeight.bold)),
              ),
              IconButton(
                  onPressed: _loadMembers,
                  icon: const Icon(Icons.refresh, size: 20)),
            ],
          ),
          // pesan durasi/hapus
          _msgBox(_durMsg),
          _msgBox(_delMsg),
          const SizedBox(height: 8),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(
                  child: CircularProgressIndicator(color: _AC.black)),
            )
          else if (_listError != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: _AC.white,
                  border: Border.all(color: _AC.red, width: 3)),
              child: Text(_listError!,
                  style: const TextStyle(fontFamily: 'ShareTechMono')),
            )
          else if (_members.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: _AC.white,
                  border: Border.all(color: _AC.black, width: 3)),
              child: const Text('Belum ada member.',
                  style: TextStyle(fontFamily: 'ShareTechMono')),
            )
          else
            ..._members.map((m) {
              final vip = m['isVip'] == true;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _AC.white,
                  border: Border.all(color: _AC.black, width: 3),
                  boxShadow: const [
                    BoxShadow(
                        color: _AC.black,
                        offset: Offset(3, 3),
                        blurRadius: 0)
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                              color: _AC.green,
                              border:
                                  Border.all(color: _AC.black, width: 2)),
                          child: const Text('MEMBER',
                              style: TextStyle(
                                  fontFamily: 'ShareTechMono',
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: _AC.white)),
                        ),
                        if (vip) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 4),
                            decoration: BoxDecoration(
                                color: _AC.yellow,
                                border:
                                    Border.all(color: _AC.black, width: 2)),
                            child: const Text('VIP',
                                style: TextStyle(
                                    fontFamily: 'ShareTechMono',
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ],
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m['username'] ?? '-',
                                  style: const TextStyle(
                                      fontFamily: 'ShareTechMono',
                                      fontWeight: FontWeight.bold)),
                              Text(
                                  'expired: ${m['expiredDate'] ?? '-'}',
                                  style: const TextStyle(
                                      fontFamily: 'ShareTechMono',
                                      fontSize: 10,
                                      color: _AC.grey)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _savingDur
                                ? null
                                : () => _showDurationDialog(
                                    m['username'] as String),
                            icon: const Icon(Icons.more_time, size: 16),
                            label: const Text('DURASI',
                                style: TextStyle(
                                    fontFamily: 'ShareTechMono',
                                    fontSize: 11)),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _AC.black,
                              side:
                                  const BorderSide(color: _AC.black, width: 2),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _deleting
                                ? null
                                : () => _confirmDelete(
                                    m['username'] as String),
                            icon: const Icon(Icons.delete_outline, size: 16),
                            label: const Text('HAPUS',
                                style: TextStyle(
                                    fontFamily: 'ShareTechMono',
                                    fontSize: 11)),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _AC.red,
                              side: const BorderSide(color: _AC.red, width: 2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  void _showDurationDialog(String target) {
    _addDayCtrl.text = '30';
    _durTarget = target;
    showDialog(
      context: context,
      builder: (dctx) => AlertDialog(
        backgroundColor: _AC.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(0),
          side: const BorderSide(color: _AC.black, width: 4),
        ),
        title: Text('TAMBAH DURASI — $target',
            style: const TextStyle(
                fontFamily: 'ShareTechMono',
                fontSize: 14,
                fontWeight: FontWeight.bold)),
        content: TextField(
          controller: _addDayCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
              labelText: 'Jumlah hari',
              labelStyle: TextStyle(fontFamily: 'ShareTechMono')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dctx),
            child: const Text('BATAL',
                style: TextStyle(fontFamily: 'ShareTechMono')),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dctx);
              _extendDuration(target);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _AC.black,
                foregroundColor: _AC.white),
            child: const Text('SIMPAN',
                style: TextStyle(fontFamily: 'ShareTechMono')),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(String target) {
    showDialog(
      context: context,
      builder: (dctx) => AlertDialog(
        backgroundColor: _AC.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(0),
          side: const BorderSide(color: _AC.red, width: 4),
        ),
        title: const Text('HAPUS MEMBER?',
            style: TextStyle(
                fontFamily: 'ShareTechMono',
                fontWeight: FontWeight.bold,
                color: _AC.red)),
        content: Text(
            'Akun member "$target" akan dihapus permanen dan tidak bisa dikembalikan.',
            style: const TextStyle(fontFamily: 'ShareTechMono')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dctx),
            child: const Text('BATAL',
                style: TextStyle(fontFamily: 'ShareTechMono')),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dctx);
              _deleteMember(target);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _AC.red, foregroundColor: _AC.white),
            child: const Text('HAPUS',
                style: TextStyle(fontFamily: 'ShareTechMono')),
          ),
        ],
      ),
    );
  }

  // ─── BUILD ─────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AC.bg,
      appBar: AppBar(
        backgroundColor: _AC.black,
        foregroundColor: _AC.white,
        elevation: 0,
        title: const Text('ADMIN PANEL',
            style: TextStyle(
                fontFamily: 'ShareTechMono',
                fontWeight: FontWeight.bold,
                letterSpacing: 1)),
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: _AC.black,
          unselectedLabelColor: _AC.white,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            color: _AC.white,
            border: Border.all(color: _AC.white, width: 2),
          ),
          labelStyle: const TextStyle(
              fontFamily: 'ShareTechMono',
              fontSize: 11,
              fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'BUAT MEMBER'),
            Tab(text: 'KELOLA MEMBER'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _buildCreateTab(),
          _buildManageTab(),
        ],
      ),
    );
  }
}
