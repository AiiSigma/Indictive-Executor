import 'dart:async';
import 'package:flutter/material.dart';
import 'ai_chat_page.dart';

class FloatingAiAvatar extends StatefulWidget {
  final String sessionKey;
  final String username;

  const FloatingAiAvatar({
    super.key,
    required this.sessionKey,
    required this.username,
  });

  @override
  State<FloatingAiAvatar> createState() => _FloatingAiAvatarState();
}

class _FloatingAiAvatarState extends State<FloatingAiAvatar> {
  double _xPosition = 20.0;
  double _yPosition = 500.0;

  // State untuk Bubble Text
  bool _showBubble = true;
  Timer? _bubbleTimer;

  @override
  void initState() {
    super.initState();
    _startBubbleTimer();
  }

  void _startBubbleTimer() {
    _bubbleTimer?.cancel();
    // Teks bubble bertahan selama 15 detik
    _bubbleTimer = Timer(const Duration(seconds: 15), () {
      if (mounted) {
        setState(() {
          _showBubble = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _bubbleTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Positioned(
      left: _xPosition,
      top: _yPosition,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            _xPosition += details.delta.dx;
            _yPosition += details.delta.dy;
            
            if (_xPosition < 0) _xPosition = 0;
            if (_xPosition > size.width - 100) _xPosition = size.width - 100;
            if (_yPosition < 0) _yPosition = 0;
            if (_yPosition > size.height - 150) _yPosition = size.height - 150;
          });
        },
        onTap: () {
          setState(() {
            _showBubble = false;
          });
          
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AiChatPage(
                sessionKey: widget.sessionKey,
                username: widget.username,
              ),
            ),
          );
        },
        child: SizedBox(
          width: 140, 
          height: 160,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // 1. Gambar Karakter Utama (Hanya Luffy Saja)
              Positioned(
                bottom: 0,
                child: Image.asset(
                  'assets/images/luffy.png',
                  width: 100,
                  height: 120,
                  fit: BoxFit.contain,
                ),
              ),
              
              // 2. Bubble Text Mengambang
              if (_showBubble)
                Positioned(
                  top: 0,
                  child: AnimatedOpacity(
                    opacity: _showBubble ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 300),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: Colors.black, width: 3),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: const [
                          BoxShadow(color: Colors.black, offset: Offset(2, 2)),
                        ],
                      ),
                      child: const Text(
                        'Tanyakan sesuatu di sini!',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'ShareTechMono',
                        ),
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
}