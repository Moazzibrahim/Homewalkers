// lib/data/data_sources/whatsapp_chat/whatsapp_chat/lead_chat_button.dart
//
// Icon on the lead card that opens the lead's WhatsApp (Unifonic) chat.
// 1) LeadChatResolver asks the server which leads on screen have a chat (one request per page of leads)
// 2) LeadChatButton shows the icon only for those leads and opens WhatsAppChatRoomScreen on tap
// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_api.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_chat_room_screen.dart';
import 'package:homewalkers_app/data/data_sources/whatsapp_chat/whatsapp_chat/wa_models.dart';

class LeadChatResolver {
  final WaChatApi api;
  LeadChatResolver({WaChatApi? api}) : api = api ?? WaChatApi();

  final Map<String, String> _byLead = {}; // leadId -> conversationId
  final Set<String> _asked = {};
  final ValueNotifier<int> version = ValueNotifier<int>(0);
  bool _disposed = false;

  String? conversationFor(String leadId) => _byLead[leadId];

  /// Call every time a new page of leads is loaded. Only ids not asked before are sent.
  Future<void> ensure(Iterable<String> leadIds) async {
    final todo =
        leadIds
            .where((id) => id.isNotEmpty && !_asked.contains(id))
            .toSet()
            .toList();
    if (todo.isEmpty) return;
    _asked.addAll(todo);
    try {
      final r = await api.conversationsByLeads(todo);
      debugPrint(
        'chat-resolver: asked=${todo.length} got=${r.length} sample=${r.entries.take(2)}',
      );
      if (_disposed || r.isEmpty) return;
      _byLead.addAll(r);
      version.value++;
    } catch (e) {
      debugPrint('chat-resolver ERROR: $e');
      _asked.removeAll(todo);
    }
  }

  /// Optional: call on pull-to-refresh so new chats show up
  void reset() {
    _byLead.clear();
    _asked.clear();
    if (!_disposed) version.value++;
  }

  void dispose() {
    _disposed = true;
    version.dispose();
  }
}

class LeadChatButton extends StatelessWidget {
  final LeadChatResolver resolver;
  final String leadId;
  final double size;
  final double iconSize;
  final double leftGap;
  final VoidCallback? onReturn;

  const LeadChatButton({
    super.key,
    required this.resolver,
    required this.leadId,
    this.size = 46,
    this.iconSize = 22,
    this.leftGap = 8,
    this.onReturn,
  });

  Future<void> _open(BuildContext context, String conversationId) async {
    final root = Navigator.of(context, rootNavigator: true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final res = await Future.wait([
        resolver.api.getConversation(conversationId),
        resolver.api.getMe(),
      ]);
      final conv = res[0] as WaConversation;
      final me = res[1] as WaPermissions;
      root.pop(); // close the loader
      await nav.push(
        MaterialPageRoute(
          builder:
              (_) => WhatsAppChatRoomScreen(
                conversation: conv,
                canTemplate: me.canTemplate == true,
              ),
        ),
      );
      onReturn?.call();
    } on WaApiException catch (e) {
      root.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e.forbidden ? 'You do not have access to this chat' : e.message,
          ),
        ),
      );
    } catch (_) {
      root.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open the chat')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: resolver.version,
      builder: (_, __, ___) {
        final convId = resolver.conversationFor(leadId);
        if (convId == null) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(left: leftGap),
          child: Tooltip(
            message: 'WhatsApp chat',
            child: InkWell(
              onTap: () => _open(context, convId),
              borderRadius: BorderRadius.circular(size),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: Constants.mainlightmodecolor.withOpacity(
                    0.1,
                  ), // نفس الـ comment
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.forum_outlined,
                  color: Constants.mainlightmodecolor,
                  size: iconSize,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
