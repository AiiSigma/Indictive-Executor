// WhatsAppPage.dart — XENOCHAT (chat list + search + unread badge)
// Logika 100% sama dengan versi asli lu.
// Cuma import & base URL disesuaikan ke urlpanel/constants.dart.
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'urlpanel/constants.dart';
import 'chatpribadi.dart';

class WhatsAppPage extends StatefulWidget {
  final String username;
  final String role;
  final String sessionKey;

  const WhatsAppPage({
    super.key,
    required this.username,
    required this.role,
    required this.sessionKey,
  });

  @override
  State<WhatsAppPage> createState() => _WhatsAppPageState();
}

class _WhatsAppPageState extends State<WhatsAppPage> {
  static const bg = Color(0xFF030711);
  static const panel = Color(0xFF081322);
  static const card = Color(0xFF0B1A2D);
  static const blue = Color(0xFF249BFF);
  static const blue2 = Color(0xFF5CB7FF);
  static const white = Color(0xFFEAF6FF);
  static const muted = Color(0xFF7891AA);

  final search = TextEditingController();
  Timer? _debounce;
  List<String> _users = [];
  Map<String, int> _unread = {};
  bool _loading = true;
  Timer? _unreadTimer;

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _loadUnread();
    _unreadTimer =
        Timer.periodic(const Duration(seconds: 3), (_) => _loadUnread());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _unreadTimer?.cancel();
    search.dispose();
    super.dispose();
  }

  Uri _uri(String path) => Uri.parse('$kServerBaseUrl$path');

  Future<void> _loadUsers([String q = '']) async {
    if (mounted) setState(() => _loading = true);
    try {
      final uri = _uri(
          '/xenogram/users?key=${Uri.encodeComponent(widget.sessionKey)}&q=${Uri.encodeComponent(q)}');
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final users = List<String>.from(data['users'] ?? const []);
        if (mounted) {
          setState(() {
            _users = users;
            _loading = false;
          });
        }
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadUnread() async {
    try {
      final uri =
          _uri('/xenogram/chat-unread?key=${Uri.encodeComponent(widget.sessionKey)}');
      final response = await http.get(uri).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final raw = Map<String, dynamic>.from(data['counts'] ?? const {});
        final counts = <String, int>{};
        raw.forEach((k, v) {
          counts[k] = (v is num) ? v.toInt() : int.tryParse('$v') ?? 0;
        });
        if (mounted) setState(() => _unread = counts);
      }
    } catch (_) {}
  }

  void _search(String value) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 280),
      () => _loadUsers(value.trim()),
    );
  }

  void _open(String user) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, __) => ChatPribadiPage(
          username: widget.username,
          role: widget.role,
          sessionKey: widget.sessionKey,
          peer: user,
        ),
        transitionsBuilder: (_, animation, __, child) {
          final curve =
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curve,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(.08, 0),
                end: Offset.zero,
              ).animate(curve),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        title: const Text(
          'SYAHIDCHAT',
          style: TextStyle(
            color: white,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => _loadUsers(search.text.trim()),
            icon: const Icon(Icons.refresh_rounded, color: blue2),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: Container(
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: blue.withOpacity(.16)),
              ),
              child: TextField(
                controller: search,
                onChanged: _search,
                style: const TextStyle(color: white),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded, color: blue2),
                  hintText: 'Cari username...',
                  hintStyle: TextStyle(color: muted),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: blue))
                : _users.isEmpty
                    ? _empty()
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                        itemCount: _users.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final user = _users[index];
                          return TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: Duration(
                              milliseconds:
                                  180 + (index.clamp(0, 8) * 35),
                            ),
                            curve: Curves.easeOutCubic,
                            builder: (_, value, child) => Transform.translate(
                              offset: Offset(18 * (1 - value), 0),
                              child: Opacity(opacity: value, child: child),
                            ),
                            child: Material(
                              color: card,
                              borderRadius: BorderRadius.circular(20),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () => _open(user),
                                child: Padding(
                                  padding: const EdgeInsets.all(13),
                                  child: Row(
                                    children: [
                                      Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          CircleAvatar(
                                            radius: 25,
                                            backgroundColor:
                                                blue.withOpacity(.15),
                                            child: Text(
                                              user.isEmpty
                                                  ? '?'
                                                  : user[0].toUpperCase(),
                                              style: const TextStyle(
                                                color: blue2,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                          if ((_unread[user] ?? 0) > 0)
                                            Positioned(
                                              right: -4,
                                              top: -5,
                                              child: _UnreadBadge(
                                                  count: _unread[user]!),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              user,
                                              style: const TextStyle(
                                                color: white,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            const Text(
                                              'Ketuk untuk membuka chat pribadi',
                                              style: TextStyle(
                                                color: muted,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right_rounded,
                                          color: muted),
                                    ],
                                  ),
                                ),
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

  Widget _empty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: panel,
              border: Border.all(color: blue.withOpacity(.25)),
            ),
            child: const Icon(Icons.person_search_rounded,
                color: blue2, size: 34),
          ),
          const SizedBox(height: 12),
          const Text(
            'User tidak ditemukan',
            style: TextStyle(color: white, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          const Text(
            'Coba cari username lain.',
            style: TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _UnreadBadge extends StatelessWidget {
  final int count;
  const _UnreadBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    final label = count > 99 ? '99+' : '$count';
    return Container(
      constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFE53935),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF030711), width: 2),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          height: 1,
        ),
      ),
    );
  }
}