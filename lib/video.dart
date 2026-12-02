// video.dart — UI Video Call Full Screen
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'chatpribadi.dart';

class VideoCallPage extends StatefulWidget {
  final CallSession session;
  final String peer;
  const VideoCallPage({
    super.key,
    required this.session,
    required this.peer,
  });
  @override
  State<VideoCallPage> createState() => _VideoCallPageState();
}

class _VideoCallPageState extends State<VideoCallPage> {
  static const bg = Color(0xFF030711);
  static const white = Color(0xFFEAF6FF);

  bool micMuted = false;
  bool speakerOn = true;
  bool switching = false;

  Timer? _durationTimer;
  Duration _duration = Duration.zero;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    Helper.setSpeakerphoneOn(true);

    // Timer durasi realtime
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _duration += const Duration(seconds: 1));
      }
    });
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    WakelockPlus.disable();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _switchCamera() async {
    if (switching) return;
    setState(() => switching = true);
    try {
      await widget.session.switchCamera();
    } finally {
      if (mounted) setState(() => switching = false);
    }
  }

  Future<void> _toggleMic() async {
    await widget.session.setMicrophoneEnabled(!micMuted);
    if (mounted) setState(() => micMuted = !micMuted);
  }

  Future<void> _toggleSpeaker() async {
    final next = !speakerOn;
    await Helper.setSpeakerphoneOn(next);
    if (mounted) setState(() => speakerOn = next);
  }

  Future<void> _hangup() async {
    await widget.session.end();
    if (mounted && Navigator.canPop(context)) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (!didPop) await _hangup();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // Remote Video Fullscreen
            Positioned.fill(
              child: Container(
                color: Colors.black,
                child: RTCVideoView(
                  widget.session.remoteRenderer,
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                ),
              ),
            ),

            // Top Bar (Timer & Peer Name)
            Positioned(
              top: 0, left: 0, right: 0,
              child: SafeArea(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.7),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _formatDuration(_duration),
                          style: const TextStyle(
                            color: white, fontSize: 14, fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        widget.peer,
                        style: const TextStyle(
                          color: white, fontSize: 16, fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Local Video (PiP)
            Positioned(
              top: 100, right: 20,
              child: GestureDetector(
                onTap: _switchCamera,
                child: Container(
                  width: 110, height: 160,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.5),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: RTCVideoView(
                      widget.session.localRenderer,
                      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                      mirror: true,
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Controls
            Positioned(
              left: 0, right: 0, bottom: 0,
              child: Container(
                padding: const EdgeInsets.only(top: 40, bottom: 30),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.8),
                    ],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _control(
                      micMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
                      _toggleMic,
                      active: !micMuted,
                    ),
                    _control(
                      speakerOn ? Icons.volume_up_rounded : Icons.volume_mute_rounded,
                      _toggleSpeaker,
                      active: speakerOn,
                    ),
                    _control(
                      Icons.flip_camera_android_rounded,
                      _switchCamera,
                    ),
                    GestureDetector(
                      onTap: _hangup,
                      child: Container(
                        width: 65, height: 65,
                        decoration: const BoxDecoration(
                          color: Colors.redAccent, shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.call_end_rounded, color: white, size: 32),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _control(IconData icon, VoidCallback onTap, {bool active = true}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56, height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? Colors.white.withOpacity(0.2) : Colors.white.withOpacity(0.1),
        ),
        child: Icon(icon, color: white, size: 26),
      ),
    );
  }
}