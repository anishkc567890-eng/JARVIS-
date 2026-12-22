import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'config.dart';

void main() => runApp(const JarvisApp());

class ChatLine {
  final String role;
  final String content;
  ChatLine(this.role, this.content);
}

class JarvisApp extends StatelessWidget {
  const JarvisApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'JARVIS',
    theme: ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF050B14),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF32C5FF),
        secondary: Color(0xFF00E5FF),
      ),
    ),
    home: const JarvisHome(),
  );
}

class JarvisHome extends StatefulWidget {
  const JarvisHome({super.key});
  @override
  State<JarvisHome> createState() => _JarvisHomeState();
}

class _JarvisHomeState extends State<JarvisHome> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _tts = FlutterTts();
  final _speech = stt.SpeechToText();
  final List<ChatLine> _history = [];
  bool _busy = false;
  bool _listening = false;
  String _status = 'SYSTEM ONLINE';

  @override
  void initState() {
    super.initState();
    _configureVoice();
  }

  Future<void> _configureVoice() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.43);
    await _tts.setPitch(0.82);
    await _tts.setVolume(1.0);
    try {
      final voices = await _tts.getVoices;
      if (voices is List) {
        final candidates = voices.where((v) {
          final name = (v['name'] ?? '').toString().toLowerCase();
          final locale = (v['locale'] ?? '').toString().toLowerCase();
          return locale.startsWith('en') &&
              (name.contains('male') || name.contains('david') ||
               name.contains('guy') || name.contains('daniel'));
        }).toList();
        if (candidates.isNotEmpty) {
          await _tts.setVoice({
            'name': candidates.first['name'],
            'locale': candidates.first['locale'],
          });
        }
      }
    } catch (_) {
      // Keep the operating system's default voice if voice enumeration fails.
    }
  }

  Future<void> _listen() async {
    if (_busy) return;
    if (_listening) {
      await _speech.stop();
      setState(() { _listening = false; _status = 'VOICE STANDBY'; });
      return;
    }
    final available = await _speech.initialize(
      onStatus: (s) {
        if (mounted && (s == 'done' || s == 'notListening')) {
          setState(() { _listening = false; _status = 'VOICE STANDBY'; });
        }
      },
      onError: (_) {
        if (mounted) setState(() { _listening = false; _status = 'VOICE UNAVAILABLE'; });
      },
    );
    if (!available) {
      setState(() => _status = 'SPEECH RECOGNITION UNAVAILABLE — TYPE BELOW');
      return;
    }
    setState(() { _listening = true; _status = 'LISTENING'; });
    await _speech.listen(
      localeId: 'en_US',
      listenFor: const Duration(seconds: 20),
      onResult: (result) {
        if (mounted) {
          setState(() => _input.text = result.recognizedWords);
          if (result.finalResult) setState(() => _listening = false);
        }
      },
    );
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _busy) return;
    _input.clear();
    setState(() {
      _history.add(ChatLine('user', text));
      _busy = true;
      _status = 'PROCESSING REQUEST';
    });
    _jumpToBottom();
    try {
      final messages = _history.map((m) => {'role': m.role, 'content': m.content}).toList();
      final response = await http.post(
        Uri.parse('${JarvisConfig.apiBaseUrl}/chat'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${JarvisConfig.appToken}',
        },
        body: jsonEncode({'messages': messages}),
      ).timeout(const Duration(seconds: 60));
      if (response.statusCode != 200) {
        throw Exception('Server returned ${response.statusCode}');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final reply = (data['reply'] ?? 'No response received.').toString();
      setState(() {
        _history.add(ChatLine('assistant', reply));
        _status = 'SYSTEM ONLINE';
      });
      await _tts.speak(reply);
    } catch (_) {
      setState(() {
        _history.add(ChatLine('assistant',
          'I cannot reach my AI server. Check the server, network address, and app token.'));
        _status = 'CONNECTION ERROR';
      });
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _jumpToBottom();
      }
    }
  }

  void _jumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _tts.stop();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const SizedBox(height: 18),
          const Text('J.A.R.V.I.S', style: TextStyle(
            color: Color(0xFF58D8FF), fontSize: 28, letterSpacing: 8,
            fontWeight: FontWeight.w300)),
          const SizedBox(height: 5),
          Text(_status, style: const TextStyle(
            color: Color(0xFF61BBD8), fontSize: 10, letterSpacing: 2)),
          const SizedBox(height: 14),
          Container(
            width: 174, height: 174,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF168DBB), width: 1.5),
              boxShadow: [BoxShadow(color: const Color(0xFF00BFFF).withOpacity(.18),
                blurRadius: 32, spreadRadius: 5)],
            ),
            child: const Center(child: Icon(Icons.blur_circular,
              size: 112, color: Color(0xFF42CFFF))),
          ),
          const SizedBox(height: 14),
          const Text('PERSONAL AI INTERFACE',
            style: TextStyle(color: Color(0xFF397D99), fontSize: 10, letterSpacing: 3)),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: _history.length,
              itemBuilder: (context, index) {
                final item = _history[index];
                final isUser = item.role == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 520),
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: isUser ? const Color(0xFF10334A) : const Color(0xFF0B1725),
                      border: Border.all(color: const Color(0xFF15506B)),
                      borderRadius: BorderRadius.circular(12)),
                    child: Text(item.content,
                      style: const TextStyle(fontSize: 14, height: 1.4)),
                  ),
                );
              },
            ),
          ),
          if (_busy) const Padding(
            padding: EdgeInsets.all(8),
            child: Text('JARVIS IS THINKING…',
              style: TextStyle(color: Color(0xFF53CFFF), letterSpacing: 2, fontSize: 10))),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
            child: Row(children: [
              IconButton(
                tooltip: 'Push to talk',
                onPressed: _listen,
                icon: Icon(_listening ? Icons.mic : Icons.mic_none,
                  color: _listening ? Colors.redAccent : const Color(0xFF4CCFFF), size: 28),
              ),
              Expanded(child: TextField(
                controller: _input,
                minLines: 1, maxLines: 4,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: 'Give me a command, sir…',
                  filled: true, fillColor: const Color(0xFF0B1725),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFF15506B))),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFF15506B))),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              )),
              const SizedBox(width: 6),
              IconButton(
                onPressed: _busy ? null : _send,
                icon: const Icon(Icons.send_rounded, color: Color(0xFF4CCFFF)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
