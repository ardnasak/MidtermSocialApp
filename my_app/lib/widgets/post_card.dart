import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../app_theme.dart';
import '../services/post_service.dart';
import '../screens/comments_screen.dart';
import '../widgets/anime_reaction_bar.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// POST CARD  —  One card in the home feed
//
// REACTION SYSTEM EXPLAINED (why reactions now persist):
//
//  The problem before:
//    Flutter destroys widget state when you scroll away. _myReaction lived
//    only in memory, so scrolling up/down wiped it clean every time.
//
//  The fix:
//    1. initState()  →  _loadReaction() reads the saved reaction from Firestore
//    2. User reacts  →  _onReactionChanged() saves it to Firestore immediately
//    3. User scrolls →  widget is destroyed (normal Flutter behavior)
//    4. User scrolls back → widget rebuilds → initState() runs again
//                       → _loadReaction() fetches from Firestore again
//                       → reaction is restored ✓
//
//  Static posts (demo anime posts like Tanjiro, Baki, Goku):
//    These don't have real Firestore postIds, so we generate a stable key:
//    'static_{username}'  e.g. 'static_Tanjiro Kamado'
//    Reactions for static posts are ALSO saved to Firestore using this key.
// ═══════════════════════════════════════════════════════════════════════════════

class PostCard extends StatefulWidget {
  final Map<String, dynamic> post;

  const PostCard({super.key, required this.post});

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard>
    with SingleTickerProviderStateMixin {

  // Service that handles all Firestore reads/writes for reactions and likes
  final _postService = PostService();

  // ── REACTION STATE ────────────────────────────────────────────────────────────
  // _myReaction  : the currently active reaction for this user on this post
  //                null means no reaction (shows default heart icon)
  // _showSplash  : true briefly after reacting to show the big character animation
  // _isLoadingReaction : true while we're fetching the reaction from Firestore
  //                      shows a small spinner so the button doesn't flicker
  AnimeReaction? _myReaction;
  bool _showSplash = false;
  bool _isLoadingReaction = true;

  // ── DOUBLE-TAP ANIMATION ──────────────────────────────────────────────────────
  // These handle the big white heart that bursts on screen when you double-tap
  late AnimationController _dtCtrl;
  late Animation<double> _dtAnim;
  bool _showDtHeart = false;

  // ── HELPERS ───────────────────────────────────────────────────────────────────
  // Current user's UID (empty string if not logged in)
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  // True if this is a demo/static post (Tanjiro, Baki etc.) vs a real Firestore post
  bool get _isStatic => widget.post['isStatic'] == true;

  // The raw likes array (list of UIDs) — only used for real posts
  List get _likes => widget.post['likes'] ?? [];

  // ── POST ID ───────────────────────────────────────────────────────────────────
  // For real posts: the actual Firestore document ID
  // For static demo posts: we create a stable fake key like 'static_Tanjiro Kamado'
  // This key is used as the Firestore path for saving reactions:
  //   posts/static_Tanjiro Kamado/reactions/{uid}
  String get _postId {
    final id = widget.post['postId']?.toString() ?? '';
    if (id.isNotEmpty) return id; // real post — use actual ID
    // Static post — build a stable key from the username
    final username = widget.post['username']?.toString() ?? 'unknown';
    return 'static_$username';
  }

  @override
  void initState() {
    super.initState();

    // Set up the double-tap heart burst animation
    _dtCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _dtAnim = CurvedAnimation(parent: _dtCtrl, curve: Curves.elasticOut);

    // ── LOAD SAVED REACTION FROM FIRESTORE ────────────────────────────────────
    // This runs every time the widget is created (including after scrolling back)
    // It fetches whatever reaction this user previously saved for this post
    _loadReaction();
  }

  // ── _loadReaction ─────────────────────────────────────────────────────────────
  // Reads the saved reaction string from Firestore for this user + post.
  // Converts the string ("heart") back to the AnimeReaction enum value.
  //
  // Flow:
  //   Firestore: posts/{_postId}/reactions/{uid}.reaction = "heart"
  //   → saved = "heart"
  //   → parsed = AnimeReaction.heart   (enum lookup by name)
  //   → setState(_myReaction = AnimeReaction.heart)
  //   → UI shows Gojo.png reaction icon  ✓
  Future<void> _loadReaction() async {
    // Don't try to load if nobody is logged in
    if (_uid.isEmpty) {
      setState(() => _isLoadingReaction = false);
      return;
    }

    // Ask Firestore: "what reaction did THIS user save for THIS post?"
    final saved = await _postService.getReaction(_postId);
    if (!mounted) return; // widget was removed while we were waiting — stop here

    AnimeReaction? parsed;
    if (saved != null) {
      // Convert the saved string back to the enum
      // e.g. "heart" → AnimeReaction.heart
      try {
        parsed = AnimeReaction.values.firstWhere((e) => e.name == saved);
      } catch (_) {
        parsed = null; // unknown string — treat as no reaction
      }
    }

    // Update the UI with the loaded reaction (or null for no reaction)
    setState(() {
      _myReaction = parsed;
      _isLoadingReaction = false; // hide the loading spinner
    });
  }

  @override
  void dispose() {
    _dtCtrl.dispose();
    super.dispose();
  }

  // ── _onReactionChanged ────────────────────────────────────────────────────────
  // Called by AnimeReactionButton whenever the user picks or removes a reaction.
  // Does two things:
  //   1. Updates the UI immediately (setState)
  //   2. Saves the reaction to Firestore so it persists after scrolling
  //
  // reaction = null means the user un-reacted (tapped their active reaction again)
  void _onReactionChanged(AnimeReaction? reaction) {
    // Update the UI right away so it feels instant
    setState(() {
      _myReaction = reaction;
      if (reaction != null) _showSplash = true; // trigger character splash animation
    });

    // Save to Firestore — this is what makes it persist
    if (reaction != null) {
      // Save the reaction string e.g. "heart" to: posts/{postId}/reactions/{uid}
      _postService.setReaction(_postId, reaction.name);
    } else {
      // User un-reacted — delete their reaction doc from Firestore
      _postService.removeReaction(_postId);
    }

    // For real posts: also update the likes array and owner's totalLikes
    // (totalLikes drives the rank system — more likes = higher rank badge)
    // We skip this for static demo posts since they don't have real Firestore docs
    if (!_isStatic && _postId.isNotEmpty) {
      _postService.toggleLike(_postId);
    }
  }

  // ── _handleDoubleTap ──────────────────────────────────────────────────────────
  // Double-tapping the image auto-applies a "like" reaction (like Instagram)
  // and shows the white heart burst animation on the image
  void _handleDoubleTap() {
    // Only auto-like if they haven't already reacted
    if (_myReaction == null) {
      _onReactionChanged(AnimeReaction.like);
    }
    // Always show the white heart burst on double-tap for visual feedback
    setState(() => _showDtHeart = true);
    _dtCtrl.forward(from: 0).then((_) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) setState(() => _showDtHeart = false);
      });
    });
  }

  // ── _showPostMenu ─────────────────────────────────────────────────────────────
  // Opens a bottom sheet with post options.
  //
  // DELETE logic:
  //   - Only shown if the logged-in user owns this post (post['uid'] == _uid)
  //   - Static demo posts (isStatic:true) never show delete (they're hardcoded)
  //   - Asks for confirmation before deleting
  //   - Calls PostService.deletePost() which removes the Firestore doc and
  //     decrements the owner's postsCount
  void _showPostMenu(BuildContext context) {
    final t = AppTheme.of(context);

    // ── OWNER CHECK ──────────────────────────────────────────────────────────
    // Real Firebase posts: show Delete only if post['uid'] == logged-in uid
    // Static demo posts (Tanjiro, Baki etc.): show "Cannot delete" message
    //   because they live in AppTheme code, not in Firestore
    final postOwnerUid = widget.post['uid']?.toString() ?? '';
    final isOwner      = !_isStatic && _uid.isNotEmpty && postOwnerUid == _uid;
    final isMyPost     = _uid.isNotEmpty && postOwnerUid == _uid; // owns but may be static

    showModalBottomSheet(
      context: context,
      backgroundColor: t.bgCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 36, height: 4,
              decoration: BoxDecoration(
                  color: t.divider, borderRadius: BorderRadius.circular(2)),
            ),

            // ── DELETE (shown to post owner for real Firebase posts) ────────
            if (isOwner)
              ListTile(
                leading: Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.delete_outline,
                      color: Colors.red, size: 20),
                ),
                title: const Text('Delete Post',
                    style: TextStyle(
                        color: Colors.red, fontWeight: FontWeight.w700, fontSize: 15)),
                subtitle: Text('Permanently remove this post',
                    style: TextStyle(color: t.textSecondary, fontSize: 12)),
                onTap: () {
                  Navigator.pop(context);
                  _confirmDeletePost(context);
                },
              ),

            // ── INFO for static demo posts (cannot be deleted) ──────────────
            if (_isStatic)
              ListTile(
                leading: Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    color: t.textSecondary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.info_outline,
                      color: t.textSecondary, size: 20),
                ),
                title: Text('Demo Post',
                    style: TextStyle(
                        color: t.textPrimary, fontWeight: FontWeight.w600)),
                subtitle: Text('Static demo posts cannot be deleted',
                    style: TextStyle(color: t.textSecondary, fontSize: 12)),
              ),

            // ── SHARE ───────────────────────────────────────────────────────
            ListTile(
              leading: Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  color: t.purple.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.share_outlined, color: t.purple, size: 20),
              ),
              title: Text('Share Post',
                  style: TextStyle(
                      color: t.textPrimary, fontWeight: FontWeight.w600)),
              onTap: () => Navigator.pop(context),
            ),

            // ── REPORT ──────────────────────────────────────────────────────
            if (!isOwner)
              ListTile(
                leading: Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    color: t.gold.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.flag_outlined, color: t.gold, size: 20),
                ),
                title: Text('Report Post',
                    style: TextStyle(
                        color: t.textPrimary, fontWeight: FontWeight.w600)),
                onTap: () => Navigator.pop(context),
              ),

            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ── _confirmDeletePost ─────────────────────────────────────────────────────
  // Shows a confirmation dialog before permanently deleting the post.
  Future<void> _confirmDeletePost(BuildContext context) async {
    final t = AppTheme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: t.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete Post',
            style: TextStyle(
                color: Colors.red, fontWeight: FontWeight.w700)),
        content: Text(
          'Are you sure you want to delete this post? This action cannot be undone.',
          style: TextStyle(color: t.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel',
                style: TextStyle(color: t.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete',
                style: TextStyle(
                    color: Colors.red, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await _postService.deletePost(_postId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: const Text('Post deleted'),
            backgroundColor: t.bgCard,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Failed to delete: $e'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    final username = widget.post['username'] ?? '';
    final profileUrl = widget.post['profileImageUrl'] ?? '';
    final imageUrl    = widget.post['imageUrl'] ?? '';
    // imageBase64: used for web posts (avoids Firebase Storage CORS)
    final imageBase64 = widget.post['imageBase64'] as String? ?? '';
    final caption = widget.post['caption'] ?? '';

    // For static posts: show the hardcoded likes string (e.g. "12.4K")
    // For real posts: count the UIDs in the likes array
    final likesCount = _isStatic
        ? (widget.post['likes'] ?? '0').toString()
        : '${_likes.length}';
    final commentsCount = widget.post['commentsCount'] ?? 0;

    return Container(
      color: t.bgDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // ── POST HEADER (avatar + username + tag) ────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    gradient: t.storyGradient, // colored ring around avatar
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundImage: NetworkImage(profileUrl),
                    backgroundColor: t.bgCard,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(username,
                          style: TextStyle(
                              color: t.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13)),
                      // Anime series tag e.g. "#Demon Slayer"
                      if (widget.post['tag'] != null)
                        Text(widget.post['tag'],
                            style: TextStyle(color: t.purple, fontSize: 11)),
                    ],
                  ),
                ),
                // ── 3-DOT MENU ──────────────────────────────────────────
                // Shows delete option ONLY if the logged-in user owns this post.
                // Static demo posts (isStatic:true) cannot be deleted.
                GestureDetector(
                  onTap: () => _showPostMenu(context),
                  child: Icon(Icons.more_horiz, color: t.textSecondary),
                ),
              ],
            ),
          ),

          // ── POST IMAGE ───────────────────────────────────────────────────────
          // Double-tap triggers the like reaction + white heart animation
          GestureDetector(
            onDoubleTap: _handleDoubleTap,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AspectRatio(
                  aspectRatio: 1, // square image
                  child: imageBase64.isNotEmpty
                      ? Image.memory(
                    base64Decode(imageBase64),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        Container(color: t.bgCard, height: 300),
                  )
                      : Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        Container(color: t.bgCard, height: 300),
                  ),
                ),

                // Big anime character splash shown briefly after reacting
                // e.g. react with "heart" → Gojo.png pops up on the image
                if (_showSplash && _myReaction != null)
                  ReactionSplash(
                    reaction: _myReaction!,
                    onDone: () {
                      if (mounted) setState(() => _showSplash = false);
                    },
                  ),

                // White heart that bursts on double-tap
                if (_showDtHeart)
                  ScaleTransition(
                    scale: _dtAnim,
                    child: Icon(
                      Icons.favorite,
                      color: t.textSecondary,
                      size: 80,
                      shadows: const [
                        Shadow(color: Colors.black45, blurRadius: 10)
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // ── ACTION BAR (reaction button, comment, share, bookmark) ──────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [

                // ── REACTION BUTTON ─────────────────────────────────────────────
                // While loading from Firestore: shows a small spinner
                // After loaded: shows AnimeReactionButton with the saved reaction
                //
                // AnimeReactionButton behavior:
                //   • Tap        → toggle like on/off
                //   • Long press → open the reaction picker overlay
                //   • Hover (web)→ open the reaction picker after 400ms
                _isLoadingReaction
                    ? SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: t.purple))
                    : AnimeReactionButton(
                  currentReaction: _myReaction, // shows current reaction icon
                  onReactionChanged: _onReactionChanged, // called on any change
                ),

                const SizedBox(width: 16),

                // Comment button — opens CommentsScreen for this post
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CommentsScreen(postId: _postId),
                    ),
                  ),
                  child: Icon(Icons.chat_bubble_outline,
                      color: t.textPrimary, size: 24),
                ),

                const SizedBox(width: 16),
                Icon(Icons.send_outlined, color: t.textPrimary, size: 24),
                const Spacer(),

                // Bookmark/save button
                GestureDetector(
                  onTap: () {
                    if (!_isStatic) _postService.toggleSave(_postId);
                  },
                  child: Icon(Icons.bookmark_border,
                      color: t.textPrimary, size: 26),
                ),
              ],
            ),
          ),

          // ── LIKES COUNT ──────────────────────────────────────────────────────
          // Shows the reaction icon next to the count if the user has reacted
          // e.g.  [Gojo.png]  12.4K likes
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                if (_myReaction != null) ...[
                  // Show the small reaction character icon next to "likes"
                  Image.asset(
                    reactionDataFor(_myReaction!).asset,
                    width: 18,
                    height: 18,
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  '$likesCount likes',
                  style: TextStyle(
                      color: t.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13),
                ),
              ],
            ),
          ),

          // ── CAPTION ──────────────────────────────────────────────────────────
          if (caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: '$username ', // bold username
                      style: TextStyle(
                          color: t.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13),
                    ),
                    TextSpan(
                      text: caption, // normal weight caption text
                      style: TextStyle(color: t.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),

          // "View all X comments" link — only shown for real posts with comments
          if (!_isStatic && commentsCount > 0)
            Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              child: GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CommentsScreen(postId: _postId),
                  ),
                ),
                child: Text(
                  'View all $commentsCount comments',
                  style: TextStyle(color: t.textSecondary, fontSize: 12),
                ),
              ),
            ),

          const SizedBox(height: 12),
          Divider(color: t.divider, height: 0.5, thickness: 0.5),
        ],
      ),
    );
  }
}