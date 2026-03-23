// ═══════════════════════════════════════════════════════════════════════════════
// APP THEME — Dynamic version (no naming conflicts)
//
// USE:
//   final t = AppTheme.of(context);   ← dynamic, reacts to theme picker
//   color: t.bgDark
//   color: AppTheme.staticBgDark      ← compile-time const fallback
// ═══════════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'theme_notifier.dart';

class AppTheme {
  // ── Instance fields (dynamic) ─────────────────────────────────────────────────
  final Color bgDark;
  final Color bgCard;
  final Color bgInput;
  final Color purple;
  final Color pink;
  final Color cyan;
  final Color gold;
  final Color textPrimary;
  final Color textSecondary;
  final Color divider;
  final LinearGradient storyGradient;
  final LinearGradient headerGradient;
  final LinearGradient cardGradient;

  AppTheme._({
    required this.bgDark,
    required this.bgCard,
    required this.bgInput,
    required this.purple,
    required this.pink,
    required this.cyan,
    required this.gold,
    required this.textPrimary,
    required this.textSecondary,
    required this.divider,
    required this.storyGradient,
    required this.headerGradient,
    required this.cardGradient,
  });

  factory AppTheme.of(BuildContext context) {
    final ani = AniThemeProvider.of(context).currentTheme;
    final isLight = ani.bgDark.computeLuminance() > 0.2;
    final fg = isLight ? Colors.black87 : Colors.white;
    final fgSec = isLight ? Colors.black45 : const Color(0xFFAAAAAA);

    return AppTheme._(
      bgDark:        ani.bgDark,
      bgCard:        ani.bgCard,
      bgInput:       Color.lerp(ani.bgCard, ani.primary, 0.10)!,
      purple:        ani.primary,
      pink:          ani.secondary,
      cyan:          const Color(0xFF00E5FF),
      gold:          const Color(0xFFFFD700),
      textPrimary:   fg,
      textSecondary: fgSec,
      divider:       Color.lerp(ani.bgCard, ani.primary, 0.18)!,
      storyGradient: LinearGradient(
        colors: [ani.primary, ani.secondary, ani.primary.withValues(alpha: 0.7)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      headerGradient: LinearGradient(
        colors: [ani.primary, ani.secondary],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ),
      cardGradient: LinearGradient(
        colors: [ani.bgCard, ani.bgDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    );
  }

  // ── Static compile-time constants (dark-theme fallback) ───────────────────────
  static const Color staticBgDark        = Color(0xFF0A0A0F);
  static const Color staticBgCard        = Color(0xFF12121A);
  static const Color staticBgInput       = Color(0xFF1A1A2E);
  static const Color staticPurple        = Color(0xFF7C4DFF);
  static const Color staticPink          = Color(0xFFFF4DB8);
  static const Color staticCyan          = Color(0xFF00E5FF);
  static const Color staticGold          = Color(0xFFFFD700);
  static const Color staticTextSecondary = Color(0xFFAAAAAA);
  static const Color staticDivider       = Color(0xFF1E1E2E);

  static const LinearGradient staticStoryGradient = LinearGradient(
    colors: [Color(0xFF7C4DFF), Color(0xFFFF4DB8), Color(0xFFFF6B35)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient staticHeaderGradient = LinearGradient(
    colors: [Color(0xFF7C4DFF), Color(0xFFFF4DB8)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
  static const LinearGradient staticCardGradient = LinearGradient(
    colors: [Color(0xFF12121A), Color(0xFF1A1A2E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ── Static data ───────────────────────────────────────────────────────────────
  static const List<Map<String, String>> animePosts = [
    {'username':'Tanjiro Kamado','profileUrl':'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQuUHuM2ypu3-nYg-kKxj5WhH--dLOuWEw67A&s','imageUrl':'https://static0.srcdn.com/wordpress/wp-content/uploads/2024/05/gnzudhrbiaagb1i.jpg?w=1200&h=900&fit=crop','caption':'Firee Balll 🔥 #anime #ghibli','likes':'12.4K','tag':'#Demon Slayer'},
    {'username':'Baki99','profileUrl':'https://cdn.myanimelist.net/images/characters/11/522460.jpg?s=40a068e9e3ec37aba925f381fcb4ef03','imageUrl':'https://qph.cf2.quoracdn.net/main-qimg-cd2e802f4a3fea04102e602548d37b71-lq?w=600','caption':'Father vs Son#baki #anime','likes':'8.7K','tag':'#Baki Hanma'},
    {'username':'Naruto','profileUrl':'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTHY7jeDvwdF2MYu2gvt17Yq4udTTFs8VfjXw&s','imageUrl':'https://static0.srcdn.com/wordpress/wp-content/uploads/wm/2025/06/naruto.jpg?q=49&fit=crop&w=825&dpr=2?w=600','caption':'to the Greatest Hokage  #Naruto','likes':'5.2K','tag':'#Naruto'},
    {'username':'Luffy','profileUrl':'https://static0.thegamerimages.com/wordpress/wp-content/uploads/2024/07/one-piece-luffy-inherit-the-will-of-d-on-manga-pages.jpg?w=1600&h=900&fit=crop?w=150','imageUrl':'https://static0.gamerantimages.com/wordpress/wp-content/uploads/2025/10/luffy-new-power-up.png?w=1200&h=628&fit=crop?w=600','caption':'To find the One Piece #luffy','likes':'21.1K','tag':'#Luffy'},
    {'username':'Guko','profileUrl':'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRjn_jJPcRkgpTJ9aGTF4xc_EFC7pEaVTti2A&s','imageUrl':'https://res.cloudinary.com/dprq0jxnq/image/upload/v1772386622/guko_pyae0a.jpg?w=600','caption':'The Strongest #dragonballsuper','likes':'33.9K','tag':'#Dragon Ball Super'},
  ];

  static const List<Map<String, String>> animeStories = [
    {'username':'Tanjiro','imageUrl':'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQuUHuM2ypu3-nYg-kKxj5WhH--dLOuWEw67A&s'},
    {'username':'Baki00','imageUrl':'https://cdn.myanimelist.net/images/characters/11/522460.jpg?s=40a068e9e3ec37aba925f381fcb4ef03'},
    {'username':'Naruto','imageUrl':'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTHY7jeDvwdF2MYu2gvt17Yq4udTTFs8VfjXw&s?w=300'},
    {'username':'luffy','imageUrl':'https://static0.thegamerimages.com/wordpress/wp-content/uploads/2024/07/one-piece-luffy-inherit-the-will-of-d-on-manga-pages.jpg?w=300'},
    {'username':'guko','imageUrl':'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRjn_jJPcRkgpTJ9aGTF4xc_EFC7pEaVTti2A&s?w=300'},
    {'username':'one.punch','imageUrl':'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTYnOe5Vwys8zJ6Jd7w3i4hqC9voox36N68nw&s'},
  ];

  static const List<Map<String, String>> animeReels = [
    {'username':'reels.anime','videoUrl':'https://res.cloudinary.com/dprq0jxnq/video/upload/v1772383653/SnapTik-dot-Kim-51ed131d1e31b27457e78380a0164416_wnd0gx.mp4','thumbnailUrl':'https://images.unsplash.com/photo-1578632767115-351597cf2477?w=400','caption':'⚔️ Demon Slayer epic fight scenes','likes':'45.2K','comments':'1.2K'},
    {'username':'ghibli.clips','videoUrl':'https://res.cloudinary.com/dprq0jxnq/video/upload/v1772383653/SnapTik-dot-Kim-891833e5ceb6d9c71b6a8aa68168a195_vyu0sz.mp4','thumbnailUrl':'https://images.unsplash.com/photo-1541562232579-512a21360020?w=400','caption':'Baki vs Unchained','likes':'89.1K','comments':'3.4K'},
    {'username':'demon.reels','videoUrl':'https://res.cloudinary.com/dprq0jxnq/video/upload/v1772383651/SnapTik-dot-Kim-853f502e47fbd6a17553a5275e0400c2_zbxael.mp4','thumbnailUrl':'https://images.unsplash.com/photo-1613461920867-9ea115749bf9?w=400','caption':'Guko trespass to the domain of a God','likes':'112.7K','comments':'5.6K'},
    {'username':'Naruto','videoUrl':'https://res.cloudinary.com/dprq0jxnq/video/upload/v1772383648/SnapTik-dot-Kim-d8d661146b6767e9304bb2a84f3a91c7_efyqq7.mp4','thumbnailUrl':'https://images.unsplash.com/photo-1613461920867-9ea115749bf9?w=400','caption':'4k edit','likes':'112.7K','comments':'5.6K'},
    {'username':'onepiece.reels','videoUrl':'https://res.cloudinary.com/dprq0jxnq/video/upload/v1772383647/SnapTik-dot-Kim-8467c94df7a97d30e76b00e27344ba31_slqoys.mp4','thumbnailUrl':'https://images.unsplash.com/photo-1613461920867-9ea115749bf9?w=400','caption':'⚔️ JoyBoy Hakiiii','likes':'112.7K','comments':'5.6K'},
  ];

  static const List<Map<String, String>> searchUsers = [
    {'username':'tanjiro','name':'Kamado Tanjiro','imageUrl':'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQuUHuM2ypu3-nYg-kKxj5WhH--dLOuWEw67A&s','followers':'890K'},
    {'username':'baki99','name':'Baki Hanma','imageUrl':'https://cdn.myanimelist.net/images/characters/11/522460.jpg?s=40a068e9e3ec37aba925f381fcb4ef03','followers':'890K'},
    {'username':'Nar','name':'Naruto Uzumaki','imageUrl':'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTHY7jeDvwdF2MYu2gvt17Yq4udTTFs8VfjXw&s?w=150','followers':'2.1M'},
    {'username':'lufy','name':'Monkey D Luffy','imageUrl':'https://static0.thegamerimages.com/wordpress/wp-content/uploads/2024/07/one-piece-luffy-inherit-the-will-of-d-on-manga-pages.jpg?w=150','followers':'456K'},
    {'username':'guko','name':'Son Guko','imageUrl':'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRjn_jJPcRkgpTJ9aGTF4xc_EFC7pEaVTti2A&s?w=150','followers':'5.5M'},
    {'username':'otaku.store','name':'Saitama','imageUrl':'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcTYnOe5Vwys8zJ6Jd7w3i4hqC9voox36N68nw&s?w=150','followers':'78K'},
    {'username':'aot.fan','name':'Attack on Titan','imageUrl':'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRizQYmZeLOVk-ia_24BablwQyp-lhcT_0tog&s?w=150','followers':'3.2M'},
    {'username':'jjk.fan','name':'Jujutsu Kaisen','imageUrl':'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcR5_R_SmIoR_Gu55GsGjYJuO135oswzFDuwZw&s?w=150','followers':'4.1M'},
  ];
}