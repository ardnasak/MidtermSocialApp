import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// POST SERVICE
//
// This file handles ALL Firestore and Firebase Storage operations for posts.
//
// TWO KEY SYSTEMS EXPLAINED HERE:
//
//  ① REACTION SYSTEM  (setReaction / getReaction / removeReaction)
//     • Each user's reaction is saved in Firestore so it never disappears
//     • Firestore path:  posts/{postId}/reactions/{uid}
//     • The reaction name is stored as a plain string: "like", "heart", etc.
//     • When a PostCard rebuilds (scroll up/down), it reads from Firestore
//       and restores the reaction — this is why it no longer disappears
//
//  ② RANK SYSTEM FEED  (toggleLike)
//     • Every like on a post increments the POST OWNER's 'totalLikes' field
//     • rank_system.dart reads 'totalLikes' to assign a rank badge + title
//     • More likes received = higher rank (Elite → Master → ... → Immortal)
// ═══════════════════════════════════════════════════════════════════════════════

class PostService {
  // Firebase service instances used throughout this file
  final FirebaseFirestore _db = FirebaseFirestore.instance; // database
  final FirebaseStorage _storage = FirebaseStorage.instance; // file storage
  final FirebaseAuth _auth = FirebaseAuth.instance;          // login state
  final _uuid = const Uuid(); // generates unique IDs for posts

  // Gets the currently logged-in user's UID. Returns null if not logged in.
  String? get _uid => _auth.currentUser?.uid;

  // ── IMAGE UPLOAD (Mobile — Android/iOS) ──────────────────────────────────────
  // Uploads an image File to Firebase Storage and returns its public URL.
  Future<String?> uploadImage(File file, {String folder = 'posts'}) async {
    try {
      final ref = _storage.ref('$folder/${_uuid.v4()}.jpg'); // unique filename
      await ref.putFile(file);
      return await ref.getDownloadURL(); // public URL saved to Firestore later
    } catch (e) {
      return null;
    }
  }

  // ── IMAGE UPLOAD (Web) ────────────────────────────────────────────────────────
  // Web can't use File, so we use raw bytes (Uint8List) instead.
  Future<String?> uploadImageWeb(Uint8List bytes,
      {String folder = 'posts'}) async {
    try {
      final ref = _storage.ref('$folder/${_uuid.v4()}.jpg');
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      return await ref.getDownloadURL();
    } catch (e) {
      return null;
    }
  }

  // ── VIDEO UPLOAD (Mobile) ─────────────────────────────────────────────────────
  // Uploads a video File to Firebase Storage → returns a direct mp4 download URL.
  // This URL works with video_player on all platforms (unlike TikTok/YouTube URLs).
  Future<String?> uploadVideo(File file, {String folder = 'reels'}) async {
    try {
      final ref = _storage.ref('$folder/${_uuid.v4()}.mp4');
      await ref.putFile(file, SettableMetadata(contentType: 'video/mp4'));
      return await ref.getDownloadURL();
    } catch (e) {
      return null;
    }
  }

  // ── VIDEO UPLOAD (Web) ────────────────────────────────────────────────────────
  // Web version — uses Uint8List bytes instead of File (File not supported on web).
  Future<String?> uploadVideoWeb(Uint8List bytes,
      {String folder = 'reels'}) async {
    try {
      final ref = _storage.ref('$folder/${_uuid.v4()}.mp4');
      await ref.putData(bytes, SettableMetadata(contentType: 'video/mp4'));
      return await ref.getDownloadURL();
    } catch (e) {
      return null;
    }
  }

  // ── CREATE POST ───────────────────────────────────────────────────────────────
  // Writes a new post document to Firestore and bumps the user's post count.
  // ── CREATE POST ───────────────────────────────────────────────────────────────
  // imageUrl    = Firebase Storage URL (mobile)
  // imageBase64 = base64-encoded image string (web — bypasses Storage CORS)
  // PostCard reads imageBase64 first, falls back to imageUrl if empty.
  Future<bool> createPost({
    required String imageUrl,
    String imageBase64 = '',   // web: base64 string; mobile: leave empty
    required String caption,
    List<String> tags = const [],
  }) async {
    try {
      if (_uid == null) return false;
      final userDoc  = await _db.collection('users').doc(_uid).get();
      final userData = userDoc.data() ?? {};
      final postId   = _uuid.v4();

      await _db.collection('posts').doc(postId).set({
        'postId':          postId,
        'uid':             _uid,
        'username':        userData['username'] ?? '',
        'profileImageUrl': userData['profileImageUrl'] ?? '',
        'imageUrl':        imageUrl,
        'imageBase64':     imageBase64, // stored on web, empty string on mobile
        'caption':         caption,
        'tags':            tags,
        'likes':           [],
        'savedBy':         [],
        'commentsCount':   0,
        'createdAt':       FieldValue.serverTimestamp(),
      });

      await _db.collection('users').doc(_uid).update({
        'postsCount': FieldValue.increment(1),
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  // ── FEED POSTS ────────────────────────────────────────────────────────────────
  // Real-time stream of the 20 newest posts (used in home_screen.dart)
  Stream<QuerySnapshot> getFeedPosts() => _db
      .collection('posts')
      .orderBy('createdAt', descending: true)
      .limit(20)
      .snapshots();

  // Real-time stream of all posts by a specific user (used in profile_screen.dart)
  Stream<QuerySnapshot> getUserPosts(String uid) => _db
      .collection('posts')
      .where('uid', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .snapshots();

  // ═══════════════════════════════════════════════════════════════════════════════
  // ② TOGGLE LIKE  —  THE ENGINE OF THE RANK SYSTEM
  // ═══════════════════════════════════════════════════════════════════════════════
  //
  // HOW THIS CONNECTS TO RANKS:
  //   When User A likes User B's post:
  //     → User B's users/{uid}.totalLikes  +=1
  //     → rank_system.dart checks totalLikes and assigns rank badge
  //     → profile_screen.dart shows the updated rank frame + badge
  //
  //   When User A UNLIKES:
  //     → User B's totalLikes  -=1  (rank can go down)
  //
  // Rank thresholds (from rank_system.dart):
  //   1–100 likes        = Elite     (Student)
  //   101–625K likes     = Master    (Genin)
  //   625K–1.25M         = Grandmaster (Chunin)
  //   ... up to 5M+      = Immortal  (Hokage)
  Future<void> toggleLike(String postId) async {
    if (_uid == null) return;

    final postRef = _db.collection('posts').doc(postId);
    final postDoc = await postRef.get();
    final postData = postDoc.data();
    if (postData == null) return;

    final List likes = postData['likes'] ?? [];      // who has liked this post
    final String postOwnerUid = postData['uid'] ?? ''; // who owns this post

    if (likes.contains(_uid)) {
      // ── UNLIKE ───────────────────────────────────────────────────────────────
      // Remove current user from the post's likes array
      await postRef.update({'likes': FieldValue.arrayRemove([_uid])});

      // Decrease the post owner's totalLikes — this can lower their rank
      if (postOwnerUid.isNotEmpty) {
        await _db.collection('users').doc(postOwnerUid).update({
          'totalLikes': FieldValue.increment(-1),
        });
      }
    } else {
      // ── LIKE ─────────────────────────────────────────────────────────────────
      // Add current user to the post's likes array
      await postRef.update({'likes': FieldValue.arrayUnion([_uid])});

      // Increase the post owner's totalLikes — this can raise their rank!
      if (postOwnerUid.isNotEmpty) {
        await _db.collection('users').doc(postOwnerUid).update({
          'totalLikes': FieldValue.increment(1),
        });
      }

      // Send a like notification to the post owner (skip if liking own post)
      if (postOwnerUid != _uid) {
        await _db.collection('notifications').add({
          'toUid': postOwnerUid,
          'fromUid': _uid,
          'type': 'like',
          'postId': postId,
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
        });
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════════
  // ① REACTION SYSTEM — 3 METHODS THAT MAKE REACTIONS PERSIST
  // ═══════════════════════════════════════════════════════════════════════════════
  //
  // WHY REACTIONS DISAPPEARED BEFORE THIS FIX:
  //   Flutter destroys a widget's state when it scrolls off screen.
  //   The reaction was only held in _myReaction (local state), so when the
  //   PostCard was rebuilt from scratch, it had no reaction to show.
  //
  // THE FIX:
  //   Store every reaction in Firestore. When a PostCard builds, it reads
  //   from Firestore to restore the reaction, so it always shows correctly.
  //
  // FIRESTORE STRUCTURE:
  //   posts/
  //     {postId}/
  //       reactions/         ← subcollection (one doc per user who reacted)
  //         {uid}/
  //           reaction: "heart"   ← the enum name as a string
  //           updatedAt: timestamp
  //
  // Each user has their own doc, so reactions never interfere with each other.

  // ── SET REACTION ──────────────────────────────────────────────────────────────
  // Called when a user picks a reaction from the picker or taps the button.
  // Saves "like", "heart", "wow", "haha", "sad", or "angry" to Firestore.
  // Using .set() means it OVERWRITES any previous reaction automatically.
  // Also sends a real-time notification to the post owner.
  Future<void> setReaction(String postId, String reactionName) async {
    if (_uid == null) return;

    // Save the reaction to Firestore
    await _db
        .collection('posts')
        .doc(postId)
        .collection('reactions') // subcollection so it scales to any number of users
        .doc(_uid)               // this user's own reaction document
        .set({
      'reaction': reactionName,  // e.g. "heart" — matches AnimeReaction enum name
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // ── SEND REACTION NOTIFICATION TO POST OWNER ──────────────────────────────
    // Skip static posts (postId starts with 'static_') — they have no real owner
    if (postId.startsWith('static_')) return;

    // Fetch post to get the owner's uid and the post image
    final postDoc = await _db.collection('posts').doc(postId).get();
    final postData = postDoc.data();
    if (postData == null) return;

    final String postOwnerUid = postData['uid'] ?? '';

    // Don't notify yourself when you react to your own post
    if (postOwnerUid.isEmpty || postOwnerUid == _uid) return;

    // Fetch reactor's profile info (username + avatar) for the notification tile
    final myDoc = await _db.collection('users').doc(_uid).get();
    final myData = myDoc.data() ?? {};

    // Write the notification document to Firestore
    // notifications_screen.dart listens to this collection in real-time
    await _db.collection('notifications').add({
      'toUid':           postOwnerUid,          // who receives the notification
      'fromUid':         _uid,                  // who reacted
      'fromUsername':    myData['username'] ?? '',
      'fromDisplayName': myData['displayName'] ?? '',
      'fromImageUrl':    myData['profileImageUrl'] ?? '',
      'type':            'reaction',            // distinguishes from 'like'/'follow'/'comment'
      'reactionName':    reactionName,          // e.g. "heart", "wow", "haha"
      'postId':          postId,
      'postImageUrl':    postData['imageUrl'] ?? '',
      'createdAt':       FieldValue.serverTimestamp(),
      'isRead':          false,
    });
  }

  // ── REMOVE REACTION ───────────────────────────────────────────────────────────
  // Called when a user taps their active reaction again to un-react.
  // Deletes their reaction document from Firestore entirely.
  Future<void> removeReaction(String postId) async {
    if (_uid == null) return;
    await _db
        .collection('posts')
        .doc(postId)
        .collection('reactions')
        .doc(_uid)
        .delete();
  }

  // ── GET REACTION ──────────────────────────────────────────────────────────────
  // Called in PostCard and ReelItem's initState() to restore a saved reaction.
  // Returns the string name of the reaction ("heart", "like", etc.)
  // or null if this user hasn't reacted to this post yet.
  //
  // This single method is what stops reactions from disappearing on scroll —
  // every time the widget is rebuilt, it calls this to fetch the saved value.
  Future<String?> getReaction(String postId) async {
    if (_uid == null) return null;
    try {
      final doc = await _db
          .collection('posts')
          .doc(postId)
          .collection('reactions')
          .doc(_uid) // reads ONLY this user's reaction, not others
          .get();
      if (!doc.exists) return null; // no reaction saved yet
      return doc.data()?['reaction'] as String?;
    } catch (_) {
      return null;
    }
  }

  // ── SAVE / BOOKMARK ───────────────────────────────────────────────────────────
  // Adds or removes the current user's uid from the post's savedBy array.
  Future<void> toggleSave(String postId) async {
    if (_uid == null) return;
    final ref = _db.collection('posts').doc(postId);
    final doc = await ref.get();
    final List savedBy = doc.data()?['savedBy'] ?? [];

    if (savedBy.contains(_uid)) {
      await ref.update({'savedBy': FieldValue.arrayRemove([_uid])});
    } else {
      await ref.update({'savedBy': FieldValue.arrayUnion([_uid])});
    }
  }

  // ── ADD COMMENT ───────────────────────────────────────────────────────────────
  Future<bool> addComment({required String postId, required String text}) async {
    try {
      if (_uid == null) return false;
      final userDoc = await _db.collection('users').doc(_uid).get();
      final userData = userDoc.data() ?? {};

      await _db
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .add({
        'uid': _uid,
        'username': userData['username'] ?? '',
        'profileImageUrl': userData['profileImageUrl'] ?? '',
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _db.collection('posts').doc(postId).update({
        'commentsCount': FieldValue.increment(1),
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  Stream<QuerySnapshot> getComments(String postId) => _db
      .collection('posts')
      .doc(postId)
      .collection('comments')
      .orderBy('createdAt', descending: false)
      .snapshots();

  // ── STORIES ───────────────────────────────────────────────────────────────────
  Future<bool> createStory({required String imageUrl}) async {
    try {
      if (_uid == null) return false;
      final userDoc = await _db.collection('users').doc(_uid).get();
      final userData = userDoc.data() ?? {};

      await _db.collection('stories').add({
        'uid': _uid,
        'username': userData['username'] ?? '',
        'profileImageUrl': userData['profileImageUrl'] ?? '',
        'imageUrl': imageUrl,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(hours: 24)), // expires in 24h
        ),
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  // Returns only stories posted in the last 24 hours
  Stream<QuerySnapshot> getStories() {
    final cutoff = Timestamp.fromDate(
      DateTime.now().subtract(const Duration(hours: 24)),
    );
    return _db
        .collection('stories')
        .where('createdAt', isGreaterThan: cutoff)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // ── DELETE POST ───────────────────────────────────────────────────────────────
  // Removes the post doc and decrements the user's postsCount.
  // Only shown to the post owner in the UI.
  Future<void> deletePost(String postId) async {
    await _db.collection('posts').doc(postId).delete();
    if (_uid != null) {
      await _db.collection('users').doc(_uid).update({
        'postsCount': FieldValue.increment(-1),
      });
    }
  }

  // ── DELETE REEL ───────────────────────────────────────────────────────────────
  // Removes the reel doc from the 'reels' collection.
  // Only shown to the reel owner in the UI.
  // Static reels (isStatic:true) are hardcoded — cannot be deleted.
  Future<void> deleteReel(String reelId) async {
    await _db.collection('reels').doc(reelId).delete();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // REELS  —  createReel() and getReels()
  //
  // HOW REELS DIFFER FROM POSTS:
  //   Posts:  user uploads an image file → Firebase Storage URL saved to Firestore
  //   Reels:  user pastes a VIDEO URL directly → saved to Firestore as-is
  //           No file upload involved — faster, no Storage rules needed.
  //
  // FIRESTORE STRUCTURE:
  //   reels/
  //     {reelId}/
  //       uid, username, profileImageUrl  ← from logged-in user's Firestore doc
  //       videoUrl     ← the mp4 URL the user pasted
  //       thumbnailUrl ← the thumbnail image URL the user pasted
  //       caption      ← caption text
  //       likes        ← [] array of UIDs (same as posts)
  //       comments     ← 0 count
  //       createdAt    ← server timestamp
  //
  // HOW REACTIONS WORK ON POSTED REELS:
  //   reels_screen.dart uses the Firestore doc ID as _reelId.
  //   Reactions saved at: posts/{reelId}/reactions/{uid}
  //   Same path pattern as posts → fully consistent reaction system.
  // ═══════════════════════════════════════════════════════════════════════════

  // ── createReel ────────────────────────────────────────────────────────────────
  // Writes a new reel document to Firestore.
  // No file upload — videoUrl and thumbnailUrl are plain strings pasted by user.
  Future<bool> createReel({
    required String videoUrl,
    required String thumbnailUrl,
    required String caption,
  }) async {
    try {
      if (_uid == null) return false;

      // Fetch the logged-in user's profile info to attach to the reel
      final userDoc  = await _db.collection('users').doc(_uid).get();
      final userData = userDoc.data() ?? {};
      final reelId   = _uuid.v4(); // unique ID for this reel document

      await _db.collection('reels').doc(reelId).set({
        'reelId':          reelId,
        'uid':             _uid,
        'username':        userData['username'] ?? '',
        'profileImageUrl': userData['profileImageUrl'] ?? '',
        'videoUrl':        videoUrl,
        'thumbnailUrl':    thumbnailUrl,
        'caption':         caption,
        'likes':           [],  // UIDs of users who liked — grows as people react
        'comments':        0,
        'createdAt':       FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      return false;
    }
  }

  // ── getReels ──────────────────────────────────────────────────────────────────
  // Real-time stream of the 20 newest reels from Firestore.
  // Used in reels_screen.dart to show user-posted reels alongside static ones.
  Stream<QuerySnapshot> getReels() => _db
      .collection('reels')
      .orderBy('createdAt', descending: true)
      .limit(20)
      .snapshots();
}