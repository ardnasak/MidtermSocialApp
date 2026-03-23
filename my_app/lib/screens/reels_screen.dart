// ═══════════════════════════════════════════════════════════════════════════════
// REELS SCREEN — Fixed
//
// ── WHAT WAS BROKEN ──────────────────────────────────────────────────────────
//  1. Static Cloudinary reels disappeared on web — the old web "fix" replaced
//     VideoPlayerController with a play-button-snackbar fallback that broke
//     all the static reels and showed a useless URL popup.
//  2. "Tap to retry" kept showing — caused by bad initialization timing.
//
// ── THE REAL FIX ─────────────────────────────────────────────────────────────
//  The Cloudinary URLs in AppTheme.animeReels ARE valid mp4s that support CORS.
//  The problem was the video_player web plugin needs the src to be set BEFORE
//  calling initialize(). We fix this by:
//    1. Using VideoPlayerController.networkUrl() — correct for both web+mobile
//    2. Adding a small retry mechanism (3 attempts, 500ms apart) so if the
//       browser element isn't ready yet, it tries again
//    3. Keeping web and mobile on the SAME code path — no platform splits
//
// ── ALL STATIC REELS RESTORED ────────────────────────────────────────────────
//  AppTheme.animeReels (all 5 static Cloudinary reels) are shown first,
//  followed by any Firebase reels the user has posted via CreateReelScreen.
//
// ── REACTION SYSTEM ──────────────────────────────────────────────────────────
//  Same debounce + instant-UI pattern. Double-tap always forces Like/Naruto.
// ═══════════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:video_player/video_player.dart';
import '../app_theme.dart';
import '../services/post_service.dart';
import '../widgets/anime_reaction_bar.dart';
import 'create_reel_screen.dart';

class ReelsScreen extends StatefulWidget {
  const ReelsScreen({super.key});

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen>
    with AutomaticKeepAliveClientMixin {
  final _pageController = PageController();
  final _postService    = PostService();
  int _currentPage      = 0;

  // ── ALL REELS LIST ────────────────────────────────────────────────────────────
  // Starts with 5 static Cloudinary reels from AppTheme.animeReels.
  // Firebase reels (posted by users) are appended when the stream fires.
  List<Map<String, dynamic>> _allReels = [];
  StreamSubscription? _reelsSub;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _buildReelList();
  }

  void _buildReelList() {
    // Convert static reels (Map<String,String>) to Map<String,dynamic>
    // and tag them with isStatic:true so _ReelItem knows the reaction key
    final staticReels = AppTheme.animeReels
        .map((r) => <String, dynamic>{...r, 'isStatic': true})
        .toList();

    // Listen to Firebase reels and append them after the static ones
    _reelsSub = _postService.getReels().listen((snapshot) {
      final fbReels = snapshot.docs.map((doc) {
        final d = doc.data() as Map<String, dynamic>;
        return <String, dynamic>{...d, 'isStatic': false, 'docId': doc.id};
      }).toList();
      if (mounted) {
        setState(() => _allReels = [...staticReels, ...fbReels]);
      }
    });

    // Show static reels immediately while Firestore loads
    setState(() => _allReels = staticReels);
  }

  @override
  void dispose() {
    _reelsSub?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    super.build(context); // required by AutomaticKeepAliveClientMixin

    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: ShaderMask(
          shaderCallback: (b) => t.headerGradient.createShader(b),
          child: Text('Reels',
              style: TextStyle(
                  color: t.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 22)),
        ),
        centerTitle: true,
        actions: [
          // Camera icon → opens CreateReelScreen to post a new reel
          IconButton(
            icon: Icon(Icons.videocam_outlined, color: t.textPrimary),
            tooltip: 'Post a Reel',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const CreateReelScreen())),
          ),
        ],
      ),
      body: _allReels.isEmpty
          ? Center(child: CircularProgressIndicator(color: t.purple))
          : PageView.builder(
        controller:      _pageController,
        scrollDirection: Axis.vertical,
        itemCount:       _allReels.length,
        onPageChanged:   (i) => setState(() => _currentPage = i),
        itemBuilder: (_, i) => _ReelItem(
          reel:     _allReels[i],
          isActive: i == _currentPage,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ReelItem  —  one full-screen reel (video + overlays + reactions)
// ─────────────────────────────────────────────────────────────────────────────
class _ReelItem extends StatefulWidget {
  final Map<String, dynamic> reel;
  final bool isActive;
  const _ReelItem({required this.reel, required this.isActive});

  @override
  State<_ReelItem> createState() => _ReelItemState();
}

class _ReelItemState extends State<_ReelItem> with TickerProviderStateMixin {

  // ── VIDEO STATE ───────────────────────────────────────────────────────────────
  // Same code path for web and mobile — VideoPlayerController handles both.
  // On web: flutter/video_player uses an HTML <video> element internally.
  // On mobile: uses platform video player (ExoPlayer/AVPlayer).
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _isLoading     = false;
  bool _hasError      = false;
  bool _isPlaying     = false;
  int  _retryCount    = 0;       // tracks retries on init failure
  static const int _maxRetries = 3;

  // ── REACTION STATE ────────────────────────────────────────────────────────────
  // _myReaction is LOCAL state — updated instantly on every tap.
  // Firestore write is debounced 600ms after the last tap (no race conditions).
  AnimeReaction? _myReaction;
  bool   _isLoadingReaction = true;
  Timer? _firestoreDebounce;

  // ── DOUBLE-TAP ANIMATION ──────────────────────────────────────────────────────
  // Shows Naruto.png bounce pop on every double-tap.
  // forward(from:0) restarts the animation — spam-safe.
  late AnimationController _dtCtrl;
  late Animation<double>   _dtAnim;
  bool _showDtPng = false;

  final _postService = PostService();

  // ── REEL ID (reaction Firestore key) ─────────────────────────────────────────
  // Static reels:   'reel_{username}'   e.g. 'reel_reels.anime'
  // Firebase reels: the Firestore document ID
  String get _reelId {
    if (widget.reel['isStatic'] == true) {
      return 'reel_${widget.reel['username'] ?? 'unknown'}';
    }
    return widget.reel['docId'] ?? widget.reel['reelId'] ?? 'reel_unknown';
  }

  @override
  void initState() {
    super.initState();

    // Double-tap Naruto PNG bounce animation
    _dtCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _dtAnim = CurvedAnimation(parent: _dtCtrl, curve: Curves.elasticOut);

    // Only load video when this reel is the active (visible) one
    if (widget.isActive) { _initVideo(); }

    // Restore saved reaction from Firestore
    _loadReaction();
  }

  // ── _initVideo ────────────────────────────────────────────────────────────────
  // Initializes VideoPlayerController for the reel's video URL.
  //
  // WHY THE RETRY LOOP:
  //   On Flutter Web, the <video> HTML element sometimes isn't ready in the
  //   DOM when initialize() is first called, causing it to throw immediately.
  //   Retrying after a short delay (500ms) gives the browser time to register
  //   the element. In testing, 1-2 retries are enough for Cloudinary URLs.
  //
  // TIMEOUT: 15 seconds per attempt — prevents hanging on slow connections.
  Future<void> _initVideo() async {
    if (_isLoading || _isInitialized) return;
    setState(() { _isLoading = true; _hasError = false; });

    final url = (widget.reel['videoUrl'] ?? '').toString();
    if (url.isEmpty) {
      setState(() { _isLoading = false; _hasError = true; });
      return;
    }

    while (_retryCount <= _maxRetries) {
      try {
        // Small delay on retries — gives the browser video element time to init
        if (_retryCount > 0) {
          await Future.delayed(Duration(milliseconds: 500 * _retryCount));
        }

        final ctrl = VideoPlayerController.networkUrl(Uri.parse(url));

        await ctrl.initialize().timeout(
          const Duration(seconds: 15),
          onTimeout: () => throw Exception('Video init timed out'),
        );

        if (!mounted) { ctrl.dispose(); return; }

        ctrl.setLooping(true);
        _controller = ctrl;

        if (widget.isActive) {
          await _controller!.play();
          setState(() {
            _isInitialized = true;
            _isLoading     = false;
            _isPlaying     = true;
          });
        } else {
          setState(() { _isInitialized = true; _isLoading = false; });
        }
        return; // SUCCESS — exit the retry loop

      } catch (e) {
        _retryCount++;
        _controller?.dispose();
        _controller = null;

        if (_retryCount > _maxRetries) {
          // All retries exhausted — show error state
          if (mounted) setState(() { _isLoading = false; _hasError = true; });
          return;
        }
        // Otherwise loop and retry
      }
    }
  }

  @override
  void didUpdateWidget(_ReelItem old) {
    super.didUpdateWidget(old);

    if (widget.isActive && !old.isActive) {
      // Reel scrolled INTO view
      if (!_isInitialized) {
        _retryCount = 0; // reset retry counter for fresh init
        _initVideo();
      } else if (_controller != null) {
        _controller!.play();
        setState(() => _isPlaying = true);
      }
    } else if (!widget.isActive && old.isActive) {
      // Reel scrolled OUT of view — pause and reset to start
      _controller?.pause();
      _controller?.seekTo(Duration.zero);
      setState(() => _isPlaying = false);
    }
  }

  // ── _loadReaction ─────────────────────────────────────────────────────────────
  // ONE Firestore read on mount. Converts "like" → AnimeReaction.like.
  Future<void> _loadReaction() async {
    final saved = await _postService.getReaction(_reelId);
    if (!mounted) return;
    AnimeReaction? parsed;
    if (saved != null) {
      try {
        parsed = AnimeReaction.values.firstWhere((e) => e.name == saved);
      } catch (_) {}
    }
    setState(() { _myReaction = parsed; _isLoadingReaction = false; });
  }

  // ── _showReelMenu ──────────────────────────────────────────────────────────────
  // Opens a bottom sheet with reel options (⋮ button).
  //
  // DELETE logic:
  //   - Only shown if the logged-in user owns this reel
  //   - Static reels (isStatic:true) never show delete — they're hardcoded data
  //   - Firebase reels: owner check via reel['uid'] == currentUser.uid
  //   - Calls PostService.deleteReel(docId) which removes the Firestore doc
  //   - The ReelsScreen stream fires automatically → reel disappears from list
  void _showReelMenu(BuildContext context) {
    final t            = AppTheme.of(context);
    final currentUid   = FirebaseAuth.instance.currentUser?.uid ?? '';
    final reelOwnerUid = widget.reel['uid']?.toString() ?? '';
    final isStatic     = widget.reel['isStatic'] == true;
    // canDelete = true only for Firebase reels you own (not static/demo reels)
    final canDelete    = !isStatic && currentUid.isNotEmpty
        && reelOwnerUid == currentUid;
    final docId        = widget.reel['docId']?.toString() ?? '';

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

            // ── DELETE (shown only to reel owner for Firebase reels) ────────
            if (canDelete)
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
                title: const Text('Delete Reel',
                    style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w700,
                        fontSize: 15)),
                subtitle: Text('Permanently remove this reel',
                    style: TextStyle(color: t.textSecondary, fontSize: 12)),
                onTap: () {
                  Navigator.pop(context);
                  _confirmDeleteReel(context, docId);
                },
              ),

            // ── INFO for static demo reels (cannot be deleted) ──────────────
            if (isStatic)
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
                title: Text('Demo Reel',
                    style: TextStyle(
                        color: t.textPrimary, fontWeight: FontWeight.w600)),
                subtitle: Text('Static demo reels cannot be deleted',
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
              title: Text('Share Reel',
                  style: TextStyle(
                      color: t.textPrimary, fontWeight: FontWeight.w600)),
              onTap: () => Navigator.pop(context),
            ),

            // ── REPORT (shown only for reels you don't own) ─────────────────
            if (!canDelete)
              ListTile(
                leading: Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    color: t.gold.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.flag_outlined, color: t.gold, size: 20),
                ),
                title: Text('Report Reel',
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

  // ── _confirmDeleteReel ─────────────────────────────────────────────────────
  // Shows a confirmation dialog then deletes the reel from Firestore.
  // The ReelsScreen stream listener fires automatically and removes the
  // deleted reel from _allReels, so the PageView updates itself.
  Future<void> _confirmDeleteReel(BuildContext context, String docId) async {
    final t = AppTheme.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: t.bgCard,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Reel',
            style: TextStyle(
                color: Colors.red, fontWeight: FontWeight.w700)),
        content: Text(
          'Are you sure you want to delete this reel? This action cannot be undone.',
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
        await _postService.deleteReel(docId);
        // No need to call setState — ReelsScreen stream fires automatically
        // and rebuilds _allReels without this reel
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: const Text('Reel deleted'),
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
  void dispose() {
    _firestoreDebounce?.cancel();
    _dtCtrl.dispose();
    _controller?.dispose();
    super.dispose();
  }

  // ── _togglePlay ───────────────────────────────────────────────────────────────
  // Single tap = play / pause toggle
  void _togglePlay() {
    if (!_isInitialized || _controller == null) return;
    setState(() => _isPlaying = !_isPlaying);
    _isPlaying ? _controller!.play() : _controller!.pause();
  }

  // ── _onReactionChanged ────────────────────────────────────────────────────────
  // Step 1: Instant UI update via setState (zero lag)
  // Step 2: Debounced Firestore write — ONE write per session, 600ms after last tap
  void _onReactionChanged(AnimeReaction? reaction) {
    setState(() => _myReaction = reaction);
    _firestoreDebounce?.cancel();
    _firestoreDebounce = Timer(const Duration(milliseconds: 600), () {
      if (reaction != null) {
        _postService.setReaction(_reelId, reaction.name);
      } else {
        _postService.removeReaction(_reelId);
      }
    });
  }

  // ── _handleDoubleTap ──────────────────────────────────────────────────────────
  // ALWAYS forces AnimeReaction.like (Naruto.png) — no null guard.
  // Animation restarts from 0 each tap so spam is handled cleanly.
  void _handleDoubleTap() {
    _onReactionChanged(AnimeReaction.like);
    setState(() => _showDtPng = true);
    _dtCtrl.forward(from: 0).then((_) {
      Future.delayed(const Duration(milliseconds: 250), () {
        if (mounted) setState(() => _showDtPng = false);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);

    final username     = widget.reel['username']?.toString()     ?? '';
    final thumbnailUrl = widget.reel['thumbnailUrl']?.toString() ?? '';
    final caption      = widget.reel['caption']?.toString()      ?? '';
    final likes        = widget.reel['likes'];
    final likesDisplay    = likes is List
        ? '${likes.length}'
        : (likes?.toString() ?? '0');
    final commentsDisplay = widget.reel['comments']?.toString() ?? '0';

    return GestureDetector(
      onTap:       _togglePlay,
      onDoubleTap: _handleDoubleTap,
      child: Stack(
        fit: StackFit.expand,
        children: [

          // ── THUMBNAIL (always shown as background) ────────────────────────
          // Shown before video loads and as a fallback on error
          if (thumbnailUrl.isNotEmpty)
            Image.network(
              thumbnailUrl,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, __, ___) =>
                  Container(color: const Color(0xFF12121A)),
            )
          else
            Container(color: const Color(0xFF12121A)),

          // ── VIDEO PLAYER ──────────────────────────────────────────────────
          // Shown once initialized, covers the thumbnail.
          // Works on both web (HTML <video> element) and mobile.
          if (_isInitialized && !_hasError && _controller != null)
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width:  _controller!.value.size.width,
                  height: _controller!.value.size.height,
                  child:  VideoPlayer(_controller!),
                ),
              ),
            ),

          // ── GRADIENT OVERLAY ──────────────────────────────────────────────
          // Dark fade at the bottom so text/buttons are readable
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.transparent, Colors.black87],
                stops: [0.4, 1.0],
                begin: Alignment.topCenter,
                end:   Alignment.bottomCenter,
              ),
            ),
          ),

          // ── LOADING INDICATOR ─────────────────────────────────────────────
          if (_isLoading)
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                    color: Colors.black38, shape: BoxShape.circle),
                child: const CircularProgressIndicator(
                    color: Color(0xFF7C4DFF), strokeWidth: 3),
              ),
            ),

          // ── ERROR STATE ───────────────────────────────────────────────────
          if (_hasError)
            Center(
              child: GestureDetector(
                onTap: () {
                  // Reset and retry from scratch
                  setState(() {
                    _hasError      = false;
                    _isInitialized = false;
                    _retryCount    = 0;
                  });
                  _initVideo();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(24)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.refresh, color: t.textSecondary, size: 18),
                    const SizedBox(width: 8),
                    Text('Tap to retry',
                        style: TextStyle(
                            color: t.textSecondary, fontSize: 13)),
                  ]),
                ),
              ),
            ),

          // ── PAUSE INDICATOR ───────────────────────────────────────────────
          // Shown when video is initialized but paused (user tapped to pause)
          if (!_isPlaying && _isInitialized && !_hasError && !_isLoading)
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                    color: Colors.black45, shape: BoxShape.circle),
                child:
                Icon(Icons.play_arrow, color: t.textPrimary, size: 56),
              ),
            ),

          // ── DOUBLE-TAP NARUTO PNG BURST ───────────────────────────────────
          // Shows on every double-tap — always Naruto.png (Like reaction asset)
          if (_showDtPng)
            Center(
              child: ScaleTransition(
                scale: _dtAnim,
                child: Image.asset(
                  reactionDataFor(AnimeReaction.like).asset, // Naruto.png
                  width: 130,
                  height: 130,
                ),
              ),
            ),

          // ── RIGHT SIDEBAR ACTIONS ─────────────────────────────────────────
          // Reaction button | Likes count | Comments | Share | More
          Positioned(
            right: 12,
            bottom: 120,
            child: Column(
              children: [

                // Reaction button — instant UI, debounced Firestore write
                _isLoadingReaction
                    ? SizedBox(
                    width: 44,
                    height: 44,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: t.purple))
                    : AnimeReactionButton(
                  currentReaction: _myReaction,
                  compact: true,
                  onReactionChanged: _onReactionChanged,
                ),

                // Likes count
                Text(
                  likesDisplay,
                  style: TextStyle(
                      color: t.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 20),

                _SideAction(
                  icon:  Icons.chat_bubble_outline,
                  label: commentsDisplay,
                  onTap: () {},
                ),
                const SizedBox(height: 20),
                _SideAction(
                  icon:  Icons.send_outlined,
                  label: 'Share',
                  onTap: () {},
                ),
                const SizedBox(height: 20),
                _SideAction(
                  icon:  Icons.more_vert,
                  label: '',
                  onTap: () => _showReelMenu(context),
                ),
              ],
            ),
          ),

          // ── BOTTOM INFO ───────────────────────────────────────────────────
          // Username + Follow button + caption + audio info
          Positioned(
            left:   14,
            right:  80,
            bottom: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                          gradient: t.storyGradient,
                          shape: BoxShape.circle),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundImage: thumbnailUrl.isNotEmpty
                            ? NetworkImage(thumbnailUrl)
                            : null,
                        backgroundColor: t.bgCard,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '@$username',
                      style: TextStyle(
                          color: t.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                          border:
                          Border.all(color: t.textPrimary, width: 1.5),
                          borderRadius: BorderRadius.circular(6)),
                      child: Text(
                        'Follow',
                        style: TextStyle(
                            color: t.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (caption.isNotEmpty)
                  Text(
                    caption,
                    style: TextStyle(color: t.textPrimary, fontSize: 13),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 8),
                Row(children: [
                  Icon(Icons.music_note, color: t.textPrimary, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    'Anime OST - Original Audio',
                    style: TextStyle(color: t.textSecondary, fontSize: 12),
                  ),
                ]),
              ],
            ),
          ),

          // ── VIDEO PROGRESS BAR ────────────────────────────────────────────
          if (_isInitialized && _controller != null)
            Positioned(
              bottom: 0,
              left:   0,
              right:  0,
              child: VideoProgressIndicator(
                _controller!,
                allowScrubbing: true,
                colors: VideoProgressColors(
                  playedColor:     t.purple,
                  bufferedColor:   Colors.white30,
                  backgroundColor: Colors.white12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _SideAction — icon + label button in the right sidebar
// ─────────────────────────────────────────────────────────────────────────────
class _SideAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  const _SideAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(children: [
        Icon(icon, color: color, size: 30),
        if (label.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ],
      ]),
    );
  }
}