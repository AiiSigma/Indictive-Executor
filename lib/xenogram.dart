// xenogram.dart — NEO-BRUTALISM COLORFUL (FULL)
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'urlpanel/constants.dart';

class _C {
  static const bg         = Color(0xFFF4F4F0);
  static const white      = Color(0xFFFFFFFF);
  static const black      = Color(0xFF000000);
  static const yellow     = Color(0xFFFFD600);
  static const green      = Color(0xFF00E676);
  static const pink       = Color(0xFFFF4081);
  static const purple     = Color(0xFF7C4DFF);
  static const blue       = Color(0xFF2979FF);
  static const red        = Color(0xFFFF1744);
}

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
      backgroundColor: _C.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: _C.black, width: 4),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(Icons.visibility_rounded, color: _C.black),
                const SizedBox(width: 8),
                const Text(
                  'YANG LIHAT STORY',
                  style: TextStyle(
                      color: _C.black,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Orbitron'),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: _C.green, border: Border.all(color: _C.black, width: 2)),
                  child: Text('${all.length}',
                      style: const TextStyle(
                          color: _C.black,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Orbitron')),
                ),
              ]),
              const SizedBox(height: 14),
              if (all.isEmpty)
                const Text('Belum ada yang melihat story.',
                    style: TextStyle(color: Colors.black54, fontSize: 12, fontFamily: 'ShareTechMono'))
              else
                ...all.map((u) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(u,
                          style: const TextStyle(
                              color: _C.black,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'ShareTechMono')),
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
      backgroundColor: _C.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: _C.black, width: 4),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('BUAT STORY',
                  style: TextStyle(
                      color: _C.black,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Orbitron')),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => Navigator.pop(context, 'image'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: _C.yellow,
                    border: Border.all(color: _C.black, width: 3),
                    boxShadow: const [BoxShadow(color: _C.black, offset: Offset(4, 4))],
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.photo_rounded, color: _C.black),
                      SizedBox(width: 10),
                      Text('FOTO', style: TextStyle(color: _C.black, fontWeight: FontWeight.bold, fontFamily: 'Orbitron')),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () => Navigator.pop(context, 'video'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: _C.pink,
                    border: Border.all(color: _C.black, width: 3),
                    boxShadow: const [BoxShadow(color: _C.black, offset: Offset(4, 4))],
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.videocam_rounded, color: _C.white),
                      SizedBox(width: 10),
                      Text('VIDEO', style: TextStyle(color: _C.white, fontWeight: FontWeight.bold, fontFamily: 'Orbitron')),
                    ],
                  ),
                ),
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
      content: Text(s, style: const TextStyle(fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold, color: _C.white)),
      behavior: SnackBarBehavior.floating,
      backgroundColor: _C.green,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: const BorderSide(color: _C.black, width: 3),
      ),
    ));
  }

  Future<void> _deleteStory(Map<String, dynamic> story) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _C.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: _C.black, width: 4),
        ),
        title: const Text('Hapus story?',
            style: TextStyle(color: _C.black, fontWeight: FontWeight.w900, fontFamily: 'Orbitron')),
        content: const Text('Story ini akan dihapus dan tidak bisa dikembalikan.',
            style: TextStyle(color: Colors.black54, fontFamily: 'ShareTechMono')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal', style: TextStyle(color: _C.black, fontWeight: FontWeight.bold, fontFamily: 'Orbitron'))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(backgroundColor: _C.red),
              child: const Text('Hapus', style: TextStyle(color: _C.white, fontWeight: FontWeight.bold, fontFamily: 'Orbitron'))),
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
    final isMine = (selected.first['username'] ?? '').toString() == widget.username;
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
        _toast('Komentar dikirim');
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _C.bg,
        appBar: AppBar(
          backgroundColor: _C.white,
          elevation: 0,
          shape: const Border(bottom: BorderSide(color: _C.black, width: 4)),
          title: const Text('SYAHIDGRAM',
              style: TextStyle(
                  color: _C.black,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  fontFamily: 'Orbitron')),
          iconTheme: const IconThemeData(color: _C.black),
          actions: [
            GestureDetector(
              onTap: _upload,
              child: Container(
                margin: const EdgeInsets.all(8),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _C.yellow,
                  border: Border.all(color: _C.black, width: 3),
                  boxShadow: const [BoxShadow(color: _C.black, offset: Offset(2, 2))],
                ),
                child: const Icon(Icons.add_rounded, color: _C.black, size: 24),
              ),
            ),
          ],
        ),
        body: RefreshIndicator(
          color: _C.black,
          backgroundColor: _C.white,
          onRefresh: _load,
          child: ListView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 30),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _C.white,
                  border: Border.all(color: _C.black, width: 4),
                  boxShadow: const [BoxShadow(color: _C.yellow, offset: Offset(6, 6))],
                ),
                child: Row(children: [
                  Container(
                    width: 58, height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _C.yellow,
                      border: Border.all(color: _C.black, width: 3),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded, color: _C.black, size: 30),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('SYAHIDGRAM',
                            style: TextStyle(
                                color: _C.black,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                                fontFamily: 'Orbitron')),
                        SizedBox(height: 4),
                        Text('Share your moment.',
                            style: TextStyle(color: _C.pink, fontSize: 12, fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 22),
              Row(children: [
                const Expanded(
                  child: Text('STORY TERBARU',
                      style: TextStyle(
                          color: _C.black,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Orbitron')),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: _C.green, border: Border.all(color: _C.black, width: 2)),
                  child: Text('${_groupStories().length} AKUN',
                      style: const TextStyle(color: _C.black, fontSize: 10, fontWeight: FontWeight.bold, fontFamily: 'Orbitron')),
                ),
              ]),
              const SizedBox(height: 12),
              _groupStories().isEmpty
                  ? Container(
                      padding: const EdgeInsets.all(40),
                      decoration: BoxDecoration(
                        color: _C.white,
                        border: Border.all(color: _C.black, width: 4),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.photo_library_outlined, color: Colors.black54, size: 56),
                          const SizedBox(height: 12),
                          const Text('Belum ada story', style: TextStyle(color: _C.black, fontWeight: FontWeight.bold, fontFamily: 'Orbitron')),
                          const SizedBox(height: 20),
                          GestureDetector(
                            onTap: _upload,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              decoration: BoxDecoration(color: _C.green, border: Border.all(color: _C.black, width: 3), boxShadow: const [BoxShadow(color: _C.black, offset: Offset(4, 4))]),
                              child: const Text('BUAT STORY', style: TextStyle(color: _C.black, fontWeight: FontWeight.bold, fontFamily: 'Orbitron')),
                            ),
                          ),
                        ],
                      ),
                    )
                  : GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.75,
                      ),
                      itemCount: _groupStories().length,
                      itemBuilder: (c, i) {
                        final group = _groupStories()[i];
                        final first = group.first;
                        final isMine = (first['username'] ?? '').toString() == widget.username;
                        return GestureDetector(
                          onTap: () => _open(i),
                          onLongPress: isMine ? () => _deleteStory(first) : null,
                          child: Container(
                            decoration: BoxDecoration(
                              color: _C.white,
                              border: Border.all(color: _C.black, width: 3),
                              boxShadow: const [BoxShadow(color: _C.pink, offset: Offset(4, 4))],
                            ),
                            child: Column(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    child: first['mediaType'] == 'image'
                                        ? Image.network(first['url'], fit: BoxFit.cover, width: double.infinity)
                                        : Container(
                                            color: _C.black,
                                            child: const Center(child: Icon(Icons.play_arrow_rounded, color: _C.white, size: 40)),
                                          ),
                                  ),
                                ),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                                  decoration: const BoxDecoration(
                                    border: Border(top: BorderSide(color: _C.black, width: 2)),
                                  ),
                                  child: Text(
                                    (first['username'] ?? 'User').toString(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: _C.black, fontSize: 10, fontWeight: FontWeight.bold, fontFamily: 'ShareTechMono'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ],
          ),
        ),
      );
}

// ═══════════════════════════════════════════════════════════════════════════
// STORY VIEWER
// ═══════════════════════════════════════════════════════════════════════════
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
            height: 4,
            margin: EdgeInsets.only(left: index == 0 ? 0 : 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.3),
              border: Border.all(color: _C.black, width: 1),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value,
              child: Container(color: _C.yellow),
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
          if (details.localPosition.dx < MediaQuery.of(context).size.width * .35) {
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
            const Center(child: CircularProgressIndicator(color: _C.yellow)),
          Positioned(
            top: 48,
            left: 16,
            right: 16,
            child: Column(children: [
              _progressBars(),
              const SizedBox(height: 12),
              Row(children: [
                CircleAvatar(
                  backgroundColor: _C.yellow,
                  child: Text(
                    (story['username'] ?? 'U').toString()[0].toUpperCase(),
                    style: const TextStyle(color: _C.black, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  (story['username'] ?? 'User').toString(),
                  style: const TextStyle(
                    color: _C.white,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'ShareTechMono',
                    shadows: [Shadow(color: _C.black, blurRadius: 4)],
                  ),
                ),
                const Spacer(),
                if (widget.isMine)
                  IconButton(
                    onPressed: widget.onViewers,
                    icon: const Icon(Icons.visibility_rounded, color: _C.yellow),
                  ),
                IconButton(
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.close, color: _C.white),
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
                  style: const TextStyle(color: _C.black, fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(
                    hintText: 'Komentar...',
                    hintStyle: TextStyle(color: Colors.black54, fontFamily: 'ShareTechMono'),
                    filled: true,
                    fillColor: _C.white,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: _C.black, width: 3),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _C.black, width: 3),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _C.green, width: 3),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => widget.onComment(story, widget.comment.text),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _C.blue,
                    border: Border.all(color: _C.black, width: 3),
                    boxShadow: const [BoxShadow(color: _C.black, offset: Offset(3, 3))],
                  ),
                  child: const Icon(Icons.send, color: _C.white),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}