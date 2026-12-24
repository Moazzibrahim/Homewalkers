// lib/presentation/screens/ai_chat/ai_chat_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/presentation/screens/AI/ai_chat_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  // السيرفر مش بيحفظ المحادثة، فبنحفظها طول ما الأبلكيشن مفتوح
  static final List<Map<String, String>> _messages = [];
  static String? _owner; // عشان يوزر جديد ما يشوفش محادثة القديم

  final _api = AiChatApi();
  final _input = TextEditingController();
  AiUsage? _usage;
  String? _pending;
  String? _error;
  bool _blocked = false;

  bool get _canSend =>
      _pending == null &&
      !_blocked &&
      (_usage == null || (_usage!.enabled && _usage!.remaining > 0));

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    // مش التوكن، لأنه بيتغير مع الـ refresh
    final userId =
        '${prefs.getString('company_domain')}:${prefs.getString('salesId')}';
    if (userId != _owner) {
      _messages.clear();
      _owner = userId;
    }
    try {
      final usage = await _api.usage();
      if (mounted) setState(() => _usage = usage);
    } catch (e) {
      if (mounted) setState(() => _error = _describe(e));
    }
  }

  String _describe(Object e) {
    if (e is AiChatException) return e.message;
    if (e is TimeoutException) return 'The reply took too long. Try again.';
    return 'Could not connect. Check your internet and try again.';
  }

  Future<void> _send() async {
    var text = _input.text.trim();
    if (text.isEmpty || !_canSend) return;
    if (text.length > 2000) text = text.substring(0, 2000);

    // آخر 10 رسايل، وأولها لازم تكون من اليوزر
    final history =
        _messages.skip(_messages.length > 10 ? _messages.length - 10 : 0).map((
          m,
        ) {
          final t = m['text']!;
          return {
            'role': m['role']!,
            'text': t.length > 3000 ? t.substring(0, 3000) : t,
          };
        }).toList();

    setState(() {
      _pending = text;
      _error = null;
    });
    _input.clear();

    try {
      final (reply, usage) = await _api.send(text, history);
      _messages.addAll([
        {'role': 'user', 'text': text},
        {'role': 'model', 'text': reply},
      ]);
      if (mounted) setState(() => _usage = usage);
    } catch (e) {
      if (!mounted) return;
      _input.text = text; // يقدر يبعتها تاني
      setState(() {
        _error = _describe(e);
        if (e is AiChatException) {
          _blocked = const [
            'daily_limit',
            'not_configured',
            'quota',
          ].contains(e.code);
        }
      });
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  TextDirection _direction(String text) =>
      RegExp(r'[\u0600-\u06FF]').hasMatch(text)
          ? TextDirection.rtl
          : TextDirection.ltr;

  Widget _bubble(String text, {required bool mine}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final shown = mine ? text : text.replaceAll('**', '');
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        decoration: BoxDecoration(
          color:
              mine
                  ? Constants.maincolor
                  : (isDark ? const Color(0xFF1E1E2E) : Colors.white),
          borderRadius: BorderRadius.circular(16),
        ),
        child: SelectableText(
          shown,
          textDirection: _direction(shown),
          style: TextStyle(
            height: 1.5,
            color: mine || isDark ? Colors.white : const Color(0xFF1C1C1E),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = <Widget>[
      for (final m in _messages) _bubble(m['text']!, mine: m['role'] == 'user'),
      if (_pending != null) ...[
        _bubble(_pending!, mine: true),
        _bubble('Typing…', mine: false),
      ],
    ];
    final disabled = _usage != null && !_usage!.enabled;

    return Scaffold(
      backgroundColor:
          isDark ? Constants.backgroundDarkmode : Constants.backgroundlightmode,
      appBar: AppBar(
        backgroundColor: Constants.maincolor,
        foregroundColor: Colors.white,
        title: const Text('AI chat'),
        actions: [
          if (_usage != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text('${_usage!.used} / ${_usage!.limit}'),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child:
                  items.isEmpty
                      ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Text(
                            'Ask about your CRM data, for example:\n'
                            'How many leads do I have in Follow Up?',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                      : ListView(
                        reverse: true,
                        padding: const EdgeInsets.all(16),
                        children: items.reversed.toList(),
                      ),
            ),
            if (_error != null || disabled)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  _error ?? 'AI chat is not available right now.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      decoration: InputDecoration(
                        hintText: 'Write a question',
                        counterText: '',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _canSend ? _send : null,
                    style: IconButton.styleFrom(
                      backgroundColor: Constants.maincolor,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
