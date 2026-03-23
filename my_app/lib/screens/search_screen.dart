import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../app_theme.dart';
import '../services/auth_service.dart';
import '../services/message_service.dart';
import 'chat_screen.dart';
import 'profile_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  late TabController _tabController;

  final List<String> _categories = ['All', 'Shonen', 'Isekai', 'Romance', 'Mecha', 'Horror'];

  // Real Firebase users — updated as user types
  List<Map<String, dynamic>> _firebaseResults = [];
  bool _isSearchingFirebase = false;
  String _query = '';

  final String _myUid = FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _categories.length, vsync: this);
    // Load all real users on screen open
    _searchFirebase('');
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  // ── _searchFirebase ──────────────────────────────────────────────────────────
  // Queries Firestore 'users' collection in real time.
  // Empty query = show ALL registered users (so new users appear immediately).
  // Non-empty query = filter by username prefix (case-insensitive).
  Future<void> _searchFirebase(String query) async {
    setState(() { _query = query; _isSearchingFirebase = true; });

    try {
      QuerySnapshot snap;
      if (query.trim().isEmpty) {
        // Show all users except self
        snap = await FirebaseFirestore.instance
            .collection('users')
            .limit(50)
            .get();
      } else {
        final lower = query.toLowerCase();
        // Search by username prefix
        snap = await FirebaseFirestore.instance
            .collection('users')
            .where('username', isGreaterThanOrEqualTo: lower)
            .where('username', isLessThan: '${lower}z')
            .limit(20)
            .get();

        // Also search by displayName if username search returns nothing
        if (snap.docs.isEmpty) {
          final nameSnap = await FirebaseFirestore.instance
              .collection('users')
              .where('displayName', isGreaterThanOrEqualTo: query)
              .where('displayName', isLessThan: '${query}z')
              .limit(20)
              .get();
          snap = nameSnap;
        }
      }

      if (!mounted) return;
      setState(() {
        _firebaseResults = snap.docs
            .map((d) => d.data() as Map<String, dynamic>)
            .where((d) => d['uid'] != _myUid) // exclude self
            .toList();
        _isSearchingFirebase = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isSearchingFirebase = false);
    }
  }

  void _onSearch(String query) => _searchFirebase(query);

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Scaffold(
      backgroundColor: t.bgDark,
      appBar: AppBar(
        backgroundColor: t.bgDark,
        title: _buildSearchBar(),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // Category tabs
          TabBar(
            controller: _tabController,
            isScrollable: true,
            indicatorColor: t.purple,
            indicatorWeight: 3,
            labelColor: t.textPrimary,
            unselectedLabelColor: t.textSecondary,
            labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            tabs: _categories.map((c) => Tab(text: c)).toList(),
            dividerColor: t.divider,
          ),

          // Results
          Expanded(
            child: _searchController.text.isNotEmpty
                ? _buildUserResults()
                : _buildUserResults(), // show all users when not searching
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    final t = AppTheme.of(context);
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: t.bgInput,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearch,
        style: TextStyle(color: t.textPrimary, fontSize: 14),
        decoration: InputDecoration(
          hintText: '🔍  Search anime fans...',
          hintStyle:
          TextStyle(color: t.textPrimary.withValues(alpha: 0.4), fontSize: 14),
          prefixIcon: Icon(Icons.search,
              color: t.textPrimary.withValues(alpha: 0.4), size: 20),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
            icon: Icon(Icons.clear,
                color: t.textPrimary.withValues(alpha: 0.4), size: 18),
            onPressed: () {
              _searchController.clear();
              _onSearch('');
            },
          )
              : null,
          border: InputBorder.none,
          contentPadding:
          const EdgeInsets.symmetric(vertical: 10, horizontal: 0),
        ),
      ),
    );
  }

  Widget _buildUserResults() {
    final t = AppTheme.of(context);

    // Show spinner while Firestore query is running
    if (_isSearchingFirebase) {
      return Center(child: CircularProgressIndicator(color: t.purple));
    }

    if (_firebaseResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🔍', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text(
              _query.isEmpty ? 'No users yet' : 'No results for "$_query"',
              style: TextStyle(
                  color: t.textPrimary.withValues(alpha: 0.5), fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _firebaseResults.length,
      itemBuilder: (_, i) {
        final user      = _firebaseResults[i];
        final uid       = user['uid']?.toString()             ?? '';
        final username  = user['username']?.toString()         ?? '';
        final name      = user['displayName']?.toString()      ?? '';
        final imageUrl  = user['profileImageUrl']?.toString()  ?? '';
        final rawFollowers = user['followersCount']
            ?? (user['followers'] is List
                ? (user['followers'] as List).length
                : 0);

        return ListTile(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ProfileScreen(uid: uid)),
          ),
          leading: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
                gradient: t.storyGradient, shape: BoxShape.circle),
            child: CircleAvatar(
              radius: 22,
              backgroundImage:
              imageUrl.isNotEmpty ? NetworkImage(imageUrl) : null,
              backgroundColor: t.bgCard,
              child: imageUrl.isEmpty
                  ? Icon(Icons.person, color: t.textSecondary, size: 22)
                  : null,
            ),
          ),
          title: Text(
            name.isNotEmpty ? name : username,
            style: TextStyle(
                color: t.textPrimary, fontWeight: FontWeight.w700),
          ),
          subtitle: Text('@$username',
              style: TextStyle(color: t.textSecondary, fontSize: 12)),
          trailing: Text(
            '$rawFollowers followers',
            style: TextStyle(color: t.textSecondary, fontSize: 11),
          ),
        );
      },
    );
  }

  Widget _buildExploreGrid() {
    final t = AppTheme.of(context);
    // Explore grid with anime images
    final images = [
      ...AppTheme.animePosts.map((p) => p['imageUrl']!),
      ...AppTheme.animeStories.map((s) => s['imageUrl']!),
      ...AppTheme.animeReels.map((r) => r['thumbnailUrl']!),
    ];

    return GridView.builder(
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: images.length,
      itemBuilder: (_, i) {
        final isLarge = i % 7 == 0;
        return GestureDetector(
          onTap: () {},
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                images[i % images.length],
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    Container(color: t.bgCard),
              ),
              if (isLarge)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(Icons.photo_library,
                        color: t.textPrimary, size: 14),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// Public profile screen for non-owned profiles
class PublicProfileScreen extends StatefulWidget {
  final Map<String, String> userData;

  const PublicProfileScreen({super.key, required this.userData});

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  bool _isFollowing = false;

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    final posts = AppTheme.animePosts
        .where((p) => p['username'] == widget.userData['username'])
        .toList();
    final allPosts = posts.isEmpty ? AppTheme.animePosts.take(3).toList() : posts;

    return Scaffold(
      backgroundColor: t.bgDark,
      appBar: AppBar(
        backgroundColor: t.bgDark,
        title: Text(widget.userData['username'] ?? ''),
        centerTitle: true,
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  // Avatar
                  Container(
                    padding: EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      gradient: t.storyGradient,
                      shape: BoxShape.circle,
                    ),
                    child: CircleAvatar(
                      radius: 46,
                      backgroundImage:
                      NetworkImage(widget.userData['imageUrl'] ?? ''),
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    widget.userData['name'] ?? '',
                    style: TextStyle(
                      color: t.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                  Text(
                    '@${widget.userData['username'] ?? ''}',
                    style: TextStyle(
                        color: t.textSecondary, fontSize: 14),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '🌸 Anime fan | 🎌 Japan lover | ✨ Otaku forever',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: t.textPrimary.withValues(alpha: 0.7), fontSize: 13),
                  ),
                  const SizedBox(height: 16),

                  // Stats
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _StatItem(label: 'Posts', value: '${allPosts.length * 12}'),
                      _StatItem(
                          label: 'Followers',
                          value: widget.userData['followers'] ?? '0'),
                      _StatItem(
                          label: 'Following',
                          value: '${(int.tryParse((widget.userData['followers'] ?? '0').replaceAll(RegExp(r'[^0-9]'), '')) ?? 0) ~/ 3}'),
                    ],
                  ),
                  SizedBox(height: 16),

                  // Follow button
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isFollowing = !_isFollowing),
                          child: Container(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              gradient: _isFollowing ? null : t.headerGradient,
                              color: _isFollowing ? t.bgCard : null,
                              borderRadius: BorderRadius.circular(10),
                              border: _isFollowing
                                  ? Border.all(
                                  color: Colors.white24, width: 1)
                                  : null,
                            ),
                            child: Text(
                              _isFollowing ? 'Following' : 'Follow',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: t.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 10),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        decoration: BoxDecoration(
                          color: t.bgCard,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white24, width: 1),
                        ),
                        child: Text(
                          'Message',
                          style: TextStyle(
                              color: t.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Posts grid
          SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 2,
              mainAxisSpacing: 2,
            ),
            delegate: SliverChildBuilderDelegate(
                  (_, i) => Image.network(
                AppTheme.animePosts[i % AppTheme.animePosts.length]['imageUrl']!,
                fit: BoxFit.cover,
              ),
              childCount: 9,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;

  _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
              color: t.textPrimary, fontWeight: FontWeight.w800, fontSize: 18),
        ),
        Text(label,
            style: TextStyle(color: t.textSecondary, fontSize: 12)),
      ],
    );
  }
}