// toko_akun_page.dart — NEO-BRUTALISM (FULL)
// ✅ Logika API, SharedPreferences, ImagePicker, auto-refresh, popup approved UTUH
// ✅ Visual diubah ke Neo-Brutalism (cream, border hitam tebal, shadow solid warna)
// ═══════════════════════════════════════════════════════════════════════════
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

class _C {
  static const bg      = Color(0xFFF4F4F0);
  static const surface = Color(0xFFFFFFFF);
  static const white   = Color(0xFFFFFFFF); // ← tambahan: fix 'Member not found: white'
  static const black   = Color(0xFF000000);
  static const yellow  = Color(0xFFFFD600);
  static const green   = Color(0xFF00E676);
  static const pink    = Color(0xFFFF4081);
  static const blue    = Color(0xFF2979FF);
  static const cyan    = Color(0xFF00E5FF);
  static const orange  = Color(0xFFFF9100);
  static const purple  = Color(0xFF7C4DFF);
  static const red     = Color(0xFFFF1744);
  static const textSub = Color(0xFF444444);
  static const textDim = Color(0xFF888888);
}

class TokoAkunPage extends StatefulWidget {
  final String sessionKey;
  const TokoAkunPage({super.key, required this.sessionKey});

  @override
  State<TokoAkunPage> createState() => _TokoAkunPageState();
}

class _TokoAkunPageState extends State<TokoAkunPage>
    with TickerProviderStateMixin {
  late TabController _tabCtrl;

  int _selectedTab = 0;
  String _resolvedKey = '';

  // TOKO STATE
  String? _selectedRole;
  int _memberDays = 1;
  final _usernameCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _passVisible = false;
  XFile? _buktiFile;
  bool _isSubmitting = false;

  // RIWAYAT STATE
  List<Map<String, dynamic>> _orders = [];
  bool _loadingOrders = false;
  String? _approvedPendingId;
  Map<String, dynamic>? _approvedData;
  bool _showApprovedPopup = false;

  // ROLE CONFIG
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
    'partner': {
      'label': 'PARTNER',
      'subtitle': 'Permanen • Akses partner',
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

  void _startAutoRefresh() {
    Future.delayed(const Duration(seconds: 15), () {
      if (!mounted) return;
      _loadOrders();
      _startAutoRefresh();
    });
  }

  Future<void> _loadOrders() async {
    if (!mounted) return;
    setState(() => _loadingOrders = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final storeGroupKey =
          _resolvedKey.isNotEmpty ? _resolvedKey : 'guest';
      final localIds =
          prefs.getStringList('storeIds_$storeGroupKey') ?? [];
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

  Future<void> _pickBukti(String source) async {
    final picker = ImagePicker();
    XFile? file;
    if (source == 'camera') {
      file = await picker.pickImage(
          source: ImageSource.camera, imageQuality: 80);
    } else if (source == 'gallery') {
      file = await picker.pickImage(
          source: ImageSource.gallery, imageQuality: 80);
    } else {
      file = await picker.pickMedia();
    }
    if (file != null) setState(() => _buktiFile = file);
  }

  Future<void> _submitPembelian() async {
    if (_selectedRole == null) return;
    if (_usernameCtrl.text.trim().isEmpty ||
        _passCtrl.text.trim().isEmpty) {
      _snack('Username dan password wajib diisi!', _C.red);
      return;
    }
    if (_buktiFile == null) {
      _snack('Bukti transfer wajib diupload!', _C.red);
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
        'duration':
            isPermanent ? 'permanent' : '${_memberDays} hari',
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
          final storeId = data['storeId']?.toString() ?? '';
          if (storeId.isNotEmpty) {
            final prefs = await SharedPreferences.getInstance();
            final keyGroup =
                _resolvedKey.isNotEmpty ? _resolvedKey : 'guest';
            final storeKey = 'storeIds_$keyGroup';
            final existingIds =
                prefs.getStringList(storeKey) ?? [];
            if (!existingIds.contains(storeId)) {
              existingIds.add(storeId);
              await prefs.setStringList(storeKey, existingIds);
            }
          }
          _snack('Pembelian terkirim! Menunggu konfirmasi admin.',
              _C.green);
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
          _snack(data['message'] ?? 'Gagal submit!', _C.red);
        }
      } else {
        _snack('Server error: ${res.statusCode}', _C.red);
      }
    } on TimeoutException {
      _snack('⏱️ Upload timeout. Coba lagi dengan koneksi lebih stabil.',
          _C.orange);
    } catch (e) {
      _snack('Error: $e', _C.red);
    }
    if (mounted) setState(() => _isSubmitting = false);
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(
            color: _C.black,
            fontWeight: FontWeight.bold,
            fontFamily: 'ShareTechMono',
          ),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: _C.black, width: 3),
        ),
      ),
    );
  }

  void _showApprovedDialog(Map<String, dynamic> order) {
    setState(() => _showApprovedPopup = true);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            color: _C.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _C.black, width: 4),
            boxShadow: const [
              BoxShadow(color: _C.green, offset: Offset(8, 8)),
            ],
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _C.green,
                  shape: BoxShape.circle,
                  border: Border.all(color: _C.black, width: 3),
                ),
                child: const Icon(Icons.check_circle_rounded,
                    color: _C.black, size: 40),
              ),
              const SizedBox(height: 16),
              const Text('AKUN DISETUJUI!',
                  style: TextStyle(
                      color: _C.black,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Orbitron',
                      letterSpacing: 1)),
              const SizedBox(height: 8),
              const Text(
                  'Pembelian kamu telah disetujui admin.\nBerikut data akunmu:',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: _C.textSub,
                      fontSize: 13,
                      fontFamily: 'ShareTechMono',
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _C.bg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _C.black, width: 3),
                ),
                child: Column(
                  children: [
                    _infoRow('Username', order['username'] ?? '-'),
                    _infoRow('Password', order['password'] ?? '-'),
                    _infoRow('Role',
                        (order['role'] ?? '-').toString().toUpperCase()),
                    _infoRow('Durasi', order['duration'] ?? '-'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: _C.yellow,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _C.black, width: 3),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: _C.black, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Simpan data ini! Password hanya ditampilkan sekali.',
                        style: TextStyle(
                            color: _C.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            fontFamily: 'ShareTechMono'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => _showApprovedPopup = false);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: _C.green,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: _C.black, width: 3),
                      boxShadow: const [
                        BoxShadow(
                            color: _C.black, offset: Offset(4, 4)),
                      ],
                    ),
                    child: const Center(
                      child: Text('LIHAT DETAIL',
                          style: TextStyle(
                              color: _C.black,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Orbitron',
                              letterSpacing: 1)),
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

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(label,
                style: const TextStyle(
                    color: _C.textSub,
                    fontSize: 13,
                    fontFamily: 'ShareTechMono',
                    fontWeight: FontWeight.bold)),
          ),
          const Text(' : ',
              style: TextStyle(
                  color: _C.textSub,
                  fontSize: 13,
                  fontWeight: FontWeight.bold)),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    color: _C.black,
                    fontSize: 13,
                    fontFamily: 'ShareTechMono',
                    fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount =
        _orders.where((o) => o['status'] == 'pending').length;

    return Scaffold(
      backgroundColor: _C.bg,
      appBar: AppBar(
        backgroundColor: _C.surface,
        elevation: 0,
        shape: const Border(
          bottom: BorderSide(color: _C.black, width: 4),
        ),
        iconTheme: const IconThemeData(color: _C.black),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: _C.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('TOKO SYAHID',
                style: TextStyle(
                    color: _C.black,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    fontFamily: 'Orbitron',
                    letterSpacing: 1)),
            Text('BELI AKSES • PREMIUM ROLE',
                style: TextStyle(
                    color: _C.blue,
                    fontSize: 10,
                    fontFamily: 'ShareTechMono',
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: _C.black),
            onPressed: _loadOrders,
          ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_bag_outlined,
                    color: _C.black),
                onPressed: () => _tabCtrl.animateTo(1),
              ),
              if (pendingCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                        color: _C.orange, shape: BoxShape.circle),
                    child: Text('$pendingCount',
                        style: const TextStyle(
                            color: _C.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: _C.bg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: _C.black, width: 3),
            ),
            child: TabBar(
              controller: _tabCtrl,
              indicator: BoxDecoration(
                color: _C.yellow,
                borderRadius: BorderRadius.circular(4),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: _C.black,
              unselectedLabelColor: _C.black,
              labelStyle: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  fontFamily: 'Orbitron',
                  letterSpacing: 1),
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
                              color: _C.orange,
                              borderRadius: BorderRadius.circular(10)),
                          child: Text('$pendingCount',
                              style: const TextStyle(
                                  color: _C.white, fontSize: 10)),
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

  Widget _buildTokoTab() {
    if (_selectedRole == null) return _buildRolePicker();
    return _buildOrderForm();
  }

  Widget _buildRolePicker() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          const Text('Pilih Role Akun',
              style: TextStyle(
                  color: _C.black,
                  fontSize: 14,
                  fontFamily: 'Orbitron',
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1)),
          const SizedBox(height: 12),
          ..._roleConfig.entries
              .map((e) => _buildRoleCard(e.key, e.value)),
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
          color: _C.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _C.black, width: 4),
          boxShadow: [
            BoxShadow(color: color, offset: const Offset(6, 6)),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: _C.black, width: 3),
              ),
              child: Icon(cfg['icon'] as IconData,
                  color: _C.black, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(cfg['label'] as String,
                      style: const TextStyle(
                          color: _C.black,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          fontFamily: 'Orbitron',
                          letterSpacing: 1)),
                  const SizedBox(height: 4),
                  Text(cfg['subtitle'] as String,
                      style: const TextStyle(
                          color: _C.textSub,
                          fontSize: 12,
                          fontFamily: 'ShareTechMono',
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: _C.black, size: 16),
          ],
        ),
      ),
    );
  }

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
          GestureDetector(
            onTap: () => setState(() => _selectedRole = null),
            child: Row(
              children: const [
                Icon(Icons.arrow_back_ios_rounded,
                    color: _C.black, size: 14),
                SizedBox(width: 4),
                Text('Ganti Role',
                    style: TextStyle(
                        color: _C.black,
                        fontFamily: 'ShareTechMono',
                        fontWeight: FontWeight.bold,
                        fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _C.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _C.black, width: 4),
              boxShadow: [
                BoxShadow(color: color, offset: const Offset(6, 6)),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: _C.black, width: 3),
                  ),
                  child: Icon(cfg['icon'] as IconData,
                      color: _C.black, size: 28),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cfg['label'] as String,
                        style: const TextStyle(
                            color: _C.black,
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            fontFamily: 'Orbitron',
                            letterSpacing: 1)),
                    Text(cfg['subtitle'] as String,
                        style: const TextStyle(
                            color: _C.textSub,
                            fontSize: 12,
                            fontFamily: 'ShareTechMono',
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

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

          if (!isPermanent) ...[
            const SizedBox(height: 20),
            _sectionLabel('⏳', 'DURASI TRIAL'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _C.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _C.black, width: 3),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Jumlah Hari',
                          style: TextStyle(
                              color: _C.black,
                              fontFamily: 'ShareTechMono',
                              fontWeight: FontWeight.bold,
                              fontSize: 13)),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: _C.yellow,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: _C.black, width: 2),
                        ),
                        child: Text('$_memberDays HARI',
                            style: const TextStyle(
                                color: _C.black,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Orbitron',
                                fontSize: 13)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: _C.black,
                      inactiveTrackColor: _C.bg,
                      thumbColor: _C.yellow,
                      overlayColor: _C.yellow.withOpacity(0.2),
                      trackHeight: 4,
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
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Rp 1.000',
                          style: TextStyle(
                              color: _C.textDim,
                              fontSize: 11,
                              fontFamily: 'ShareTechMono',
                              fontWeight: FontWeight.bold)),
                      Text('Rp 20.000',
                          style: TextStyle(
                              color: _C.textDim,
                              fontSize: 11,
                              fontFamily: 'ShareTechMono',
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _C.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _C.black, width: 4),
              boxShadow: const [
                BoxShadow(color: _C.yellow, offset: Offset(6, 6)),
              ],
            ),
            child: Column(
              children: [
                const Text('TOTAL PEMBAYARAN',
                    style: TextStyle(
                        color: _C.textSub,
                        fontSize: 11,
                        fontFamily: 'Orbitron',
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2)),
                const SizedBox(height: 8),
                Text(
                  _formatRupiah(total),
                  style: const TextStyle(
                      color: _C.black,
                      fontSize: 32,
                      fontFamily: 'Orbitron',
                      fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  isPermanent
                      ? 'Akses PERMANEN'
                      : 'Untuk $_memberDays hari trial',
                  style: const TextStyle(
                      color: _C.green,
                      fontSize: 12,
                      fontFamily: 'ShareTechMono',
                      fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          _sectionLabel('💳', 'METODE PEMBAYARAN'),
          const SizedBox(height: 10),
          _buildPaymentInfo(total),

          const SizedBox(height: 20),
          _sectionLabel('📸', 'BUKTI TRANSFER'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _C.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _C.black, width: 3),
            ),
            child: Row(
              children: const [
                Icon(Icons.info_outline, color: _C.blue, size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Support semua format gambar (JPG, PNG, WEBP, GIF, BMP, HEIC, dll) & semua ukuran file',
                    style: TextStyle(
                        color: _C.textSub,
                        fontSize: 11,
                        fontFamily: 'ShareTechMono',
                        fontWeight: FontWeight.bold),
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
                    color: _C.orange),
              ),
            ],
          ),

          if (note.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _C.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: color, width: 3),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_rounded, color: _C.black, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      note,
                      style: const TextStyle(
                          color: _C.black,
                          fontSize: 12,
                          fontFamily: 'ShareTechMono',
                          fontWeight: FontWeight.bold,
                          fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: GestureDetector(
              onTap: _isSubmitting ? null : _submitPembelian,
              child: Container(
                decoration: BoxDecoration(
                  color: _isSubmitting ? _C.textDim : _C.green,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _C.black, width: 4),
                  boxShadow: _isSubmitting
                      ? []
                      : const [
                          BoxShadow(
                              color: _C.black, offset: Offset(4, 4)),
                        ],
                ),
                child: Center(
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              color: _C.black, strokeWidth: 3),
                        )
                      : const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.send_rounded,
                                color: _C.black, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'KIRIM PEMBELIAN',
                              style: TextStyle(
                                  color: _C.black,
                                  fontSize: 14,
                                  fontFamily: 'Orbitron',
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1),
                            ),
                          ],
                        ),
                ),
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
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _C.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _C.black, width: 3),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: _C.blue,
                      shape: BoxShape.circle,
                      border: Border.all(color: _C.black, width: 2),
                    ),
                    child: const Icon(Icons.info_outline,
                        color: _C.white, size: 16),
                  ),
                  const SizedBox(width: 10),
                  const Text('CARA PEMBAYARAN',
                      style: TextStyle(
                          color: _C.black,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Orbitron',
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
                              color: _C.bg,
                              borderRadius: BorderRadius.circular(4),
                              border:
                                  Border.all(color: _C.black, width: 2),
                            ),
                            child: Text('${e.key + 1}',
                                style: const TextStyle(
                                    color: _C.black,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(e.value,
                                style: const TextStyle(
                                    color: _C.black,
                                    fontSize: 12,
                                    fontFamily: 'ShareTechMono',
                                    fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _buildQrisCard(total),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _C.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _C.red, width: 3),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(Icons.warning_amber_rounded,
                      color: _C.red, size: 18),
                  SizedBox(width: 8),
                  Text('PENTING!',
                      style: TextStyle(
                          color: _C.red,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Orbitron',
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
                            color: _C.black,
                            fontSize: 12,
                            fontFamily: 'ShareTechMono',
                            fontWeight: FontWeight.bold)),
                  )),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQrisCard(int total) {
    bool qrisExpanded = false;
    return StatefulBuilder(builder: (ctx, setSt) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _C.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _C.black, width: 3),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _C.purple,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: _C.black, width: 2),
                  ),
                  child: const Icon(Icons.qr_code_2_rounded,
                      color: _C.white, size: 24),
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
                                  color: _C.black,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'Orbitron',
                                  fontSize: 15)),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _C.purple,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                  color: _C.black, width: 2),
                            ),
                            child: const Text('SCAN',
                                style: TextStyle(
                                    color: _C.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'Orbitron')),
                          ),
                        ],
                      ),
                      const Text('Tap untuk lihat QR (bisa zoom)',
                          style: TextStyle(
                              color: _C.textSub,
                              fontSize: 12,
                              fontFamily: 'ShareTechMono',
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => setSt(() => qrisExpanded = !qrisExpanded),
                  child: Icon(
                    qrisExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.zoom_in_rounded,
                    color: _C.black,
                  ),
                ),
              ],
            ),
            if (qrisExpanded) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.asset(
                  'assets/images/qris.jpg',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Container(
                    height: 200,
                    color: _C.white,
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.qr_code_2,
                            color: _C.black, size: 60),
                        SizedBox(height: 8),
                        Text('Scan QRIS untuk bayar',
                            style: TextStyle(
                                color: _C.black,
                                fontSize: 13,
                                fontFamily: 'ShareTechMono',
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text('Total bayar: ${_formatRupiah(total)}',
                  style: const TextStyle(
                      color: _C.black,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Orbitron')),
              const Text('Pinch / scroll untuk zoom QR',
                  style: TextStyle(
                      color: _C.textDim,
                      fontSize: 11,
                      fontFamily: 'ShareTechMono')),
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
          color: _C.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: _buktiFile != null ? _C.green : _C.black,
            width: 3,
          ),
        ),
        child: _buktiFile != null
            ? Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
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
                        decoration: BoxDecoration(
                            color: _C.red,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: _C.black, width: 2)),
                        child: const Icon(Icons.close,
                            color: _C.white, size: 16),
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
                          color: _C.green,
                          borderRadius: BorderRadius.circular(4),
                          border:
                              Border.all(color: _C.black, width: 2)),
                      child: const Row(
                        children: [
                          Icon(Icons.check_rounded,
                              color: _C.black, size: 14),
                          SizedBox(width: 4),
                          Text('✓ Foto terpilih',
                              style: TextStyle(
                                  color: _C.black,
                                  fontSize: 12,
                                  fontFamily: 'ShareTechMono',
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.cloud_upload_outlined,
                      color: _C.black, size: 32),
                  SizedBox(height: 8),
                  Text('Tap untuk pilih bukti transfer',
                      style: TextStyle(
                          color: _C.black,
                          fontSize: 13,
                          fontFamily: 'ShareTechMono',
                          fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('Semua format & ukuran gambar',
                      style: TextStyle(
                          color: _C.textDim,
                          fontSize: 11,
                          fontFamily: 'ShareTechMono',
                          fontWeight: FontWeight.bold)),
                ],
              ),
      ),
    );
  }

  Widget _buktiActionBtn(IconData icon, String label, String source,
    {Color color = _C.black}) {
  return GestureDetector(
    onTap: () => _pickBukti(source),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _C.black, width: 3),
      ),
      child: Column(
        children: [
          Icon(icon, color: _C.black, size: 20),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(
                  color: _C.black,
                  fontSize: 11,
                  fontFamily: 'Orbitron',
                  fontWeight: FontWeight.bold)),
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
        color: _C.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _C.black, width: 3),
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword && !_passVisible,
        style: const TextStyle(
            color: _C.black,
            fontSize: 14,
            fontFamily: 'ShareTechMono',
            fontWeight: FontWeight.bold),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
              color: _C.textSub,
              fontSize: 13,
              fontFamily: 'Orbitron',
              fontWeight: FontWeight.bold),
          prefixIcon: Icon(icon, color: _C.black, size: 20),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(
                      _passVisible
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: _C.black,
                      size: 20),
                  onPressed: () =>
                      setState(() => _passVisible = !_passVisible),
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _C.blue, width: 3),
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
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: _C.black,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text('$emoji $label',
            style: const TextStyle(
                color: _C.black,
                fontFamily: 'Orbitron',
                fontWeight: FontWeight.w900,
                fontSize: 13,
                letterSpacing: 0.5)),
      ],
    );
  }

  Widget _buildPembelianTab() {
    if (_loadingOrders && _orders.isEmpty) {
      return const Center(
          child: CircularProgressIndicator(color: _C.black));
    }

    final pending =
        _orders.where((o) => o['status'] == 'pending').toList();
    final history =
        _orders.where((o) => o['status'] != 'pending').toList();

    return RefreshIndicator(
      onRefresh: _loadOrders,
      color: _C.black,
      backgroundColor: _C.surface,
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
            Padding(
              padding: const EdgeInsets.only(top: 60),
              child: Column(
                children: const [
                  Icon(Icons.inbox_outlined,
                      color: _C.textDim, size: 60),
                  SizedBox(height: 12),
                  Text('Belum ada pembelian',
                      style: TextStyle(
                          color: _C.textSub,
                          fontFamily: 'ShareTechMono',
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _C.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _C.black, width: 3),
            ),
            child: Row(
              children: const [
                Icon(Icons.info_outline, color: _C.blue, size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Auto-refresh tiap 15 detik. Tekan tombol refresh di atas untuk cek manual.',
                    style: TextStyle(
                        color: _C.textSub,
                        fontSize: 11,
                        fontFamily: 'ShareTechMono',
                        fontWeight: FontWeight.bold),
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
          color: _C.yellow,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: _C.black, width: 2),
        ),
        child: Text('$count',
            style: const TextStyle(
                color: _C.black,
                fontSize: 12,
                fontFamily: 'Orbitron',
                fontWeight: FontWeight.w900)),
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
        statusColor = _C.green;
        statusLabel = 'DISETUJUI';
        statusIcon = Icons.check_circle_outline;
        break;
      case 'rejected':
        statusColor = _C.red;
        statusLabel = 'DITOLAK';
        statusIcon = Icons.cancel_outlined;
        break;
      default:
        statusColor = _C.orange;
        statusLabel = 'PENDING';
        statusIcon = Icons.hourglass_empty_rounded;
    }

    final isPermanent = cfg['isPermanent'] as bool;
    final note = cfg['note'] as String;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _C.black, width: 4),
        boxShadow: [
          BoxShadow(color: statusColor, offset: const Offset(6, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: _C.black, width: 2),
                ),
                child: Icon(statusIcon, color: _C.black, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order['username'] ?? '-',
                        style: const TextStyle(
                            color: _C.black,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            fontFamily: 'Orbitron')),
                    Text('ID: ${order['id'] ?? '-'}',
                        style: const TextStyle(
                            color: _C.textDim,
                            fontSize: 10,
                            fontFamily: 'ShareTechMono',
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: _C.black, width: 2),
                ),
                child: Text(statusLabel,
                    style: const TextStyle(
                        color: _C.black,
                        fontSize: 11,
                        fontFamily: 'Orbitron',
                        fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: _C.black, thickness: 2, height: 2),
          const SizedBox(height: 12),
          Row(
            children: [
              _orderInfoItem('ROLE', (cfg['label'] as String)),
              _orderInfoItem('DURASI',
                  order['duration'] ?? (isPermanent ? 'Permanen' : '-')),
              _orderInfoItem('HARGA', _formatRupiah(order['price'] ?? 0)),
            ],
          ),
          const SizedBox(height: 10),
          if (status == 'pending')
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: _C.bg,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: _C.orange, width: 2),
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                        color: _C.orange, strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  const Text('Menunggu konfirmasi admin (1x24 jam)',
                      style: TextStyle(
                          color: _C.orange,
                          fontSize: 12,
                          fontFamily: 'ShareTechMono',
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          if (status == 'rejected')
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: _C.bg,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: _C.red, width: 2),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      color: _C.red, size: 14),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Alasan: ${order['reason'] ?? 'Ditolak oleh admin'}',
                      style: const TextStyle(
                          color: _C.red,
                          fontSize: 12,
                          fontFamily: 'ShareTechMono',
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          if (status == 'approved') ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _C.bg,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: _C.green, width: 3),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.key_outlined,
                              color: _C.green, size: 14),
                          SizedBox(width: 6),
                          Text('DATA AKUN',
                              style: TextStyle(
                                  color: _C.green,
                                  fontSize: 12,
                                  fontFamily: 'Orbitron',
                                  fontWeight: FontWeight.w900)),
                        ],
                      ),
                      GestureDetector(
                        onTap: () {
                          final text =
                              'Username: ${order['username']}\nPassword: ${order['password']}';
                          Clipboard.setData(ClipboardData(text: text));
                          _snack('Data akun disalin!', _C.green);
                        },
                        child: Row(
                          children: const [
                            Icon(Icons.copy_outlined,
                                color: _C.black, size: 14),
                            SizedBox(width: 4),
                            Text('COPY',
                                style: TextStyle(
                                    color: _C.black,
                                    fontSize: 11,
                                    fontFamily: 'Orbitron',
                                    fontWeight: FontWeight.w900)),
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
            if (note.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: _C.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: color, width: 2),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.telegram,
                        color: _C.black, size: 14),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        note,
                        style: const TextStyle(
                            color: _C.black,
                            fontSize: 11,
                            fontFamily: 'ShareTechMono',
                            fontWeight: FontWeight.bold,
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
                      color: _C.textDim, size: 13),
                  const SizedBox(width: 4),
                  Text(_formatDate(order['createdAt'] ?? ''),
                      style: const TextStyle(
                          color: _C.textSub,
                          fontSize: 11,
                          fontFamily: 'ShareTechMono',
                          fontWeight: FontWeight.bold)),
                ],
              ),
              if (status == 'approved')
                Row(
                  children: [
                    const Icon(Icons.check_rounded,
                        color: _C.green, size: 13),
                    const SizedBox(width: 4),
                    Text(
                      'oleh ${order['approvedBy'] ?? 'admin'}',
                      style: const TextStyle(
                          color: _C.green,
                          fontSize: 11,
                          fontFamily: 'ShareTechMono',
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                )
              else if (status == 'rejected')
                Row(
                  children: [
                    const Icon(Icons.close_rounded,
                        color: _C.red, size: 13),
                    const SizedBox(width: 4),
                    Text(
                      'oleh ${order['rejectedBy'] ?? 'admin'}',
                      style: const TextStyle(
                          color: _C.red,
                          fontSize: 11,
                          fontFamily: 'ShareTechMono',
                          fontWeight: FontWeight.bold),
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
              style: const TextStyle(
                  color: _C.textDim,
                  fontSize: 10,
                  fontFamily: 'Orbitron',
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  color: _C.black,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  fontFamily: 'ShareTechMono')),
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