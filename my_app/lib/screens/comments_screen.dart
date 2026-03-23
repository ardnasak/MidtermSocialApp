import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../app_theme.dart';
import '../services/post_service.dart';

class CommentsScreen extends StatefulWidget {
  final String postId;

  const CommentsScreen({super.key, required this.postId});

  @override
  State<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends State<CommentsScreen> {
  final _commentCtrl = TextEditingController();
  final _postService = PostService();
  bool _isSending = false;

  final List<Map<String, dynamic>> _staticComments = [
    {
      'username': 'luffy',
      'imageUrl': 'https://images.unsplash.com/photo-1578632767115-351597cf2477?w=100',
      'text': '🌸 This is absolutely gorgeous!',
      'time': '2h',
    },
    {
      'username': 'baki',
      'imageUrl': 'https://images.unsplash.com/photo-1541562232579-512a21360020?w=100',
      'text': 'Believe it! Amazing content 🍜',
      'time': '3h',
    },
    {
      'username': 'guko',
      'imageUrl': 'https://images.unsplash.com/photo-1613461920867-9ea115749bf9?w=100',
      'text': 'Pure magic ✨ reminds me of Spirited Away',
      'time': '5h',
    },
  ];

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSending = true);
    await _postService.addComment(postId: widget.postId, text: text);
    _commentCtrl.clear();
    if (mounted) setState(() => _isSending = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Scaffold(
      backgroundColor: t.bgDark,
      appBar: AppBar(
        backgroundColor: t.bgDark,
        title: Text('Comments'),
        centerTitle: true,
        leading: IconButton(
          icon:
          Icon(Icons.arrow_back_ios, color: t.textPrimary, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(vertical: 8),
              children: [
                // Static demo comments
                ..._staticComments.map((c) => _CommentTile(
                  username: c['username'],
                  imageUrl: c['imageUrl'],
                  text: c['text'],
                  time: c['time'],
                )),
                Divider(color: t.divider),
                // Firebase real-time comments
                StreamBuilder<QuerySnapshot>(
                  stream: _postService.getComments(widget.postId),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Column(
                      children: snapshot.data!.docs.map((doc) {
                        final d = doc.data() as Map<String, dynamic>;
                        return _CommentTile(
                          username: d['username'] ?? '',
                          imageUrl: d['profileImageUrl'] ?? '',
                          text: d['text'] ?? '',
                          time: 'now',
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    final t = AppTheme.of(context);
    return Container(
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 10,
      ),
      decoration: BoxDecoration(
        color: t.bgCard,
        border: Border(top: BorderSide(color: t.divider, width: 0.5)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundImage: NetworkImage(
              'https://images.unsplash.com/photo-1578632767115-351597cf2477?w=100',
            ),
            backgroundColor: t.bgCard,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Container(
              padding:
              EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: t.bgInput,
                borderRadius: BorderRadius.circular(22),
              ),
              child: TextField(
                controller: _commentCtrl,
                style: TextStyle(color: t.textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Add a comment... 🌸',
                  hintStyle: TextStyle(
                      color: t.textPrimary.withValues(alpha: 0.4), fontSize: 14),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
              ),
            ),
          ),
          SizedBox(width: 8),
          GestureDetector(
            onTap: _isSending ? null : _submitComment,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: t.headerGradient,
                shape: BoxShape.circle,
              ),
              child: _isSending
                  ? Padding(
                  padding: EdgeInsets.all(10),
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: t.textPrimary))
                  : Icon(Icons.send_rounded,
                  color: t.textPrimary, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final String username;
  final String imageUrl;
  final String text;
  final String time;

  const _CommentTile({
    required this.username,
    required this.imageUrl,
    required this.text,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundImage: NetworkImage(imageUrl),
            backgroundColor: t.bgCard,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: '$username ',
                        style: TextStyle(
                          color: t.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      TextSpan(
                        text: text,
                        style: TextStyle(
                            color: t.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 4),
                Text(time,
                    style: TextStyle(
                        color: t.textSecondary, fontSize: 11)),
              ],
            ),
          ),
          Icon(Icons.favorite_border,
              color: t.textSecondary, size: 16),
        ],
      ),
    );
  }
}