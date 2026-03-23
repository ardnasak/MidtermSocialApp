import 'package:flutter/material.dart';
import '../app_theme.dart';
import 'home_screen.dart';
import 'reels_screen.dart';
import 'search_screen.dart';
import 'messages_screen.dart';
import 'create_post_screen.dart';

class MainNav extends StatefulWidget {
  const MainNav({super.key});

  @override
  State<MainNav> createState() => _MainNavState();
}

class _MainNavState extends State<MainNav> {
  int _currentIndex = 0;

  // Maps tab index to IndexedStack child index
  // Tab:  0=Home, 1=Reels, 2=Create(push), 3=Search, 4=Messages
  // Stack: 0=Home, 1=Reels, 2=Search,      3=Messages
  int get _stackIndex {
    if (_currentIndex == 0) return 0;
    if (_currentIndex == 1) return 1;
    if (_currentIndex == 3) return 2;
    if (_currentIndex == 4) return 3;
    return 0;
  }

  void _onTabTapped(int index) {
    if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CreatePostScreen()),
      );
      return;
    }
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Scaffold(
      body: IndexedStack(
        index: _stackIndex,
        children: [
          HomeScreen(),
          // Only pass isActive=true to ReelsScreen when tab 1 is selected
          // This prevents video from loading/playing in the background
          _currentIndex == 1
              ? ReelsScreen()
              : _InactiveReelsPlaceholder(),
          SearchScreen(),
          MessagesScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: t.bgCard,
          border: Border(
            top: BorderSide(color: t.textPrimary.withValues(alpha: 0.08), width: 0.5),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _navItem(Icons.home_filled, Icons.home_outlined, 0),
                _navItem(Icons.play_circle_fill, Icons.play_circle_outline, 1),
                _createButton(),
                _navItem(Icons.search_rounded, Icons.search_rounded, 3),
                _navItem(Icons.send_rounded, Icons.send_outlined, 4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(IconData active, IconData inactive, int index) {
    final t = AppTheme.of(context);
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => _onTabTapped(index),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Icon(
          isSelected ? active : inactive,
          color: isSelected ? t.purple : t.textSecondary,
          size: 26,
        ),
      ),
    );
  }

  Widget _createButton() {
    final t = AppTheme.of(context);
    return GestureDetector(
      onTap: () => _onTabTapped(2),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          gradient: t.headerGradient,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: t.purple.withValues(alpha: 0.4),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Icon(Icons.add, color: Colors.white, size: 24),
      ),
    );
  }
}

/// Placeholder shown in IndexedStack when Reels tab is NOT active.
/// This is a black screen — no video controllers are ever created here.
class _InactiveReelsPlaceholder extends StatelessWidget {
  const _InactiveReelsPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}