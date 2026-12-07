// admin_page.dart — NEO-BRUTALISM (FULL)
// ✅ Logika API utuh. Tema diubah dari dark glass → Neo-Brutalism.
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fa_icon_ext.dart';
import 'urlpanel/constants.dart';

class _C {
  static const bg     = Color(0xFFF4F4F0);
  static const white  = Color(0xFFFFFFFF);
  static const black  = Color(0xFF000000);
  static const yellow = Color(0xFFFFD600);
  static const green  = Color(0xFF00E676);
  static const pink   = Color(0xFFFF4081);
  static const blue   = Color(0xFF2979FF);
  static const red    = Color(0xFFFF1744);
  static const cyan   = Color(0xFF00E5FF);
  static const purple = Color(0xFF7C4DFF);
}

class AdminPage extends StatefulWidget {
  final String sessionKey;
  final String username;

  const AdminPage({
    super.key,
    required this.sessionKey,
    required this.username,
  });

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  late String sessionKey;
  List<dynamic> fullUserList = [];
  List<dynamic> filteredList = [];

  final List<String> roleOptions = [
    'member',
    'vip',
    'reseller',
    'partner',
    'moderator',
    'owner',
    'highowner'
  ];
  String selectedRole = 'member';

  int currentPage = 1;
  int itemsPerPage = 25;

  final deleteController = TextEditingController();
  final createUsernameController = TextEditingController();
  final createPasswordController = TextEditingController();
  final createDayController = TextEditingController();
  final editUsernameController = TextEditingController();
  final editDayController = TextEditingController();

  String newUserRole = 'member';
  bool isLoading = false;

  File? _buktiImage;
  String _buktiBase64 = '';
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    sessionKey = widget.sessionKey;
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    setState(() => isLoading = true);
    try {
      final res = await http.get(
        Uri.parse('$kServerBaseUrl/listUsers?key=$sessionKey'),
      );
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['authorized'] == true) {
        fullUserList = data['users'] ?? [];
        _filterAndPaginate();
      } else {
        _alert('Info', data['message'] ?? 'Gagal memuat user.');
      }
    } catch (_) {
      _alert('Error', 'Gagal terhubung ke server.');
    }
    if (mounted) setState(() => isLoading = false);
  }

  void _filterAndPaginate() {
    setState(() {
      currentPage = 1;
      filteredList =
          fullUserList.where((u) => u['role'] == selectedRole).toList();
    });
  }

  List<dynamic> _getCurrentPageData() {
    final start = (currentPage - 1) * itemsPerPage;
    final end = (start + itemsPerPage);
    return filteredList.sublist(
      start,
      end > filteredList.length ? filteredList.length : end,
    );
  }

  int get totalPages => (filteredList.length / itemsPerPage).ceil();

  Future<void> _deleteUser() async {
    final username = deleteController.text.trim();
    if (username.isEmpty) {
      _alert('⚠️ Error', 'Masukkan username yang ingin dihapus.');
      return;
    }
    setState(() => isLoading = true);
    try {
      final res = await http.get(
        Uri.parse(
            '$kServerBaseUrl/deleteUser?key=$sessionKey&username=$username'),
      );
      final data = jsonDecode(res.body);
      if (data['deleted'] == true) {
        _alert('✅ Berhasil',
            "User '${data['user']['username']}' telah dihapus.");
        deleteController.clear();
        _fetchUsers();
      } else {
        _alert('❌ Gagal', data['message'] ?? 'Gagal menghapus user.');
      }
    } catch (_) {
      _alert('🌐 Error', 'Tidak dapat menghubungi server.');
    }
    if (mounted) setState(() => isLoading = false);
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 70,
      );
      if (picked != null) {
        final File imageFile = File(picked.path);
        final bytes = await imageFile.readAsBytes();
        final base64 = base64Encode(bytes);
        setState(() {
          _buktiImage = imageFile;
          _buktiBase64 = base64;
        });
      }
    } catch (e) {
      _alert('⚠️ Error', 'Gagal memilih gambar: $e');
    }
  }

  void _showImagePickerDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _C.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: _C.black, width: 4),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "PILIH SUMBER GAMBAR",
                style: TextStyle(
                  color: _C.black,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Orbitron',
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _imagePickerOption(
                    icon: Icons.photo_library_rounded,
                    label: "Galeri",
                    onTap: () {
                      Navigator.pop(ctx);
                      _pickImage(ImageSource.gallery);
                    },
                  ),
                  _imagePickerOption(
                    icon: Icons.camera_alt_rounded,
                    label: "Kamera",
                    onTap: () {
                      Navigator.pop(ctx);
                      _pickImage(ImageSource.camera);
                    },
                  ),
                ],
              ),
              if (_buktiImage != null) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.file(
                          _buktiImage!,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      icon: const Icon(Icons.close_rounded,
                          color: _C.red),
                      onPressed: () => setState(() {
                        _buktiImage = null;
                        _buktiBase64 = '';
                      }),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagePickerOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: _C.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _C.black, width: 3),
        ),
        child: Column(
          children: [
            Icon(icon, color: _C.black, size: 32),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                  color: _C.black,
                  fontSize: 12,
                  fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createAccount() async {
    final username = createUsernameController.text.trim();
    final password = createPasswordController.text.trim();
    final day = createDayController.text.trim();

    if (username.isEmpty || password.isEmpty || day.isEmpty) {
      _alert('⚠️ Error', 'Semua field wajib diisi.');
      return;
    }

    if (_buktiImage == null) {
      _alert('⚠️ Error',
          'Harap upload bukti transfer terlebih dahulu!');
      return;
    }

    setState(() => isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final sessKey = prefs.getString('session_key') ?? widget.sessionKey;

      final url = Uri.parse('$kServerBaseUrl/submitPending');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'key': sessKey,
          'username': username,
          'password': password,
          'day': day,
          'role': newUserRole,
          'imageBase64': _buktiBase64,
        }),
      );

      final data = jsonDecode(response.body);

      if (data['valid'] == true) {
        _alert(
          '✅ Berhasil',
          'Request pembuatan akun \'$username\' telah dikirim!\n'
          'Menunggu approval dari Owner.\n'
          'ID Request: ${data['pendingId']}',
        );
        createUsernameController.clear();
        createPasswordController.clear();
        createDayController.clear();
        newUserRole = 'member';
        setState(() {
          _buktiImage = null;
          _buktiBase64 = '';
        });
        _fetchUsers();
      } else {
        _alert('❌ Gagal', data['message'] ?? 'Gagal mengirim request.');
      }
    } catch (e) {
      _alert('🌐 Error', 'Gagal menghubungi server: $e');
    }

    if (mounted) setState(() => isLoading = false);
  }

  Future<void> _editUser() async {
    final username = editUsernameController.text.trim();
    final day = editDayController.text.trim();
    if (username.isEmpty || day.isEmpty) {
      _alert('⚠️ Error', 'Username dan hari wajib diisi.');
      return;
    }
    setState(() => isLoading = true);
    try {
      final res = await http.get(
        Uri.parse(
            '$kServerBaseUrl/editUser?key=$sessionKey&username=$username&day=$day'),
      );
      final data = jsonDecode(res.body);
      if (data['edited'] == true || data['updated'] == true) {
        _alert('✅ Berhasil',
            "User '$username' berhasil diperbarui.");
        editUsernameController.clear();
        editDayController.clear();
        _fetchUsers();
      } else {
        _alert('❌ Gagal', data['message'] ?? 'Gagal mengedit user.');
      }
    } catch (_) {
      _alert('🌐 Error', 'Gagal menghubungi server.');
    }
    if (mounted) setState(() => isLoading = false);
  }

  void _alert(String title, String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _C.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: _C.black, width: 4),
        ),
        title: Row(
          children: [
            const Icon(Icons.info_outline, color: _C.black),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      color: _C.black,
                      fontFamily: 'Orbitron',
                      fontWeight: FontWeight.w900,
                      fontSize: 15)),
            ),
          ],
        ),
        content: Text(message,
            style: const TextStyle(
                color: _C.black,
                fontFamily: 'ShareTechMono',
                fontWeight: FontWeight.bold)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              backgroundColor: _C.yellow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
                side: const BorderSide(color: _C.black, width: 3),
              ),
            ),
            child: const Text('OK',
                style: TextStyle(
                    color: _C.black,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Orbitron')),
          ),
        ],
      ),
    );
  }

  Widget _buildInput({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType type = TextInputType.text,
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        keyboardType: type,
        style: const TextStyle(
            color: _C.black,
            fontFamily: 'ShareTechMono',
            fontWeight: FontWeight.bold),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFF888888)),
          labelStyle: const TextStyle(
              color: _C.black,
              fontFamily: 'Orbitron',
              fontWeight: FontWeight.bold,
              fontSize: 12),
          prefixIcon: Icon(icon, color: _C.black),
          filled: true,
          fillColor: _C.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: _C.black, width: 3),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: _C.black, width: 3),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: _C.yellow, width: 3),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
    required Color accent,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: _C.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _C.black, width: 4),
        boxShadow: [
          BoxShadow(color: accent, offset: const Offset(6, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              border:
                  Border(bottom: BorderSide(color: _C.black, width: 4)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: _C.black, width: 2),
                  ),
                  child: Icon(icon, color: _C.black, size: 20),
                ),
                const SizedBox(width: 12),
                Text(title,
                    style: const TextStyle(
                        color: _C.black,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Orbitron',
                        letterSpacing: 1)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrutalButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _C.black, width: 3),
          boxShadow: onTap == null
              ? []
              : const [
                  BoxShadow(
                      color: _C.black, offset: Offset(4, 4)),
                ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _C.black, size: 18),
            const SizedBox(width: 8),
            Text(label,
                style: const TextStyle(
                    color: _C.black,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Orbitron',
                    letterSpacing: 1)),
          ],
        ),
      ),
    );
  }

  Widget _buildUserItem(Map user) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _C.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _C.black, width: 3),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _C.cyan,
              shape: BoxShape.circle,
              border: Border.all(color: _C.black, width: 2),
            ),
            child: const Icon(Icons.person, color: _C.black),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user['username'],
                    style: const TextStyle(
                        color: _C.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        fontFamily: 'Orbitron')),
                const SizedBox(height: 2),
                Text(
                    "${user['role'].toString().toUpperCase()} | Exp: ${user['expiredDate']}",
                    style: const TextStyle(
                        color: _C.black,
                        fontSize: 11,
                        fontFamily: 'ShareTechMono',
                        fontWeight: FontWeight.bold)),
                Text("Parent: ${user['parent'] ?? 'SYSTEM'}",
                    style: const TextStyle(
                        color: Color(0xFF888888),
                        fontSize: 10,
                        fontFamily: 'ShareTechMono')),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: _C.red,
              shape: BoxShape.circle,
              border: Border.all(color: _C.black, width: 2),
            ),
            child: IconButton(
              icon: const Icon(Icons.delete_outline,
                  color: _C.white, size: 18),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    backgroundColor: _C.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                      side: const BorderSide(
                          color: _C.black, width: 4),
                    ),
                    title: const Text('Konfirmasi',
                        style: TextStyle(
                            color: _C.black,
                            fontFamily: 'Orbitron',
                            fontWeight: FontWeight.w900)),
                    content: Text(
                        "Yakin ingin menghapus user '${user['username']}'?",
                        style: const TextStyle(
                            color: _C.black,
                            fontFamily: 'ShareTechMono',
                            fontWeight: FontWeight.bold)),
                    actions: [
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(context, false),
                        style: TextButton.styleFrom(
                          backgroundColor: _C.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                            side: const BorderSide(
                                color: _C.black, width: 2),
                          ),
                        ),
                        child: const Text('Batal',
                            style: TextStyle(
                                color: _C.black,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Orbitron')),
                      ),
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(context, true),
                        style: TextButton.styleFrom(
                          backgroundColor: _C.red,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                            side: const BorderSide(
                                color: _C.black, width: 2),
                          ),
                        ),
                        child: const Text('Hapus',
                            style: TextStyle(
                                color: _C.white,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Orbitron')),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  deleteController.text = user['username'];
                  _deleteUser();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPagination() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(totalPages, (index) {
        final page = index + 1;
        return GestureDetector(
          onTap: () => setState(() => currentPage = page),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: currentPage == page ? _C.yellow : _C.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: _C.black, width: 2),
            ),
            child: Text('$page',
                style: const TextStyle(
                    color: _C.black,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Orbitron')),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      appBar: AppBar(
        backgroundColor: _C.white,
        shape: const Border(bottom: BorderSide(color: _C.black, width: 4)),
        iconTheme: const IconThemeData(color: _C.black),
        title: const Text('ADMIN DASHBOARD',
            style: TextStyle(
                color: _C.black,
                fontFamily: 'Orbitron',
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── DELETE USER ──
              _buildGlassCard(
                title: 'DELETE USER',
                icon: FontAwesomeIcons.userSlash.toIcon(),
                accent: _C.red,
                children: [
                  _buildInput(
                    label: 'Username Target',
                    controller: deleteController,
                    icon: FontAwesomeIcons.user.toIcon(),
                  ),
                  _buildBrutalButton(
                    label: 'DELETE ACCOUNT',
                    icon: Icons.delete,
                    color: _C.red,
                    onTap: isLoading ? null : _deleteUser,
                  ),
                ],
              ),

              // ── CREATE ACCOUNT ──
              _buildGlassCard(
                title: 'CREATE ACCOUNT',
                icon: FontAwesomeIcons.userPlus.toIcon(),
                accent: _C.green,
                children: [
                  _buildInput(
                    label: 'Username',
                    controller: createUsernameController,
                    icon: FontAwesomeIcons.user.toIcon(),
                  ),
                  _buildInput(
                    label: 'Password',
                    controller: createPasswordController,
                    icon: FontAwesomeIcons.lock.toIcon(),
                  ),
                  _buildInput(
                    label: 'Durasi (Hari)',
                    controller: createDayController,
                    icon: FontAwesomeIcons.calendarDay.toIcon(),
                    type: TextInputType.number,
                    hint: 'Masukkan durasi hari',
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: _C.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: _C.black, width: 3),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: newUserRole,
                        isExpanded: true,
                        dropdownColor: _C.white,
                        style: const TextStyle(
                            color: _C.black,
                            fontFamily: 'Orbitron',
                            fontWeight: FontWeight.bold),
                        items: roleOptions
                            .map((role) => DropdownMenuItem(
                                value: role,
                                child: Text(role.toUpperCase())))
                            .toList(),
                        onChanged: (val) => setState(
                            () => newUserRole = val ?? 'member'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── UPLOAD BUKTI TF ──
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: _showImagePickerDialog,
                          child: Container(
                            height: 50,
                            decoration: BoxDecoration(
                              color: _C.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: _buktiImage != null
                                    ? _C.green
                                    : _C.black,
                                width: 3,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _buktiImage != null
                                      ? Icons.check_circle_rounded
                                      : Icons.upload_file_rounded,
                                  color: _C.black,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _buktiImage != null
                                      ? "Bukti TF Terupload"
                                      : "Upload Bukti TF",
                                  style: const TextStyle(
                                      color: _C.black,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'ShareTechMono'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (_buktiImage != null) ...[
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (_) => Dialog(
                                backgroundColor: _C.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(6),
                                  side: const BorderSide(
                                      color: _C.black, width: 4),
                                ),
                                child: ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(4),
                                  child: Image.file(
                                    _buktiImage!,
                                    width: double.infinity,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _C.cyan,
                              borderRadius:
                                  BorderRadius.circular(6),
                              border: Border.all(
                                  color: _C.black, width: 3),
                            ),
                            child: const Icon(
                                Icons.visibility_rounded,
                                color: _C.black,
                                size: 20),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildBrutalButton(
                    label: 'CREATE ACCOUNT',
                    icon: Icons.add,
                    color: _C.green,
                    onTap: isLoading ? null : _createAccount,
                  ),
                ],
              ),

              // ── EDIT USER ──
              _buildGlassCard(
                title: 'EDIT USER / TAMBAH HARI',
                icon: FontAwesomeIcons.userPen.toIcon(),
                accent: _C.blue,
                children: [
                  _buildInput(
                    label: 'Username Target',
                    controller: editUsernameController,
                    icon: FontAwesomeIcons.user.toIcon(),
                  ),
                  _buildInput(
                    label: 'Tambah Hari',
                    controller: editDayController,
                    icon: FontAwesomeIcons.calendarPlus.toIcon(),
                    type: TextInputType.number,
                  ),
                  _buildBrutalButton(
                    label: 'UPDATE USER',
                    icon: Icons.update,
                    color: _C.blue,
                    onTap: isLoading ? null : _editUser,
                  ),
                ],
              ),

              // ── USER MANAGEMENT ──
              _buildGlassCard(
                title: 'USER MANAGEMENT',
                icon: FontAwesomeIcons.users.toIcon(),
                accent: _C.yellow,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: _C.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: _C.black, width: 3),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedRole,
                        isExpanded: true,
                        dropdownColor: _C.white,
                        style: const TextStyle(
                            color: _C.black,
                            fontFamily: 'Orbitron',
                            fontWeight: FontWeight.bold),
                        items: roleOptions
                            .map((role) => DropdownMenuItem(
                                value: role,
                                child: Text(role.toUpperCase())))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            selectedRole = val;
                            _filterAndPaginate();
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: _C.black))
                      : Column(
                          children: [
                            ..._getCurrentPageData()
                                .map((u) => _buildUserItem(u))
                                .toList(),
                            const SizedBox(height: 12),
                            _buildPagination(),
                          ],
                        ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}