// owner_panel_page.dart — OWNER PANEL (Neo-Brutalism)
// ═══════════════════════════════════════════════════════════════
// Panel khusus role OWNER. 4 tab terpisah:
//   1. DAFTAR  → statistik + daftar semua user (owner/member/VIP)
//   2. BUAT    → buat akun owner / member / member VIP
//   3. HAPUS   → hapus user (hanya member biasa & member VIP, bukan owner)
//   4. DURASI  → tambah masa aktif user (member biasa & member VIP)
// Guard: selain owner → notifikasi + dilempar keluar.
// ═══════════════════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'urlpanel/constants.dart';

class _C {
  static const bg = Color(0xFFF4F4F0);
  static const black = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);
  static const red = Color(0xFFFF3B30);
  static const green = Color(0xFF34C759);
  static const yellow = Color(0xFFFFCC00);
  static const blue = Color(0xFF007AFF);
  static const purple = Color(0xFFAF52DE);
  static const grey = Color(0xFF8A8A8A);
  static const border = Color(0xFF000000);
}

class OwnerPanelPage extends StatefulWidget {
  final String username;
  final String sessionKey;
  final String role;

  const OwnerPanelPage({
    super.key,
    required this.username,
    required this.sessionKey,
    required this.role,
  });

  @override
  State<OwnerPanelPage> createState() => _OwnerPanelPageState();
}

class _OwnerPanelPageState extends State<OwnerPanelPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  // data daftar user
  List<Map<String, dynamic>> _users = [];
  bool _loadingUsers = false;
  String? _usersError;

  // form buat akun
  final _createUserCtrl = TextEditingController();
  final _createPassCtrl = TextEditingController();
  final _createDayCtrl = TextEditingController(text: '30');
  String _createRole = 'member';
  bool _createVip = false;
  bool _creating = false;
  String? _createMsg;

  // form hapus
  String? _deleteTarget;
  bool _deleting = false;
  String? _deleteMsg;

  // form durasi
  String? _durationTarget;
  final _dayCtrl = TextEditingController(text: '30');
  bool _savingDur = false;
  String? _durMsg;

  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
    _tabCtrl.addListener(() {
      if (!_tabCtrl.indexIsChanging && _tabCtrl.index == 0) _loadUsers();
    });
    // GUARD: hanya owner
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.role.toLowerCase() != 'owner') {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: _C.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(0),
              side: const BorderSide(color: _C.red, width: 4),
            ),
            title: const Text('AKSES DITOLAK',
                style: TextStyle(
                    fontFamily: 'ShareTechMono',
                    fontWeight: FontWeight.bold,
                    color: _C.red)),
            content: const Text(
              'Panel ini khusus role OWNER.\nHubungi Owner untuk akses lebih.',
              style: TextStyle(fontFamily: 'ShareTechMono'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context)
                  ..pop()
                  ..pop(),
                child: const Text('KEMBALI',
                    style: TextStyle(
                        color: _C.black, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      } else {
        _loadUsers();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _tabCtrl.dispose();
    _createUserCtrl.dispose();
    _createPassCtrl.dispose();
    _createDayCtrl.dispose();
    super.dispose();
  }

  // ─── API ────────────────────────────────────────────────────
  Future<void> _loadUsers() async {
    if (widget.role.toLowerCase() != 'owner') return;
    setState(() { _loadingUsers = true; _usersError = null; });
    try {
      final uri = Uri.parse('$kServerBaseUrl/listUsers?key=${widget.sessionKey}');
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['authorized'] == true) {
        final list = List<Map<String, dynamic>>.from(data['users'] ?? []);
        list.sort((a, b) {
          const rank = {'owner': 0, 'member': 1};
          final ra = rank[(a['role'] ?? 'member')] ?? 2;
          final rb = rank[(b['role'] ?? 'member')] ?? 2;
          return ra != rb ? ra.compareTo(rb)
              : (a['username'] ?? '').toString().compareTo(b['username'] ?? '');
        });
        setState(() { _users = list; _loadingUsers = false; });
      } else {
        setState(() {
          _loadingUsers = false;
          _usersError = data['message'] ?? 'Tidak diizinkan.';
        });
      }
    } catch (e) {
      setState(() { _loadingUsers = false; _usersError = 'Gagal terhubung server.'; });
    }
  }

  Future<void> _createAccount() async {
    final u = _createUserCtrl.text.trim();
    final p = _createPassCtrl.text.trim();
    final d = int.tryParse(_createDayCtrl.text.trim()) ?? 0;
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
              'role': _createRole,
              'isVip': _createRole == 'member' ? _createVip : null,
            }),
          )
          .timeout(const Duration(seconds: 20));
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['authorized'] != false) {
        setState(() {
          _creating = false;
          _createMsg = '✅ Akun $u ($_createRole${_createRole == 'member' && _createVip ? ' VIP' : ''}) dibuat, aktif $d hari.';
          _createUserCtrl.clear();
          _createPassCtrl.clear();
        });
        _loadUsers();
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

  Future<void> _deleteUser(String? target) async {
    if (target == null) {
      setState(() => _deleteMsg = '⚠️ Pilih user dulu di tab DAFTAR.');
      return;
    }
    if (target == widget.username) {
      setState(() => _deleteMsg = '⚠️ Tidak bisa menghapus akun sendiri.');
      return;
    }
    // GUARD: owner tidak boleh menghapus owner lain.
    String? targetRole;
    for (final u in _users) {
      if (u['username'] == target) {
        targetRole = (u['role'] ?? 'member').toString().toLowerCase();
        break;
      }
    }
    if (targetRole == 'owner') {
      setState(() => _deleteMsg = '⚠️ Owner tidak bisa dihapus oleh owner lain.');
      return;
    }
    setState(() { _deleting = true; _deleteMsg = null; });
    try {
      final uri = Uri.parse(
          '$kServerBaseUrl/deleteUser?key=${widget.sessionKey}&username=${Uri.encodeComponent(target)}');
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['deleted'] == true) {
        setState(() {
          _deleting = false;
          _deleteMsg = '✅ User $target dihapus.';
          _deleteTarget = null;
        });
        _loadUsers();
      } else {
        setState(() {
          _deleting = false;
          _deleteMsg = '❌ ${data['message'] ?? 'Gagal menghapus.'}';
        });
      }
    } catch (e) {
      setState(() { _deleting = false; _deleteMsg = '❌ Gagal terhubung server.'; });
    }
  }

  Future<void> _extendDuration() async {
    final t = _durationTarget;
    final d = int.tryParse(_dayCtrl.text.trim()) ?? 0;
    if (t == null) {
      setState(() => _durMsg = '⚠️ Pilih user dulu di tab DAFTAR.');
      return;
    }
    if (d <= 0) {
      setState(() => _durMsg = '⚠️ Jumlah hari harus lebih dari 0.');
      return;
    }
    setState(() { _savingDur = true; _durMsg = null; });
    try {
      final uri = Uri.parse(
          '$kServerBaseUrl/editUser?key=${widget.sessionKey}&username=${Uri.encodeComponent(t)}&addDays=$d');
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['edited'] == true) {
        final newDate = data['user']?['expiredDate'] ?? '-';
        setState(() {
          _savingDur = false;
          _durMsg = '✅ Masa aktif $t +$d hari (sampai $newDate).';
        });
        _loadUsers();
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

  // ─── HELPERS ────────────────────────────────────────────────
  int get _ownerCount =>
      _users.where((u) => (u['role'] ?? '') == 'owner').length;
  int get _memberCount =>
      _users.where((u) => (u['role'] ?? '') == 'member').length;
  int get _vipCount => _users
      .where((u) => (u['role'] ?? '') == 'member' && u['isVip'] == true)
      .length;

  Color _roleColor(String r) => switch (r) {
        'owner' => _C.purple,
        _ => _C.green,
      };

  Widget _statCard(String label, int count, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.white,
        border: Border.all(color: _C.border, width: 3),
        boxShadow: const [
          BoxShadow(color: _C.black, offset: Offset(4, 4), blurRadius: 0)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 6),
              Text(label,
                  style: const TextStyle(
                      fontFamily: 'ShareTechMono',
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          Text('$count',
              style: TextStyle(
                  fontFamily: 'ShareTechMono',
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: color)),
        ],
      ),
    );
  }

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
            fillColor: _C.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderSide: BorderSide(color: _C.border, width: 3),
            ),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: _C.border, width: 3),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: _C.black, width: 3),
            ),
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
        color: _C.white,
        border: Border.all(
            color: ok ? _C.green : warn ? _C.yellow : _C.red, width: 3),
      ),
      child: Text(msg,
          style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 12)),
    );
  }

  Widget _userPicker(String? selected, ValueChanged<String?> onPick) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('PILIH USER',
            style: TextStyle(
                fontFamily: 'ShareTechMono',
                fontSize: 12,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: _C.white,
            border: Border.all(color: _C.border, width: 3),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selected,
              isExpanded: true,
              hint: const Text('— pilih username —',
                  style: TextStyle(fontFamily: 'ShareTechMono')),
              items: _users
                  .where((u) =>
                      u['username'] != widget.username &&
                      // pilihan hanya member biasa / member VIP —
                      // sesama owner tidak boleh saling hapus / ubah durasi.
                      (u['role'] ?? '').toString().toLowerCase() != 'owner')
                  .map((u) => DropdownMenuItem(
                        value: u['username'] as String,
                        child: Text(
                          '${u['username']} (${u['role']}${u['isVip'] == true ? ' VIP' : ''})',
                          style: const TextStyle(fontFamily: 'ShareTechMono'),
                        ),
                      ))
                  .toList(),
              onChanged: _users.isEmpty ? null : onPick,
            ),
          ),
        ),
        if (_users.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: TextButton.icon(
              onPressed: _loadUsers,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Muat daftar user',
                  style: TextStyle(fontFamily: 'ShareTechMono')),
            ),
          ),
      ],
    );
  }

  // ─── TAB 1: DAFTAR ─────────────────────────────────────────
  Widget _buildListTab() {
    return RefreshIndicator(
      onRefresh: _loadUsers,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // statistik
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.9,
            children: [
              _statCard('OWNER', _ownerCount, _C.purple, Icons.workspace_premium),
              _statCard('MEMBER', _memberCount, _C.green, Icons.people),
              _statCard('MEMBER VIP', _vipCount, _C.yellow, Icons.star),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text('DAFTAR SEMUA USER',
                    style: TextStyle(
                        fontFamily: 'ShareTechMono',
                        fontSize: 14,
                        fontWeight: FontWeight.bold)),
              ),
              IconButton(
                  onPressed: _loadUsers,
                  icon: const Icon(Icons.refresh, size: 20)),
            ],
          ),
          const SizedBox(height: 8),
          if (_loadingUsers)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator(color: _C.black)),
            )
          else if (_usersError != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: _C.white,
                  border: Border.all(color: _C.red, width: 3)),
              child: Text(_usersError!,
                  style: const TextStyle(fontFamily: 'ShareTechMono')),
            )
          else if (_users.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: _C.white,
                  border: Border.all(color: _C.border, width: 3)),
              child: const Text('Belum ada user.',
                  style: TextStyle(fontFamily: 'ShareTechMono')),
            )
          else
            ..._users.map((u) {
              final role = (u['role'] ?? 'member').toString();
              final vip = u['isVip'] == true;
              final isOwnerUser = role.toLowerCase() == 'owner';
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _C.white,
                  border: Border.all(color: _C.border, width: 3),
                  boxShadow: const [
                    BoxShadow(
                        color: _C.black, offset: Offset(3, 3), blurRadius: 0)
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                          color: _roleColor(role),
                          border:
                              Border.all(color: _C.border, width: 2)),
                      child: Text(
                        role.toUpperCase(),
                        style: const TextStyle(
                            fontFamily: 'ShareTechMono',
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: _C.white),
                      ),
                    ),
                    if (vip) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 4),
                        decoration: BoxDecoration(
                            color: _C.yellow,
                            border:
                                Border.all(color: _C.border, width: 2)),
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
                          Text(u['username'] ?? '-',
                              style: const TextStyle(
                                  fontFamily: 'ShareTechMono',
                                  fontWeight: FontWeight.bold)),
                          Text('expired: ${u['expiredDate'] ?? '-'}',
                              style: const TextStyle(
                                  fontFamily: 'ShareTechMono',
                                  fontSize: 10,
                                  color: _C.grey)),
                        ],
                      ),
                    ),
                    // aksi cepat: kirim ke tab hapus / durasi.
                    // Owner lain tidak boleh dihapus/diedit lewat aksi cepat.
                    if (!isOwnerUser) ...[
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () {
                          _deleteTarget = u['username'] as String;
                          _tabCtrl.animateTo(2);
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.more_time, size: 20),
                        onPressed: () {
                          _durationTarget = u['username'] as String;
                          _tabCtrl.animateTo(3);
                        },
                      ),
                    ],
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  // ─── TAB 2: BUAT ───────────────────────────────────────────
  Widget _buildCreateTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('BUAT AKUN BARU',
            style: TextStyle(
                fontFamily: 'ShareTechMono',
                fontSize: 16,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('Owner bisa membuat akun owner, member, atau member VIP.',
            style: TextStyle(
                fontFamily: 'ShareTechMono', fontSize: 11, color: _C.grey)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _C.white,
            border: Border.all(color: _C.border, width: 3),
            boxShadow: const [
              BoxShadow(color: _C.black, offset: Offset(4, 4), blurRadius: 0)
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _neoField('USERNAME', _createUserCtrl, hint: 'misal: budi01'),
              const SizedBox(height: 14),
              _neoField('PASSWORD', _createPassCtrl,
                  obscure: true, hint: 'min 3 karakter'),
              const SizedBox(height: 14),
              _neoField('DURASI (HARI)', _createDayCtrl,
                  kb: TextInputType.number, hint: '30'),
              const SizedBox(height: 14),
              const Text('ROLE',
                  style: TextStyle(
                      fontFamily: 'ShareTechMono',
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              ...['member', 'owner'].map((r) => RadioListTile<String>(
                    value: r,
                    groupValue: _createRole,
                    dense: true,
                    activeColor: _C.black,
                    title: Text(
                      r == 'member'
                          ? 'MEMBER — pengguna aplikasi'
                          : 'OWNER — akses penuh',
                      style: const TextStyle(
                          fontFamily: 'ShareTechMono', fontSize: 12),
                    ),
                    onChanged: (v) => setState(() => _createRole = v!),
                  )),
              if (_createRole == 'member')
                CheckboxListTile(
                  value: _createVip,
                  dense: true,
                  activeColor: _C.black,
                  title: const Text('Jadikan MEMBER VIP (fitur premium)',
                      style: TextStyle(
                          fontFamily: 'ShareTechMono', fontSize: 12)),
                  onChanged: (v) => setState(() => _createVip = v ?? false),
                ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _creating ? null : _createAccount,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _C.black,
                    foregroundColor: _C.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(0)),
                    side: const BorderSide(color: _C.black, width: 3),
                  ),
                  child: _creating
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                              color: _C.white, strokeWidth: 2))
                      : const Text('BUAT AKUN',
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

  // ─── TAB 3: HAPUS ──────────────────────────────────────────
  Widget _buildDeleteTab() {
    final target = _deleteTarget;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('HAPUS USER',
            style: TextStyle(
                fontFamily: 'ShareTechMono',
                fontSize: 16,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('Owner hanya bisa menghapus member biasa / member VIP. Owner lain tidak bisa dihapus.',
            style: TextStyle(
                fontFamily: 'ShareTechMono', fontSize: 11, color: _C.grey)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _C.white,
            border: Border.all(color: _C.red, width: 3),
            boxShadow: const [
              BoxShadow(color: _C.black, offset: Offset(4, 4), blurRadius: 0)
            ],
          ),
          child: Column(
            children: [
              _userPicker(target, (v) => setState(() => _deleteTarget = v)),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _deleting ? null : () => _deleteUser(target),
                  icon: const Icon(Icons.delete_forever, size: 18),
                  label: _deleting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                              color: _C.white, strokeWidth: 2))
                      : const Text('HAPUS PERMANEN',
                          style: TextStyle(
                              fontFamily: 'ShareTechMono',
                              fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _C.red,
                    foregroundColor: _C.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(0)),
                  ),
                ),
              ),
              _msgBox(_deleteMsg),
            ],
          ),
        ),
      ],
    );
  }

  // ─── TAB 4: DURASI ─────────────────────────────────────────
  Widget _buildDurationTab() {
    final target = _durationTarget;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('DURASI / MASA AKTIF',
            style: TextStyle(
                fontFamily: 'ShareTechMono',
                fontSize: 16,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('Tambah hari masa aktif akun.',
            style: TextStyle(
                fontFamily: 'ShareTechMono', fontSize: 11, color: _C.grey)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _C.white,
            border: Border.all(color: _C.border, width: 3),
            boxShadow: const [
              BoxShadow(color: _C.black, offset: Offset(4, 4), blurRadius: 0)
            ],
          ),
          child: Column(
            children: [
              _userPicker(target, (v) => setState(() => _durationTarget = v)),
              const SizedBox(height: 14),
              _neoField('TAMBAH HARI', _dayCtrl,
                  kb: TextInputType.number, hint: '30'),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _savingDur ? null : _extendDuration,
                  icon: const Icon(Icons.more_time, size: 18),
                  label: _savingDur
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                              color: _C.white, strokeWidth: 2))
                      : const Text('SIMPAN',
                          style: TextStyle(
                              fontFamily: 'ShareTechMono',
                              fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _C.black,
                    foregroundColor: _C.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(0)),
                  ),
                ),
              ),
              _msgBox(_durMsg),
            ],
          ),
        ),
      ],
    );
  }

  // ─── BUILD ─────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      appBar: AppBar(
        backgroundColor: _C.black,
        foregroundColor: _C.white,
        elevation: 0,
        title: const Text('OWNER PANEL',
            style: TextStyle(
                fontFamily: 'ShareTechMono',
                fontWeight: FontWeight.bold,
                letterSpacing: 1)),
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: _C.black,
          unselectedLabelColor: _C.white,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            color: _C.white,
            border: Border.all(color: _C.white, width: 2),
          ),
          labelStyle: const TextStyle(
              fontFamily: 'ShareTechMono',
              fontSize: 11,
              fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'DAFTAR'),
            Tab(text: 'BUAT'),
            Tab(text: 'HAPUS'),
            Tab(text: 'DURASI'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _buildListTab(),
          _buildCreateTab(),
          _buildDeleteTab(),
          _buildDurationTab(),
        ],
      ),
    );
  }
}
