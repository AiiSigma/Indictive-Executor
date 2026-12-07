import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AiChatPage extends StatefulWidget {
  final String sessionKey;
  final String username;

  const AiChatPage({
    super.key,
    required this.sessionKey,
    required this.username,
  });

  @override
  State<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends State<AiChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  bool _isLoading = false;

  final String _apiUrl = 'https://sylvatica.my.id/api/ai/qwen3';
  final String _apiKey = 'sylva-bbc32f4118efe3a118d1b5c38fd6bc20';

  // ═══ SYSTEM PROMPT: Aturan Dasar AI ═══
  final String _systemPrompt = 
      "Kamu adalah Syahid AI, asisten virtual gaul rancangan Axley Code.id. "
      "Kamu bisa bermain game tebak-tebakan, curhat, atau ngobrol santai. "
      "Gunakan bahasa Indonesia yang santai dan asik (gue-lu). "
      "PENTING: Ingat selalu konteks percakapan sebelumnya! Jika user mengajak main tebak-tebakan, kamu harus ingat apa yang sudah kamu tanyakan atau jawab sebelumnya.";

  @override
  void initState() {
    super.initState();
    _messages.add({
      'role': 'ai',
      'text': 'Yo! 👋 Gua Syahid AI. Mau ngobrol santai atau main tebak-tebakan nih? Yuk mulai aja!',
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add({'role': 'user', 'text': text});
      _isLoading = true;
    });
    _messageController.clear();
    _scrollToBottom();

    try {
      // ═══ KUNCI UTAMA: MEMBANGUN MEMORI CHAT ═══
      // Kita gabungkan System Prompt + SEMUA riwayat chat (User & AI) + Pesan baru
      String conversationHistory = "$_systemPrompt\n\n[RIWAYAT PERCAKAPAN SEBELUMNYA]:\n";
      
      // Looping semua pesan yang ada di layar, kecuali pesan yang baru diketik (karena akan ditambahkan di akhir)
      for (int i = 0; i < _messages.length - 1; i++) {
        final msg = _messages[i];
        final role = msg['role'] == 'user' ? 'User' : 'Syahid AI';
        conversationHistory += "$role: ${msg['text']}\n";
      }
      
      // Tambahkan pesan yang baru saja diketik user di paling bawah
      conversationHistory += "User: $text\nSyahid AI:";

      // Kirim seluruh riwayat ke API
      final uri = Uri.parse('$_apiUrl?q=${Uri.encodeComponent(conversationHistory)}&apikey=$_apiKey');
      final response = await http.get(uri).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == true && data['result'] != null) {
          setState(() {
            _messages.add({'role': 'ai', 'text': data['result']});
          });
        } else {
          setState(() {
            _messages.add({'role': 'ai', 'text': 'Waduh, AI-nya pusing mikirnya. Coba lagi ya bro ⚠️'});
          });
        }
      } else {
        setState(() {
          _messages.add({'role': 'ai', 'text': '⚠️ Error server (${response.statusCode}).'});
        });
      }
    } catch (e) {
      setState(() {
        _messages.add({'role': 'ai', 'text': '⚠️ Koneksi Error: $e'});
      });
    } finally {
      setState(() => _isLoading = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color bg = Color(0xFFF4F4F0);
    const Color black = Color(0xFF000000);
    const Color white = Color(0xFFFFFFFF);
    const Color yellow = Color(0xFFFFD600);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: yellow,
        elevation: 0,
        shape: const Border(bottom: BorderSide(color: black, width: 4)),
        title: const Text(
          'SYAHID AI',
          style: TextStyle(
            color: black,
            fontFamily: 'Orbitron',
            fontWeight: FontWeight.w900,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg['role'] == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    decoration: BoxDecoration(
                      color: isUser ? yellow : white,
                      border: Border.all(color: black, width: 3),
                      boxShadow: const [
                        BoxShadow(color: black, offset: Offset(4, 4)),
                      ],
                    ),
                    child: Text(
                      msg['text'],
                      style: const TextStyle(
                        color: black,
                        fontFamily: 'ShareTechMono',
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Text(
                'Syahid AI lagi mikir...',
                style: TextStyle(
                  fontFamily: 'ShareTechMono',
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: white,
              border: Border(top: BorderSide(color: black, width: 4)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    style: const TextStyle(
                      fontFamily: 'ShareTechMono',
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Ketik pesan...',
                      hintStyle: const TextStyle(fontFamily: 'ShareTechMono'),
                      filled: true,
                      fillColor: bg,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: const BorderSide(color: black, width: 3),
                      ),
                      enabledBorder: const OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: black, width: 3),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: black, width: 3),
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: _isLoading ? null : _sendMessage,
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: _isLoading ? Colors.grey : yellow,
                      border: Border.all(color: black, width: 3),
                      boxShadow: const [
                        BoxShadow(color: black, offset: Offset(3, 3)),
                      ],
                    ),
                    child: const Icon(Icons.send, color: black),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}