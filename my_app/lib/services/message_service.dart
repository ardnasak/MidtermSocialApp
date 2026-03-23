// ═══════════════════════════════════════════════════════════════════════════════
// MESSAGE SERVICE — Real-Time Firebase Chat
//
// HOW CHAT IDs WORK (consistent for all users):
//   UIDs are sorted alphabetically before joining:
//   user A (uid: "aaa") + user B (uid: "bbb") → chatId = "aaa_bbb"
//   This means BOTH users always reference the SAME Firestore document,
//   regardless of who opens the chat first.
//
// FIRESTORE STRUCTURE:
//   chats/{chatId}/
//     participants:    [uid1, uid2]        ← for filtering each user's chats
//     lastMessage:     "hey!"              ← shown in chat list preview
//     lastMessageTime: timestamp           ← for sorting chats newest first
//     lastSenderUid:   "uid1"
//     p_{uid1}:        {displayName, username, profileImageUrl}  ← cached profile
//     p_{uid2}:        {displayName, username, profileImageUrl}  ← cached profile
//
//   chats/{chatId}/messages/{msgId}/
//     senderUid: string
//     text:      string
//     createdAt: timestamp
//     isRead:    bool
// ═══════════════════════════════════════════════════════════════════════════════

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

class MessageService {
  final FirebaseFirestore _db   = FirebaseFirestore.instance;
  final FirebaseAuth      _auth = FirebaseAuth.instance;
  final _uuid = const Uuid();

  String? get _uid => _auth.currentUser?.uid;

  // ── _chatId ───────────────────────────────────────────────────────────────────
  // Generates the same chatId for two users regardless of who initiates.
  // Sorting UIDs means uid1_uid2 == uid2_uid1 always.
  String _chatId(String uid1, String uid2) {
    final sorted = [uid1, uid2]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }

  // ── getOrCreateChat ───────────────────────────────────────────────────────────
  // Creates the chat document if it doesn't exist.
  // Stores both users' profile snapshots inside the chat doc so the
  // chat list can show names/avatars without extra Firestore reads.
  Future<String> getOrCreateChat(String otherUid) async {
    if (_uid == null) return '';
    final chatId = _chatId(_uid!, otherUid);
    final ref    = _db.collection('chats').doc(chatId);
    final doc    = await ref.get();

    if (!doc.exists) {
      // Fetch both users' profiles to cache in the chat doc
      final myDoc    = await _db.collection('users').doc(_uid).get();
      final otherDoc = await _db.collection('users').doc(otherUid).get();
      final myData    = myDoc.data()    ?? {};
      final otherData = otherDoc.data() ?? {};

      await ref.set({
        'chatId':          chatId,
        'participants':    [_uid, otherUid],
        'lastMessage':     '',
        'lastMessageTime': FieldValue.serverTimestamp(),
        'lastSenderUid':   '',
        // Cache each participant's profile for fast chat list display
        'p_$_uid': {
          'displayName':      myData['displayName']    ?? '',
          'username':         myData['username']       ?? '',
          'profileImageUrl':  myData['profileImageUrl'] ?? '',
        },
        'p_$otherUid': {
          'displayName':      otherData['displayName']    ?? '',
          'username':         otherData['username']       ?? '',
          'profileImageUrl':  otherData['profileImageUrl'] ?? '',
        },
      });
    }

    return chatId;
  }

  // ── sendMessage ───────────────────────────────────────────────────────────────
  // Writes the message to the messages subcollection and updates
  // the chat doc's lastMessage so the chat list shows the preview.
  Future<void> sendMessage({
    required String chatId,
    required String text,
  }) async {
    if (_uid == null || text.trim().isEmpty) return;

    // Write message document
    await _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(_uuid.v4())
        .set({
      'senderUid': _uid,
      'text':      text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'isRead':    false,
    });

    // Update chat preview (shown in messages list)
    await _db.collection('chats').doc(chatId).update({
      'lastMessage':     text.trim(),
      'lastMessageTime': FieldValue.serverTimestamp(),
      'lastSenderUid':   _uid,
    });
  }

  // ── getMessages ───────────────────────────────────────────────────────────────
  // Real-time stream of all messages in a chat, ordered oldest → newest.
  // StreamBuilder in ChatScreen listens to this — both users see new messages
  // appear instantly without any refresh.
  Stream<QuerySnapshot> getMessages(String chatId) {
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  // ── getUserChats ──────────────────────────────────────────────────────────────
  // Real-time stream of all chats the current user is part of.
  // Sorted by most recent message first.
  // The 'chats' index on participants + lastMessageTime must exist in Firestore
  // (visible in your screenshot — already enabled ✓).
  Stream<QuerySnapshot> getUserChats() {
    if (_uid == null) return const Stream.empty();
    return _db
        .collection('chats')
        .where('participants', arrayContains: _uid)
        .orderBy('lastMessageTime', descending: true)
        .snapshots();
  }

  // ── searchUsers ───────────────────────────────────────────────────────────────
  // Searches all registered users by username prefix.
  // Used in the New Message sheet so any user can find and chat with anyone.
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    if (query.isEmpty) {
      // Return all users (except self) when query is empty
      final snap = await _db
          .collection('users')
          .limit(30)
          .get();
      return snap.docs
          .map((d) => d.data())
          .where((d) => d['uid'] != _uid)
          .toList();
    }

    final snap = await _db
        .collection('users')
        .where('username', isGreaterThanOrEqualTo: query.toLowerCase())
        .where('username', isLessThan: '${query.toLowerCase()}z')
        .limit(20)
        .get();
    return snap.docs
        .map((d) => d.data())
        .where((d) => d['uid'] != _uid)
        .toList();
  }
}