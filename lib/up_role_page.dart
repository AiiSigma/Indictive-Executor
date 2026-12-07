// up_role_page.dart — UP ROLE (NEO-BRUTALISM)
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'urlpanel/constants.dart';

class _C {
  static const bg      = Color(0xFFF4F4F0);
  static const surface = Color(0xFFFFFFFF);
  static const white   = Color(0xFFFFFFFF);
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

const Map<String, Map<String, int>> _upgradePriceTable = {
  'member':    { 'vip': 5000, 'reseller': 10000, 'partner': 15000, 'owner': 20000},
  'vip':       { 'reseller': 5000, 'partner': 10000, 'owner': 15000},
  'reseller':  { 'partner': 5000, 'owner': 10000},
  'partner':   { 'owner': 5000},
};

const Map<String, String> _roleLabel = {
  'vip': 'VIP', 'reseller': 'RESELLER', 'partner': 'PARTNER',
  'owner': 'OWNER', 'member': 'MEMBER',
};

const Map<String, Color> _roleColorMap = {
  'vip': _C.yellow, 'reseller': _C.green, 'partner': _C.blue,
  'owner': _C.orange, 'member': _C.black,
};

class UpRolePage extends StatefulWidget {
  final String username;
  final String sessionKey;
  final String currentRole;
  final String expiredDate;

  const UpRolePage({
    super.key,
    required this.username,
    required this.sessionKey,
    required this.currentRole,
    required this.expiredDate,
  });

  @override
  State<UpRolePage> createState() => _UpRolePageState();
}

class _UpRolePageState extends State<UpRolePage> {
  String? _selectedNewRole;
  XFile? _buktiFile;
  bool _isSubmitting = false;
  String _paymentMethod = 'qris';
  bool _qrisExpanded = false;

  String get _currentRole => widget.currentRole.toLowerCase();
  Map<String, int> get _availableUpgrades => _upgradePriceTable[_currentRole] ?? const {};
  int get _totalPrice => _selectedNewRole == null ? 0 : (_availableUpgrades[_selectedNewRole] ?? 0);
  bool get _canUpgrade => _availableUpgrades.isNotEmpty;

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
      file = await picker.pickImage(source: ImageSource.camera, imageQuality: 80);
    } else {
      file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    }
    if (file != null) setState(() => _buktiFile = file);
  }

  Future<void> _submit() async {
    if (_selectedNewRole == null) return _snack('Pilih role tujuan dulu!', _C.red);
    if (_buktiFile == null) return _snack('Bukti transfer wajib diupload!', _C.red);

    setState(() => _isSubmitting = true);
    try {
      final bytes = await File(_buktiFile!.path).readAsBytes();
      final base64Img = 'data:image/jpeg;base64,${base64Encode(bytes)}';

      final body = {
        'key': widget.sessionKey,
        'newRole': _selectedNewRole,
        'price': _totalPrice.toString(),
        'paymentMethod': _paymentMethod,
        'imageBase64': base64Img,
      };

      final res = await http.post(
        Uri.parse('$kServerBaseUrl/store/upgradeRole'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 60));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['valid'] == true) {
          _showSuccessDialog(data['orderId']?.toString() ?? '-');
        } else {
          _snack(data['message'] ?? 'Gagal kirim bukti', _C.red);
        }
      } else {
        _snack('Server error: ${res.statusCode}', _C.red);
      }
    } on TimeoutException {
      _snack('⏱️ Upload timeout. Coba lagi.', _C.orange);
    } catch (e) {
      _snack('Error: $e', _C.red);
    }
    if (mounted) setState(() => _isSubmitting = false);
  }

  void _showSuccessDialog(String orderId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            color: _C.surface,
            border: Border.all(color: _C.black, width: 4),
            boxShadow: const [BoxShadow(color: _C.green, offset: Offset(8, 8))],
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _C.green, shape: BoxShape.circle,
                  border: Border.all(color: _C.black, width: 3),
                ),
                child: const Icon(Icons.check_rounded, color: _C.black, size: 40),
              ),
              const SizedBox(height: 16),
              const Text('BUKTI TERKIRIM KE OWNER',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _C.black, fontSize: 15,
                      fontWeight: FontWeight.w900, fontFamily: 'Orbitron')),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: _C.bg, border: Border.all(color: _C.black, width: 2)),
                child: Column(
                  children: [
                    Text('ID Order: $orderId', style: const TextStyle(
                        color: _C.black, fontSize: 12,
                        fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text('Upgrade: ${_currentRole.toUpperCase()} ➜ ${_selectedNewRole!.toUpperCase()}',
                        style: const TextStyle(color: _C.black, fontSize: 12,
                            fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Tunggu konfirmasi Owner (@SQUADCIT) via Telegram.\nSetelah ACC, role kamu otomatis berubah (login ulang untuk melihat role baru).',
                textAlign: TextAlign.center,
                style: TextStyle(color: _C.textSub, fontSize: 11, height: 1.5,
                    fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity, height: 48,
                child: GestureDetector(
                  onTap: () { Navigator.pop(context); Navigator.pop(context); },
                  child: Container(
                    decoration: BoxDecoration(
                      color: _C.green,
                      border: Border.all(color: _C.black, width: 3),
                      boxShadow: const [BoxShadow(color: _C.black, offset: Offset(4, 4))],
                    ),
                    child: const Center(child: Text('SELESAI',
                        style: TextStyle(color: _C.black, fontWeight: FontWeight.w900,
                            fontFamily: 'Orbitron', letterSpacing: 1))),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: _C.black,
          fontWeight: FontWeight.bold, fontFamily: 'ShareTechMono')),
      backgroundColor: color, behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: _C.black, width: 3)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      appBar: AppBar(
        backgroundColor: _C.surface, elevation: 0,
        shape: const Border(bottom: BorderSide(color: _C.black, width: 4)),
        iconTheme: const IconThemeData(color: _C.black),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text('UP ROLE', style: TextStyle(color: _C.black,
                fontWeight: FontWeight.w900, fontSize: 16,
                fontFamily: 'Orbitron', letterSpacing: 1)),
            Text('UPGRADE ROLE AKUN', style: TextStyle(color: _C.green,
                fontSize: 10, fontFamily: 'ShareTechMono',
                fontWeight: FontWeight.bold, letterSpacing: 1.5)),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildAccountInfo(),
            const SizedBox(height: 20),
            if (!_canUpgrade)
              _buildNoUpgradeNotice()
            else ...[
              _sectionLabel('⭐', 'PILIH ROLE TUJUAN'),
              const SizedBox(height: 10),
              ..._availableUpgrades.entries.map((e) => _buildRoleCard(e.key, e.value)),
              if (_selectedNewRole != null) ...[
                const SizedBox(height: 20),
                _buildTotalCard(),
                const SizedBox(height: 20),
                _sectionLabel('💳', 'METODE PEMBAYARAN'),
                const SizedBox(height: 10),
                _buildPaymentMethods(),
                const SizedBox(height: 20),
                _sectionLabel('📸', 'BUKTI TRANSFER'),
                const SizedBox(height: 10),
                _buildBuktiPicker(),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: _buktiActionBtn(Icons.camera_alt_outlined, 'Kamera', 'camera')),
                  const SizedBox(width: 8),
                  Expanded(child: _buktiActionBtn(Icons.image_outlined, 'Galeri', 'gallery')),
                ]),
                const SizedBox(height: 24),
                _buildSubmitButton(),
              ],
              const SizedBox(height: 30),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String emoji, String label) {
    return Row(children: [
      Container(width: 4, height: 16, decoration: BoxDecoration(
          color: _C.black, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 8),
      Text('$emoji $label', style: const TextStyle(
          color: _C.black, fontFamily: 'Orbitron',
          fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.5)),
    ]);
  }

  Widget _buildAccountInfo() {
    final currentColor = _roleColorMap[_currentRole] ?? _C.black;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.surface, border: Border.all(color: _C.black, width: 4),
        boxShadow: [BoxShadow(color: currentColor, offset: const Offset(6, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: currentColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: _C.black, width: 3)),
              child: const Icon(Icons.person_rounded, color: _C.black, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.username, style: const TextStyle(color: _C.black,
                    fontWeight: FontWeight.w900, fontSize: 16, fontFamily: 'Orbitron')),
                const SizedBox(height: 4),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: currentColor,
                        border: Border.all(color: _C.black, width: 2)),
                    child: Text(_roleLabel[_currentRole] ?? _currentRole.toUpperCase(),
                        style: const TextStyle(color: _C.black, fontSize: 9,
                            fontWeight: FontWeight.w900, fontFamily: 'Orbitron')),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: _C.green,
                        border: Border.all(color: _C.black, width: 2)),
                    child: const Text('AKTIF', style: TextStyle(color: _C.black,
                        fontSize: 9, fontWeight: FontWeight.w900, fontFamily: 'Orbitron')),
                  ),
                ]),
              ],
            )),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.access_time_rounded, color: _C.textSub, size: 13),
            const SizedBox(width: 5),
            Text('EXPIRED: ${widget.expiredDate}', style: const TextStyle(
                color: _C.textSub, fontSize: 11,
                fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)),
          ]),
        ],
      ),
    );
  }

  Widget _buildNoUpgradeNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _C.surface, border: Border.all(color: _C.orange, width: 4),
        boxShadow: const [BoxShadow(color: _C.orange, offset: Offset(6, 6))],
      ),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: _C.orange,
              shape: BoxShape.circle, border: Border.all(color: _C.black, width: 3)),
          child: const Icon(Icons.info_outline, color: _C.black, size: 32),
        ),
        const SizedBox(height: 14),
        Text('Role ${_roleLabel[_currentRole] ?? _currentRole.toUpperCase()} tidak memiliki opsi upgrade.',
            textAlign: TextAlign.center, style: const TextStyle(color: _C.black,
                fontWeight: FontWeight.w900, fontSize: 13, fontFamily: 'Orbitron')),
        const SizedBox(height: 8),
        const Text('Role kamu sudah di level tertinggi yang tersedia.\nHubungi owner (@SQUADCIT) jika ingin perubahan role khusus.',
            textAlign: TextAlign.center, style: TextStyle(color: _C.textSub,
                fontSize: 12, height: 1.5,
                fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)),
      ]),
    );
  }

  Widget _buildRoleCard(String role, int price) {
    final isSelected = _selectedNewRole == role;
    final color = _roleColorMap[role] ?? _C.blue;
    return GestureDetector(
      onTap: () => setState(() => _selectedNewRole = role),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? _C.yellow : _C.surface,
          border: Border.all(color: _C.black, width: isSelected ? 4 : 3),
          boxShadow: isSelected
              ? [BoxShadow(color: color, offset: const Offset(6, 6))]
              : [BoxShadow(color: _C.black.withOpacity(0.15), offset: const Offset(3, 3))],
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color,
                border: Border.all(color: _C.black, width: 3)),
            child: Icon(isSelected ? Icons.check_rounded : Icons.star_border_rounded,
                color: _C.black, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_roleLabel[role] ?? role.toUpperCase(), style: const TextStyle(
                  color: _C.black, fontWeight: FontWeight.w900, fontSize: 15,
                  fontFamily: 'Orbitron', letterSpacing: 1)),
              const SizedBox(height: 2),
              Text('Upgrade dari ${_roleLabel[_currentRole] ?? _currentRole.toUpperCase()}',
                  style: const TextStyle(color: _C.textSub, fontSize: 11,
                      fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)),
            ],
          )),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(_formatRupiah(price), style: const TextStyle(color: _C.black,
                  fontWeight: FontWeight.w900, fontSize: 15, fontFamily: 'Orbitron')),
              const Text('sekali bayar', style: TextStyle(color: _C.textDim,
                  fontSize: 10, fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)),
            ],
          ),
        ]),
      ),
    );
  }

  Widget _buildTotalCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _C.surface, border: Border.all(color: _C.black, width: 4),
        boxShadow: const [BoxShadow(color: _C.yellow, offset: Offset(6, 6))],
      ),
      child: Column(children: [
        const Text('TOTAL PEMBAYARAN', style: TextStyle(color: _C.textSub,
            fontSize: 11, fontFamily: 'Orbitron',
            fontWeight: FontWeight.bold, letterSpacing: 2)),
        const SizedBox(height: 8),
        Text(_formatRupiah(_totalPrice), style: const TextStyle(color: _C.black,
            fontSize: 32, fontFamily: 'Orbitron', fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text('Upgrade ke ${_roleLabel[_selectedNewRole!] ?? _selectedNewRole!.toUpperCase()}',
            style: const TextStyle(color: _C.green, fontSize: 12,
                fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)),
      ]),
    );
  }

  Widget _buildPaymentMethods() {
    return Column(children: [
      _buildQrisCard(),
      const SizedBox(height: 10),
    ]);
  }

  Widget _buildQrisCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.surface, border: Border.all(color: _C.black, width: 3),
      ),
      child: Column(children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: _C.purple,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: _C.black, width: 2)),
            child: const Icon(Icons.qr_code_2_rounded, color: _C.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Text('QRIS', style: TextStyle(color: _C.black,
                    fontWeight: FontWeight.w900, fontFamily: 'Orbitron', fontSize: 15)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: _C.purple,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: _C.black, width: 2)),
                  child: const Text('SCAN', style: TextStyle(color: _C.white,
                      fontSize: 10, fontWeight: FontWeight.bold, fontFamily: 'Orbitron')),
                ),
              ]),
              const Text('Tap untuk lihat QR (bisa zoom)',
                  style: TextStyle(color: _C.textSub, fontSize: 12,
                      fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)),
            ],
          )),
          GestureDetector(
            onTap: () => setState(() => _qrisExpanded = !_qrisExpanded),
            child: Icon(_qrisExpanded
                ? Icons.keyboard_arrow_up_rounded
                : Icons.zoom_in_rounded, color: _C.black),
          ),
        ]),
        if (_qrisExpanded) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.asset('assets/images/qris.jpg',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Container(
                height: 200, color: _C.white, alignment: Alignment.center,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: const [
                  Icon(Icons.qr_code_2, color: _C.black, size: 60),
                  SizedBox(height: 8),
                  Text('Scan QRIS untuk bayar', style: TextStyle(color: _C.black,
                      fontSize: 13, fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text('Total bayar: ${_formatRupiah(_totalPrice)}',
              style: const TextStyle(color: _C.black,
                  fontWeight: FontWeight.bold, fontFamily: 'Orbitron')),
        ],
      ]),
    );
  }

  Widget _buildBuktiPicker() {
    return GestureDetector(
      onTap: () => _pickBukti('gallery'),
      child: Container(
        width: double.infinity, height: _buktiFile != null ? 200 : 110,
        decoration: BoxDecoration(
          color: _C.surface,
          border: Border.all(color: _buktiFile != null ? _C.green : _C.black, width: 3),
        ),
        child: _buktiFile != null
            ? Stack(children: [
                ClipRRect(
                  child: Image.file(File(_buktiFile!.path),
                      width: double.infinity, height: double.infinity, fit: BoxFit.cover),
                ),
                Positioned(top: 8, right: 8, child: GestureDetector(
                  onTap: () => setState(() => _buktiFile = null),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: _C.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: _C.black, width: 2)),
                    child: const Icon(Icons.close, color: _C.white, size: 16),
                  ),
                )),
              ])
            : Column(mainAxisAlignment: MainAxisAlignment.center, children: const [
                Icon(Icons.cloud_upload_outlined, color: _C.black, size: 30),
                SizedBox(height: 6),
                Text('Tap untuk pilih bukti transfer', style: TextStyle(color: _C.black,
                    fontSize: 12, fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)),
              ]),
      ),
    );
  }

  Widget _buktiActionBtn(IconData icon, String label, String source) {
    return GestureDetector(
      onTap: () => _pickBukti(source),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: _C.surface,
            border: Border.all(color: _C.black, width: 3)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: _C.black, size: 18),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: _C.black, fontSize: 11,
              fontFamily: 'Orbitron', fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity, height: 56,
      child: GestureDetector(
        onTap: _isSubmitting ? null : _submit,
        child: Container(
          decoration: BoxDecoration(
            color: _isSubmitting ? _C.textDim : _C.green,
            border: Border.all(color: _C.black, width: 4),
            boxShadow: _isSubmitting
                ? [] : const [BoxShadow(color: _C.black, offset: Offset(4, 4))],
          ),
          child: Center(child: _isSubmitting
              ? const SizedBox(width: 22, height: 22,
                  child: CircularProgressIndicator(color: _C.black, strokeWidth: 3))
              : const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.send_rounded, color: _C.black, size: 20),
                  SizedBox(width: 8),
                  Text('KIRIM BUKTI KE OWNER', style: TextStyle(color: _C.black,
                      fontSize: 13, fontFamily: 'Orbitron',
                      fontWeight: FontWeight.w900, letterSpacing: 1)),
                ])),
        ),
      ),
    );
  }
}