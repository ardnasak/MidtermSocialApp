import 'package:flutter/material.dart';
import '../app_theme.dart';

class StoryRing extends StatelessWidget {
  final String username;
  final String imageUrl;
  final VoidCallback onTap;
  final bool isSeen;

  const StoryRing({
    super.key,
    required this.username,
    required this.imageUrl,
    required this.onTap,
    this.isSeen = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                gradient: isSeen ? null : t.storyGradient,
                color: isSeen ? Colors.white24 : null,
                shape: BoxShape.circle,
              ),
              child: Container(
                padding: EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: t.bgDark,
                  shape: BoxShape.circle,
                ),
                child: CircleAvatar(
                  radius: 29,
                  backgroundImage: NetworkImage(imageUrl),
                  backgroundColor: t.bgCard,
                ),
              ),
            ),
            SizedBox(height: 5),
            SizedBox(
              width: 66,
              child: Text(
                username,
                style: TextStyle(
                  color: t.textSecondary,
                  fontSize: 11,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}