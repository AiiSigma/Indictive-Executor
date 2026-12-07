// chatpribadi.dart — NEO-BRUTALISM COLORFUL (FULL)
// ✅ Semua fungsi socket, WebRTC, upload, recording, timer UTUH 100%
// ✅ Fix: null-guard video controller & _chewie, Colors.black54
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:photo_view/photo_view.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'urlpanel/constants.dart';
import 'video.dart';
import 'notification_service.dart';

// ─── NEO-BRUTALISM PALETTE ───
const Color _bg = Color(0xFFF4F4F0);
const Color _panel = Color(0xFFFFFFFF);
const Color _card = Color(0xFFFFFFFF);
const Color _black = Color(0xFF000000);
const Color _white = Color(0xFFFFFFFF);
const Color _yellow = Color(0xFFFFD600);
const Color _green = Color(0xFF00E676);
const Color _pink = Color(0xFFFF4081);
const Color _blue = Color(0xFF2979FF);
const Color _purple = Color(0xFF7C4DFF);
const Color _red = Color(0xFFFF1744);
const Color _cyan = Color(0xFF00E5FF);

class ChatPribadiPage extends StatefulWidget {
  final String username, role, sessionKey, peer;
  const ChatPribadiPage({
    super.key,
    required this.username,
    required this.role,
    required this.sessionKey,
    required this.peer,
  });
  @override
  State<ChatPribadiPage> createState() => _ChatPribadiPageState();
}

class _ChatPribadiPageState extends State<ChatPribadiPage>
    with WidgetsBindingObserver {
  final input = TextEditingController();
  final scroll = ScrollController();
  WebSocketChannel? ws;
  StreamSubscription? sub;
  final List<Map<String, dynamic>> messages = [];
  bool ready = false, notificationAsked = false, peerTyping = false;
  Timer? _typingTimer;
  bool _typingSent = false;
  static const _notificationPermissionKey =
      'xeno_notification_permission_prompted_v1';
  String? lastOnline;
  Map<String, dynamic>? replyTo, pendingInvite, pendingOffer;
  CallSession? call;
  bool _incomingOpen = false;
  int _unreadCount = 0;

  final _imagePicker = ImagePicker();
  final _recorder = AudioRecorder();
  final _audioPlayer = AudioPlayer();
  bool _isRecording = false;
  int _recordSec = 0;
  Timer? _recordTimer;
  bool _uploading = false;
  String? _playingId;
  Map<String, dynamic>? _pinnedMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initNotif();
    _askNotifications();
    _connect();
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingId = null);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ws?.sink.add(jsonEncode({'type': 'markRead', 'with': widget.peer}));
    });
  }

  Future<void> _initNotif() async {
    try {
      await NotificationService().init();
      await NotificationService().requestPermission();
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    sub?.cancel();
    ws?.sink.close();
    input.dispose();
    scroll.dispose();
    _typingTimer?.cancel();
    _recordTimer?.cancel();
    _recorder.dispose();
    _audioPlayer.dispose();
    call?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!notificationAsked) _askNotifications();
      if (_unreadCount > 0) {
        setState(() => _unreadCount = 0);
        NotificationService().cancelGeneral(100);
        ws?.sink.add(jsonEncode({'type': 'markRead', 'with': widget.peer}));
      }
    }
  }

  Future<void> _askNotifications() async {
    if (notificationAsked || !mounted) return;
    notificationAsked = true;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_notificationPermissionKey) == true) return;
    final enable = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        backgroundColor: _white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: const BorderSide(color: _black, width: 4),
        ),
        title: const Text('Aktifkan Notifikasi',
            style: TextStyle(
                color: _black,
                fontWeight: FontWeight.w900,
                fontFamily: 'Orbitron')),
        content: const Text(
            'Nyalakan notifikasi supaya pesan baru tetap muncul di HP kamu.',
            style: TextStyle(
                color: Colors.black54,
                height: 1.45,
                fontFamily: 'ShareTechMono')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Nanti',
                  style: TextStyle(
                      color: Colors.black54,
                      fontFamily: 'ShareTechMono',
                      fontWeight: FontWeight.bold))),
          GestureDetector(
            onTap: () => Navigator.pop(c, true),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: _yellow,
                border: Border.all(color: _black, width: 2),
              ),
              child: const Text('NYALAKAN',
                  style: TextStyle(
                      color: _black,
                      fontFamily: 'Orbitron',
                      fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
    await prefs.setBool(_notificationPermissionKey, true);
    if (enable == true) await Permission.notification.request();
  }

  void _connect() {
    try {
      ws = WebSocketChannel.connect(Uri.parse(kChatWsUrl));
      sub = ws!.stream.listen(
        _socket,
        onDone: () {
          if (mounted) setState(() => ready = false);
        },
        onError: (_) {
          if (mounted) setState(() => ready = false);
        },
      );
      ws!.sink.add(jsonEncode({'type': 'auth', 'key': widget.sessionKey}));
    } catch (_) {}
  }

  void _socket(dynamic raw) {
    try {
      final d = Map<String, dynamic>.from(jsonDecode(raw.toString()) as Map);
      switch (d['type']) {
        case 'authReady':
          if (mounted) setState(() => ready = true);
          _requestMessages();
          break;
        case 'messages':
          if (d['with'] == widget.peer && mounted) {
            setState(() {
              messages.clear();
              messages.addAll(List<Map<String, dynamic>>.from(
                  (d['messages'] ?? []).map(
                      (e) => Map<String, dynamic>.from(e))));
              lastOnline = d['lastOnline']?.toString();
            });
            _scrollBottom();
          }
          break;
        case 'chat':
          final m = Map<String, dynamic>.from(d['message'] ?? {});
          if (m['from'] == widget.peer || m['to'] == widget.peer) {
            if (mounted) setState(() => messages.add(m));
            if (m['from'] == widget.peer) {
              if (WidgetsBinding.instance.lifecycleState ==
                  AppLifecycleState.resumed) {
                ws?.sink.add(
                    jsonEncode({'type': 'markRead', 'with': widget.peer}));
                NotificationService().cancelGeneral(100);
              } else {
                if (mounted) setState(() => _unreadCount++);
                _showNotification(m);
              }
            }
            _scrollBottom();
          }
          break;
        case 'messageDeleted':
          if (mounted) {
            setState(() =>
                messages.removeWhere((msg) => msg['id'] == d['id']));
          }
          break;
        case 'messagesSeen':
          if (d['by'] == widget.peer && mounted) {
            setState(() {
              for (final m in messages) {
                if (m['from'] == widget.username) {
                  m['seen'] = true;
                  m['seenAt'] = d['seenAt'];
                }
              }
            });
          }
          break;
        case 'typing':
          if (d['from'] == widget.peer && mounted) {
            setState(() => peerTyping = d['typing'] == true);
          }
          break;
        case 'delivery':
          if (mounted) {
            setState(() {
              for (final m in messages) {
                if (m['id'] == d['messageId']) m['delivered'] = true;
              }
            });
          }
          break;
        case 'callInvite':
          if (d['from'] == widget.peer) {
            pendingInvite = d;
            _incoming(d);
          }
          break;
        case 'callOffer':
          if (d['from'] == widget.peer) pendingOffer = d;
          break;
        case 'callAccept':
        case 'callAnswer':
        case 'callIce':
          call?.signal(d);
          break;
        case 'callEnd':
          call?.signal(d);
          pendingInvite = null;
          pendingOffer = null;
          if (_incomingOpen && mounted) {
            Navigator.of(context, rootNavigator: true).pop();
          }
          break;
      }
    } catch (_) {}
  }

  void _requestMessages() => ws?.sink
      .add(jsonEncode({'type': 'getMessages', 'with': widget.peer}));

  void _scrollBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) {
        scroll.animateTo(scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic);
      }
    });
  }

  Future<void> _showNotification(Map<String, dynamic> m) async {
    try {
      final mediaType = (m['mediaType'] ?? 'text').toString();
      String body;
      if (mediaType == 'image') {
        body = '📷 Foto';
      } else if (mediaType == 'video') {
        body = '🎥 Video';
      } else if (mediaType == 'voice') {
        body = '🎤 Voice Note';
      } else {
        body = (m['message'] ?? 'Pesan baru').toString();
      }
      await NotificationService().showGeneral(
          id: 100,
          title: '${widget.peer} • SYAHIDGRAM',
          body: body);
    } catch (_) {}
  }

  void _sendTyping(bool value) {
    if (!ready || ws == null || _typingSent == value) return;
    _typingSent = value;
    ws?.sink
        .add(jsonEncode({'type': 'typing', 'to': widget.peer, 'typing': value}));
  }

  void _onInputChanged(String value) {
    final active = value.trim().isNotEmpty;
    _typingTimer?.cancel();
    _sendTyping(active);
    if (active) {
      _typingTimer =
          Timer(const Duration(seconds: 2), () => _sendTyping(false));
    }
  }

  void _send() {
    final text = input.text.trim();
    if (text.isEmpty || !ready) return;
    final payload = <String, dynamic>{
      'type': 'chat',
      'to': widget.peer,
      'message': text
    };
    if (replyTo != null) payload['replyTo'] = replyTo;
    ws?.sink.add(jsonEncode(payload));
    input.clear();
    _typingTimer?.cancel();
    _sendTyping(false);
    if (mounted) setState(() => replyTo = null);
  }

  String _lastOnlineText() {
    if (lastOnline == null || lastOnline!.isEmpty) {
      return ready ? 'online' : 'tidak diketahui';
    }
    try {
      final d = DateTime.parse(lastOnline!).toLocal();
      return 'terakhir online ${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')} • ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return 'terakhir online tidak diketahui';
    }
  }

  Future<String?> _uploadMedia(File file, String type) async {
    try {
      final uri = Uri.parse('$kServerBaseUrl/chat/upload');
      final request = http.MultipartRequest('POST', uri);
      request.fields['key'] = widget.sessionKey;
      request.fields['type'] = type;
      final ext = file.path.split('.').last.toLowerCase();
      String mime = 'application/octet-stream';
      if (type == 'image') {
        mime = ext == 'png'
            ? 'image/png'
            : ext == 'gif'
                ? 'image/gif'
                : 'image/jpeg';
      } else if (type == 'video') {
        mime = 'video/mp4';
      } else if (type == 'voice') {
        mime = 'audio/m4a';
      }
      request.files.add(await http.MultipartFile.fromPath('file', file.path,
          contentType: MediaType.parse(mime)));
      final streamed =
          await request.send().timeout(const Duration(seconds: 90));
      final res = await http.Response.fromStream(streamed);
      final data = jsonDecode(res.body);
      if (data['valid'] == true && data['url'] != null) {
        return '$kServerBaseUrl${data['url']}';
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickImage() async {
    try {
      final img = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 75,
          maxWidth: 1600);
      if (img == null) return;
      await _sendMediaFile(File(img.path), 'image');
    } catch (e) {
      _snack('Gagal ambil gambar: $e');
    }
  }

  Future<void> _pickVideo() async {
    try {
      final vid =
          await _imagePicker.pickVideo(source: ImageSource.gallery);
      if (vid == null) return;
      await _sendMediaFile(File(vid.path), 'video');
    } catch (e) {
      _snack('Gagal ambil video: $e');
    }
  }

  Future<void> _sendMediaFile(File file, String type) async {
    if (!ready || ws == null) {
      _snack('Koneksi belum siap');
      return;
    }
    if (_uploading) return;
    setState(() => _uploading = true);
    final url = await _uploadMedia(file, type);
    if (!mounted) return;
    setState(() => _uploading = false);
    if (url == null) {
      _snack('Upload gagal, coba lagi');
      return;
    }
    final payload = <String, dynamic>{
      'type': 'chat',
      'to': widget.peer,
      'message': '',
      'mediaUrl': url,
      'mediaType': type
    };
    if (replyTo != null) payload['replyTo'] = replyTo;
    ws?.sink.add(jsonEncode(payload));
    if (mounted) setState(() => replyTo = null);
  }

  Future<void> _startRecord() async {
    try {
      final perm = await Permission.microphone.request();
      if (!perm.isGranted) {
        _snack('Izin mikrofon ditolak');
        return;
      }
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(
          const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
      setState(() {
        _isRecording = true;
        _recordSec = 0;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordSec++);
      });
    } catch (e) {
      _snack('Gagal mulai rekam: $e');
    }
  }

  Future<void> _stopAndSendRecord() async {
    try {
      final path = await _recorder.stop();
      _recordTimer?.cancel();
      setState(() {
        _isRecording = false;
        _recordSec = 0;
      });
      if (path == null) return;
      final file = File(path);
      if (!await file.exists()) return;
      await _sendMediaFile(file, 'voice');
    } catch (e) {
      _snack('Error: $e');
    }
  }

  Future<void> _cancelRecord() async {
    try {
      await _recorder.stop();
      _recordTimer?.cancel();
      setState(() {
        _isRecording = false;
        _recordSec = 0;
      });
    } catch (_) {}
  }

  Future<void> _playVoice(Map<String, dynamic> m) async {
    final url = m['mediaUrl']?.toString();
    if (url == null || url.isEmpty) return;
    try {
      if (_playingId == m['id']) {
        await _audioPlayer.stop();
        setState(() => _playingId = null);
        return;
      }
      await _audioPlayer.stop();
      setState(() => _playingId = m['id']?.toString());
      await _audioPlayer.play(UrlSource(url));
    } catch (e) {
      _snack('Gagal play: $e');
      setState(() => _playingId = null);
    }
  }

  void _openImageFullscreen(String url) {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => _ImageFullscreenPage(imageUrl: url)));
  }

  void _openVideoPlayer(String url) {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => _VideoFullscreenPage(videoUrl: url)));
  }

  Future<void> _call({required bool video}) async {
    if (!ready || ws == null) {
      _snack('Koneksi belum siap');
      return;
    }
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) {
      _snack('Izin mikrofon diperlukan');
      return;
    }
    if (video && !(await Permission.camera.request()).isGranted) {
      _snack('Izin kamera diperlukan');
      return;
    }

    late CallSession session;
    session = CallSession(
      initiator: true,
      me: widget.username,
      peer: widget.peer,
      ws: ws!,
      video: video,
      onEnd: () {
        if (!mounted) return;
        if (video) Navigator.of(context).maybePop();
        setState(() => call = null);
      },
      onAccepted: () {
        if (mounted) setState(() {});
      },
    );
    setState(() => call = session);

    if (video) {
      Navigator.push(context,
              MaterialPageRoute(
                  builder: (_) =>
                      VideoCallPage(session: session, peer: widget.peer)))
          .then((_) {
        if (mounted) setState(() => call = null);
        session.end();
      });
    } else {
      _showVoiceCall(session);
    }

    try {
      await session.start();
    } catch (e) {
      _snack('Gagal memulai panggilan');
      if (mounted && Navigator.canPop(context)) Navigator.pop(context);
      await session.end();
    }
  }

  void _showVoiceCall(CallSession session) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _VoiceCallDialog(
        peer: widget.peer,
        onClose: () {
          session.end();
          if (Navigator.canPop(ctx)) Navigator.pop(ctx);
        },
      ),
    );
  }

  Future<Map<String, dynamic>?> _waitForOffer() async {
    for (var i = 0; i < 60; i++) {
      if (pendingOffer != null) return pendingOffer;
      await Future.delayed(const Duration(milliseconds: 100));
    }
    return null;
  }

  void _incoming(Map<String, dynamic> invite) {
    if (_incomingOpen || !mounted) return;
    _incomingOpen = true;
    final isVideo = invite['video'] == true;
    NotificationService()
        .showIncomingCall(
            fromUser: widget.peer,
            callType: isVideo ? 'video' : 'audio',
            callId: invite['callId']?.toString() ?? '')
        .catchError((_) {});
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: _white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: const BorderSide(color: _black, width: 4),
        ),
        title: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _yellow,
              border: Border.all(color: _black, width: 3),
            ),
            child:
                const Icon(Icons.phone_in_talk_rounded, color: _black),
          ),
          const SizedBox(width: 10),
          Expanded(
              child: Text(widget.peer,
                  style: const TextStyle(
                      color: _black,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Orbitron'))),
        ]),
        content: Text(
            isVideo ? 'Panggilan video masuk.' : 'Panggilan suara masuk.',
            style: const TextStyle(
                color: Colors.black54,
                fontFamily: 'ShareTechMono',
                fontWeight: FontWeight.bold)),
        actions: [
          GestureDetector(
            onTap: () => _rejectIncoming(ctx),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                  color: _red,
                  border: Border.all(color: _black, width: 2)),
              child: const Text('TOLAK',
                  style: TextStyle(
                      color: _white,
                      fontFamily: 'Orbitron',
                      fontWeight: FontWeight.bold)),
            ),
          ),
          GestureDetector(
            onTap: () async {
              await _acceptIncoming(ctx, invite);
            },
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                  color: _green,
                  border: Border.all(color: _black, width: 2)),
              child: const Text('ANGKAT',
                  style: TextStyle(
                      color: _black,
                      fontFamily: 'Orbitron',
                      fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    ).then((_) => _incomingOpen = false);
  }

  void _rejectIncoming(BuildContext ctx) {
    ws?.sink.add(jsonEncode({'type': 'callEnd', 'to': widget.peer}));
    pendingInvite = null;
    pendingOffer = null;
    _incomingOpen = false;
    NotificationService().cancelIncomingCall().catchError((_) {});
    if (Navigator.canPop(ctx)) Navigator.pop(ctx);
  }

  Future<void> _acceptIncoming(
      BuildContext ctx, Map<String, dynamic> invite) async {
    final offer = await _waitForOffer();
    if (offer == null) {
      _snack('Panggilan sudah tidak tersedia');
      if (Navigator.canPop(ctx)) Navigator.pop(ctx);
      return;
    }
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) return;
    if (invite['video'] == true &&
        !(await Permission.camera.request()).isGranted) {
      return;
    }
    if (Navigator.canPop(ctx)) Navigator.pop(ctx);
    _incomingOpen = false;
    NotificationService().cancelIncomingCall().catchError((_) {});
    final merged = <String, dynamic>{...invite, ...offer};
    late CallSession session;
    session = CallSession(
      initiator: false,
      me: widget.username,
      peer: widget.peer,
      ws: ws!,
      video: invite['video'] == true,
      onEnd: () {
        if (mounted) setState(() => call = null);
      },
    );
    setState(() => call = session);
    pendingInvite = null;
    pendingOffer = null;
    try {
      await session.accept(merged);
      if (!mounted) return;
      if (invite['video'] == true) {
        await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) =>
                    VideoCallPage(session: session, peer: widget.peer)));
        if (mounted) setState(() => call = null);
      } else {
        _showVoiceCall(session);
      }
    } catch (_) {
      await session.end();
      if (mounted) _snack('Gagal menerima panggilan');
    }
  }

  void _snack(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(text,
            style: const TextStyle(
                fontFamily: 'ShareTechMono',
                fontWeight: FontWeight.bold,
                color: _black)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _yellow,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: _black, width: 3),
        ),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _white,
        elevation: 0,
        titleSpacing: 0,
        shape: const Border(bottom: BorderSide(color: _black, width: 4)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _yellow,
              shape: BoxShape.circle,
              border: Border.all(color: _black, width: 3),
            ),
            child: Center(
              child: Text(
                widget.peer.isEmpty ? '?' : widget.peer[0].toUpperCase(),
                style: const TextStyle(
                    color: _black,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Orbitron'),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(widget.peer,
                    style: const TextStyle(
                        color: _black,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Orbitron')),
                Text(
                    peerTyping ? 'sedang mengetik...' : _lastOnlineText(),
                    style: TextStyle(
                      color: peerTyping ? _green : Colors.black54,
                      fontSize: 10,
                      fontFamily: 'ShareTechMono',
                      fontWeight: FontWeight.bold,
                    )),
              ])),
        ]),
        actions: [
          IconButton(
              onPressed: ready ? () => _call(video: false) : null,
              icon: const Icon(Icons.call_rounded, color: _green)),
          IconButton(
              onPressed: ready ? () => _call(video: true) : null,
              icon: const Icon(Icons.videocam_rounded, color: _pink)),
        ],
      ),
      body: Column(children: [
        if (_pinnedMessage != null) _pinnedBar(),
        Expanded(
            child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification is ScrollEndNotification && _unreadCount > 0) {
              setState(() => _unreadCount = 0);
              NotificationService().cancelGeneral(100);
              ws?.sink
                  .add(jsonEncode({'type': 'markRead', 'with': widget.peer}));
            }
            return true;
          },
          child: messages.isEmpty
              ? _empty()
              : ListView.builder(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
                  itemCount: messages.length,
                  itemBuilder: (_, i) => _bubble(
                      messages[i], messages[i]['from'] == widget.username),
                ),
        )),
        if (replyTo != null) _replyBar(),
        SafeArea(
            top: false, child: _isRecording ? _recordingBar() : _inputBar()),
      ]),
    );
  }

  Widget _pinnedBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _white,
        border: Border.all(color: _yellow, width: 3),
        boxShadow: const [BoxShadow(color: _black, offset: Offset(3, 3))],
      ),
      child: Row(children: [
        const Icon(Icons.push_pin_rounded, color: _black, size: 16),
        const SizedBox(width: 8),
        Expanded(
            child: Text(_replyPreviewText(_pinnedMessage!),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: _black,
                    fontSize: 11,
                    fontFamily: 'ShareTechMono',
                    fontWeight: FontWeight.bold))),
        IconButton(
            onPressed: () => setState(() => _pinnedMessage = null),
            icon: const Icon(Icons.close_rounded, color: _black, size: 18)),
      ]),
    );
  }

  Widget _inputBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 10, 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        _attachBtn(
            icon: Icons.image_rounded,
            color: _pink,
            onTap: _uploading ? null : _pickImage),
        _attachBtn(
            icon: Icons.videocam_rounded,
            color: _purple,
            onTap: _uploading ? null : _pickVideo),
        _attachBtn(
            icon: Icons.mic_rounded,
            color: _green,
            onTap: _uploading ? null : _startRecord),
        const SizedBox(width: 4),
        Expanded(
            child: Container(
          decoration: BoxDecoration(
            color: _white,
            border: Border.all(color: _black, width: 3),
          ),
          child: TextField(
            controller: input,
            onChanged: _onInputChanged,
            onSubmitted: (_) => _send(),
            minLines: 1,
            maxLines: 4,
            style: const TextStyle(
                color: _black,
                fontFamily: 'ShareTechMono',
                fontWeight: FontWeight.bold),
            decoration: const InputDecoration(
              hintText: 'Tulis pesan...',
              hintStyle:
                  TextStyle(color: Colors.black54, fontFamily: 'ShareTechMono'),
              border: InputBorder.none,
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        )),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: _uploading ? null : _send,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _blue,
              border: Border.all(color: _black, width: 3),
              boxShadow: const [BoxShadow(color: _black, offset: Offset(3, 3))],
            ),
            child: _uploading
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: _white))
                : const Icon(Icons.send_rounded, color: _white, size: 21),
          ),
        ),
      ]),
    );
  }

  Widget _attachBtn(
      {required IconData icon, required Color color, VoidCallback? onTap}) {
    return GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _white,
            border: Border.all(color: _black, width: 3),
          ),
          child: Icon(icon, color: color, size: 20),
        ));
  }

  Widget _recordingBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
      child: Row(children: [
        GestureDetector(
            onTap: _cancelRecord,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: _white,
                  border: Border.all(color: _black, width: 3)),
              child: const Icon(Icons.close_rounded, color: _black, size: 20),
            )),
        const SizedBox(width: 10),
        Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
                color: _red,
                shape: BoxShape.circle,
                border: Border.all(color: _black, width: 2))),
        const SizedBox(width: 8),
        Expanded(
            child: Text('Merekam... ${_recordSec}s',
                style: const TextStyle(
                    color: _black,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'ShareTechMono'))),
        GestureDetector(
            onTap: _stopAndSendRecord,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: _blue,
                  border: Border.all(color: _black, width: 3)),
              child: const Icon(Icons.send_rounded, color: _white, size: 20),
            )),
      ]),
    );
  }

  Widget _replyBar() => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: _white,
          border: Border.all(color: _green, width: 3),
        ),
        child: Row(children: [
          Expanded(
              child: Text(_replyPreviewText(replyTo!),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: _black,
                      fontSize: 11,
                      fontFamily: 'ShareTechMono',
                      fontWeight: FontWeight.bold))),
          IconButton(
              onPressed: () => setState(() => replyTo = null),
              icon: const Icon(Icons.close_rounded, color: _black, size: 18)),
        ]),
      );

  String _replyPreviewText(Map<String, dynamic> m) {
    final t = (m['mediaType'] ?? 'text').toString();
    if (t == 'image') return '📷 Foto';
    if (t == 'video') return '🎥 Video';
    if (t == 'voice') return '🎤 Voice Note';
    return (m['message'] ?? 'Pesan').toString();
  }

  Widget _empty() => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _yellow,
            border: Border.all(color: _black, width: 4),
          ),
          child: const Icon(Icons.forum_rounded, color: _black, size: 36),
        ),
        const SizedBox(height: 16),
        Text('Mulai chat dengan ${widget.peer}',
            style: const TextStyle(
                color: _black,
                fontWeight: FontWeight.w800,
                fontFamily: 'Orbitron')),
        const SizedBox(height: 6),
        const Text('Pesan kamu akan tampil di sini.',
            style: TextStyle(
                color: Colors.black54,
                fontSize: 11,
                fontFamily: 'ShareTechMono',
                fontWeight: FontWeight.bold)),
      ]));

  Widget _bubble(Map<String, dynamic> m, bool mine) {
    final quoted =
        m['replyTo'] is Map ? Map<String, dynamic>.from(m['replyTo']) : null;
    return GestureDetector(
      onLongPress: () => _showMessageOptions(m),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 11),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          constraints:
              BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .84),
          decoration: BoxDecoration(
            color: mine ? _yellow : _white,
            border: Border.all(color: _black, width: 3),
            boxShadow: const [BoxShadow(color: _black, offset: Offset(3, 3))],
          ),
          child: Column(
              crossAxisAlignment:
                  mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (quoted != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 7),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _white,
                      border: Border.all(color: _black, width: 2),
                    ),
                    child: Text(_replyPreviewText(quoted),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 10,
                            fontFamily: 'ShareTechMono')),
                  ),
                _renderMediaContent(m),
                const SizedBox(height: 3),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(_time(m['time']),
                      style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 9,
                          fontFamily: 'ShareTechMono',
                          fontWeight: FontWeight.bold)),
                  if (mine) ...[
                    const SizedBox(width: 4),
                    Icon(
                        m['seen'] == true
                            ? Icons.done_all_rounded
                            : Icons.done_rounded,
                        size: 13,
                        color:
                            m['seen'] == true ? _green : Colors.black54),
                  ],
                ]),
              ]),
        ),
      ),
    );
  }

  void _showMessageOptions(Map<String, dynamic> m) {
    final mine = m['from'] == widget.username;
    showModalBottomSheet(
      context: context,
      backgroundColor: _white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: _black, width: 4),
      ),
      builder: (_) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.delete_outline, color: _black),
          title: const Text('Hapus untuk saya',
              style: TextStyle(
                  color: _black,
                  fontFamily: 'ShareTechMono',
                  fontWeight: FontWeight.bold)),
          onTap: () async {
            Navigator.pop(context);
            await _deleteMessage(m['id'], 'me');
          },
        ),
        if (mine)
          ListTile(
            leading: const Icon(Icons.delete_forever, color: _red),
            title: const Text('Hapus untuk semua',
                style: TextStyle(
                    color: _red,
                    fontFamily: 'ShareTechMono',
                    fontWeight: FontWeight.bold)),
            onTap: () async {
              Navigator.pop(context);
              await _deleteMessage(m['id'], 'everyone');
            },
          ),
        ListTile(
          leading: const Icon(Icons.push_pin_outlined, color: _black),
          title: const Text('Sematkan',
              style: TextStyle(
                  color: _black,
                  fontFamily: 'ShareTechMono',
                  fontWeight: FontWeight.bold)),
          onTap: () {
            Navigator.pop(context);
            setState(() => _pinnedMessage = m);
            _snack('Pesan disematkan');
          },
        ),
      ])),
    );
  }

  Future<void> _deleteMessage(String id, String mode) async {
    try {
      ws?.sink
          .add(jsonEncode({'type': 'deleteMessage', 'id': id, 'mode': mode}));
      setState(() {
        if (mode == 'me') {
          messages.removeWhere((msg) => msg['id'] == id);
        } else {
          for (var msg in messages) {
            if (msg['id'] == id) {
              msg['message'] = 'Pesan ini telah dihapus';
              msg['mediaUrl'] = null;
            }
          }
        }
      });
    } catch (e) {
      debugPrint('Error delete: $e');
    }
  }

  Widget _renderMediaContent(Map<String, dynamic> m) {
    final mediaType = (m['mediaType'] ?? 'text').toString();
    final mediaUrl = m['mediaUrl']?.toString() ?? '';
    final text = (m['message'] ?? '').toString();
    if (mediaType == 'image' && mediaUrl.isNotEmpty) {
      return Container(
        decoration: BoxDecoration(border: Border.all(color: _black, width: 3)),
        child: GestureDetector(
          onTap: () => _openImageFullscreen(mediaUrl),
          child: CachedNetworkImage(
            imageUrl: mediaUrl,
            width: 220,
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(
                width: 220,
                height: 150,
                color: _white,
                child: const Center(
                    child: CircularProgressIndicator(
                        color: _black, strokeWidth: 2))),
            errorWidget: (_, __, ___) => Container(
                width: 220,
                height: 150,
                color: _white,
                child: const Center(
                    child: Icon(Icons.broken_image_rounded,
                        color: Colors.black54, size: 30))),
          ),
        ),
      );
    }
    if (mediaType == 'video' && mediaUrl.isNotEmpty) {
      return GestureDetector(
        onTap: () => _openVideoPlayer(mediaUrl),
        child: Container(
          width: 220,
          height: 150,
          decoration: BoxDecoration(
              color: _black, border: Border.all(color: _black, width: 3)),
          child: const Center(
              child:
                  Icon(Icons.play_circle_filled_rounded, color: _pink, size: 52)),
        ),
      );
    }
    if (mediaType == 'voice' && mediaUrl.isNotEmpty) {
      final playing = _playingId == m['id']?.toString();
      return GestureDetector(
        onTap: () => _playVoice(m),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: _white,
            border: Border.all(color: _black, width: 3),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(
                playing
                    ? Icons.pause_circle_filled_rounded
                    : Icons.play_circle_filled_rounded,
                color: _green,
                size: 26),
            const SizedBox(width: 8),
            Row(
                children: List.generate(12, (i) {
              final h = 4.0 + (i % 4) * 3.0;
              return Container(
                  width: 3,
                  height: h,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  color: playing ? _green : Colors.black54);
            })),
            const SizedBox(width: 8),
            const Text('Voice',
                style: TextStyle(
                    color: _black,
                    fontSize: 10,
                    fontFamily: 'ShareTechMono',
                    fontWeight: FontWeight.bold)),
          ]),
        ),
      );
    }
    return Text(text,
        style: const TextStyle(
            color: _black,
            fontSize: 13,
            height: 1.35,
            fontFamily: 'ShareTechMono',
            fontWeight: FontWeight.w500));
  }

  String _time(dynamic v) {
    try {
      final d = DateTime.parse(v.toString()).toLocal();
      return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }
}

class _ImageFullscreenPage extends StatelessWidget {
  final String imageUrl;
  const _ImageFullscreenPage({required this.imageUrl});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _black,
      appBar: AppBar(
        backgroundColor: _black,
        shape: const Border(bottom: BorderSide(color: _white, width: 3)),
        iconTheme: const IconThemeData(color: _white),
      ),
      body: PhotoView(
        imageProvider: CachedNetworkImageProvider(imageUrl),
        minScale: PhotoViewComputedScale.contained,
        maxScale: PhotoViewComputedScale.covered * 3,
        backgroundDecoration: const BoxDecoration(color: _black),
        loadingBuilder: (_, __) => const Center(
            child: CircularProgressIndicator(color: _yellow, strokeWidth: 3)),
      ),
    );
  }
}

class _VideoFullscreenPage extends StatefulWidget {
  final String videoUrl;
  const _VideoFullscreenPage({required this.videoUrl});
  @override
  State<_VideoFullscreenPage> createState() => _VideoFullscreenPageState();
}

class _VideoFullscreenPageState extends State<_VideoFullscreenPage> {
  VideoPlayerController? _videoCtrl;
  ChewieController? _chewie;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      _videoCtrl =
          VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
      await _videoCtrl!.initialize();
      if (_disposed) return;
      _chewie = ChewieController(
        videoPlayerController: _videoCtrl!,
        autoPlay: true,
        looping: false,
        allowFullScreen: true,
        aspectRatio: _videoCtrl!.value.aspectRatio,
      );
      if (mounted) setState(() {});
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    _chewie?.dispose();
    _videoCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _black,
      appBar: AppBar(
        backgroundColor: _black,
        shape: const Border(bottom: BorderSide(color: _white, width: 3)),
        iconTheme: const IconThemeData(color: _white),
      ),
      body: Center(
        child: _chewie != null && _videoCtrl != null
            ? AspectRatio(
                aspectRatio: _videoCtrl!.value.aspectRatio,
                child: Chewie(controller: _chewie!))
            : const CircularProgressIndicator(color: _yellow, strokeWidth: 3),
      ),
    );
  }
}

class _VoiceCallDialog extends StatelessWidget {
  final String peer;
  final VoidCallback onClose;
  const _VoiceCallDialog({required this.peer, required this.onClose});
  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: _white,
            border: Border.all(color: _black, width: 4),
            boxShadow: const [BoxShadow(color: _yellow, offset: Offset(8, 8))],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _yellow,
                border: Border.all(color: _black, width: 4),
              ),
              child: Center(
                child: Text(
                  peer.isEmpty ? '?' : peer[0].toUpperCase(),
                  style: const TextStyle(
                      color: _black,
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Orbitron'),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(peer,
                style: const TextStyle(
                    color: _black,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Orbitron')),
            const SizedBox(height: 6),
            const Text('Panggilan suara aktif',
                style: TextStyle(
                    color: Colors.black54,
                    fontFamily: 'ShareTechMono',
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: onClose,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _red,
                  shape: BoxShape.circle,
                  border: Border.all(color: _black, width: 3),
                ),
                child: const Icon(Icons.call_end_rounded,
                    color: _white, size: 32),
              ),
            ),
          ]),
        ),
      );
}

// ─── CallSession (TIDAK DIUBAH, LOGIKA WEBRTC MURNI) ───
class CallSession {
  final bool initiator;
  final String me, peer;
  final WebSocketChannel ws;
  final bool video;
  final VoidCallback onEnd;
  final VoidCallback? onAccepted;
  RTCPeerConnection? pc;
  MediaStream? local, remote;
  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();
  bool ended = false, accepted = false, _setupDone = false, _remoteDescriptionSet = false;
  Timer? timeout;
  final List<RTCIceCandidate> _pendingIce = [];
  MediaStreamTrack? _cameraTrack;
  MediaStreamTrack? _micTrack;

  CallSession({
    required this.initiator,
    required this.me,
    required this.peer,
    required this.ws,
    required this.video,
    required this.onEnd,
    this.onAccepted,
  });

  Future<void> start() async {
    await _setup();
    final offer = await pc!.createOffer(
        {'offerToReceiveAudio': 1, 'offerToReceiveVideo': video ? 1 : 0});
    await pc!.setLocalDescription(offer);
    ws.sink.add(jsonEncode(
        {'type': 'callInvite', 'to': peer, 'video': video}));
    ws.sink.add(jsonEncode({
      'type': 'callOffer',
      'to': peer,
      'sdp': offer.sdp,
      'sdpType': offer.type
    }));
    timeout =
        Timer(const Duration(minutes: 2), () {
      if (!accepted && !ended) end();
    });
  }

  Future<void> accept(Map<String, dynamic> data) async {
    await _setup();
    final sdp = data['sdp']?.toString();
    if (sdp == null || sdp.isEmpty) throw Exception('missing offer');
    await pc!.setRemoteDescription(
        RTCSessionDescription(sdp, data['sdpType']?.toString()));
    _remoteDescriptionSet = true;
    await _flushIce();
    final answer = await pc!.createAnswer(
        {'offerToReceiveAudio': 1, 'offerToReceiveVideo': video ? 1 : 0});
    await pc!.setLocalDescription(answer);
    ws.sink.add(jsonEncode({'type': 'callAccept', 'to': peer}));
    ws.sink.add(jsonEncode({
      'type': 'callAnswer',
      'to': peer,
      'sdp': answer.sdp,
      'sdpType': answer.type
    }));
    accepted = true;
  }

  Future<void> _setup() async {
    if (_setupDone) return;
    _setupDone = true;
    await localRenderer.initialize();
    await remoteRenderer.initialize();
    pc = await createPeerConnection(kIceServers);
    final constraints = <String, dynamic>{
      'audio': {
        'echoCancellation': true,
        'noiseSuppression': true,
        'autoGainControl': true
      },
      'video': video
          ? {
              'facingMode': 'environment',
              'width': {'ideal': 1280},
              'height': {'ideal': 720},
              'frameRate': {'ideal': 30, 'max': 30}
            }
          : false,
    };
    local = await navigator.mediaDevices.getUserMedia(constraints);
    for (final track in local!.getTracks()) {
      if (track.kind == 'video') _cameraTrack = track;
      if (track.kind == 'audio') _micTrack = track;
      await pc!.addTrack(track, local!);
    }
    localRenderer.srcObject = local;
    pc!.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        remote = event.streams.first;
        remoteRenderer.srcObject = remote;
      }
    };
    pc!.onIceCandidate = (candidate) {
      if (candidate.candidate != null) {
        ws.sink.add(jsonEncode({
          'type': 'callIce',
          'to': peer,
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex
        }));
      }
    };
    await Helper.setSpeakerphoneOn(true);
  }

  Future<void> _flushIce() async {
    if (pc == null || !_remoteDescriptionSet) return;
    for (final c in List<RTCIceCandidate>.from(_pendingIce)) {
      try {
        await pc!.addCandidate(c);
      } catch (_) {}
    }
    _pendingIce.clear();
  }

  Future<void> switchCamera() async {
    final track = _cameraTrack;
    if (!video || track == null) return;
    try {
      await Helper.switchCamera(track);
    } catch (_) {}
  }

  Future<bool> setMicrophoneEnabled(bool enabled) async {
    final track = _micTrack;
    if (track == null) return false;
    track.enabled = enabled;
    return track.enabled;
  }

  Future<void> signal(Map<String, dynamic> data) async {
    if (ended) return;
    try {
      if (data['type'] == 'callAccept' && initiator) {
        accepted = true;
        onAccepted?.call();
        return;
      }
      if (pc == null) return;
      switch (data['type']) {
        case 'callOffer':
          await pc!.setRemoteDescription(RTCSessionDescription(
              data['sdp']?.toString(), data['sdpType']?.toString()));
          _remoteDescriptionSet = true;
          await _flushIce();
          break;
        case 'callAnswer':
          await pc!.setRemoteDescription(RTCSessionDescription(
              data['sdp']?.toString(), data['sdpType']?.toString()));
          _remoteDescriptionSet = true;
          await _flushIce();
          accepted = true;
          break;
        case 'callIce':
          final candidate = RTCIceCandidate(
              data['candidate']?.toString(),
              data['sdpMid']?.toString(),
              data['sdpMLineIndex']);
          if (_remoteDescriptionSet) {
            await pc!.addCandidate(candidate);
          } else {
            _pendingIce.add(candidate);
          }
          break;
        case 'callEnd':
          await dispose();
          onEnd();
          break;
      }
    } catch (_) {}
  }

  Future<void> end() async {
    if (ended) return;
    try {
      ws.sink.add(jsonEncode({'type': 'callEnd', 'to': peer}));
    } catch (_) {}
    await dispose();
    onEnd();
  }

  Future<void> dispose() async {
    if (ended) return;
    ended = true;
    timeout?.cancel();
    for (final track in local?.getTracks() ?? <MediaStreamTrack>[]) {
      try {
        await track.stop();
      } catch (_) {}
    }
    try {
      await local?.dispose();
    } catch (_) {}
    try {
      await remote?.dispose();
    } catch (_) {}
    try {
      await pc?.close();
    } catch (_) {}
    try {
      await localRenderer.dispose();
    } catch (_) {}
    try {
      await remoteRenderer.dispose();
    } catch (_) {}
    _pendingIce.clear();
  }
}