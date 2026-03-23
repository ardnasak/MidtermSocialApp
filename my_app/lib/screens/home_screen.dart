import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../app_theme.dart';
// FIX: "PostService defined in two libraries" error.
// post_card.dart imports post_service.dart, which causes Dart to see PostService
// exposed from BOTH 'widgets/post_card.dart' and 'services/post_service.dart'.
// Using 'as svc' gives post_service.dart its own namespace so there's no clash.
import '../services/post_service.dart' as svc;
import '../widgets/post_card.dart';
import '../widgets/story_ring.dart';
import 'story_viewer_screen.dart';
import 'create_story_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatelessWidget {
  HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Scaffold(
      backgroundColor: t.bgDark,
      appBar: _buildAppBar(context),
      body: RefreshIndicator(
        color: t.purple,
        backgroundColor: t.bgCard,
        onRefresh: () async => await Future.delayed(Duration(seconds: 1)),
        child: CustomScrollView(
          slivers: [
            // Stories section
            SliverToBoxAdapter(child: const _StoriesSection()),

            // Divider
            SliverToBoxAdapter(
              child: Container(
                height: 0.5,
                color: t.divider,
                margin: const EdgeInsets.symmetric(vertical: 4),
              ),
            ),

            // Posts feed
            const _PostsFeed(),
          ],
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    final t = AppTheme.of(context);
    return AppBar(
      backgroundColor: t.bgDark,
      title: ShaderMask(
        shaderCallback: (b) => t.headerGradient.createShader(b),
        child: Text(
          'AniGram',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: t.textPrimary,
            letterSpacing: 1,
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.notifications_outlined, color: t.textPrimary),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => NotificationsScreen()),
          ),
        ),
        IconButton(
          icon: Icon(Icons.person_outline, color: t.textPrimary),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProfileScreen(
                uid: FirebaseAuth.instance.currentUser!.uid,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StoriesSection extends StatelessWidget {
  const _StoriesSection();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 105,
      child: StreamBuilder<QuerySnapshot>(
        stream: svc.PostService().getStories(),
        builder: (context, snapshot) {
          final staticStories = AppTheme.animeStories;

          return ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            children: [
              // Your story button
              const _YourStoryButton(),

              // Static anime stories
              ...staticStories.map((story) => StoryRing(
                username: story['username']!,
                imageUrl: story['imageUrl']!,
                onTap: () => _openStoryViewer(context, staticStories, staticStories.indexOf(story)),
              )),

              // Firebase stories
              if (snapshot.hasData)
                ...snapshot.data!.docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return StoryRing(
                    username: data['username'] ?? '',
                    imageUrl: data['profileImageUrl'] ?? '',
                    onTap: () {},
                  );
                }),
            ],
          );
        },
      ),
    );
  }

  void _openStoryViewer(BuildContext context, List<Map<String, String>> stories, int index) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => StoryViewerScreen(
          stories: stories
              .map((s) => {
            'username': s['username'],
            'profileImageUrl': s['imageUrl'],
            'imageUrl': s['imageUrl'],
            'timeAgo': '2h ago',
          })
              .toList(),
          initialIndex: index,
        ),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }
}

class _YourStoryButton extends StatelessWidget {
  const _YourStoryButton();

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CreateStoryScreen()),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          children: [
            Stack(
              children: [
                // Load profile picture from Firestore
                StreamBuilder<DocumentSnapshot>(
                  stream: uid != null
                      ? FirebaseFirestore.instance
                      .collection('users')
                      .doc(uid)
                      .snapshots()
                      : Stream.empty(),
                  builder: (context, snapshot) {
                    final data =
                    snapshot.data?.data() as Map<String, dynamic>?;
                    final imageUrl = data?['profileImageUrl'] as String?;

                    return Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(
                        color: t.bgCard,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: t.textPrimary.withValues(alpha: 0.1), width: 1),
                      ),
                      child: ClipOval(
                        child: imageUrl != null && imageUrl.isNotEmpty
                            ? Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Icon(
                              Icons.person,
                              color: t.textSecondary,
                              size: 30),
                        )
                            : Icon(Icons.person,
                            color: t.textSecondary, size: 30),
                      ),
                    );
                  },
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      gradient: t.headerGradient,
                      shape: BoxShape.circle,
                      border: Border.all(color: t.bgDark, width: 2),
                    ),
                    child: Icon(Icons.add, color: t.textPrimary, size: 13),
                  ),
                ),
              ],
            ),
            SizedBox(height: 4),
            Text(
              'Your story',
              style: TextStyle(
                color: t.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PostsFeed extends StatelessWidget {
  const _PostsFeed();
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: svc.PostService().getFeedPosts(),
      builder: (context, snapshot) {
        // Show static anime posts first, then firebase posts
        final staticPosts = AppTheme.animePosts;

        final firebasePosts = snapshot.hasData
            ? snapshot.data!.docs
            .map((doc) => doc.data() as Map<String, dynamic>)
            .toList()
            : [];

        final allPosts = [
          ...staticPosts.map((p) => {
            'postId': p['username']! + '_static',
            'username': p['username'],
            'profileImageUrl': p['profileUrl'],
            'imageUrl': p['imageUrl'],
            'caption': p['caption'],
            'likes': [],
            'commentsCount': int.tryParse(p['likes']!.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
            'isStatic': true,
          }),
          ...firebasePosts,
        ];

        return SliverList(
          delegate: SliverChildBuilderDelegate(
                (context, index) => PostCard(post: allPosts[index] as Map<String, dynamic>),
            childCount: allPosts.length,
          ),
        );
      },
    );
  }
}