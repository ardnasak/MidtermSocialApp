// ═══════════════════════════════════════════════════════════════════════════════
// CREATE POST SCREEN
//
// ── WHY POSTS WERE LOADING FOREVER ON WEB ────────────────────────────────────
//
//  ROOT CAUSE: Firebase Storage CORS
//    When you run on Flutter Web (localhost), the browser enforces CORS.
//    Firebase Storage by default does NOT send the correct CORS headers
//    for localhost. So when putData() is called, the browser silently
//    blocks the request — the Future never resolves — spinner spins forever.
//
//  FIX FOR WEB: Skip Firebase Storage entirely.
//    Instead, convert the image to a base64 string and save it directly
//    inside the Firestore post document as 'imageBase64'.
//    No Storage = no CORS = no infinite loading.
//    The PostCard widget checks for 'imageBase64' first, then 'imageUrl'.
//
//  FIX FOR MOBILE: unchanged — still uses Firebase Storage (no CORS on mobile).
//
// ── HOW IT WORKS ─────────────────────────────────────────────────────────────
//
//  Web path:
//    _pickImage() → XFile.readAsBytes() → _webImageBytes (Uint8List)
//    _submitPost() → base64Encode(_webImageBytes) → saved to Firestore
//    PostCard reads: 'imageBase64' → Image.memory(base64Decode(base64str))
//
//  Mobile path:
//    _pickImage() → File(path) → _imageFile
//    _submitPost() → uploadImage(file) → Firebase Storage URL
//    PostCard reads: 'imageUrl' → Image.network(url)
// ═══════════════════════════════════════════════════════════════════════════════

import 'dart:io';
import 'dart:convert';                        // ← base64Encode for web
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../app_theme.dart';
import '../services/post_service.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _captionCtrl = TextEditingController();
  final _postService = PostService();
  final _picker      = ImagePicker();

  // Web:    raw bytes for Image.memory() display + base64 upload
  // Mobile: File path for Image.file() display + Storage upload
  File?      _imageFile;
  Uint8List? _webImageBytes;

  bool _isPosting = false;

  bool get _hasImage => kIsWeb ? _webImageBytes != null : _imageFile != null;

  @override
  void dispose() {
    _captionCtrl.dispose();
    super.dispose();
  }

  // ── _pickImage ────────────────────────────────────────────────────────────────
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source:       source,
        maxWidth:     1080,
        maxHeight:    1080,
        imageQuality: 85,           // slightly lower quality = smaller base64
      );
      if (file == null) return;

      if (kIsWeb) {
        final bytes = await file.readAsBytes();
        setState(() {
          _webImageBytes = bytes;
          _imageFile     = null;
        });
      } else {
        setState(() {
          _imageFile     = File(file.path);
          _webImageBytes = null;
        });
      }
    } catch (e) {
      _showError('Could not pick image: $e');
    }
  }

  // ── _submitPost ───────────────────────────────────────────────────────────────
  // Web:    converts bytes to base64 string → saves directly to Firestore
  //         NO Firebase Storage call → NO CORS issue → NO infinite loading
  // Mobile: uploads to Firebase Storage → saves URL to Firestore
  Future<void> _submitPost() async {
    if (!_hasImage) { _showError('Please select an image first'); return; }

    setState(() => _isPosting = true);

    try {
      bool success;

      if (kIsWeb && _webImageBytes != null) {
        // ── WEB: base64 encode and save directly to Firestore ────────────────
        // This bypasses Firebase Storage completely — no CORS, no hanging.
        // Max recommended size: ~700KB bytes → ~1MB base64 string in Firestore.
        // For larger images, imageQuality: 85 above keeps it manageable.
        final base64Image = base64Encode(_webImageBytes!);

        success = await _postService.createPost(
          imageUrl:    '',           // no URL for web posts
          imageBase64: base64Image,  // base64 string stored in Firestore doc
          caption:     _captionCtrl.text.trim(),
          tags:        _extractTags(_captionCtrl.text),
        );

      } else if (!kIsWeb && _imageFile != null) {
        // ── MOBILE: upload file to Firebase Storage as before ─────────────────
        final imageUrl = await _postService
            .uploadImage(_imageFile!)
            .timeout(
          const Duration(seconds: 30),
          onTimeout: () => throw Exception(
              'Upload timed out. Check Firebase Storage rules.'),
        );

        if (imageUrl == null) {
          throw Exception('Storage upload failed. Check Firebase Storage rules.');
        }

        success = await _postService.createPost(
          imageUrl:    imageUrl,
          imageBase64: '',
          caption:     _captionCtrl.text.trim(),
          tags:        _extractTags(_captionCtrl.text),
        );

      } else {
        throw Exception('No image selected.');
      }

      if (!mounted) return;
      setState(() => _isPosting = false);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Post shared! ✨'),
          backgroundColor: AppTheme.of(context).purple,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
        Navigator.pop(context);
      } else {
        _showError('Failed to save post. Check Firestore rules and try again.');
      }

    } catch (e) {
      if (mounted) setState(() => _isPosting = false);
      _showError('Error: ${e.toString()}');
    }
  }

  List<String> _extractTags(String text) {
    final regex = RegExp(r'#\w+');
    return regex.allMatches(text).map((m) => m.group(0)!).toList();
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

  void _clearImage() => setState(() {
    _imageFile     = null;
    _webImageBytes = null;
  });

  @override
  Widget build(BuildContext context) {
    final t   = AppTheme.of(context);
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: t.bgDark,
      appBar: AppBar(
        backgroundColor: t.bgDark,
        title: const Text('New Post'),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.close, color: t.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: _isPosting ? null : _submitPost,
            child: _isPosting
                ? SizedBox(
                width: 18, height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: t.purple))
                : Text('Share',
                style: TextStyle(
                    color: t.purple,
                    fontWeight: FontWeight.w800,
                    fontSize: 16)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [

            // ── IMAGE PREVIEW ────────────────────────────────────────────────
            if (_hasImage)
              Stack(
                children: [
                  if (kIsWeb && _webImageBytes != null)
                    Image.memory(_webImageBytes!,
                        width: double.infinity, height: 320, fit: BoxFit.cover)
                  else if (!kIsWeb && _imageFile != null)
                    Image.file(_imageFile!,
                        width: double.infinity, height: 320, fit: BoxFit.cover),
                  Positioned(
                    top: 10, right: 10,
                    child: GestureDetector(
                      onTap: _clearImage,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                            color: Colors.black54, shape: BoxShape.circle),
                        child: Icon(Icons.close, color: t.textPrimary, size: 18),
                      ),
                    ),
                  ),
                ],
              )
            else
              _buildImagePicker(),

            // ── CAPTION ──────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StreamBuilder<DocumentSnapshot>(
                    stream: uid != null
                        ? FirebaseFirestore.instance
                        .collection('users').doc(uid).snapshots()
                        : const Stream.empty(),
                    builder: (_, snap) {
                      final data = snap.data?.data() as Map<String, dynamic>?;
                      final img  = data?['profileImageUrl'] as String?;
                      return CircleAvatar(
                        radius: 20,
                        backgroundImage: img != null && img.isNotEmpty
                            ? NetworkImage(img) : null,
                        backgroundColor: t.bgCard,
                        child: img == null || img.isEmpty
                            ? Icon(Icons.person, color: t.textSecondary, size: 20)
                            : null,
                      );
                    },
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _captionCtrl,
                      style: TextStyle(color: t.textPrimary, fontSize: 15),
                      maxLines: 5,
                      decoration: InputDecoration(
                        hintText: 'Write a caption... Add #tags 🌸',
                        hintStyle: TextStyle(
                            color: t.textPrimary.withValues(alpha: 0.4),
                            fontSize: 14),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Divider(color: t.divider.withValues(alpha: 0.5)),
            _buildOption(Icons.location_on_outlined, 'Add location'),
            _buildOption(Icons.person_add_outlined,  'Tag people'),
            _buildOption(Icons.music_note_outlined,  'Add music'),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    final t = AppTheme.of(context);
    return Container(
      height: 280,
      color: t.bgCard,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('📸', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          Text('Add anime content',
              style: TextStyle(color: t.textPrimary,
                  fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text('Share your anime world',
              style: TextStyle(
                  color: t.textPrimary.withValues(alpha: 0.5), fontSize: 14)),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _PickerButton(
                  icon: Icons.photo_library_outlined, label: 'Gallery',
                  onTap: () => _pickImage(ImageSource.gallery)),
              if (!kIsWeb) ...[
                const SizedBox(width: 20),
                _PickerButton(
                    icon: Icons.camera_alt_outlined, label: 'Camera',
                    onTap: () => _pickImage(ImageSource.camera)),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOption(IconData icon, String label) {
    final t = AppTheme.of(context);
    return ListTile(
      leading:  Icon(icon, color: t.textSecondary),
      title:    Text(label, style: TextStyle(color: t.textPrimary, fontSize: 14)),
      trailing: Icon(Icons.chevron_right, color: t.textSecondary),
      onTap:    () {},
    );
  }
}

class _PickerButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _PickerButton(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
        decoration: BoxDecoration(
          gradient: t.headerGradient,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(
              color: t.purple.withValues(alpha: 0.4),
              blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: Row(children: [
          Icon(icon, color: t.textPrimary, size: 20),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(
              color: t.textPrimary, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}