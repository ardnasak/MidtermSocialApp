import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../app_theme.dart';
import '../services/auth_service.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> userData;

  const EditProfileScreen({super.key, required this.userData});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _usernameCtrl;
  late TextEditingController _bioCtrl;
  final _auth = AuthService();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl =
        TextEditingController(text: widget.userData['displayName'] ?? '');
    _usernameCtrl =
        TextEditingController(text: widget.userData['username'] ?? '');
    _bioCtrl = TextEditingController(text: widget.userData['bio'] ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final uid = FirebaseAuth.instance.currentUser!.uid;

    await _auth.updateProfile(
      uid: uid,
      displayName: _nameCtrl.text.trim(),
      username: _usernameCtrl.text.trim(),
      bio: _bioCtrl.text.trim(),
    );

    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Profile updated! ✨'),
        backgroundColor: AppTheme.of(context).purple,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Scaffold(
      backgroundColor: t.bgDark,
      appBar: AppBar(
        backgroundColor: t.bgDark,
        title: Text('Edit Profile'),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.close, color: t.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: t.purple))
                : Text('Save',
                style: TextStyle(
                  color: t.purple,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                )),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            // Avatar display
            Container(
              padding: EdgeInsets.all(3),
              decoration: BoxDecoration(
                gradient: t.storyGradient,
                shape: BoxShape.circle,
              ),
              child: CircleAvatar(
                radius: 50,
                backgroundImage: NetworkImage(
                  widget.userData['profileImageUrl'] ??
                      'https://res.cloudinary.com/dprq0jxnq/image/upload/v1772385046/download_1_tdnjav.jpg?w=150',
                ),
              ),
            ),
            SizedBox(height: 8),
            TextButton(
              onPressed: () {},
              child: Text('Change profile photo',
                  style: TextStyle(color: t.purple, fontSize: 14)),
            ),
            const SizedBox(height: 24),
            _buildField(
              label: 'Name',
              controller: _nameCtrl,
              icon: Icons.person_outline,
            ),
            const SizedBox(height: 16),
            _buildField(
              label: 'Username',
              controller: _usernameCtrl,
              icon: Icons.alternate_email,
            ),
            const SizedBox(height: 16),
            _buildField(
              label: 'Bio',
              controller: _bioCtrl,
              icon: Icons.info_outline,
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    int maxLines = 1,
  }) {
    final t = AppTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                color: t.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
        SizedBox(height: 6),
        TextField(
          controller: controller,
          style: TextStyle(color: t.textPrimary),
          maxLines: maxLines,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: t.purple, size: 20),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: t.bgInput,
          ),
        ),
      ],
    );
  }
}