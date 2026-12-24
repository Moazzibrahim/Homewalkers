// lib/presentation/screens/ai_chat/ai_chat_overlay.dart
import 'package:flutter/material.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/presentation/screens/AI/ai_chat_api.dart';
import 'package:homewalkers_app/presentation/screens/AI/ai_chat_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// بينبه الزرار مع كل تنقل عشان يشوف اليوزر لسه عامل login ولا لأ
class AiChatRouteObserver extends NavigatorObserver {
  final changes = ValueNotifier<int>(0);

  void _notify() {
    WidgetsBinding.instance.addPostFrameCallback((_) => changes.value++);
  }

  @override
  void didPush(Route route, Route? previousRoute) => _notify();
  @override
  void didPop(Route route, Route? previousRoute) => _notify();
  @override
  void didReplace({Route? newRoute, Route? oldRoute}) => _notify();
  @override
  void didRemove(Route route, Route? previousRoute) => _notify();
}

final aiChatObserver = AiChatRouteObserver();

/// زرار AI واحد فوق كل الشاشات، وممكن يتسحب لأي مكان
class AiChatOverlay extends StatefulWidget {
  final Widget child;
  final GlobalKey<NavigatorState> navigatorKey;

  const AiChatOverlay({
    super.key,
    required this.child,
    required this.navigatorKey,
  });

  @override
  State<AiChatOverlay> createState() => _AiChatOverlayState();
}

class _AiChatOverlayState extends State<AiChatOverlay> {
  static const double _size = 52;
  bool _loggedIn = false;
  bool _chatOpen = false;
  Offset? _position;

  @override
  void initState() {
    super.initState();
    aiChatObserver.changes.addListener(_checkLogin);
    _checkLogin();
  }

  @override
  void dispose() {
    aiChatObserver.changes.removeListener(_checkLogin);
    super.dispose();
  }

  Future<void> _checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final loggedIn = (prefs.getString(AiChatApi.tokenKey) ?? '').isNotEmpty;
    if (mounted && loggedIn != _loggedIn) {
      setState(() => _loggedIn = loggedIn);
    }
  }

  Future<void> _open() async {
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null) return;
    setState(() => _chatOpen = true);
    await navigator.push(
      MaterialPageRoute(builder: (_) => const AiChatScreen()),
    );
    if (mounted) setState(() => _chatOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final minY = media.padding.top + 8;
    final maxY = media.size.height - media.padding.bottom - _size - 90;
    final maxX = media.size.width - _size - 8;

    // البداية شمال تحت، عشان زراير الواتساب والإضافة يمين
    final start = _position ?? Offset(16, maxY);
    final position = Offset(
      start.dx.clamp(8.0, maxX),
      start.dy.clamp(minY, maxY < minY ? minY : maxY),
    );
    final visible = _loggedIn && !_chatOpen && media.viewInsets.bottom == 0;

    return Stack(
      children: [
        widget.child,
        if (visible)
          Positioned(
            left: position.dx,
            top: position.dy,
            child: GestureDetector(
              onPanUpdate:
                  (d) => setState(() => _position = position + d.delta),
              child: Material(
                color: Constants.maincolor,
                shape: const CircleBorder(
                  side: BorderSide(color: Colors.white, width: 1.5),
                ),
                elevation: 6,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _open,
                  child: const SizedBox(
                    width: _size,
                    height: _size,
                    child: Icon(Icons.auto_awesome, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
