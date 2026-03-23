import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../app_theme.dart';
import '../widgets/anime_reaction_bar.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  // Maps reaction name string → emoji for display
  String _reactionEmoji(String? reaction) {
    switch (reaction) {
      case 'like':  return '👍';
      case 'heart': return '❤️';
      case 'haha':  return '😂';
      case 'sad':   return '😢';
      case 'wow':   return '😮';
      case 'angry': return '😡';
      default:      return '❤️';
    }
  }

  // Maps reaction name → label colour matching kReactions
  Color _reactionColor(String? reaction, BuildContext context) {
    final t = AppTheme.of(context);
    switch (reaction) {
      case 'like':  return const Color(0xFF2196F3);
      case 'heart': return const Color(0xFFE91E63);
      case 'haha':  return const Color(0xFFFF9800);
      case 'sad':   return const Color(0xFF9E9E9E);
      case 'wow':   return t.purple;
      case 'angry': return const Color(0xFFFF5722);
      default:      return const Color(0xFFE91E63);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    final myUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: t.bgDark,
      appBar: AppBar(
        backgroundColor: t.bgDark,
        title: const Text('Notifications'),
        centerTitle: true,
      ),
      body: myUid.isEmpty
          ? Center(child: Text('Not logged in', style: TextStyle(color: t.textSecondary)))
          : StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('notifications')
            .where('toUid', isEqualTo: myUid)
            .orderBy('createdAt', descending: true)
            .limit(50)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: t.purple));
          }

          final firestoreDocs = snapshot.data?.docs ?? [];

          // Build combined list: Firestore first (most recent), then static demos
          final allNotifs = [
            // Real Firestore notifications
            ...firestoreDocs.map((doc) {
              final d = doc.data() as Map<String, dynamic>;
              return _NotifItem.fromFirestore(d, doc.id);
            }),
            // Static demos shown when there are no real ones yet
            if (firestoreDocs.isEmpty) ..._staticDemos,
          ];

          if (allNotifs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none, color: t.textSecondary, size: 48),
                  const SizedBox(height: 12),
                  Text('No notifications yet',
                      style: TextStyle(color: t.textSecondary, fontSize: 14)),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: allNotifs.length,
            itemBuilder: (_, i) => _NotificationTile(
              item: allNotifs[i],
              reactionEmoji: _reactionEmoji,
              reactionColor: (r) => _reactionColor(r, context),
            ),
          );
        },
      ),
    );
  }
}

// ── Data model for a notification item ──────────────────────────────────────
class _NotifItem {
  final String id;
  final String type;        // 'like' | 'follow' | 'comment' | 'reaction' | 'mention'
  final String username;
  final String imageUrl;
  final String? postImageUrl;
  final String message;
  final String time;
  final bool isRead;
  final String? reaction;  // only set when type == 'reaction'

  const _NotifItem({
    required this.id,
    required this.type,
    required this.username,
    required this.imageUrl,
    this.postImageUrl,
    required this.message,
    required this.time,
    required this.isRead,
    this.reaction,
  });

  factory _NotifItem.fromFirestore(Map<String, dynamic> d, String docId) {
    final ts = d['createdAt'];
    String time = 'now';
    if (ts is Timestamp) {
      final diff = DateTime.now().difference(ts.toDate());
      if (diff.inMinutes < 60) {
        time = '${diff.inMinutes}m';
      } else if (diff.inHours < 24) {
        time = '${diff.inHours}h';
      } else {
        time = '${diff.inDays}d';
      }
    }

    final type = d['type'] ?? 'like';
    String message;
    switch (type) {
      case 'reaction':
        final emoji = _reactionEmojiStatic(d['reaction']);
        message = 'reacted $emoji to your post.';
        break;
      case 'like':
        message = 'liked your post.';
        break;
      case 'follow':
        message = 'started following you.';
        break;
      case 'comment':
        message = 'commented on your post.';
        break;
      default:
        message = 'interacted with your post.';
    }

    return _NotifItem(
      id:           docId,
      type:         type,
      username:     d['fromUsername'] ?? '',
      imageUrl:     d['fromProfileImageUrl'] ?? '',
      postImageUrl: d['postImageUrl'] as String?,
      message:      message,
      time:         time,
      isRead:       d['isRead'] == true,
      reaction:     d['reaction'] as String?,
    );
  }

  static String _reactionEmojiStatic(String? r) {
    switch (r) {
      case 'like':  return '👍';
      case 'heart': return '❤️';
      case 'haha':  return '😂';
      case 'sad':   return '😢';
      case 'wow':   return '😮';
      case 'angry': return '😡';
      default:      return '❤️';
    }
  }
}

// Static demo data shown when user has no real notifications yet
const List<_NotifItem> _staticDemos = [
  _NotifItem(
    id: 'demo_1',
    type: 'reaction',
    username: 'sakura_chan',
    imageUrl: 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQuUHuM2ypu3-nYg-kKxj5WhH--dLOuWEw67A&s',
    postImageUrl: 'https://static0.srcdn.com/wordpress/wp-content/uploads/2024/05/gnzudhrbiaagb1i.jpg?w=100',
    message: 'reacted ❤️ to your post.',
    time: '2m',
    isRead: false,
    reaction: 'heart',
  ),
  _NotifItem(
    id: 'demo_2',
    type: 'follow',
    username: 'naruto_fan99',
    imageUrl: 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTHY7jeDvwdF2MYu2gvt17Yq4udTTFs8VfjXw&s',
    message: 'started following you.',
    time: '15m',
    isRead: false,
  ),
  _NotifItem(
    id: 'demo_3',
    type: 'reaction',
    username: 'ghibli.art',
    imageUrl: 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRjn_jJPcRkgpTJ9aGTF4xc_EFC7pEaVTti2A&s',
    postImageUrl: 'https://res.cloudinary.com/dprq0jxnq/image/upload/v1772386622/guko_pyae0a.jpg?w=100',
    message: 'reacted 😂 to your post.',
    time: '1h',
    isRead: true,
    reaction: 'haha',
  ),
  _NotifItem(
    id: 'demo_4',
    type: 'reaction',
    username: 'akira.studio',
    imageUrl: 'https://cdn.myanimelist.net/images/characters/11/522460.jpg?s=40a068e9e3ec37aba925f381fcb4ef03',
    postImageUrl: 'https://qph.cf2.quoracdn.net/main-qimg-cd2e802f4a3fea04102e602548d37b71-lq?w=100',
    message: 'reacted 👍 to your post.',
    time: '2h',
    isRead: true,
    reaction: 'like',
  ),
];

// ── Notification tile widget ─────────────────────────────────────────────────
class _NotificationTile extends StatelessWidget {
  final _NotifItem item;
  final String Function(String?) reactionEmoji;
  final Color Function(String?) reactionColor;

  const _NotificationTile({
    required this.item,
    required this.reactionEmoji,
    required this.reactionColor,
  });

  IconData get _typeIcon {
    switch (item.type) {
      case 'reaction': return Icons.auto_awesome;
      case 'like':     return Icons.favorite;
      case 'follow':   return Icons.person_add;
      case 'comment':  return Icons.chat_bubble;
      case 'mention':  return Icons.alternate_email;
      default:         return Icons.notifications;
    }
  }

  Color _typeColor(BuildContext context) {
    final t = AppTheme.of(context);
    switch (item.type) {
      case 'reaction': return reactionColor(item.reaction);
      case 'like':     return Colors.red;
      case 'follow':   return t.purple;
      case 'comment':  return t.cyan;
      case 'mention':  return t.gold;
      default:         return Colors.white;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    final isUnread = !item.isRead;

    return Container(
      color: isUnread ? t.bgCard : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          // Avatar with type badge
          Stack(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundImage: item.imageUrl.isNotEmpty
                    ? NetworkImage(item.imageUrl) : null,
                backgroundColor: t.bgCard,
                child: item.imageUrl.isEmpty
                    ? Icon(Icons.person, color: t.textSecondary) : null,
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: _typeColor(context),
                    shape: BoxShape.circle,
                    border: Border.all(color: t.bgDark, width: 1.5),
                  ),
                  // For reactions: show the reaction asset image as the badge
                  child: item.type == 'reaction' && item.reaction != null
                      ? ClipOval(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Image.asset(
                        reactionDataFor(
                          AnimeReaction.values.firstWhere(
                                (e) => e.name == item.reaction,
                            orElse: () => AnimeReaction.heart,
                          ),
                        ).asset,
                        fit: BoxFit.contain,
                      ),
                    ),
                  )
                      : Icon(_typeIcon, color: Colors.white, size: 11),
                ),
              ),
            ],
          ),

          const SizedBox(width: 12),

          // Message text
          Expanded(
            child: RichText(
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              text: TextSpan(
                children: [
                  TextSpan(
                    text: '${item.username} ',
                    style: TextStyle(
                      color: t.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  TextSpan(
                    text: item.message,
                    style: TextStyle(color: t.textSecondary, fontSize: 13),
                  ),
                  TextSpan(
                    text: '  ${item.time}',
                    style: TextStyle(color: t.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Post thumbnail or follow button
          if (item.postImageUrl != null && item.postImageUrl!.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.network(
                item.postImageUrl!,
                width: 44,
                height: 44,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox(width: 44),
              ),
            )
          else if (item.type == 'follow')
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                gradient: AppTheme.of(context).headerGradient,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Follow',
                style: TextStyle(
                  color: AppTheme.of(context).textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}