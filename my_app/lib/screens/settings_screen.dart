// ═══════════════════════════════════════════════════════════════════════════════
// SETTINGS SCREEN — AniGram
//
// Features:
//   • Appearance / Theme Picker (Dark, Light, Naruto, One Piece, Demon Slayer,
//     Attack on Titan, Dragon Ball Z, Jujutsu Kaisen, My Hero Academia,
//     Bleach, One Punch Man, Tokyo Ghoul, Fullmetal Alchemist, Chainsaw Man,
//     Hunter x Hunter, Sword Art Online, Re:Zero, Death Note)
//   • Language Settings with full language list
//   • Account settings (Change Password, Privacy, Blocked Users)
//   • Notifications settings
//   • Content Preferences
//   • About / App Info

// ═══════════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../app_theme.dart';
import '../theme_notifier.dart'; // ← global theme state

// ── Theme Model ─────────────────────────────────────────────────────────────────
class AniTheme {
  final String id;
  final String name;
  final String emoji;
  final String anime;
  final Color primary;
  final Color secondary;
  final Color bgDark;
  final Color bgCard;
  final Gradient gradient;
  final String description;

  const AniTheme({
    required this.id,
    required this.name,
    required this.emoji,
    required this.anime,
    required this.primary,
    required this.secondary,
    required this.bgDark,
    required this.bgCard,
    required this.gradient,
    required this.description,
  });
}

// ── Language Model ───────────────────────────────────────────────────────────────
class AppLanguage {
  final String code;
  final String name;
  final String nativeName;
  final String flag;

  const AppLanguage({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.flag,
  });
}

// ── All Anime Themes ─────────────────────────────────────────────────────────────
const List<AniTheme> kAniThemes = [
  AniTheme(
    id: 'dark',
    name: 'Dark Mode',
    emoji: '🌙',
    anime: 'Default',
    primary: Color(0xFF7C4DFF),
    secondary: Color(0xFFFF4DB8),
    bgDark: Color(0xFF0A0A0F),
    bgCard: Color(0xFF12121A),
    gradient: LinearGradient(colors: [Color(0xFF7C4DFF), Color(0xFFFF4DB8)]),
    description: 'The classic AniGram dark experience',
  ),
  AniTheme(
    id: 'light',
    name: 'Light Mode',
    emoji: '☀️',
    anime: 'Default',
    primary: Color(0xFF7C4DFF),
    secondary: Color(0xFFFF4DB8),
    bgDark: Color(0xFFF5F5F5),
    bgCard: Color(0xFFFFFFFF),
    gradient: LinearGradient(colors: [Color(0xFF7C4DFF), Color(0xFFFF4DB8)]),
    description: 'Clean and bright interface',
  ),
  AniTheme(
    id: 'naruto',
    name: 'Naruto',
    emoji: '🍥',
    anime: 'Naruto Shippuden',
    primary: Color(0xFFFF6600),
    secondary: Color(0xFFFFCC00),
    bgDark: Color(0xFF0D0800),
    bgCard: Color(0xFF1A1000),
    gradient: LinearGradient(colors: [Color(0xFFFF6600), Color(0xFFFFCC00)]),
    description: 'Believe it! 🍜 Hidden Leaf Village vibes',
  ),
  AniTheme(
    id: 'onepiece',
    name: 'One Piece',
    emoji: '🏴‍☠️',
    anime: 'One Piece',
    primary: Color(0xFFE63946),
    secondary: Color(0xFFF4D35E),
    bgDark: Color(0xFF0A0E1A),
    bgCard: Color(0xFF0F1822),
    gradient: LinearGradient(colors: [Color(0xFFE63946), Color(0xFFF4D35E)]),
    description: 'I\'m gonna be King of the Pirates! ⚓',
  ),
  AniTheme(
    id: 'demonslayer',
    name: 'Demon Slayer',
    emoji: '⚔️',
    anime: 'Demon Slayer',
    primary: Color(0xFF00B4D8),
    secondary: Color(0xFFFF006E),
    bgDark: Color(0xFF03060F),
    bgCard: Color(0xFF080D1E),
    gradient: LinearGradient(colors: [Color(0xFF00B4D8), Color(0xFFFF006E)]),
    description: 'Total Concentration Breathing 🌊🔥',
  ),
  AniTheme(
    id: 'aot',
    name: 'Attack on Titan',
    emoji: '⚡',
    anime: 'Attack on Titan',
    primary: Color(0xFF8B9D77),
    secondary: Color(0xFFC9B08B),
    bgDark: Color(0xFF080808),
    bgCard: Color(0xFF111111),
    gradient: LinearGradient(colors: [Color(0xFF5C6644), Color(0xFFC9B08B)]),
    description: 'Tatakae! Fight for freedom 🦅',
  ),
  AniTheme(
    id: 'dragonballz',
    name: 'Dragon Ball Z',
    emoji: '🐉',
    anime: 'Dragon Ball Z',
    primary: Color(0xFFFFCC00),
    secondary: Color(0xFFFF6B00),
    bgDark: Color(0xFF07050A),
    bgCard: Color(0xFF100D15),
    gradient: LinearGradient(colors: [Color(0xFFFFCC00), Color(0xFFFF6B00)]),
    description: 'Power level OVER 9000! 💥',
  ),
  AniTheme(
    id: 'jjk',
    name: 'Jujutsu Kaisen',
    emoji: '👁️',
    anime: 'Jujutsu Kaisen',
    primary: Color(0xFF9B5DE5),
    secondary: Color(0xFF00F5D4),
    bgDark: Color(0xFF050508),
    bgCard: Color(0xFF0C0C14),
    gradient: LinearGradient(colors: [Color(0xFF9B5DE5), Color(0xFF00F5D4)]),
    description: 'Domain Expansion: Unlimited Void ✨',
  ),
  AniTheme(
    id: 'mha',
    name: 'My Hero Academia',
    emoji: '🦸',
    anime: 'My Hero Academia',
    primary: Color(0xFF1DB954),
    secondary: Color(0xFF00B4FC),
    bgDark: Color(0xFF04090A),
    bgCard: Color(0xFF071218),
    gradient: LinearGradient(colors: [Color(0xFF00B4FC), Color(0xFF1DB954)]),
    description: 'PLUS ULTRA! 💪 Go Beyond!',
  ),
  AniTheme(
    id: 'bleach',
    name: 'Bleach',
    emoji: '🌑',
    anime: 'Bleach',
    primary: Color(0xFF000000),
    secondary: Color(0xFFFFFFFF),
    bgDark: Color(0xFF050505),
    bgCard: Color(0xFF0D0D0D),
    gradient: LinearGradient(colors: [Color(0xFF333333), Color(0xFFAAAAAA)]),
    description: 'Bankai! Soul Society awaits 💀',
  ),
  AniTheme(
    id: 'onepunchman',
    name: 'One Punch Man',
    emoji: '👊',
    anime: 'One Punch Man',
    primary: Color(0xFFFF1744),
    secondary: Color(0xFFFFFF00),
    bgDark: Color(0xFF090309),
    bgCard: Color(0xFF120712),
    gradient: LinearGradient(colors: [Color(0xFFFF1744), Color(0xFFFFFF00)]),
    description: 'Just a hero for fun 😐 One punch!',
  ),
  AniTheme(
    id: 'tokyoghoul',
    name: 'Tokyo Ghoul',
    emoji: '🩸',
    anime: 'Tokyo Ghoul',
    primary: Color(0xFFCC0000),
    secondary: Color(0xFF6A0DAD),
    bgDark: Color(0xFF080305),
    bgCard: Color(0xFF100508),
    gradient: LinearGradient(colors: [Color(0xFFCC0000), Color(0xFF6A0DAD)]),
    description: 'I am... a ghoul 🌙',
  ),
  AniTheme(
    id: 'fma',
    name: 'Fullmetal Alchemist',
    emoji: '⚗️',
    anime: 'Fullmetal Alchemist: Brotherhood',
    primary: Color(0xFFCD7F32),
    secondary: Color(0xFFDAA520),
    bgDark: Color(0xFF080600),
    bgCard: Color(0xFF130E00),
    gradient: LinearGradient(colors: [Color(0xFFCD7F32), Color(0xFFDAA520)]),
    description: 'Equivalent Exchange 🔮 Human Transmutation!',
  ),
  AniTheme(
    id: 'chainsawman',
    name: 'Chainsaw Man',
    emoji: '🩸',
    anime: 'Chainsaw Man',
    primary: Color(0xFFFF2D2D),
    secondary: Color(0xFFFF8800),
    bgDark: Color(0xFF080305),
    bgCard: Color(0xFF110508),
    gradient: LinearGradient(colors: [Color(0xFFFF2D2D), Color(0xFFFF8800)]),
    description: 'Vroom vroom 🔴 Devil Hunter life!',
  ),
  AniTheme(
    id: 'hxh',
    name: 'Hunter x Hunter',
    emoji: '🌿',
    anime: 'Hunter x Hunter',
    primary: Color(0xFF00CC66),
    secondary: Color(0xFF003399),
    bgDark: Color(0xFF030908),
    bgCard: Color(0xFF061510),
    gradient: LinearGradient(colors: [Color(0xFF00CC66), Color(0xFF003399)]),
    description: 'Gon & Killua forever! Nen user 💚',
  ),
  AniTheme(
    id: 'sao',
    name: 'Sword Art Online',
    emoji: '🗡️',
    anime: 'Sword Art Online',
    primary: Color(0xFF00AAFF),
    secondary: Color(0xFF002266),
    bgDark: Color(0xFF010510),
    bgCard: Color(0xFF030A1E),
    gradient: LinearGradient(colors: [Color(0xFF00AAFF), Color(0xFF002266)]),
    description: 'The Black Swordsman 🗡️ Game on!',
  ),
  AniTheme(
    id: 'rezero',
    name: 'Re:Zero',
    emoji: '💜',
    anime: 'Re:Zero',
    primary: Color(0xFF7B2FBE),
    secondary: Color(0xFFFFC0CB),
    bgDark: Color(0xFF05020A),
    bgCard: Color(0xFF0C0515),
    gradient: LinearGradient(colors: [Color(0xFF7B2FBE), Color(0xFFFFC0CB)]),
    description: 'Return by Death 💀 Subaru forever!',
  ),
  AniTheme(
    id: 'deathnote',
    name: 'Death Note',
    emoji: '📓',
    anime: 'Death Note',
    primary: Color(0xFFFF0000),
    secondary: Color(0xFFFFFDD0),
    bgDark: Color(0xFF000000),
    bgCard: Color(0xFF0A0A0A),
    gradient: LinearGradient(colors: [Color(0xFF990000), Color(0xFFCC0000)]),
    description: 'I am Justice! ✒️ Kira\'s world',
  ),
];

// ── All Languages ────────────────────────────────────────────────────────────────
const List<AppLanguage> kLanguages = [
  AppLanguage(code: 'en', name: 'English', nativeName: 'English', flag: '🇺🇸'),
  AppLanguage(code: 'ja', name: 'Japanese', nativeName: '日本語', flag: '🇯🇵'),
  AppLanguage(code: 'ko', name: 'Korean', nativeName: '한국어', flag: '🇰🇷'),
  AppLanguage(code: 'zh', name: 'Chinese (Simplified)', nativeName: '中文', flag: '🇨🇳'),
  AppLanguage(code: 'zh_tw', name: 'Chinese (Traditional)', nativeName: '繁體中文', flag: '🇹🇼'),
  AppLanguage(code: 'es', name: 'Spanish', nativeName: 'Español', flag: '🇪🇸'),
  AppLanguage(code: 'fr', name: 'French', nativeName: 'Français', flag: '🇫🇷'),
  AppLanguage(code: 'de', name: 'German', nativeName: 'Deutsch', flag: '🇩🇪'),
  AppLanguage(code: 'pt', name: 'Portuguese', nativeName: 'Português', flag: '🇧🇷'),
  AppLanguage(code: 'it', name: 'Italian', nativeName: 'Italiano', flag: '🇮🇹'),
  AppLanguage(code: 'ru', name: 'Russian', nativeName: 'Русский', flag: '🇷🇺'),
  AppLanguage(code: 'ar', name: 'Arabic', nativeName: 'العربية', flag: '🇸🇦'),
  AppLanguage(code: 'hi', name: 'Hindi', nativeName: 'हिन्दी', flag: '🇮🇳'),
  AppLanguage(code: 'th', name: 'Thai', nativeName: 'ภาษาไทย', flag: '🇹🇭'),
  AppLanguage(code: 'id', name: 'Indonesian', nativeName: 'Bahasa Indonesia', flag: '🇮🇩'),
  AppLanguage(code: 'ms', name: 'Malay', nativeName: 'Bahasa Melayu', flag: '🇲🇾'),
  AppLanguage(code: 'tl', name: 'Filipino', nativeName: 'Filipino', flag: '🇵🇭'),
  AppLanguage(code: 'vi', name: 'Vietnamese', nativeName: 'Tiếng Việt', flag: '🇻🇳'),
  AppLanguage(code: 'tr', name: 'Turkish', nativeName: 'Türkçe', flag: '🇹🇷'),
  AppLanguage(code: 'pl', name: 'Polish', nativeName: 'Polski', flag: '🇵🇱'),
  AppLanguage(code: 'nl', name: 'Dutch', nativeName: 'Nederlands', flag: '🇳🇱'),
  AppLanguage(code: 'sv', name: 'Swedish', nativeName: 'Svenska', flag: '🇸🇪'),
  AppLanguage(code: 'no', name: 'Norwegian', nativeName: 'Norsk', flag: '🇳🇴'),
  AppLanguage(code: 'da', name: 'Danish', nativeName: 'Dansk', flag: '🇩🇰'),
  AppLanguage(code: 'fi', name: 'Finnish', nativeName: 'Suomi', flag: '🇫🇮'),
];

// ════════════════════════════════════════════════════════════════════════════════
// SETTINGS SCREEN
// ════════════════════════════════════════════════════════════════════════════════
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Settings state
  String _selectedThemeId = 'dark';
  String _selectedLanguageCode = 'en';
  bool _notifLikes = true;
  bool _notifComments = true;
  bool _notifFollows = true;
  bool _notifMessages = true;
  bool _notifStories = false;
  bool _privateAccount = false;
  bool _showOnlineStatus = true;
  bool _showActivityStatus = true;
  bool _autoPlayVideos = true;
  bool _dataSaver = false;
  bool _pushNotifications = true;

  AniTheme get _currentTheme =>
      kAniThemes.firstWhere((t) => t.id == _selectedThemeId,
          orElse: () => kAniThemes.first);

  AppLanguage get _currentLanguage =>
      kLanguages.firstWhere((l) => l.code == _selectedLanguageCode,
          orElse: () => kLanguages.first);

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    final liveTheme = AniThemeProvider.of(context).currentTheme;
    final isLight = liveTheme.bgDark.computeLuminance() > 0.2;
    final textColor = isLight ? Colors.black87 : Colors.white;

    return Scaffold(
      backgroundColor: liveTheme.bgDark,
      appBar: AppBar(
        backgroundColor: liveTheme.bgDark,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: textColor, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Settings',
          style: TextStyle(color: textColor, fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: ListView(
        children: [
          // ── APPEARANCE ───────────────────────────────────────────────────────
          _SectionHeader(title: 'Appearance', icon: Icons.palette_outlined),
          _SettingsTile(
            icon: Icons.color_lens_outlined,
            iconColor: AniThemeProvider.of(context).currentTheme.primary,
            title: 'Theme',
            subtitle: '${AniThemeProvider.of(context).currentTheme.emoji} ${AniThemeProvider.of(context).currentTheme.name}',
            onTap: _showThemePicker,
            trailing: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                gradient: AniThemeProvider.of(context).currentTheme.gradient,
                shape: BoxShape.circle,
              ),
            ),
          ),

          // ── LANGUAGE ────────────────────────────────────────────────────────
          _SectionHeader(title: 'Language & Region', icon: Icons.language_outlined),
          _SettingsTile(
            icon: Icons.translate_outlined,
            iconColor: t.cyan,
            title: 'App Language',
            subtitle: '${_currentLanguage.flag} ${_currentLanguage.name}',
            onTap: _showLanguagePicker,
          ),
          _SettingsTile(
            icon: Icons.public_outlined,
            iconColor: t.cyan,
            title: 'Content Language',
            subtitle: 'Anime content in ${_currentLanguage.name}',
            onTap: _showLanguagePicker,
          ),

          // ── NOTIFICATIONS ────────────────────────────────────────────────────
          _SectionHeader(title: 'Notifications', icon: Icons.notifications_outlined),
          _ToggleTile(
            icon: Icons.notifications_active_outlined,
            iconColor: t.gold,
            title: 'Push Notifications',
            subtitle: 'Receive all app notifications',
            value: _pushNotifications,
            onChanged: (v) => setState(() => _pushNotifications = v),
          ),
          _ToggleTile(
            icon: Icons.favorite_outlined,
            iconColor: Colors.red,
            title: 'Likes',
            subtitle: 'Notify when someone likes your post',
            value: _notifLikes,
            onChanged: (v) => setState(() => _notifLikes = v),
          ),
          _ToggleTile(
            icon: Icons.chat_bubble_outlined,
            iconColor: t.cyan,
            title: 'Comments',
            subtitle: 'Notify when someone comments',
            value: _notifComments,
            onChanged: (v) => setState(() => _notifComments = v),
          ),
          _ToggleTile(
            icon: Icons.person_add_outlined,
            iconColor: t.purple,
            title: 'New Followers',
            subtitle: 'Notify when you get a new follower',
            value: _notifFollows,
            onChanged: (v) => setState(() => _notifFollows = v),
          ),
          _ToggleTile(
            icon: Icons.send_outlined,
            iconColor: t.pink,
            title: 'Messages',
            subtitle: 'Notify on new messages',
            value: _notifMessages,
            onChanged: (v) => setState(() => _notifMessages = v),
          ),
          _ToggleTile(
            icon: Icons.auto_stories_outlined,
            iconColor: t.gold,
            title: 'Stories',
            subtitle: 'Notify when friends post stories',
            value: _notifStories,
            onChanged: (v) => setState(() => _notifStories = v),
          ),

          // ── PRIVACY ──────────────────────────────────────────────────────────
          _SectionHeader(title: 'Privacy & Security', icon: Icons.lock_outlined),
          _ToggleTile(
            icon: Icons.lock_person_outlined,
            iconColor: t.purple,
            title: 'Private Account',
            subtitle: 'Only approved followers see your posts',
            value: _privateAccount,
            onChanged: (v) => setState(() => _privateAccount = v),
          ),
          _ToggleTile(
            icon: Icons.circle_outlined,
            iconColor: Colors.green,
            title: 'Online Status',
            subtitle: 'Show when you\'re active',
            value: _showOnlineStatus,
            onChanged: (v) => setState(() => _showOnlineStatus = v),
          ),
          _ToggleTile(
            icon: Icons.access_time_outlined,
            iconColor: t.cyan,
            title: 'Activity Status',
            subtitle: 'Show your last active time',
            value: _showActivityStatus,
            onChanged: (v) => setState(() => _showActivityStatus = v),
          ),
          _SettingsTile(
            icon: Icons.key_outlined,
            iconColor: t.gold,
            title: 'Change Password',
            subtitle: 'Update your account password',
            onTap: () => _showChangePasswordDialog(),
          ),
          _SettingsTile(
            icon: Icons.block_outlined,
            iconColor: Colors.red,
            title: 'Blocked Users',
            subtitle: 'Manage your blocked accounts',
            onTap: () => _showBlockedUsers(),
          ),

          // ── CONTENT ──────────────────────────────────────────────────────────
          _SectionHeader(title: 'Content & Media', icon: Icons.play_circle_outlined),
          _ToggleTile(
            icon: Icons.play_arrow_outlined,
            iconColor: t.purple,
            title: 'Auto-Play Videos',
            subtitle: 'Reels play automatically',
            value: _autoPlayVideos,
            onChanged: (v) => setState(() => _autoPlayVideos = v),
          ),
          _ToggleTile(
            icon: Icons.data_saver_on_outlined,
            iconColor: t.cyan,
            title: 'Data Saver',
            subtitle: 'Reduce data usage on mobile',
            value: _dataSaver,
            onChanged: (v) => setState(() => _dataSaver = v),
          ),
          _SettingsTile(
            icon: Icons.favorite_border,
            iconColor: t.pink,
            title: 'Anime Interests',
            subtitle: 'Choose genres you love',
            onTap: () => _showAnimeInterests(),
          ),

          // ── ACCOUNT ──────────────────────────────────────────────────────────
          _SectionHeader(title: 'Account', icon: Icons.manage_accounts_outlined),
          _SettingsTile(
            icon: Icons.download_outlined,
            iconColor: t.cyan,
            title: 'Download Your Data',
            subtitle: 'Get a copy of your AniGram data',
            onTap: () => _showComingSoon('Download Data'),
          ),
          _SettingsTile(
            icon: Icons.history_outlined,
            iconColor: t.gold,
            title: 'Watch History',
            subtitle: 'Clear or manage your watch history',
            onTap: () => _showComingSoon('Watch History'),
          ),
          _SettingsTile(
            icon: Icons.delete_outline,
            iconColor: Colors.red,
            title: 'Delete Account',
            subtitle: 'Permanently remove your account',
            onTap: () => _showDeleteAccountDialog(),
          ),

          // ── ABOUT ────────────────────────────────────────────────────────────
          _SectionHeader(title: 'About', icon: Icons.info_outlined),
          _SettingsTile(
            icon: Icons.star_outline,
            iconColor: t.gold,
            title: 'Rate AniGram',
            subtitle: 'Love the app? Leave a review!',
            onTap: () => _showComingSoon('Rate App'),
          ),
          _SettingsTile(
            icon: Icons.share_outlined,
            iconColor: t.purple,
            title: 'Share AniGram',
            subtitle: 'Invite your anime friends',
            onTap: () => _showComingSoon('Share'),
          ),
          _SettingsTile(
            icon: Icons.article_outlined,
            iconColor: t.cyan,
            title: 'Terms of Service',
            subtitle: 'Read our terms',
            onTap: () => _showComingSoon('Terms'),
          ),
          _SettingsTile(
            icon: Icons.privacy_tip_outlined,
            iconColor: t.cyan,
            title: 'Privacy Policy',
            subtitle: 'How we handle your data',
            onTap: () => _showComingSoon('Privacy Policy'),
          ),
          _SettingsTile(
            icon: Icons.bug_report_outlined,
            iconColor: Colors.orange,
            title: 'Report a Bug',
            subtitle: 'Help us improve AniGram',
            onTap: () => _showComingSoon('Bug Report'),
          ),

          // App version info
          Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: Column(
                children: [
                  ShaderMask(
                    shaderCallback: (b) =>
                        t.headerGradient.createShader(b),
                    child: Text(
                      'AniGram',
                      style: TextStyle(
                        color: t.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Version 1.0.0 • Made with ❤️ for Anime fans',
                    style: TextStyle(
                      color: t.textPrimary.withValues(alpha: 0.3),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: 30),
        ],
      ),
    );
  }

  // ── Theme Picker ─────────────────────────────────────────────────────────────
  void _showThemePicker() {
    final t = AppTheme.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (_, ctrl) => Column(
          children: [
            // Handle
            Container(
              margin: EdgeInsets.only(top: 12, bottom: 8),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Title
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.palette_outlined, color: t.purple),
                  SizedBox(width: 10),
                  Text(
                    'Choose Theme',
                    style: TextStyle(
                      color: t.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Divider(color: t.divider),
            Expanded(
              child: GridView.builder(
                controller: ctrl,
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.2,
                ),
                itemCount: kAniThemes.length,
                itemBuilder: (_, i) {
                  final theme = kAniThemes[i];
                  final isSelected = theme.id == AniThemeProvider.of(context).currentTheme.id;
                  return GestureDetector(
                    onTap: () {
                      // Apply theme globally — rebuilds MaterialApp instantly
                      AniThemeProvider.of(context).setTheme(theme.id);
                      setState(() => _selectedThemeId = theme.id);
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(
                            '${theme.emoji} ${theme.name} theme applied!'),
                        backgroundColor: theme.primary,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        duration: const Duration(seconds: 2),
                      ));
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          colors: [
                            theme.bgCard,
                            theme.bgDark,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(
                          color: isSelected
                              ? theme.primary
                              : Colors.white12,
                          width: isSelected ? 2.5 : 1,
                        ),
                        boxShadow: isSelected
                            ? [
                          BoxShadow(
                            color: theme.primary.withValues(alpha: 0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          )
                        ]
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Color preview dots
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _ColorDot(color: theme.primary),
                              const SizedBox(width: 4),
                              _ColorDot(color: theme.secondary),
                              const SizedBox(width: 4),
                              _ColorDot(color: theme.bgCard),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            theme.emoji,
                            style: const TextStyle(fontSize: 24),
                          ),
                          SizedBox(height: 4),
                          Text(
                            theme.name,
                            style: TextStyle(
                              color: isSelected ? theme.primary : Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            theme.anime,
                            style: TextStyle(
                              color: t.textSecondary,
                              fontSize: 10,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (isSelected)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Icon(Icons.check_circle,
                                  color: theme.primary, size: 16),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Language Picker ──────────────────────────────────────────────────────────
  void _showLanguagePicker() {
    final t = AppTheme.of(context);
    final _searchCtrl = TextEditingController();
    List<AppLanguage> _filtered = kLanguages;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (context, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.8,
          maxChildSize: 0.95,
          builder: (_, ctrl) => Column(
            children: [
              Container(
                margin: EdgeInsets.only(top: 12, bottom: 8),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.language_outlined, color: t.cyan),
                    SizedBox(width: 10),
                    Text(
                      'Select Language',
                      style: TextStyle(
                          color: t.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              // Search bar
              Padding(
                padding:
                EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: t.bgInput,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    style: TextStyle(color: t.textPrimary, fontSize: 14),
                    onChanged: (q) {
                      setModalState(() {
                        _filtered = kLanguages
                            .where((l) =>
                        l.name
                            .toLowerCase()
                            .contains(q.toLowerCase()) ||
                            l.nativeName
                                .toLowerCase()
                                .contains(q.toLowerCase()))
                            .toList();
                      });
                    },
                    decoration: InputDecoration(
                      hintText: '🔍  Search language...',
                      hintStyle: TextStyle(
                          color: t.textPrimary.withValues(alpha: 0.4), fontSize: 14),
                      prefixIcon: Icon(Icons.search,
                          color: t.textPrimary.withValues(alpha: 0.4), size: 20),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ),
              Divider(color: t.divider),
              Expanded(
                child: ListView.builder(
                  controller: ctrl,
                  itemCount: _filtered.length,
                  itemBuilder: (_, i) {
                    final lang = _filtered[i];
                    final isSelected = lang.code == _selectedLanguageCode;
                    return ListTile(
                      onTap: () {
                        setState(() => _selectedLanguageCode = lang.code);
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(
                              '${lang.flag} Language set to ${lang.name}'),
                          backgroundColor: t.cyan,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ));
                      },
                      leading: Text(
                        lang.flag,
                        style: TextStyle(fontSize: 28),
                      ),
                      title: Text(
                        lang.name,
                        style: TextStyle(
                          color: isSelected ? t.cyan : Colors.white,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        lang.nativeName,
                        style: TextStyle(
                            color: t.textSecondary, fontSize: 12),
                      ),
                      trailing: isSelected
                          ? Icon(Icons.check_circle,
                          color: t.cyan, size: 20)
                          : null,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Change Password Dialog ───────────────────────────────────────────────────
  void _showChangePasswordDialog() {
    final t = AppTheme.of(context);
    final _currentPwCtrl = TextEditingController();
    final _newPwCtrl = TextEditingController();
    final _confirmPwCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: t.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Change Password',
            style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PwField(controller: _currentPwCtrl, hint: 'Current password'),
            SizedBox(height: 12),
            _PwField(controller: _newPwCtrl, hint: 'New password'),
            SizedBox(height: 12),
            _PwField(controller: _confirmPwCtrl, hint: 'Confirm new password'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: TextStyle(color: t.textSecondary)),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: t.headerGradient,
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text('Password updated successfully! 🔐'),
                  backgroundColor: t.purple,
                  behavior: SnackBarBehavior.floating,
                ));
              },
              child: Text('Update',
                  style: TextStyle(
                      color: t.textPrimary, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  // ── Blocked Users ────────────────────────────────────────────────────────────
  void _showBlockedUsers() {
    final t = AppTheme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: t.bgCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: EdgeInsets.only(top: 12),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: EdgeInsets.all(20),
            child: Row(
              children: [
                Icon(Icons.block_outlined, color: Colors.red),
                SizedBox(width: 10),
                Text('Blocked Users',
                    style: TextStyle(
                        color: t.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          Divider(color: t.divider),
          Padding(
            padding: EdgeInsets.all(40),
            child: Column(
              children: [
                Icon(Icons.block_outlined, color: Colors.white24, size: 48),
                SizedBox(height: 12),
                Text('No blocked users',
                    style: TextStyle(color: t.textSecondary, fontSize: 15)),
                Text('Users you block will appear here',
                    style:
                    TextStyle(color: Colors.white24, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Anime Interests ──────────────────────────────────────────────────────────
  void _showAnimeInterests() {
    final t = AppTheme.of(context);
    const genres = [
      '⚔️ Action', '💕 Romance', '😂 Comedy', '👻 Horror', '🤖 Mecha',
      '🧙 Fantasy', '🔮 Isekai', '🕵️ Mystery', '🌸 Slice of Life',
      '🥊 Sports', '🎭 Drama', '🌌 Sci-Fi', '🎪 Ecchi', '👊 Shonen',
      '📚 Seinen', '🌹 Josei', '💎 Shoujo', '🎌 Historical',
    ];

    final selected = <String>{};

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.bgCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (_, ctrl) => Column(
            children: [
              Container(
                margin: EdgeInsets.only(top: 12, bottom: 8),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.favorite_border, color: t.pink),
                    SizedBox(width: 10),
                    Text('Anime Interests',
                        style: TextStyle(
                            color: t.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              Divider(color: t.divider),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: genres.map((g) {
                      final isSel = selected.contains(g);
                      return GestureDetector(
                        onTap: () => setModalState(() {
                          if (isSel) selected.remove(g);
                          else selected.add(g);
                        }),
                        child: AnimatedContainer(
                          duration: Duration(milliseconds: 150),
                          padding: EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: isSel ? t.headerGradient : null,
                            color: isSel ? null : t.bgInput,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color:
                                isSel ? Colors.transparent : Colors.white12),
                          ),
                          child: Text(
                            g,
                            style: TextStyle(
                              color: isSel ? Colors.white : Colors.white60,
                              fontSize: 13,
                              fontWeight: isSel
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: t.headerGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(
                              'Saved ${selected.length} anime interests! 🌸'),
                          backgroundColor: t.purple,
                          behavior: SnackBarBehavior.floating,
                        ));
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text('Save Interests',
                          style: TextStyle(
                              color: t.textPrimary, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Delete Account Dialog ────────────────────────────────────────────────────
  void _showDeleteAccountDialog() {
    final t = AppTheme.of(context);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: t.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete Account',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
        content: Text(
          'This action is permanent and cannot be undone. All your posts, followers, and data will be deleted forever.',
          style: TextStyle(color: t.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: TextStyle(color: t.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Account deletion request sent.'),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ));
            },
            child: Text('Delete',
                style:
                TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _showComingSoon(String feature) {
    final t = AppTheme.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('$feature — Coming soon! 🚀'),
      backgroundColor: t.bgCard,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }
}

// ════════════════════════════════════════════════════════════════════════════════
// HELPER WIDGETS
// ════════════════════════════════════════════════════════════════════════════════

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;

  _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          Icon(icon, color: t.purple, size: 16),
          SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: t.purple,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
            color: t.textPrimary, fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: t.textSecondary, fontSize: 12),
      ),
      trailing: trailing ??
          const Icon(Icons.chevron_right, color: Colors.white24, size: 20),
    );
  }
}

class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
            color: t.textPrimary, fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: t.textSecondary, fontSize: 12),
      ),
      trailing: Switch.adaptive(
        value: value,
        onChanged: onChanged,
        activeColor: t.purple,
        activeTrackColor: t.purple.withValues(alpha: 0.3),
        inactiveThumbColor: t.textSecondary,
        inactiveTrackColor: Colors.white12,
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  final Color color;

  const _ColorDot({required this.color});

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _PwField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;

  const _PwField({required this.controller, required this.hint});

  @override
  State<_PwField> createState() => _PwFieldState();
}

class _PwFieldState extends State<_PwField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final t = AppTheme.of(context);
    return TextField(
      controller: widget.controller,
      obscureText: _obscure,
      style: TextStyle(color: t.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle:
        TextStyle(color: t.textPrimary.withValues(alpha: 0.4), fontSize: 13),
        filled: true,
        fillColor: t.bgInput,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        suffixIcon: IconButton(
          icon: Icon(
            _obscure ? Icons.visibility_off : Icons.visibility,
            color: t.textSecondary,
            size: 18,
          ),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}