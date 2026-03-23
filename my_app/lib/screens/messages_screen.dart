// ═══════════════════════════════════════════════════════════════════════════════
// MESSAGES SCREEN — Real Firebase Chat List
//
// HOW IT WORKS:
//   • getUserChats() streams the 'chats' collection filtered by current uid
//   • Every chat shows the OTHER person's name/avatar from cached profile data
//   • Pencil icon → search ALL registered users → tap to open/start a chat
//   • Works for 2 users, 100 users, or any number
// ═══════════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../app_theme.dart';
import '../services/message_service.dart';
import 'chat_screen.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final _messageService = MessageService();
  final _searchCtrl     = TextEditingController();
  final String _myUid   = FirebaseAuth.instance.currentUser?.uid ?? '';

  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Scaffold(
      backgroundColor: t.bgDark,
      appBar: AppBar(
        backgroundColor: t.bgDark,
        title: ShaderMask(
          shaderCallback: (b) => t.headerGradient.createShader(b),
          child: Text('Messages',
              style: TextStyle(
                  color: t.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 22)),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.edit_outlined, color: t.textPrimary),
            tooltip: 'New Message',
            onPressed: () => _showNewMessageSheet(context),
          ),
        ],
      ),
      body: Column(
        children: [

          // ── SEARCH BAR ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                  color: t.bgInput,
                  borderRadius: BorderRadius.circular(12)),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v.toLowerCase()),
                style: TextStyle(color: t.textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  hintText: '🔍  Search messages',
                  hintStyle: TextStyle(
                      color: t.textPrimary.withValues(alpha: 0.4),
                      fontSize: 14),
                  prefixIcon: Icon(Icons.search,
                      color: t.textPrimary.withValues(alpha: 0.4), size: 20),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),

          // ── REAL-TIME CHAT LIST ─────────────────────────────────────────
          // Stream fires every time a new message is sent by any user in any chat
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _messageService.getUserChats(),
              builder: (context, snap) {

                if (snap.connectionState == ConnectionState.waiting) {
                  return Center(
                      child: CircularProgressIndicator(color: t.purple));
                }

                final docs = snap.data?.docs ?? [];

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline,
                            color: t.textSecondary, size: 56),
                        const SizedBox(height: 16),
                        Text('No messages yet',
                            style: TextStyle(
                                color: t.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Text('Tap ✏️ above to start a conversation',
                            style: TextStyle(
                                color: t.textSecondary, fontSize: 14)),
                      ],
                    ),
                  );
                }

                // Filter chats by search query if user is typing
                final filtered = docs.where((doc) {
                  if (_query.isEmpty) return true;
                  final data    = doc.data() as Map<String, dynamic>;
                  final otherUid = _getOtherUid(data);
                  final profile  = _getOtherProfile(data, otherUid);
                  final name     = (profile['displayName'] ?? '').toLowerCase();
                  final uname    = (profile['username'] ?? '').toLowerCase();
                  return name.contains(_query) || uname.contains(_query);
                }).toList();

                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final data     = filtered[i].data() as Map<String, dynamic>;
                    final otherUid = _getOtherUid(data);
                    final profile  = _getOtherProfile(data, otherUid);
                    final chatId   = data['chatId']?.toString() ?? '';
                    final lastMsg  = data['lastMessage']?.toString() ?? '';
                    final lastTime = data['lastMessageTime'];

                    return _RealChatTile(
                      name:      profile['displayName']?.toString()    ?? 'User',
                      username:  profile['username']?.toString()        ?? '',
                      imageUrl:  profile['profileImageUrl']?.toString() ?? '',
                      lastMsg:   lastMsg,
                      lastTime:  lastTime,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(
                            otherUid:    otherUid,
                            otherName:   profile['displayName']?.toString()    ?? 'User',
                            otherImage:  profile['profileImageUrl']?.toString() ?? '',
                            otherUsername: profile['username']?.toString()      ?? '',
                            chatId:      chatId,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Gets the OTHER user's uid from the participants list
  String _getOtherUid(Map<String, dynamic> data) {
    final participants = List<String>.from(data['participants'] ?? []);
    return participants.firstWhere((uid) => uid != _myUid, orElse: () => '');
  }

  // Gets the OTHER user's cached profile from the chat doc
  Map<String, dynamic> _getOtherProfile(
      Map<String, dynamic> data, String otherUid) {
    if (otherUid.isEmpty) return {};
    return data['p_$otherUid'] as Map<String, dynamic>? ?? {};
  }

  // ── New Message Sheet ──────────────────────────────────────────────────────
  void _showNewMessageSheet(BuildContext context) {
    final t = AppTheme.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.bgCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _NewMessageSheet(
        myUid:           _myUid,
        messageService:  _messageService,
        onChatOpened: (otherUid, name, image, username, chatId) {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatScreen(
                otherUid:      otherUid,
                otherName:     name,
                otherImage:    image,
                otherUsername: username,
                chatId:        chatId,
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _RealChatTile — one row in the chat list
// ─────────────────────────────────────────────────────────────────────────────
class _RealChatTile extends StatelessWidget {
  final String name;
  final String username;
  final String imageUrl;
  final String lastMsg;
  final dynamic lastTime;
  final VoidCallback onTap;

  const _RealChatTile({
    required this.name,
    required this.username,
    required this.imageUrl,
    required this.lastMsg,
    required this.lastTime,
    required this.onTap,
  });

  String _formatTime() {
    if (lastTime == null) return '';
    if (lastTime is! Timestamp) return '';
    final dt   = (lastTime as Timestamp).toDate();
    final now  = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1)  return 'now';
    if (diff.inHours   < 1)  return '${diff.inMinutes}m';
    if (diff.inDays    < 1)  return '${diff.inHours}h';
    if (diff.inDays    < 7)  return '${diff.inDays}d';
    return '${dt.day}/${dt.month}';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return ListTile(
      onTap: onTap,
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: CircleAvatar(
        radius: 28,
        backgroundImage:
        imageUrl.isNotEmpty ? NetworkImage(imageUrl) : null,
        backgroundColor: t.bgCard,
        child: imageUrl.isEmpty
            ? Icon(Icons.person, color: t.textSecondary, size: 26)
            : null,
      ),
      title: Text(name,
          style: TextStyle(
              color: t.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 14)),
      subtitle: Text(
        lastMsg.isEmpty ? 'Say hello! 👋' : lastMsg,
        style: TextStyle(color: t.textSecondary, fontSize: 13),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(_formatTime(),
          style: TextStyle(color: t.textSecondary, fontSize: 11)),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _NewMessageSheet — search ALL users and open/start a chat with any of them
// ─────────────────────────────────────────────────────────────────────────────
class _NewMessageSheet extends StatefulWidget {
  final String myUid;
  final MessageService messageService;
  final void Function(String otherUid, String name, String image,
      String username, String chatId) onChatOpened;

  const _NewMessageSheet({
    required this.myUid,
    required this.messageService,
    required this.onChatOpened,
  });

  @override
  State<_NewMessageSheet> createState() => _NewMessageSheetState();
}

class _NewMessageSheetState extends State<_NewMessageSheet> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _users = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadUsers(''); // show all users on open
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUsers(String query) async {
    setState(() => _loading = true);
    final results = await widget.messageService.searchUsers(query);
    if (mounted) setState(() { _users = results; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (_, ctrl) => Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 36, height: 4,
            decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('New Message',
                    style: TextStyle(
                        color: t.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                IconButton(
                  icon: Icon(Icons.close, color: t.textPrimary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          // Search field
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                  color: t.bgInput,
                  borderRadius: BorderRadius.circular(12)),
              child: TextField(
                controller: _searchCtrl,
                onChanged: _loadUsers,
                autofocus: true,
                style: TextStyle(color: t.textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  hintText: '🔍  Search by username...',
                  hintStyle: TextStyle(
                      color: t.textPrimary.withValues(alpha: 0.4),
                      fontSize: 14),
                  prefixIcon: Icon(Icons.search,
                      color: t.textPrimary.withValues(alpha: 0.4), size: 20),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          Divider(color: t.divider, height: 1),
          Expanded(
            child: _loading
                ? Center(
                child: CircularProgressIndicator(color: t.purple))
                : _users.isEmpty
                ? Center(
                child: Text('No users found',
                    style: TextStyle(color: t.textSecondary)))
                : ListView.builder(
              controller: ctrl,
              itemCount: _users.length,
              itemBuilder: (_, i) {
                final user = _users[i];
                final img  = user['profileImageUrl']?.toString() ?? '';
                return ListTile(
                  onTap: () async {
                    final otherUid = user['uid']?.toString() ?? '';
                    if (otherUid.isEmpty) return;
                    // Get or create the chat — returns the chatId
                    final chatId = await widget.messageService
                        .getOrCreateChat(otherUid);
                    if (!mounted) return;
                    widget.onChatOpened(
                      otherUid,
                      user['displayName']?.toString()    ?? 'User',
                      img,
                      user['username']?.toString()        ?? '',
                      chatId,
                    );
                  },
                  leading: CircleAvatar(
                    radius: 22,
                    backgroundImage: img.isNotEmpty
                        ? NetworkImage(img) : null,
                    backgroundColor: t.bgCard,
                    child: img.isEmpty
                        ? Icon(Icons.person,
                        color: t.textSecondary) : null,
                  ),
                  title: Text(
                    user['displayName']?.toString() ?? '',
                    style: TextStyle(
                        color: t.textPrimary,
                        fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '@${user['username'] ?? ''}',
                    style: TextStyle(
                        color: t.textSecondary, fontSize: 12),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: t.headerGradient,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('Message',
                        style: TextStyle(
                            color: t.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}