// ═══════════════════════════════════════════════════════════════════════════════
// CREATE STORY SCREEN — Fixed for Flutter Web
//
// Same fix as create_post_screen.dart:
//   Image.file() → not supported on web
//   Fix: use kIsWeb + Image.memory() for web, Image.file() for mobile
// ═══════════════════════════════════════════════════════════════════════════════

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';   // kIsWeb
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../app_theme.dart';
import '../services/post_service.dart';

class CreateStoryScreen extends StatefulWidget {
  const CreateStoryScreen({super.key});

  @override
  State<CreateStoryScreen> createState() => _CreateStoryScreenState();
}

class _CreateStoryScreenState extends State<CreateStoryScreen> {
  // Platform-specific image storage
  File? _imageFile;           // mobile
  Uint8List? _webImageBytes;  // web
  XFile? _pickedXFile;        // reference for upload

  bool _isPosting = false;
  final _picker = ImagePicker();
  final _postService = PostService();

  bool get _hasImage => kIsWeb ? _webImageBytes != null : _imageFile != null;

  Future<void> _pickImage(ImageSource source) async {
    final XFile? file = await _picker.pickImage(
      source: source,
      maxWidth: 1080,
      imageQuality: 85,
    );
    if (file == null) return;

    if (kIsWeb) {
      // Web: read as bytes for Image.memory()
      final bytes = await file.readAsBytes();
      setState(() {
        _webImageBytes = bytes;
        _pickedXFile = file;
        _imageFile = null;
      });
    } else {
      // Mobile: use File path
      setState(() {
        _imageFile = File(file.path);
        _pickedXFile = file;
        _webImageBytes = null;
      });
    }
  }

  Future<void> _shareStory() async {
    if (!_hasImage) return;
    setState(() => _isPosting = true);

    String? url;
    if (kIsWeb) {
      // Upload bytes on web
      url = await _postService.uploadImageWeb(_webImageBytes!, folder: 'stories');
    } else {
      // Upload file on mobile
      url = await _postService.uploadImage(_imageFile!, folder: 'stories');
    }

    if (url == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Upload failed. Check Storage rules.'),
          backgroundColor: Colors.red,
        ));
      }
      setState(() => _isPosting = false);
      return;
    }

    await _postService.createStory(imageUrl: url);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Story shared! 🌸 (visible for 24 hours)'),
        backgroundColor: AppTheme.of(context).purple,
        behavior: SnackBarBehavior.floating,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.close, color: t.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_hasImage)
            TextButton(
              onPressed: _isPosting ? null : _shareStory,
              child: _isPosting
                  ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: t.textPrimary))
                  : Text('Share Story',
                  style: TextStyle(
                      color: t.textPrimary, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
      body: _hasImage ? _buildPreview() : _buildPicker(),
    );
  }

  Widget _buildPicker() {
    final t = AppTheme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(3),
            decoration: BoxDecoration(
              gradient: t.storyGradient,
              shape: BoxShape.circle,
            ),
            child: CircleAvatar(
              radius: 50,
              backgroundColor: Colors.black,
              child: Icon(Icons.add_a_photo, color: t.textPrimary, size: 36),
            ),
          ),
          SizedBox(height: 24),
          Text('Create a Story',
              style: TextStyle(
                  color: t.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w700)),
          SizedBox(height: 8),
          Text('Share a moment with your followers for 24 hours',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: t.textPrimary.withValues(alpha: 0.5), fontSize: 14)),
          const SizedBox(height: 36),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _PickBtn(
                icon: Icons.photo_library_outlined,
                label: 'Gallery',
                onTap: () => _pickImage(ImageSource.gallery),
              ),
              // Only show camera on mobile
              if (!kIsWeb) ...[
                const SizedBox(width: 20),
                _PickBtn(
                  icon: Icons.camera_alt_outlined,
                  label: 'Camera',
                  onTap: () => _pickImage(ImageSource.camera),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    final t = AppTheme.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        // ── Show image preview using correct method per platform ──────────
        if (kIsWeb && _webImageBytes != null)
          Image.memory(_webImageBytes!, fit: BoxFit.cover)
        else if (!kIsWeb && _imageFile != null)
          Image.file(_imageFile!, fit: BoxFit.cover),

        // Dark gradient overlay for readability
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.black54, Colors.transparent, Colors.black54],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),

        // Action buttons at bottom
        Positioned(
          bottom: 40,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () => setState(() {
                  _imageFile = null;
                  _webImageBytes = null;
                  _pickedXFile = null;
                }),
                child: Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: t.textSecondary),
                  ),
                  child: Text('Retake',
                      style: TextStyle(
                          color: t.textPrimary, fontWeight: FontWeight.w600)),
                ),
              ),
              SizedBox(width: 16),
              GestureDetector(
                onTap: _isPosting ? null : _shareStory,
                child: Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: t.headerGradient,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: _isPosting
                      ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: t.textPrimary))
                      : Text('Share Story',
                      style: TextStyle(
                          color: t.textPrimary,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PickBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  _PickBtn(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        decoration: BoxDecoration(
          gradient: t.headerGradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: t.purple.withValues(alpha: 0.4),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: t.textPrimary, size: 20),
            SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                    color: t.textPrimary, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}