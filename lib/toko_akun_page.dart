import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_page.dart';
import 'urlpanel/constants.dart';

// ─── STORE PENDING FILE (per device via sessionKey) ─────────────────────────
// Backend menyimpan per pendingId, flutter track via SharedPreferences simulasi

class TokoAkunPage extends StatefulWidget {
  final String sessionKey;
  const TokoAkunPage({super.key, required this.sessionKey});

  @override
  State<TokoAkunPage> createState() => _TokoAkunPageState();
}

class _TokoAkunPageState extends State<TokoAkunPage>
    with TickerProviderStateMixin {
  late TabController _tabCtrl;

  // ─── PALETTE ───────────────────────────────────────
  static const Color bg = Color(0xFF050B12);
  static const Color surface = Color(0xFF0D1520);
  static const Color card = Color(0xFF111B27);
  static const Color accent = Color(0xFF00C9FF);
  static const Color silver = Color(0xFFB0B8C4);
  static const Color border = Color(0x1FFFFFFF);

  int _selectedTab = 0; // 0=Toko, 1=Pembelian
  String _resolvedKey = '';

  // ─── TOKO STATE ────────────────────────────────────
  String? _selectedRole; // null = belum pilih role
  // MEMBER
  int _memberDays = 1;
  final _usernameCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _passVisible = false;
  XFile? _buktiFile;
  bool _isSubmitting = false;

  // ─── RIWAYAT STATE ─────────────────────────────────
  List<Map<String, dynamic>> _orders = [];
  bool _loadingOrders = false;
  String? _approvedPendingId; // untuk tampil popup sekali
  Map<String, dynamic>? _approvedData;
  bool _showApprovedPopup = false;

  // ─── ROLE CONFIG ────────────────────────────────────
  static const Map<String, Map<String, dynamic>> _roleConfig = {
    'member': {
      'label': 'MEMBER',
      'subtitle': 'Trial 1-20 hari, harga otomatis',
      'icon': Icons.credit_card_outlined,
      'color': Color(0xFF00BCD4),
      'isPermanent': false,
      'pricePerDay': 1000,
      'note': '',
    },
    'reseller': {
      'label': 'RESELLER',
      'subtitle': 'Permanen • Bisa jual akun',
      'icon': Icons.storefront_outlined,
      'color': Color(0xFFFF9800),
      'isPermanent': true,
      'price': 35000,
      'note':
          'wajib jika sudah beli akun harap menemui admin via telegram agar dapet grup informasi',
    },
    'admin': {
      'label': 'ADMIN',
      'subtitle': 'Permanen • Akses admin',
      'icon': Icons.handshake_outlined,
      'color': Color(0xFFAB47BC),
      'isPermanent': true,
      'price': 45000,
      'note':
          'wajib jika sudah beli akun harap menemui admin via telegram agar dapet grup informasi',
    },
    'owner': {
      'label': 'OWNER',
      'subtitle': 'Permanen • Akses penuh',
      'icon': Icons.workspace_premium,
      'color': Color(0xFF29B6F6),
      'isPermanent': true,
      'price': 55000,
      'note':
          'wajib jika sudah beli akun harap menemui admin via telegram agar dapet grup informasi',
    },
  };

  // ─── QRIS IMAGE ─────────────────────────────────────
  static const String _qrisImageUrl =
      'https://i.ibb.co/your-qris-placeholder/qris.jpg'; // placeholder, diupdate via asset

  @override
  void initState() {
    super.initState();
    _resolvedKey = widget.sessionKey;
    _tabCtrl = TabController(length: 2, vsync: this);
    _tabCtrl.addListener(() {
      setState(() => _selectedTab = _tabCtrl.index);
      if (_tabCtrl.index == 1) _loadOrders();
    });
    _initKey();
  }

  Future<void> _initKey() async {
    if (_resolvedKey.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('key') ?? '';
      if (mounted) setState(() => _resolvedKey = saved);
    }
    _loadOrders();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _usernameCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  // ─── AUTO REFRESH ────────────────────────────────────
  void _startAutoRefresh() {
    Future.delayed(const Duration(seconds: 15), () {
      if (!mounted) return;
      _loadOrders();
      _startAutoRefresh();
    });
  }

  // ─── LOAD ORDERS ─────────────────────────────────────
  Future<void> _loadOrders() async {
    if (!mounted) return;
    setState(() => _loadingOrders = true);
    try {
      // Ambil local storeIds sebagai fallback
      final prefs = await SharedPreferences.getInstance();
      final storeGroupKey = _resolvedKey.isNotEmpty ? _resolvedKey : 'guest';
      final localIds = prefs.getStringList('storeIds_$storeGroupKey') ?? [];
      final joinedIds = localIds.join(',');
      final idsParam = localIds.isNotEmpty ? '&ids=$joinedIds' : '';

      final res = await http.get(
        Uri.parse('$kServerBaseUrl/store/myOrders?key=$_resolvedKey$idsParam'),
      ).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['valid'] == true) {
          final List orders = data['orders'] ?? [];
          final newOrders = orders.cast<Map<String, dynamic>>();
          // cek ada yang baru approved
          for (final o in newOrders) {
            if (o['status'] == 'approved' && o['id'] != _approvedPendingId) {
              if (_approvedPendingId == null &&
                  !_showApprovedPopup &&
                  o['seenApproved'] != true) {
                _approvedPendingId = o['id'];
                _approvedData = o;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _showApprovedDialog(o);
                });
              }
            }
          }
          if (mounted) setState(() => _orders = newOrders);
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingOrders = false);
  }

  // ─── TOTAL HARGA ─────────────────────────────────────
  int _getTotal() {
    if (_selectedRole == null) return 0;
    final cfg = _roleConfig[_selectedRole!]!;
    if (cfg['isPermanent'] == true) return cfg['price'] as int;
    return _memberDays * (cfg['pricePerDay'] as int);
  }

  String _formatRupiah(int amount) {
    final s = amount.toString();
    final result = StringBuffer();
    int count = 0;
    for (int i = s.length - 1; i >= 0; i--) {
      if (count > 0 && count % 3 == 0) result.write('.');
      result.write(s[i]);
      count++;
    }
    return 'Rp ${result.toString().split('').reversed.join('')}';
  }

  // ─── PICK BUKTI ──────────────────────────────────────
  Future<void> _pickBukti(String source) async {
    final picker = ImagePicker();
    XFile? file;
    if (source == 'camera') {
      file = await picker.pickImage(source: ImageSource.camera, imageQuality: 80);
    } else if (source == 'gallery') {
      file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    } else {
      file = await picker.pickMedia();
    }
    if (file != null) setState(() => _buktiFile = file);
  }

  // ─── SUBMIT PEMBELIAN ────────────────────────────────
  Future<void> _submitPembelian() async {
    if (_selectedRole == null) return;
    if (_usernameCtrl.text.trim().isEmpty || _passCtrl.text.trim().isEmpty) {
      _snack('Username dan password wajib diisi!', Colors.red);
      return;
    }
    if (_buktiFile == null) {
      _snack('Bukti transfer wajib diupload!', Colors.red);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final bytes = await File(_buktiFile!.path).readAsBytes();
      final base64Img =
          'data:image/jpeg;base64,${base64Encode(bytes)}';

      final cfg = _roleConfig[_selectedRole!]!;
      final isPermanent = cfg['isPermanent'] as bool;

      final body = {
        'key': _resolvedKey,
        'username': _usernameCtrl.text.trim(),
        'password': _passCtrl.text.trim(),
        'role': _selectedRole!,
        'day': isPermanent ? '36500' : _memberDays.toString(),
        'duration': isPermanent ? 'permanent' : '${_memberDays} hari',
        'price': _getTotal().toString(),
        'imageBase64': base64Img,
      };

      final res = await http.post(
        Uri.parse('$kServerBaseUrl/store/submitOrder'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 60));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['valid'] == true) {
          // Simpan storeId ke local prefs sebagai fallback lookup
          final storeId = data['storeId']?.toString() ?? '';
          if (storeId.isNotEmpty) {
            final prefs = await SharedPreferences.getInstance();
            final keyGroup = _resolvedKey.isNotEmpty ? _resolvedKey : 'guest';
            final storeKey = 'storeIds_$keyGroup';
            final existingIds = prefs.getStringList(storeKey) ?? [];
            if (!existingIds.contains(storeId)) {
              existingIds.add(storeId);
              await prefs.setStringList(storeKey, existingIds);
            }
          }
          _snack('Pembelian terkirim! Menunggu konfirmasi admin.', accent);
          setState(() {
            _selectedRole = null;
            _usernameCtrl.clear();
            _passCtrl.clear();
            _buktiFile = null;
            _memberDays = 1;
          });
          _tabCtrl.animateTo(1);
          await _loadOrders();
        } else {
          _snack(data['message'] ?? 'Gagal submit!', Colors.red);
        }
      } else {
        _snack('Server error: ${res.statusCode}', Colors.red);
      }
    } on TimeoutException {
      _snack('⏱️ Upload timeout. Coba lagi dengan koneksi lebih stabil.', Colors.orange);
    } catch (e) {
      _snack('Error: $e', Colors.red);
    }
    setState(() => _isSubmitting = false);
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ─── APPROVED DIALOG ─────────────────────────────────
  void _showApprovedDialog(Map<String, dynamic> order) {
    setState(() => _showApprovedPopup = true);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0D1F14),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.green.withOpacity(0.5), width: 1.5),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded,
                    color: Colors.green, size: 40),
              ),
              const SizedBox(height: 16),
              const Text('AKUN DISETUJUI!',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1)),
              const SizedBox(height: 8),
              Text('Pembelian kamu telah disetujui admin.\nBerikut data akunmu:',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black45,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    _infoRow('Username', order['username'] ?? '-'),
                    _infoRow('Password', order['password'] ?? '-'),
                    _infoRow('Role', (order['role'] ?? '-').toString().toUpperCase()),
                    _infoRow('Durasi', order['duration'] ?? '-'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.amber.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: Colors.amber, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Simpan data ini! Password hanya ditampilkan sekali.',
                        style: TextStyle(
                            color: Colors.amber[300], fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    setState(() => _showApprovedPopup = false);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('LIHAT DETAIL',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(label,
                style:
                    const TextStyle(color: Colors.white54, fontSize: 13)),
          ),
          const Text(' : ',
              style: TextStyle(color: Colors.white54, fontSize: 13)),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    // pending count badge
    final pendingCount =
        _orders.where((o) => o['status'] == 'pending').length;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('TOKO SYAHID',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    letterSpacing: 1)),
            Text('BELI AKSES • PREMIUM ROLE',
                style: TextStyle(
                    color: accent.withOpacity(0.7),
                    fontSize: 10,
                    letterSpacing: 1.5)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            onPressed: _loadOrders,
          ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_bag_outlined,
                    color: Colors.white70),
                onPressed: () => _tabCtrl.animateTo(1),
              ),
              if (pendingCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                        color: Colors.orange, shape: BoxShape.circle),
                    child: Text('$pendingCount',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TabBar(
              controller: _tabCtrl,
              indicator: BoxDecoration(
                color: accent.withOpacity(0.2),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: accent.withOpacity(0.4)),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: accent,
              unselectedLabelColor: Colors.white38,
              labelStyle: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1),
              tabs: [
                const Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.storefront_outlined, size: 14),
                      SizedBox(width: 6),
                      Text('TOKO'),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.receipt_long_outlined, size: 14),
                      const SizedBox(width: 6),
                      const Text('PEMBELIAN'),
                      if (pendingCount > 0) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                              color: Colors.orange,
                              borderRadius: BorderRadius.circular(10)),
                          child: Text('$pendingCount',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 10)),
                        ),
                      ]
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _buildTokoTab(),
          _buildPembelianTab(),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════
  // TAB TOKO
  // ════════════════════════════════════════════════════
  Widget _buildTokoTab() {
    if (_selectedRole == null) return _buildRolePicker();
    return _buildOrderForm();
  }

  // ─── ROLE PICKER ─────────────────────────────────────
  Widget _buildRolePicker() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text('Pilih Role Akun',
              style: TextStyle(
                  color: Colors.white70, fontSize: 12, letterSpacing: 1)),
          const SizedBox(height: 12),
          ..._roleConfig.entries.map((e) => _buildRoleCard(e.key, e.value)),
        ],
      ),
    );
  }

  Widget _buildRoleCard(String roleKey, Map<String, dynamic> cfg) {
    final color = cfg['color'] as Color;
    return GestureDetector(
      onTap: () => setState(() => _selectedRole = roleKey),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.4), width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(cfg['icon'] as IconData, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(cfg['label'] as String,
                      style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          letterSpacing: 1)),
                  const SizedBox(height: 4),
                  Text(cfg['subtitle'] as String,
                      style:
                          TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                color: color.withOpacity(0.6), size: 16),
          ],
        ),
      ),
    );
  }

  // ─── ORDER FORM ──────────────────────────────────────
  Widget _buildOrderForm() {
    final cfg = _roleConfig[_selectedRole!]!;
    final color = cfg['color'] as Color;
    final isPermanent = cfg['isPermanent'] as bool;
    final total = _getTotal();
    final note = cfg['note'] as String;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Back to role picker
          GestureDetector(
            onTap: () => setState(() => _selectedRole = null),
            child: Row(
              children: [
                Icon(Icons.arrow_back_ios_rounded,
                    color: Colors.white54, size: 14),
                const SizedBox(width: 4),
                Text('Ganti Role',
                    style:
                        TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Role Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color.withOpacity(0.2), color.withOpacity(0.05)],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.4)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(cfg['icon'] as IconData, color: color, size: 28),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cfg['label'] as String,
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            letterSpacing: 1)),
                    Text(cfg['subtitle'] as String,
                        style:
                            TextStyle(color: Colors.white54, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // DATA AKUN BARU
          _sectionLabel('📝', 'DATA AKUN BARU'),
          const SizedBox(height: 10),
          _buildTextField(
            controller: _usernameCtrl,
            label: 'Username',
            icon: Icons.person_outline,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            controller: _passCtrl,
            label: 'Password',
            icon: Icons.lock_outline,
            isPassword: true,
          ),

          // DURASI (hanya member)
          if (!isPermanent) ...[
            const SizedBox(height: 20),
            _sectionLabel('⏳', 'DURASI TRIAL'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Jumlah Hari',
                          style: TextStyle(
                              color: Colors.white70, fontSize: 13)),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: accent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: accent.withOpacity(0.4)),
                        ),
                        child: Text('$_memberDays HARI',
                            style: TextStyle(
                                color: accent,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: accent,
                      inactiveTrackColor: Colors.white12,
                      thumbColor: accent,
                      overlayColor: accent.withOpacity(0.2),
                      trackHeight: 3,
                    ),
                    child: Slider(
                      value: _memberDays.toDouble(),
                      min: 1,
                      max: 20,
                      divisions: 19,
                      onChanged: (v) =>
                          setState(() => _memberDays = v.round()),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Rp 1.000',
                          style: TextStyle(
                              color: Colors.white38, fontSize: 11)),
                      Text('Rp 20.000',
                          style: TextStyle(
                              color: Colors.white38, fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
          ],

          // TOTAL
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF1A1200),
                  const Color(0xFF0A0800),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: Colors.amber.withOpacity(0.3), width: 1),
            ),
            child: Column(
              children: [
                Text('TOTAL PEMBAYARAN',
                    style: TextStyle(
                        color: Colors.white38,
                        fontSize: 11,
                        letterSpacing: 2)),
                const SizedBox(height: 8),
                Text(
                  _formatRupiah(total),
                  style: TextStyle(
                      color: Colors.amber[400],
                      fontSize: 32,
                      fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  isPermanent ? 'Akses PERMANEN' : 'Untuk $_memberDays hari trial',
                  style: TextStyle(
                      color: Colors.green[400],
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),

          // METODE PEMBAYARAN
          const SizedBox(height: 20),
          _sectionLabel('💳', 'METODE PEMBAYARAN'),
          const SizedBox(height: 10),
          _buildPaymentInfo(total),

          // BUKTI TRANSFER
          const SizedBox(height: 20),
          _sectionLabel('📸', 'BUKTI TRANSFER'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: accent.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accent.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: accent, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Support semua format gambar (JPG, PNG, WEBP, GIF, BMP, HEIC, dll) & semua ukuran file',
                    style:
                        TextStyle(color: accent.withOpacity(0.8), fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _buildBuktiPicker(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buktiActionBtn(
                    Icons.camera_alt_outlined, 'Kamera', 'camera'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buktiActionBtn(
                    Icons.image_outlined, 'Galeri', 'gallery'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buktiActionBtn(
                    Icons.folder_outlined, 'File', 'file',
                    color: Colors.amber),
              ),
            ],
          ),

          // NOTE untuk reseller/partner/owner
          if (note.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_rounded, color: color, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      note,
                      style: TextStyle(
                          color: color.withOpacity(0.9),
                          fontSize: 12,
                          fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          // SUBMIT BUTTON
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: _isSubmitting ? null : _submitPembelian,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child:
                          CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.send_rounded, size: 20),
              label: Text(
                _isSubmitting ? 'Mengirim...' : 'KIRIM PEMBELIAN',
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[700],
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.green[900],
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildPaymentInfo(int total) {
    return Column(
      children: [
        // CARA PEMBAYARAN
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.info_outline, color: accent, size: 16),
                  ),
                  const SizedBox(width: 10),
                  const Text('CARA PEMBAYARAN',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          letterSpacing: 0.5)),
                ],
              ),
              const SizedBox(height: 12),
              ...[
                'Pilih metode (QRIS) di bawah',
                'Transfer dengan nominal PERSIS: ${_formatRupiah(total)}',
                'Screenshot / foto bukti transfer',
                'Upload bukti di bagian bawah, lalu kirim',
              ].asMap().entries.map(
                    (e) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text('${e.key + 1}',
                                style: const TextStyle(
                                    color: Colors.white60, fontSize: 11)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(e.value,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // QRIS
        _buildQrisCard(total),
        const SizedBox(height: 10),

        // PENTING
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.red.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.red.withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: Colors.red, size: 18),
                  const SizedBox(width: 8),
                  const Text('PENTING!',
                      style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1)),
                ],
              ),
              const SizedBox(height: 8),
              ...[
                'Transfer dengan nominal PERSIS ${_formatRupiah(total)}',
                'Screenshot bukti transfer sebelum upload',
                'Jangan edit / crop berlebihan pada bukti',
                'Password akun hanya dikirim 1x – simpan baik-baik!',
              ].map((t) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• $t',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12)),
                  )),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQrisCard(int total) {
    bool _qrisExpanded = false;
    return StatefulBuilder(builder: (ctx, setSt) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.indigo.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.qr_code_2_rounded,
                      color: Colors.indigo, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('QRIS',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15)),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.indigo.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text('SCAN',
                                style: TextStyle(
                                    color: Colors.indigo,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const Text('Tap untuk lihat QR (bisa zoom)',
                          style: TextStyle(
                              color: Colors.white54, fontSize: 12)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => setSt(() => _qrisExpanded = !_qrisExpanded),
                  child: Icon(
                    _qrisExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.zoom_in_rounded,
                    color: Colors.white54,
                  ),
                ),
              ],
            ),
            if (_qrisExpanded) ...[
              const SizedBox(height: 12),
              // QRIS Image - dari network (ganti URL dengan QRIS lo)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/images/qris.jpg',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Container(
                    height: 200,
                    color: Colors.white,
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.qr_code_2, color: Colors.black, size: 60),
                        SizedBox(height: 8),
                        Text('Scan QRIS untuk bayar',
                            style: TextStyle(color: Colors.black, fontSize: 13)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text('Total bayar: ${_formatRupiah(total)}',
                  style: TextStyle(
                      color: Colors.amber[400],
                      fontWeight: FontWeight.bold)),
              Text('Pinch / scroll untuk zoom QR',
                  style: TextStyle(color: Colors.white38, fontSize: 11)),
            ],
          ],
        ),
      );
    });
  }

  Widget _buildBuktiPicker() {
    return GestureDetector(
      onTap: () => _pickBukti('gallery'),
      child: Container(
        width: double.infinity,
        height: _buktiFile != null ? 200 : 120,
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _buktiFile != null
                ? Colors.green.withOpacity(0.5)
                : Colors.white12,
            width: 1.5,
          ),
        ),
        child: _buktiFile != null
            ? Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Image.file(
                      File(_buktiFile!.path),
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () => setState(() => _buktiFile = null),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                            color: Colors.red, shape: BoxShape.circle),
                        child: const Icon(Icons.close,
                            color: Colors.white, size: 16),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(20)),
                      child: const Row(
                        children: [
                          Icon(Icons.check_rounded,
                              color: Colors.white, size: 14),
                          SizedBox(width: 4),
                          Text('✓ Foto terpilih',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.cloud_upload_outlined,
                      color: Colors.white38, size: 32),
                  const SizedBox(height: 8),
                  const Text('Tap untuk pilih bukti transfer',
                      style:
                          TextStyle(color: Colors.white60, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text('Semua format & ukuran gambar',
                      style:
                          TextStyle(color: Colors.white30, fontSize: 11)),
                ],
              ),
      ),
    );
  }

  Widget _buktiActionBtn(IconData icon, String label, String source,
      {Color color = const Color(0xFFB0B8C4)}) {
    return GestureDetector(
      onTap: () => _pickBukti(source),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    color: color, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword && !_passVisible,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.white38, fontSize: 13),
          prefixIcon: Icon(icon, color: Colors.white38, size: 20),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(
                      _passVisible
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: Colors.white38,
                      size: 20),
                  onPressed: () =>
                      setState(() => _passVisible = !_passVisible),
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: accent.withOpacity(0.5)),
          ),
          enabledBorder: InputBorder.none,
        ),
      ),
    );
  }

  Widget _sectionLabel(String emoji, String label) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text('$emoji $label',
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
                letterSpacing: 0.5)),
      ],
    );
  }

  // ════════════════════════════════════════════════════
  // TAB PEMBELIAN
  // ════════════════════════════════════════════════════
  Widget _buildPembelianTab() {
    if (_loadingOrders && _orders.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF00C9FF)));
    }

    final pending = _orders.where((o) => o['status'] == 'pending').toList();
    final history = _orders.where((o) => o['status'] != 'pending').toList();

    return RefreshIndicator(
      onRefresh: _loadOrders,
      color: accent,
      backgroundColor: surface,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (pending.isNotEmpty) ...[
            _sectionLabel('⏳', 'MENUNGGU KONFIRMASI'),
            const SizedBox(height: 4),
            _countBadge(pending.length),
            const SizedBox(height: 10),
            ...pending.map((o) => _buildOrderCard(o)),
            const SizedBox(height: 20),
          ],
          if (history.isNotEmpty) ...[
            _sectionLabel('📋', 'RIWAYAT PEMBELIAN'),
            const SizedBox(height: 4),
            _countBadge(history.length),
            const SizedBox(height: 10),
            ...history.map((o) => _buildOrderCard(o)),
          ],
          if (_orders.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 60),
                child: Column(
                  children: [
                    Icon(Icons.inbox_outlined,
                        color: Colors.white24, size: 60),
                    const SizedBox(height: 12),
                    const Text('Belum ada pembelian',
                        style: TextStyle(color: Colors.white38)),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: accent, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Auto-refresh tiap 15 detik. Tekan tombol refresh di atas untuk cek manual.',
                    style: TextStyle(
                        color: Colors.white38, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _countBadge(int count) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white10,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text('$count',
            style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final status = order['status'] ?? 'pending';
    final role = (order['role'] ?? 'member').toString();
    final cfg = _roleConfig[role] ?? _roleConfig['member']!;
    final color = cfg['color'] as Color;

    Color statusColor;
    String statusLabel;
    IconData statusIcon;

    switch (status) {
      case 'approved':
        statusColor = Colors.green;
        statusLabel = 'DISETUJUI';
        statusIcon = Icons.check_circle_outline;
        break;
      case 'rejected':
        statusColor = Colors.red;
        statusLabel = 'DITOLAK';
        statusIcon = Icons.cancel_outlined;
        break;
      default:
        statusColor = Colors.orange;
        statusLabel = 'PENDING';
        statusIcon = Icons.hourglass_empty_rounded;
    }

    final isPermanent = cfg['isPermanent'] as bool;
    final note = cfg['note'] as String;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: statusColor.withOpacity(0.4), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(statusIcon, color: statusColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order['username'] ?? '-',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15)),
                    Text('ID: ${order['id'] ?? '-'}',
                        style: const TextStyle(
                            color: Colors.white38, fontSize: 10)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border:
                      Border.all(color: statusColor.withOpacity(0.4)),
                ),
                child: Text(statusLabel,
                    style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: Colors.white10, height: 1),
          const SizedBox(height: 12),

          // Info row
          Row(
            children: [
              _orderInfoItem('ROLE', (cfg['label'] as String)),
              _orderInfoItem(
                  'DURASI', order['duration'] ?? (isPermanent ? 'Permanen' : '-')),
              _orderInfoItem(
                  'HARGA', _formatRupiah(order['price'] ?? 0)),
            ],
          ),

          // Status info
          const SizedBox(height: 10),
          if (status == 'pending')
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                        color: Colors.orange, strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  const Text('Menunggu konfirmasi admin (1x24 jam)',
                      style: TextStyle(
                          color: Colors.orange, fontSize: 12)),
                ],
              ),
            ),
          if (status == 'rejected') ...[
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      color: Colors.red, size: 14),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Alasan: ${order['reason'] ?? 'Ditolak oleh admin'}',
                      style: const TextStyle(
                          color: Colors.red, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (status == 'approved') ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.key_outlined,
                              color: Colors.green, size: 14),
                          const SizedBox(width: 6),
                          const Text('DATA AKUN',
                              style: TextStyle(
                                  color: Colors.green,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                      GestureDetector(
                        onTap: () {
                          final text =
                              'Username: ${order['username']}\nPassword: ${order['password']}';
                          Clipboard.setData(ClipboardData(text: text));
                          _snack('Data akun disalin!', Colors.green);
                        },
                        child: Row(
                          children: [
                            const Icon(Icons.copy_outlined,
                                color: Colors.white38, size: 14),
                            const SizedBox(width: 4),
                            const Text('COPY',
                                style: TextStyle(
                                    color: Colors.white38,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _infoRow('Username', order['username'] ?? '-'),
                  _infoRow('Password', order['password'] ?? '-'),
                ],
              ),
            ),
            // Note untuk reseller/partner/owner
            if (note.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.telegram, color: color, size: 14),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        note,
                        style: TextStyle(
                            color: color.withOpacity(0.9),
                            fontSize: 11,
                            fontStyle: FontStyle.italic),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],

          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.access_time_rounded,
                      color: Colors.white24, size: 13),
                  const SizedBox(width: 4),
                  Text(_formatDate(order['createdAt'] ?? ''),
                      style: const TextStyle(
                          color: Colors.white38, fontSize: 11)),
                ],
              ),
              if (status == 'approved')
                Row(
                  children: [
                    const Icon(Icons.check_rounded,
                        color: Colors.green, size: 13),
                    const SizedBox(width: 4),
                    Text(
                      'oleh ${order['approvedBy'] ?? 'admin'}',
                      style: const TextStyle(
                          color: Colors.green, fontSize: 11),
                    ),
                  ],
                )
              else if (status == 'rejected')
                Row(
                  children: [
                    const Icon(Icons.close_rounded,
                        color: Colors.red, size: 13),
                    const SizedBox(width: 4),
                    Text(
                      'oleh ${order['rejectedBy'] ?? 'admin'}',
                      style: const TextStyle(
                          color: Colors.red, fontSize: 11),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _orderInfoItem(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white38, fontSize: 10)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13)),
        ],
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      final d = DateTime.parse(iso).toLocal();
      final months = [
        '', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
        'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des'
      ];
      final h = d.hour.toString().padLeft(2, '0');
      final m = d.minute.toString().padLeft(2, '0');
      return '${d.day} ${months[d.month]} ${d.year} • $h:$m';
    } catch (_) {
      return iso;
    }
  }
}
