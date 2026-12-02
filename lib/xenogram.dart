// xenogram.dart
// ═══════════════════════════════════════════════════════════════════════════
// XENOGRAM — story feature (upload foto/video, viewer, comment, delete)
// Logika 100% sama dengan versi asli lu. Cuma di-format ulang biar kebaca.
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'urlpanel/constants.dart';

class XenogramPage extends StatefulWidget {
  final String username;
  final String role;
  final String sessionKey;
  const XenogramPage({
    super.key,
    required this.username,
    required this.role,
    required this.sessionKey,
  });
  @override
  State<XenogramPage> createState() => _XenogramPageState();
}

class _XenogramPageState extends State<XenogramPage> {
  static const bg = Color(0xFF030711);
  static const panel = Color(0xFF081322);
  static const card = Color(0xFF0B1A2D);
  static const blue = Color(0xFF249BFF);
  static const blue2 = Color(0xFF5CB7FF);
  static const white = Color(0xFFEAF6FF);
  static const muted = Color(0xFF7891AA);

  final ImagePicker _picker = ImagePicker();
  final TextEditingController _comment = TextEditingController();
  Timer? _timer;
  List<Map<String, dynamic>> _stories = [];

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _comment.dispose();
    super.dispose();
  }

  Uri _uri(String path) => Uri.parse('$kServerBaseUrl$path');

  Future<List<String>> _storyViewers(String storyId) async {
    try {
      final r = await http.get(_uri(
              '/xenogram/viewers?key=${Uri.encodeComponent(widget.sessionKey)}&storyId=${Uri.encodeComponent(storyId)}'))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode == 200) {
        final d = jsonDecode(r.body);
        return List<String>.from(d['viewers'] ?? []);
      }
    } catch (_) {}
    return [];
  }

  Future<void> _markStoryViewed(Map<String, dynamic> story) async {
    if ((story['username'] ?? '').toString() == widget.username) return;
    try {
      await http.post(
        _uri('/xenogram/view'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'key': widget.sessionKey, 'storyId': story['id']}),
      ).timeout(const Duration(seconds: 6));
    } catch (_) {}
  }

  Future<void> _showStoryViewers(List<Map<String, dynamic>> stories) async {
    final ids = stories.map((e) => e['id']).whereType<String>().toList();
    final all = <String>{};
    for (final id in ids) {
      all.addAll(await _storyViewers(id));
    }
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(Icons.visibility_rounded, color: blue2),
                const SizedBox(width: 8),
                const Text(
                  'Yang melihat story',
                  style: TextStyle(
                      color: white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text('${all.length}',
                    style: const TextStyle(color: muted, fontSize: 12)),
              ]),
              const SizedBox(height: 14),
              if (all.isEmpty)
                const Text('Belum ada yang melihat story.',
                    style: TextStyle(color: muted, fontSize: 12))
              else
                ...all.map((u) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Text(u,
                          style: const TextStyle(
                              color: white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600)),
                    )),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _load() async {
    try {
      final r = await http.get(_uri(
              '/xenogram/stories?key=${Uri.encodeComponent(widget.sessionKey)}'))
          .timeout(const Duration(seconds: 10));
      if (r.statusCode == 200 && mounted) {
        final d = jsonDecode(r.body);
        setState(() =>
            _stories = List<Map<String, dynamic>>.from(d['stories'] ?? []));
      }
    } catch (_) {}
  }

  Future<void> _upload() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Buat SYAHIDGRAM',
                  style: TextStyle(
                      color: white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              ListTile(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                tileColor: card,
                leading: const Icon(Icons.photo_rounded, color: blue2),
                title: const Text('Upload foto',
                    style: TextStyle(color: white)),
                onTap: () => Navigator.pop(context, 'image'),
              ),
              const SizedBox(height: 8),
              ListTile(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                tileColor: card,
                leading: const Icon(Icons.videocam_rounded, color: blue2),
                title: const Text('Upload video',
                    style: TextStyle(color: white)),
                onTap: () => Navigator.pop(context, 'video'),
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null) return;

    XFile? f = choice == 'image'
        ? await _picker.pickImage(source: ImageSource.gallery, imageQuality: 90)
        : await _picker.pickVideo(
            source: ImageSource.gallery,
            maxDuration: const Duration(minutes: 2));
    if (f == null) return;

    final req = http.MultipartRequest('POST', _uri('/xenogram/upload'));
    req.fields['key'] = widget.sessionKey;
    req.fields['type'] = choice;
    req.files.add(await http.MultipartFile.fromPath('file', f.path));

    try {
      final r = await req.send();
      if (r.statusCode == 200) {
        await _load();
        _toast('Story berhasil dibuat');
      } else {
        _toast('Upload gagal');
      }
    } catch (_) {
      _toast('Upload gagal');
    }
  }

  void _toast(String s) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(s),
      behavior: SnackBarBehavior.floating,
      backgroundColor: card,
    ));
  }

  Future<void> _deleteStory(Map<String, dynamic> story) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: card,
        title: const Text('Hapus story?',
            style: TextStyle(color: white, fontWeight: FontWeight.w800)),
        content: const Text(
            'Story ini akan dihapus dan tidak bisa dikembalikan.',
            style: TextStyle(color: muted)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child:
                  const Text('Hapus', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok != true) return;

    try {
      final r = await http.post(
        _uri('/xenogram/delete'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'key': widget.sessionKey, 'storyId': story['id']}),
      ).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) {
        await _load();
        _toast('Story berhasil dihapus');
      } else {
        _toast('Gagal menghapus story');
      }
    } catch (_) {
      _toast('Gagal menghapus story');
    }
  }

  List<List<Map<String, dynamic>>> _groupStories() {
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final story in _stories) {
      final user = (story['username'] ?? 'User').toString();
      groups.putIfAbsent(user, () => []).add(story);
    }
    return groups.values.toList();
  }

  void _open(int groupIndex) {
    final groups = _groupStories();
    if (groups.isEmpty) return;
    final selected = groups[groupIndex];
    for (final story in selected) {
      _markStoryViewed(story);
    }
    final isMine =
        (selected.first['username'] ?? '').toString() == widget.username;
    showGeneralDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(.96),
      barrierDismissible: true,
      pageBuilder: (_, a, b) => _StoryViewer(
        stories: selected,
        index: 0,
        comment: _comment,
        onComment: _commentStory,
        onClose: () => Navigator.pop(context),
        isMine: isMine,
        onViewers: isMine ? () => _showStoryViewers(selected) : null,
      ),
    );
  }

  Future<void> _commentStory(Map<String, dynamic> story, String text) async {
    if (text.trim().isEmpty) return;
    try {
      final r = await http.post(
        _uri('/xenogram/comment'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'key': widget.sessionKey,
          'storyId': story['id'],
          'comment': text.trim(),
        }),
      );
      if (r.statusCode == 200) {
        _comment.clear();
        _toast('Komentar dikirim ke chat');
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          elevation: 0,
          title: const Text('SYAHIDGRAM',
              style: TextStyle(
                  color: white,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2)),
          actions: [
            IconButton(
              onPressed: _upload,
              icon: const Icon(Icons.add_circle_outline_rounded,
                  color: blue2),
            ),
          ],
        ),
        body: RefreshIndicator(
          color: blue,
          onRefresh: _load,
          child: ListView(
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 30),
            children: [
              _hero(),
              const SizedBox(height: 18),
              Row(children: [
                const Expanded(
                  child: Text('Story',
                      style: TextStyle(
                          color: white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800)),
                ),
                Text('${_groupStories().length} akun',
                    style: const TextStyle(color: muted, fontSize: 12)),
              ]),
              const SizedBox(height: 12),
              SizedBox(
                height: 120,
                child: _groupStories().isEmpty
                    ? _empty()
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _groupStories().length + 1,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (c, i) => i == 0
                            ? _addStory()
                            : _storyCircle(_groupStories()[i - 1], i - 1),
                      ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: panel,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: blue.withOpacity(.14)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SYAHIDGRAM',
                        style: TextStyle(
                            color: white,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4)),
                    SizedBox(height: 6),
                    Text(
                        'Tempat berbagi foto dan video selama 24 jam. Untuk chat pribadi, gunakan tombol WhatsApp di dashboard.',
                        style: TextStyle(
                            color: muted, fontSize: 12, height: 1.5)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  Widget _hero() => Container(
        height: 126,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
            colors: [Color(0xFF0B223A), Color(0xFF050B15)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: blue.withOpacity(.22)),
          boxShadow: [BoxShadow(color: blue.withOpacity(.08), blurRadius: 26)],
        ),
        child: Row(children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: blue, width: 2),
              boxShadow: [BoxShadow(color: blue.withOpacity(.28), blurRadius: 18)],
            ),
            child: const Icon(Icons.auto_awesome_rounded, color: blue2, size: 29),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('SYAHIDGRAM',
                    style: TextStyle(
                        color: white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2)),
                SizedBox(height: 4),
                Text('Share your moment.',
                    style: TextStyle(color: muted, fontSize: 12)),
              ],
            ),
          ),
        ]),
      );

  Widget _empty() => Row(children: [
        _addStory(),
        const SizedBox(width: 12),
        const Center(
            child: Text('Belum ada story',
                style: TextStyle(color: muted, fontSize: 12))),
      ]);

  Widget _addStory() => GestureDetector(
        onTap: _upload,
        child: SizedBox(
          width: 88,
          child: Column(children: [
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: panel,
                border: Border.all(color: blue, width: 2),
                boxShadow: [BoxShadow(color: blue.withOpacity(.12), blurRadius: 16)],
              ),
              child: const Icon(Icons.add_rounded, color: white, size: 42),
            ),
            const SizedBox(height: 7),
            Text(
              widget.username.isEmpty ? '{user}' : widget.username,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: white, fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ]),
        ),
      );

  Widget _storyCircle(List<Map<String, dynamic>> stories, int index) {
    final first = stories.first;
    final isMine = (first['username'] ?? '').toString() == widget.username;
    return GestureDetector(
      onTap: () => _open(index),
      onLongPress: isMine ? () => _deleteStory(first) : null,
      child: SizedBox(
        width: 88,
        child: Column(children: [
          Container(
            width: 82,
            height: 82,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                  colors: [blue, Color(0xFF7C3AED)]),
              boxShadow: [BoxShadow(color: blue.withOpacity(.22), blurRadius: 15)],
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: panel,
                image: first['mediaType'] == 'image'
                    ? DecorationImage(
                        image: NetworkImage(first['url']), fit: BoxFit.cover)
                    : null,
              ),
              child: first['mediaType'] == 'video'
                  ? const Icon(Icons.play_circle_fill_rounded,
                      color: white, size: 34)
                  : null,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            (first['username'] ?? 'User').toString(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: white, fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ]),
      ),
    );
  }
}

class _StoryViewer extends StatefulWidget {
  final List<Map<String, dynamic>> stories;
  final int index;
  final TextEditingController comment;
  final Future<void> Function(Map<String, dynamic>, String) onComment;
  final VoidCallback onClose;
  final bool isMine;
  final VoidCallback? onViewers;
  const _StoryViewer({
    required this.stories,
    required this.index,
    required this.comment,
    required this.onComment,
    required this.onClose,
    this.isMine = false,
    this.onViewers,
  });
  @override
  State<_StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<_StoryViewer> {
  late int i;
  VideoPlayerController? video;
  Timer? _progressTimer;
  double _progress = 0;
  Duration _duration = const Duration(seconds: 10);
  DateTime? _startedAt;

  @override
  void initState() {
    super.initState();
    i = widget.index;
    _prepare();
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    video?.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    _progressTimer?.cancel();
    video?.dispose();
    video = null;
    _progress = 0;
    _startedAt = DateTime.now();
    final story = widget.stories[i];
    if (story['mediaType'] == 'video') {
      final controller = VideoPlayerController.networkUrl(Uri.parse(story['url']));
      try {
        await controller.initialize();
        await controller.setLooping(false);
        await controller.play();
        _duration = controller.value.duration.isNegative ||
                controller.value.duration == Duration.zero
            ? const Duration(seconds: 10)
            : controller.value.duration;
        controller.addListener(() {
          if (!mounted || video != controller) return;
          final pos = controller.value.position;
          if (controller.value.isCompleted) {
            _next();
          } else {
            setState(() => _progress = _duration.inMilliseconds == 0
                ? 0
                : (pos.inMilliseconds / _duration.inMilliseconds)
                    .clamp(0.0, 1.0));
          }
        });
        if (mounted) setState(() => video = controller);
      } catch (_) {
        if (mounted) setState(() => video = null);
        _startImageTimer();
      }
    } else {
      _duration = const Duration(seconds: 10);
      _startImageTimer();
    }
  }

  void _startImageTimer() {
    _progressTimer?.cancel();
    _startedAt = DateTime.now();
    _progressTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;
      final elapsed = DateTime.now().difference(_startedAt!).inMilliseconds;
      final value = (elapsed / _duration.inMilliseconds).clamp(0.0, 1.0);
      setState(() => _progress = value);
      if (value >= 1) _next();
    });
  }

  void _next() {
    if (i < widget.stories.length - 1) {
      setState(() => i++);
      _prepare();
    } else {
      widget.onClose();
    }
  }

  void _prev() {
    if (i > 0) {
      setState(() => i--);
      _prepare();
    }
  }

  Widget _progressBars() {
    return Row(
      children: List.generate(widget.stories.length, (index) {
        final value = index < i ? 1.0 : index == i ? _progress : 0.0;
        return Expanded(
          child: Container(
            height: 3,
            margin: EdgeInsets.only(left: index == 0 ? 0 : 3),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.28),
              borderRadius: BorderRadius.circular(8),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.stories[i];
    return Material(
      color: Colors.transparent,
      child: GestureDetector(
        onTapUp: (details) {
          if (details.localPosition.dx <
              MediaQuery.of(context).size.width * .35) {
            _prev();
          } else {
            _next();
          }
        },
        child: Stack(fit: StackFit.expand, children: [
          if (story['mediaType'] == 'image')
            Image.network(story['url'], fit: BoxFit.contain)
          else if (video?.value.isInitialized == true)
            Center(
              child: AspectRatio(
                aspectRatio: video!.value.aspectRatio,
                child: VideoPlayer(video!),
              ),
            )
          else
            const Center(
                child: CircularProgressIndicator(color: Color(0xFF249BFF))),
          Positioned(
            top: 38,
            left: 14,
            right: 14,
            child: Column(children: [
              _progressBars(),
              const SizedBox(height: 12),
              Row(children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFF249BFF).withOpacity(.2),
                  child: Text(
                    (story['username'] ?? 'U').toString()[0].toUpperCase(),
                    style: const TextStyle(color: Color(0xFF5CB7FF)),
                  ),
                ),
                const SizedBox(width: 8),
                Text((story['username'] ?? 'User').toString(),
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
                const Spacer(),
                if (widget.isMine)
                  IconButton(
                    onPressed: widget.onViewers,
                    icon: const Icon(Icons.visibility_rounded,
                        color: Colors.white),
                  ),
                IconButton(
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ]),
            ]),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 22,
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: widget.comment,
                  onSubmitted: (value) => widget.onComment(story, value),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Komentar...',
                    hintStyle: TextStyle(color: Colors.white54),
                    filled: true,
                    fillColor: Color(0xCC081322),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => widget.onComment(story, widget.comment.text),
                style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFF249BFF)),
                icon: const Icon(Icons.send, color: Colors.white),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}