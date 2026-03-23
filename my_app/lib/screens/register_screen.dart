import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _auth = AuthService();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final result = await _auth.signUp(
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
      username: _usernameCtrl.text.trim(),
      displayName: _nameCtrl.text.trim(),
    );

    if (mounted) setState(() => _isLoading = false);

    if (result['success'] && mounted) {
      // Show success then go back to LoginScreen
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Account created! Please log in 🎌'),
        backgroundColor: Color(0xFF7C4DFF),
        behavior: SnackBarBehavior.floating,
      ));
      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) Navigator.of(context).pop(); // back to LoginScreen
    } else if (!result['success'] && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(result['error']),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Scaffold(
      backgroundColor: t.bgDark,
      appBar: AppBar(
        backgroundColor: t.bgDark,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: t.textPrimary, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 20),
                ShaderMask(
                  shaderCallback: (b) =>
                      t.headerGradient.createShader(b),
                  child: Text(
                    'Join AniGram',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: t.textPrimary,
                    ),
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Create your anime account 🌸',
                  style: TextStyle(
                      color: t.textPrimary.withValues(alpha: 0.5), fontSize: 14),
                ),
                const SizedBox(height: 36),
                _buildField(
                  controller: _nameCtrl,
                  hint: 'Display Name',
                  icon: Icons.person_outline,
                  validator: (v) =>
                  v!.isEmpty ? 'Please enter your name' : null,
                ),
                const SizedBox(height: 14),
                _buildField(
                  controller: _usernameCtrl,
                  hint: 'Username (no spaces)',
                  icon: Icons.alternate_email,
                  validator: (v) {
                    if (v!.isEmpty) return 'Please enter a username';
                    if (v.contains(' ')) return 'Username cannot contain spaces';
                    if (v.length < 3) return 'Username must be 3+ characters';
                    return null;
                  },
                ),
                SizedBox(height: 14),
                _buildField(
                  controller: _emailCtrl,
                  hint: 'Email address',
                  icon: Icons.email_outlined,
                  keyboard: TextInputType.emailAddress,
                  validator: (v) =>
                  v!.isEmpty ? 'Please enter your email' : null,
                ),
                SizedBox(height: 14),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  style: TextStyle(color: t.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Password',
                    prefixIcon: Icon(Icons.lock_outline,
                        color: t.purple),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                        color: t.textSecondary,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (v) =>
                  v!.length < 6 ? 'Password must be 6+ characters' : null,
                ),
                SizedBox(height: 32),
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
                      onPressed: _isLoading ? null : _register,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _isLoading
                          ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: t.textPrimary, strokeWidth: 2),
                      )
                          : Text('Create Account',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
                SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Already have an account? ',
                        style:
                        TextStyle(color: t.textPrimary.withValues(alpha: 0.6))),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Text('Log In',
                          style: TextStyle(
                            color: t.purple,
                            fontWeight: FontWeight.w700,
                          )),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboard = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    final t = AppTheme.of(context);
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      style: TextStyle(color: t.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: t.purple),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
      validator: validator,
    );
  }
}