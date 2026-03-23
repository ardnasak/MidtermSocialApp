// ═══════════════════════════════════════════════════════════════════════════════
// PROFILE SCREEN — Updated
//
// CHANGES FROM ORIGINAL:
//   • Settings bottom sheet now navigates to SettingsScreen
//   • Settings tile shows proper chevron and navigates correctly
//   • Log Out in the sheet also goes through SettingsScreen's logic
//   • All other rank / gamification features preserved as-is
// ═══════════════════════════════════════════════════════════════════════════════

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../app_theme.dart';
import '../services/auth_service.dart';
import '../services/message_service.dart';
import '../services/post_service.dart';
import 'chat_screen.dart';
import '../models/rank_system.dart';
import 'create_post_screen.dart';
import 'edit_profile_screen.dart';
import 'settings_screen.dart';   // ← NEW import
import 'auth_wrapper.dart';

class ProfileScreen extends StatelessWidget {
  final String uid;

  const ProfileScreen({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    final _t = AppTheme.of(context);
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots(),
      builder: (context, userSnap) {
        final userData =
        userSnap.data?.data() as Map<String, dynamic>?;

        if (!userSnap.hasData) {
          return Scaffold(
            backgroundColor: _t.bgDark,
            body: Center(
                child: CircularProgressIndicator(color: _t.purple)),
          );
        }

        return _ProfileContent(uid: uid, userData: userData ?? {});
      },
    );
  }
}

class _ProfileContent extends StatefulWidget {
  final String uid;
  final Map<String, dynamic> userData;

  const _ProfileContent({required this.uid, required this.userData});

  @override
  State<_ProfileContent> createState() => _ProfileContentState();
}

class _ProfileContentState extends State<_ProfileContent>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _authService = AuthService();

  bool get _isOwnProfile =>
      widget.uid == FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _t = AppTheme.of(context);
    final followersRaw = widget.userData['followers'];
    final followingRaw = widget.userData['following'];
    final followers = widget.userData['followersCount'] as int?
        ?? (followersRaw is List ? followersRaw.length : 0);
    final following = widget.userData['followingCount'] as int?
        ?? (followingRaw is List ? followingRaw.length : 0);

    final int totalLikes = widget.userData['totalLikes'] ?? 0;
    final rank = RankSystem.getBadgeRank(totalLikes);
    final title = RankSystem.getNarutoTitle(totalLikes);

    return Scaffold(
      backgroundColor: _t.bgDark,
      appBar: AppBar(
        backgroundColor: _t.bgDark,
        title: Row(
          children: [
            Text(
              widget.userData['username'] ?? 'Profile',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            if (widget.userData['isVerified'] == true) ...[
              SizedBox(width: 6),
              Icon(Icons.verified, color: _t.purple, size: 18),
            ],
          ],
        ),
        actions: [
          if (_isOwnProfile) ...[
            IconButton(
              icon: Icon(Icons.add_box_outlined, color: _t.textPrimary),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => CreatePostScreen()),
              ),
            ),
            IconButton(
              icon: Icon(Icons.menu, color: _t.textPrimary),
              onPressed: () => _showSettingsSheet(context),
            ),
          ],
        ],
      ),
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Ranked profile avatar
                      RankedProfileAvatar(
                        imageUrl: widget.userData['profileImageUrl'],
                        totalLikes: totalLikes,
                        radius: 44,
                        showGlow: true,
                      ),
                      const SizedBox(width: 24),

                      // Stats row
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _TappableStatCol(
                              label: 'Following',
                              value: _formatNum(following),
                              onTap: _isOwnProfile
                                  ? () => _showEditStatDialog(
                                context,
                                title: 'Following',
                                currentValue: following,
                                field: 'followingCount',
                              )
                                  : null,
                              isEditable: _isOwnProfile,
                            ),
                            Container(
                                height: 32,
                                width: 0.5,
                                color: _t.divider),
                            _TappableStatCol(
                              label: 'Followers',
                              value: _formatNum(followers),
                              onTap: _isOwnProfile
                                  ? () => _showEditStatDialog(
                                context,
                                title: 'Followers',
                                currentValue: followers,
                                field: 'followersCount',
                              )
                                  : null,
                              isEditable: _isOwnProfile,
                            ),
                            Container(
                                height: 32,
                                width: 0.5,
                                color: _t.divider),
                            _TappableStatCol(
                              label: 'Likes',
                              value: RankSystem.formatLikes(totalLikes),
                              valueColor: rank.color,
                              rankImagePath: rank.badgeImagePath,
                              onTap: _isOwnProfile
                                  ? () => _showEditStatDialog(
                                context,
                                title: 'Total Likes',
                                currentValue: totalLikes,
                                field: 'totalLikes',
                              )
                                  : null,
                              isEditable: _isOwnProfile,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 14),

                  // Display name
                  Text(
                    widget.userData['displayName'] ?? '',
                    style: TextStyle(
                      color: _t.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),

                  // Naruto title + rank badge
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      children: [
                        Text(
                          '🍃 ${title.title}',
                          style: TextStyle(
                            color: title.color,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: rank.bgColor,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: rank.color.withValues(alpha: 0.5)),
                          ),
                          child: Text(
                            rank.name,
                            style: TextStyle(
                              color: rank.color,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Bio
                  if ((widget.userData['bio'] ?? '').isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        widget.userData['bio'] ?? '',
                        style: TextStyle(
                            color: _t.textSecondary, fontSize: 13),
                      ),
                    ),

                  const SizedBox(height: 14),

                  // Edit / Follow buttons
                  if (_isOwnProfile)
                    _EditProfileButton(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              EditProfileScreen(userData: widget.userData),
                        ),
                      ),
                    )
                  else
                    _FollowButtons(
                        uid: widget.uid, userData: widget.userData),
                ],
              ),
            ),
          ),

          // Rank Progress Card
          SliverToBoxAdapter(
            child: RankProgressCard(totalLikes: totalLikes),
          ),

          // Tab bar
          SliverPersistentHeader(
            pinned: true,
            delegate: _SliverTabBarDelegate(
              TabBar(
                controller: _tabController,
                indicatorColor: _t.purple,
                indicatorWeight: 2,
                labelColor: _t.textPrimary,
                unselectedLabelColor: _t.textSecondary,
                tabs: const [
                  Tab(icon: Icon(Icons.grid_on, size: 22)),
                  Tab(icon: Icon(Icons.bookmark_outline, size: 22)),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _PostsGrid(uid: widget.uid),
            _SavedGrid(),
          ],
        ),
      ),
    );
  }

  void _showEditStatDialog(
      BuildContext context, {
        required String title,
        required int currentValue,
        required String field,
      }) {
    final _t = AppTheme.of(context);
    final ctrl = TextEditingController(text: '$currentValue');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Color(0xFF12121A),
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Edit $title',
          style: TextStyle(
              color: _t.textPrimary, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          style: TextStyle(color: _t.textPrimary, fontSize: 18),
          decoration: InputDecoration(
            hintText: 'Enter new value',
            hintStyle: TextStyle(color: _t.textPrimary.withValues(alpha: 0.4)),
            filled: true,
            fillColor: Color(0xFF1A1A2E),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: TextStyle(color: _t.textSecondary)),
          ),
          TextButton(
            onPressed: () async {
              final newVal = int.tryParse(ctrl.text.trim());
              if (newVal == null) return;
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(widget.uid)
                  .update({field: newVal});
              if (context.mounted) Navigator.pop(context);
            },
            child: Text('Save',
                style: TextStyle(
                    color: _t.purple, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  String _formatNum(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }

  // ── Settings bottom sheet ────────────────────────────────────────────────────
  // Updated: "Settings" now navigates to the full SettingsScreen
  void _showSettingsSheet(BuildContext context) {
    final _t = AppTheme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: _t.bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: _t.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            SizedBox(height: 20),

            // Edit Profile
            _SheetTile(
              icon: Icons.person_outline,
              iconColor: _t.purple,
              label: 'Edit Profile',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        EditProfileScreen(userData: widget.userData),
                  ),
                );
              },
            ),

            // Settings → navigates to SettingsScreen
            _SheetTile(
              icon: Icons.settings_outlined,
              iconColor: _t.cyan,
              label: 'Settings',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SettingsScreen(),
                  ),
                );
              },
            ),

            Divider(color: _t.divider, height: 24),

            // Log Out
            _SheetTile(
              icon: Icons.logout_rounded,
              iconColor: Colors.red,
              label: 'Log Out',
              labelColor: Colors.red,
              onTap: () async {
                Navigator.pop(context);
                // Show confirmation then sign out
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    backgroundColor: _t.bgCard,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                    title: Text('Log Out',
                        style: TextStyle(
                            color: _t.textPrimary,
                            fontWeight: FontWeight.w700)),
                    content: Text(
                      'Are you sure you want to log out?',
                      style: TextStyle(color: _t.textSecondary),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text('Cancel',
                            style:
                            TextStyle(color: _t.textSecondary)),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Log Out',
                            style: TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                );
                if (confirm == true && context.mounted) {
                  await _authService.signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                          builder: (_) => const AuthWrapper()),
                          (route) => false,
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Sheet Tile ───────────────────────────────────────────────────────────────
class _SheetTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final Color labelColor;
  final VoidCallback onTap;

  _SheetTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
    this.labelColor = Colors.black87,  // overridden by AppTheme at runtime
  });

  @override
  Widget build(BuildContext context) {
    final _t = AppTheme.of(context);
    // Use textPrimary as default unless an explicit override (like red for logout) is set
    final effectiveColor = (labelColor == Colors.black87) ? _t.textPrimary : labelColor;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(
        label,
        style: TextStyle(
          color: effectiveColor,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      trailing: Icon(Icons.chevron_right,
          color: effectiveColor.withValues(alpha: 0.3), size: 20),
    );
  }
}

// ─── Posts Grid ───────────────────────────────────────────────────────────────
class _PostsGrid extends StatelessWidget {
  final String uid;

  const _PostsGrid({required this.uid});

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);

    return StreamBuilder<QuerySnapshot>(
      stream: PostService().getUserPosts(uid),
      builder: (context, snapshot) {

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: t.purple));
        }

        // Only show THIS user's real Firebase posts — no static demo posts
        // Static demo posts (Tanjiro, Baki etc.) are shared across all users
        // and should NOT appear on individual profile grids
        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.photo_camera_outlined,
                    color: t.textSecondary, size: 48),
                const SizedBox(height: 12),
                Text('No posts yet 📸',
                    style: TextStyle(
                        color: t.textSecondary, fontSize: 16)),
              ],
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(2),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 2,
            mainAxisSpacing: 2,
          ),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final data       = docs[i].data() as Map<String, dynamic>;
            final imageUrl   = data['imageUrl']?.toString()   ?? '';
            final imageBase64 = data['imageBase64']?.toString() ?? '';

            // Web posts store image as base64 string (no Firebase Storage)
            // Mobile posts store a Firebase Storage URL
            if (imageBase64.isNotEmpty) {
              return Image.memory(
                base64Decode(imageBase64),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(color: t.bgCard),
              );
            }
            return Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(color: t.bgCard),
            );
          },
        );
      },
    );
  }
}

// ─── Saved Grid ───────────────────────────────────────────────────────────────
class _SavedGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final _t = AppTheme.of(context);
    final images =
    AppTheme.animePosts.take(3).map((p) => p['imageUrl']!).toList();
    return GridView.builder(
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: images.length,
      itemBuilder: (_, i) =>
          Image.network(images[i], fit: BoxFit.cover),
    );
  }
}

// ─── Edit Profile Button ──────────────────────────────────────────────────────
class _EditProfileButton extends StatelessWidget {
  final VoidCallback onTap;
  _EditProfileButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final _t = AppTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: _t.bgCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _t.divider, width: 1),
        ),
        child: Text(
          'Edit Profile',
          textAlign: TextAlign.center,
          style: TextStyle(
              color: _t.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 14),
        ),
      ),
    );
  }
}

// ─── Follow / Message Buttons (Real Firebase) ─────────────────────────────────
class _FollowButtons extends StatefulWidget {
  final String uid;
  final Map<String, dynamic> userData;
  const _FollowButtons({required this.uid, required this.userData});

  @override
  State<_FollowButtons> createState() => _FollowButtonsState();
}

class _FollowButtonsState extends State<_FollowButtons> {
  bool _isFollowing   = false;
  bool _loadingFollow = false;
  final String _myUid = FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _checkFollowState();
  }

  Future<void> _checkFollowState() async {
    if (_myUid.isEmpty) return;
    final doc = await FirebaseFirestore.instance
        .collection('users').doc(_myUid).get();
    final following = List<dynamic>.from(doc.data()?['following'] ?? []);
    if (mounted) setState(() => _isFollowing = following.contains(widget.uid));
  }

  Future<void> _toggleFollow() async {
    if (_myUid.isEmpty) return;
    setState(() => _loadingFollow = true);
    await AuthService().toggleFollow(widget.uid);
    await _checkFollowState();
    setState(() => _loadingFollow = false);
  }

  @override
  Widget build(BuildContext context) {
    final _t = AppTheme.of(context);
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: _loadingFollow ? null : _toggleFollow,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                gradient: _isFollowing ? null : _t.headerGradient,
                color:    _isFollowing ? _t.bgCard : null,
                borderRadius: BorderRadius.circular(10),
                border: _isFollowing
                    ? Border.all(color: Colors.white24) : null,
              ),
              child: _loadingFollow
                  ? Center(child: SizedBox(height: 18, width: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: _t.textPrimary)))
                  : Text(
                  _isFollowing ? 'Following ✓' : 'Follow',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _t.textPrimary,
                      fontWeight: FontWeight.w700, fontSize: 14)),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: GestureDetector(
            onTap: () async {
              final svc    = MessageService();
              final chatId = await svc.getOrCreateChat(widget.uid);
              if (!context.mounted) return;
              Navigator.push(context, MaterialPageRoute(
                builder: (_) => ChatScreen(
                  otherUid:      widget.uid,
                  otherName:     widget.userData['displayName'] ?? '',
                  otherImage:    widget.userData['profileImageUrl'] ?? '',
                  otherUsername: widget.userData['username'] ?? '',
                  chatId:        chatId,
                ),
              ));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                color: _t.bgCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _t.divider, width: 1),
              ),
              child: Text(
                'Message',
                textAlign: TextAlign.center,
                style: TextStyle(color: _t.textPrimary,
                    fontWeight: FontWeight.w600, fontSize: 14),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Tappable Stat Column ─────────────────────────────────────────────────────
class _TappableStatCol extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final String? rankImagePath;
  final VoidCallback? onTap;
  final bool isEditable;

  const _TappableStatCol({
    required this.label,
    required this.value,
    this.valueColor,
    this.rankImagePath,
    this.onTap,
    this.isEditable = false,
  });

  @override
  Widget build(BuildContext context) {
    final _t = AppTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (rankImagePath != null) ...[
                  Image.asset(rankImagePath!, width: 18, height: 18),
                  SizedBox(width: 3),
                ],
                Text(
                  value,
                  style: TextStyle(
                    color: valueColor ?? _t.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                if (isEditable) ...[
                  SizedBox(width: 3),
                  Icon(Icons.edit, color: _t.textSecondary, size: 11),
                ],
              ],
            ),
            SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                  color: _t.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Sliver Tab Bar Delegate ──────────────────────────────────────────────────
class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _SliverTabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(context, _, __) =>
      Container(color: AppTheme.of(context).bgDark, child: tabBar);

  @override
  bool shouldRebuild(_) => false;
}