// ═══════════════════════════════════════════════════════════════════════════════
// CHAT SCREEN — Real-Time Firebase Messaging
//
// HOW REAL-TIME WORKS:
//   StreamBuilder listens to getMessages(chatId) which is a Firestore snapshot
//   stream. When User B sends a message, Firestore instantly pushes the update
//   to User A's open stream — the ListView rebuilds with the new message
//   immediately. No polling, no refresh button needed.
//
//   User A sends  → MessageService.sendMessage() → Firestore write
//                → Firestore pushes to User B's stream
//                → User B's StreamBuilder rebuilds → message appears ✓
// ═══════════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../app_theme.dart';
import '../services/message_service.dart';

class ChatScreen extends StatefulWidget {
  final String otherUid;
  final String otherName;
  final String otherImage;
  final String otherUsername;
  final String chatId;

  const ChatScreen({
    super.key,
    required this.otherUid,
    required this.otherName,
    required this.otherImage,
    required this.otherUsername,
    required this.chatId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _msgCtrl       = TextEditingController();
  final _scrollCtrl    = ScrollController();
  final _msgService    = MessageService();
  final String _myUid  = FirebaseAuth.instance.currentUser?.uid ?? '';

  late String _chatId;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _chatId = widget.chatId;
    // Ensure chat doc exists (creates if first time)
    if (_chatId.isEmpty) {
      _initChat();
    }
  }

  Future<void> _initChat() async {
    final id = await _msgService.getOrCreateChat(widget.otherUid);
    if (mounted) setState(() => _chatId = id);
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  // ── _sendMessage ───────────────────────────────────────────────────────────
  // Writes to Firestore → triggers stream → other user sees it instantly
  Future<void> _sendMessage() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _chatId.isEmpty || _sending) return;

    setState(() => _sending = true);
    _msgCtrl.clear();

    await _msgService.sendMessage(chatId: _chatId, text: text);

    setState(() => _sending = false);

    // Auto-scroll to the newest message
    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Scaffold(
      backgroundColor: t.bgDark,
      appBar: _buildAppBar(t),
      body: Column(
        children: [
          Expanded(child: _buildMessageList(t)),
          _buildInputBar(t),
        ],
      ),
    );
  }

  AppBar _buildAppBar(dynamic t) {
    return AppBar(
      backgroundColor: t.bgDark,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_ios, color: t.textPrimary, size: 18),
        onPressed: () => Navigator.pop(context),
      ),
      title: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundImage: widget.otherImage.isNotEmpty
                ? NetworkImage(widget.otherImage) : null,
            backgroundColor: t.bgCard,
            child: widget.otherImage.isEmpty
                ? Icon(Icons.person, color: t.textSecondary, size: 18) : null,
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.otherName,
                  style: TextStyle(
                      color: t.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700)),
              Text('@${widget.otherUsername}',
                  style: TextStyle(
                      color: t.textSecondary, fontSize: 11)),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.call_outlined, color: t.textPrimary),
          onPressed: () {},
        ),
        IconButton(
          icon: Icon(Icons.videocam_outlined, color: t.textPrimary),
          onPressed: () {},
        ),
      ],
    );
  }

  Widget _buildMessageList(dynamic t) {
    // Wait until chatId is ready
    if (_chatId.isEmpty) {
      return Center(child: CircularProgressIndicator(color: t.purple));
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _msgService.getMessages(_chatId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: t.purple));
        }

        final docs = snap.data?.docs ?? [];

        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('👋', style: const TextStyle(fontSize: 48)),
                const SizedBox(height: 12),
                Text('Say hello to ${widget.otherName}!',
                    style: TextStyle(color: t.textSecondary, fontSize: 14)),
              ],
            ),
          );
        }

        // Auto-scroll to bottom when new messages arrive
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollCtrl.hasClients) {
            _scrollCtrl.animateTo(
              _scrollCtrl.position.maxScrollExtent,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
            );
          }
        });

        return ListView.builder(
          controller: _scrollCtrl,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final data  = docs[i].data() as Map<String, dynamic>;
            final isMe  = data['senderUid'] == _myUid;
            final text  = data['text']?.toString() ?? '';
            final ts    = data['createdAt'];
            final time  = ts is Timestamp
                ? _formatTime(ts.toDate())
                : '';

            return _MessageBubble(
              text:      text,
              time:      time,
              isMe:      isMe,
              avatarUrl: isMe ? null : widget.otherImage,
            );
          },
        );
      },
    );
  }

  Widget _buildInputBar(dynamic t) {
    return Container(
      padding: EdgeInsets.only(
        left: 10, right: 10, top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 10,
      ),
      decoration: BoxDecoration(
        color: t.bgCard,
        border: Border(top: BorderSide(color: t.divider, width: 0.5)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.photo_outlined, color: t.textSecondary, size: 24),
            onPressed: () {},
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: t.bgInput,
                borderRadius: BorderRadius.circular(22),
              ),
              child: TextField(
                controller: _msgCtrl,
                style: TextStyle(color: t.textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Message...',
                  hintStyle: TextStyle(
                      color: t.textPrimary.withValues(alpha: 0.4),
                      fontSize: 14),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _sendMessage,
            child: Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                gradient: t.headerGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: t.purple.withValues(alpha: 0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: _sending
                  ? Padding(
                  padding: const EdgeInsets.all(11),
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: t.textPrimary))
                  : Icon(Icons.send_rounded, color: t.textPrimary, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h   = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final min = dt.minute.toString().padLeft(2, '0');
    final p   = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$min $p';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _MessageBubble — one chat bubble
// ─────────────────────────────────────────────────────────────────────────────
class _MessageBubble extends StatelessWidget {
  final String  text;
  final String  time;
  final bool    isMe;
  final String? avatarUrl;

  const _MessageBubble({
    required this.text,
    required this.time,
    required this.isMe,
    this.avatarUrl,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
        isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 14,
              backgroundImage: avatarUrl != null && avatarUrl!.isNotEmpty
                  ? NetworkImage(avatarUrl!) : null,
              backgroundColor: t.bgCard,
              child: avatarUrl == null || avatarUrl!.isEmpty
                  ? Icon(Icons.person, size: 14, color: t.textSecondary) : null,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.7),
                  decoration: BoxDecoration(
                    gradient: isMe ? t.headerGradient : null,
                    color:    isMe ? null : t.bgCard,
                    borderRadius: BorderRadius.only(
                      topLeft:     const Radius.circular(18),
                      topRight:    const Radius.circular(18),
                      bottomLeft:  Radius.circular(isMe ? 18 : 4),
                      bottomRight: Radius.circular(isMe ? 4 : 18),
                    ),
                    boxShadow: isMe
                        ? [BoxShadow(
                        color: t.purple.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2))]
                        : null,
                  ),
                  child: Text(text,
                      style: TextStyle(
                          color: isMe ? Colors.white : t.textPrimary,
                          fontSize: 14)),
                ),
                const SizedBox(height: 3),
                Text(time,
                    style: TextStyle(
                        color: t.textSecondary, fontSize: 10)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}