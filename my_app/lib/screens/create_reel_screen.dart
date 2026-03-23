// ═══════════════════════════════════════════════════════════════════════════════
// CREATE REEL SCREEN
//
// ── WHY TIKTOK / YOUTUBE / INSTAGRAM LINKS DON'T WORK ────────────────────────
//
//  These are WEBPAGE URLs — not direct video files:
//    ❌ https://www.tiktok.com/@user/video/123...
//    ❌ https://youtube.com/watch?v=...
//    ❌ https://instagram.com/reel/...
//
//  video_player needs a DIRECT mp4 file URL. Webpage URLs return HTML, not video.
//
//  ── WHAT ACTUALLY WORKS ──────────────────────────────────────────────────────
//
//  Option A — Upload video file directly (recommended):
//    Tap "Upload Video File" → pick mp4 from your device/gallery
//    → uploads to Firebase Storage → auto-fills the URL field ✓
//
//  Option B — Paste a direct mp4 URL:
//    ✅ Cloudinary:  https://res.cloudinary.com/xxx/video/upload/v.../file.mp4
//    ✅ Firebase Storage: https://firebasestorage.googleapis.com/...
//    ✅ Any public direct .mp4 URL
//
//  ── HOW TO GET MP4 FROM TIKTOK ────────────────────────────────────────────────
//    1. Go to https://snaptik.app or https://ssstik.io
//    2. Paste your TikTok link → download the mp4 (no watermark option)
//    3. Upload that mp4 to Cloudinary (free) → copy the .mp4 URL
//    4. Paste the Cloudinary URL in the Video URL field here
// ═══════════════════════════════════════════════════════════════════════════════

import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../app_theme.dart';
import '../services/post_service.dart';

class CreateReelScreen extends StatefulWidget {
  const CreateReelScreen({super.key});

  @override
  State<CreateReelScreen> createState() => _CreateReelScreenState();
}

class _CreateReelScreenState extends State<CreateReelScreen> {
  final _videoUrlCtrl  = TextEditingController();
  final _thumbnailCtrl = TextEditingController();
  final _captionCtrl   = TextEditingController();
  final _postService   = PostService();
  final _picker        = ImagePicker();

  bool   _isPosting   = false;
  bool   _isUploading = false;   // true while video file is uploading
  bool   _urlError    = false;
  String _urlErrorMsg = '';

  // ── BLOCKED DOMAINS ────────────────────────────────────────────────────────
  // These are all webpage/social-media URLs that contain videos inside HTML.
  // They are NOT direct mp4 files and will NEVER work in video_player.
  static const List<String> _blocked = [
    'tiktok.com', 'vm.tiktok.com', 'vt.tiktok.com',
    'youtube.com', 'youtu.be', 'youtube-nocookie.com',
    'instagram.com', 'instagr.am',
    'facebook.com', 'fb.watch', 'fb.com',
    'twitter.com', 'x.com',
    'twitch.tv', 'reddit.com', 'snapchat.com',
  ];

  @override
  void dispose() {
    _videoUrlCtrl.dispose();
    _thumbnailCtrl.dispose();
    _captionCtrl.dispose();
    super.dispose();
  }

  // ── _validateUrl ─────────────────────────────────────────────────────────────
  // Returns null if valid, or an error string explaining the problem.
  String? _validateUrl(String url) {
    if (url.trim().isEmpty) return 'Video URL is required';
    final lower = url.toLowerCase().trim();

    for (final domain in _blocked) {
      if (lower.contains(domain)) {
        if (lower.contains('tiktok')) {
          return 'TikTok URLs are webpage links — not direct video files.\n\n'
              'To post a TikTok video:\n'
              '1. Download it as mp4 using snaptik.app\n'
              '2. Upload to Cloudinary (free) → copy the .mp4 URL\n'
              '3. Paste that URL here\n\n'
              'OR tap "Upload Video File" below to upload directly.';
        }
        if (lower.contains('youtube') || lower.contains('youtu.be')) {
          return 'YouTube URLs are webpage links — not direct video files.\n\n'
              'Download the video as mp4, upload to Cloudinary,\n'
              'then paste the Cloudinary URL here.\n\n'
              'OR tap "Upload Video File" below.';
        }
        if (lower.contains('instagram')) {
          return 'Instagram URLs are webpage links — not direct video files.\n\n'
              'Download the video as mp4, upload to Cloudinary,\n'
              'then paste the Cloudinary URL here.';
        }
        return 'This link is a webpage, not a direct video file.\n\n'
            'Only direct mp4 URLs work:\n'
            '✅ Cloudinary, Firebase Storage, or any direct .mp4 link';
      }
    }

    if (!lower.startsWith('http://') && !lower.startsWith('https://')) {
      return 'URL must start with https://';
    }

    return null; // valid
  }

  // ── _pickAndUploadVideo ───────────────────────────────────────────────────────
  // Picks a video file from gallery and uploads to Firebase Storage.
  // The result is a direct mp4 download URL — auto-fills the Video URL field.
  Future<void> _pickAndUploadVideo() async {
    try {
      final XFile? file = await _picker.pickVideo(
        source:      ImageSource.gallery,
        maxDuration: const Duration(minutes: 10),
      );
      if (file == null) return;

      setState(() { _isUploading = true; _urlError = false; _urlErrorMsg = ''; });

      String? videoUrl;

      if (kIsWeb) {
        final bytes = await file.readAsBytes();
        videoUrl = await _postService
            .uploadVideoWeb(bytes)
            .timeout(const Duration(minutes: 3),
            onTimeout: () =>
            throw Exception('Upload timed out. Try a smaller file.'));
      } else {
        videoUrl = await _postService
            .uploadVideo(File(file.path))
            .timeout(const Duration(minutes: 3),
            onTimeout: () =>
            throw Exception('Upload timed out. Try a smaller file.'));
      }

      if (!mounted) return;

      if (videoUrl != null) {
        // Auto-fill the URL field with the uploaded video URL
        _videoUrlCtrl.text = videoUrl;
        setState(() { _isUploading = false; });
        _showSuccess('Video uploaded! ✅ URL auto-filled below.');
      } else {
        setState(() { _isUploading = false; });
        _showError(
          'Upload failed. Check Firebase Storage rules:\n'
              'allow read, write: if request.auth != null;',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() { _isUploading = false; });
        _showError('Upload error: $e');
      }
    }
  }

  // ── _submitReel ───────────────────────────────────────────────────────────────
  Future<void> _submitReel() async {
    final videoUrl  = _videoUrlCtrl.text.trim();
    final thumbnail = _thumbnailCtrl.text.trim();
    final caption   = _captionCtrl.text.trim();

    // Validate URL — rejects TikTok/YouTube etc. with explanation
    final error = _validateUrl(videoUrl);
    if (error != null) {
      setState(() { _urlError = true; _urlErrorMsg = error; });
      return;
    }
    setState(() { _urlError = false; _urlErrorMsg = ''; _isPosting = true; });

    try {
      final success = await _postService.createReel(
        videoUrl:     videoUrl,
        thumbnailUrl: thumbnail.isNotEmpty
            ? thumbnail
            : 'https://images.unsplash.com/photo-1578632767115-351597cf2477?w=400',
        caption: caption,
      );

      if (!mounted) return;
      setState(() => _isPosting = false);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Reel posted! 🎬'),
          backgroundColor: AppTheme.of(context).purple,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
        Navigator.pop(context);
      } else {
        _showError('Failed to post reel. Check Firestore rules and try again.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isPosting = false);
        _showError('Error: $e');
      }
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: Colors.red.shade700,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: Colors.green.shade700,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t   = AppTheme.of(context);
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: t.bgDark,
      appBar: AppBar(
        backgroundColor: t.bgDark,
        title: const Text('New Reel'),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.close, color: t.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: (_isPosting || _isUploading) ? null : _submitReel,
            child: (_isPosting)
                ? SizedBox(
                width: 18, height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: t.purple))
                : Text('Post',
                style: TextStyle(
                    color: t.purple,
                    fontWeight: FontWeight.w800,
                    fontSize: 16)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── THUMBNAIL PREVIEW ────────────────────────────────────────────
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _thumbnailCtrl,
              builder: (_, val, __) {
                final url = val.text.trim();
                return Container(
                  width: double.infinity,
                  height: 190,
                  decoration: BoxDecoration(
                    color: t.bgCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: t.divider),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: url.isNotEmpty
                      ? Image.network(url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _thumbPlaceholder(t))
                      : _thumbPlaceholder(t),
                );
              },
            ),
            const SizedBox(height: 20),

            // ── UPLOAD VIDEO FILE BUTTON ──────────────────────────────────────
            // Most reliable option — uploads directly, no URL needed
            GestureDetector(
              onTap: _isUploading ? null : _pickAndUploadVideo,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: _isUploading ? null : t.headerGradient,
                  color: _isUploading ? t.bgCard : null,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: _isUploading ? [] : [
                    BoxShadow(
                      color: t.purple.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: _isUploading
                    ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: t.purple)),
                  const SizedBox(width: 10),
                  Text('Uploading video...',
                      style: TextStyle(
                          color: t.textPrimary,
                          fontWeight: FontWeight.w600)),
                ])
                    : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.upload_file_outlined,
                      color: t.textPrimary, size: 20),
                  const SizedBox(width: 10),
                  Text('Upload Video File  (Recommended)',
                      style: TextStyle(
                          color: t.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pick an mp4 from your device → uploads to Firebase Storage → URL auto-filled',
              style: TextStyle(color: t.textSecondary, fontSize: 11),
            ),
            const SizedBox(height: 20),

            // ── OR DIVIDER ────────────────────────────────────────────────────
            Row(children: [
              Expanded(child: Divider(color: t.divider)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('OR paste a direct URL',
                    style: TextStyle(color: t.textSecondary, fontSize: 12)),
              ),
              Expanded(child: Divider(color: t.divider)),
            ]),
            const SizedBox(height: 20),

            // ── VIDEO URL FIELD ───────────────────────────────────────────────
            _buildLabel(t, '🎬 Video URL'),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: t.bgInput,
                borderRadius: BorderRadius.circular(14),
                border: _urlError
                    ? Border.all(color: Colors.red, width: 1.5)
                    : Border.all(color: Colors.transparent),
              ),
              child: TextField(
                controller: _videoUrlCtrl,
                onChanged: (_) {
                  if (_urlError) setState(() { _urlError = false; _urlErrorMsg = ''; });
                },
                style: TextStyle(color: t.textPrimary, fontSize: 13),
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  hintText: 'https://res.cloudinary.com/.../file.mp4',
                  hintStyle: TextStyle(
                      color: t.textPrimary.withValues(alpha: 0.35), fontSize: 12),
                  prefixIcon: Icon(Icons.play_circle_outline,
                      color: t.purple, size: 20),
                  border: InputBorder.none,
                  contentPadding:
                  const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),

            // ── URL ERROR MESSAGE ─────────────────────────────────────────────
            // Shows a detailed explanation when a bad URL is entered
            if (_urlError && _urlErrorMsg.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: Colors.red.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.error_outline,
                          color: Colors.red, size: 16),
                      const SizedBox(width: 6),
                      Text('Invalid URL',
                          style: const TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.w700,
                              fontSize: 13)),
                    ]),
                    const SizedBox(height: 6),
                    Text(_urlErrorMsg,
                        style: TextStyle(
                            color: t.textSecondary, fontSize: 12, height: 1.5)),
                  ],
                ),
              ),
            ],

            // ── WHAT WORKS INFO BOX ───────────────────────────────────────────
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.bgCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: t.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('✅  Works: Cloudinary, Firebase Storage, direct .mp4 URLs',
                      style: TextStyle(color: t.textSecondary, fontSize: 11)),
                  const SizedBox(height: 3),
                  Text('❌  Doesn\'t work: TikTok, YouTube, Instagram, Facebook links',
                      style: const TextStyle(color: Colors.red, fontSize: 11)),
                  const SizedBox(height: 3),
                  Text('💡  TikTok → download mp4 via snaptik.app → upload to Cloudinary',
                      style: TextStyle(color: t.textSecondary, fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── THUMBNAIL URL ─────────────────────────────────────────────────
            _buildLabel(t, '🖼️ Thumbnail URL (optional)'),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: t.bgInput,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TextField(
                controller: _thumbnailCtrl,
                style: TextStyle(color: t.textPrimary, fontSize: 13),
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  hintText: 'https://... (image URL for the cover)',
                  hintStyle: TextStyle(
                      color: t.textPrimary.withValues(alpha: 0.35), fontSize: 12),
                  prefixIcon: Icon(Icons.image_outlined,
                      color: t.purple, size: 20),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ── CAPTION ───────────────────────────────────────────────────────
            _buildLabel(t, '✏️ Caption'),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: t.bgInput,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: StreamBuilder<DocumentSnapshot>(
                      stream: uid != null
                          ? FirebaseFirestore.instance
                          .collection('users').doc(uid).snapshots()
                          : const Stream.empty(),
                      builder: (_, snap) {
                        final data =
                        snap.data?.data() as Map<String, dynamic>?;
                        final img = data?['profileImageUrl'] as String?;
                        return CircleAvatar(
                          radius: 18,
                          backgroundImage: img != null && img.isNotEmpty
                              ? NetworkImage(img) : null,
                          backgroundColor: t.bgCard,
                          child: img == null || img.isEmpty
                              ? Icon(Icons.person,
                              color: t.textSecondary, size: 18)
                              : null,
                        );
                      },
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _captionCtrl,
                      style:
                      TextStyle(color: t.textPrimary, fontSize: 14),
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Describe your reel... #anime #edit 🌸',
                        hintStyle: TextStyle(
                            color: t.textPrimary.withValues(alpha: 0.35),
                            fontSize: 13),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                            vertical: 14, horizontal: 4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // ── POST BUTTON ───────────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: Container(
                decoration: BoxDecoration(
                  gradient: t.headerGradient,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: t.purple.withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: (_isPosting || _isUploading) ? null : _submitReel,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor:     Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isPosting
                      ? SizedBox(
                      height: 20, width: 20,
                      child: CircularProgressIndicator(
                          color: t.textPrimary, strokeWidth: 2))
                      : Text('Post Reel 🎬',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: t.textPrimary)),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _thumbPlaceholder(dynamic t) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(Icons.videocam_outlined, color: t.textSecondary, size: 48),
      const SizedBox(height: 8),
      Text('Thumbnail preview',
          style: TextStyle(color: t.textSecondary, fontSize: 13)),
    ],
  );

  Widget _buildLabel(dynamic t, String text) => Text(text,
      style: TextStyle(
          color: t.textPrimary, fontWeight: FontWeight.w700, fontSize: 14));
}