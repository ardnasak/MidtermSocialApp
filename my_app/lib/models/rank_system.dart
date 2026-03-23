import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// RANK SYSTEM  —  Mobile Legends Style Badges + Naruto Titles
//
// HOW THE WHOLE SYSTEM WORKS (end to end):
//
//   STEP 1 — Someone likes your post
//     → post_service.dart toggleLike() runs
//     → Firestore: users/{yourUid}.totalLikes  += 1
//
//   STEP 2 — Your profile screen loads
//     → profile_screen.dart reads totalLikes from your Firestore user doc
//     → Calls RankSystem.getBadgeRank(totalLikes)  → gets your BadgeRank
//     → Calls RankSystem.getNarutoTitle(totalLikes) → gets your NarutoTitle
//
//   STEP 3 — UI displays your rank
//     → RankedProfileAvatar shows rank frame PNG around your profile picture
//     → RankProgressCard shows badge icon + title + progress bar
//
// TWO PARALLEL RANK TRACKS:
//   • Badge Rank  (Mobile Legends style): Elite → Master → ... → Immortal
//   • Naruto Title (ninja rank):          Student → Genin → ... → Hokage
//   Both are based on the SAME totalLikes number — they just display differently
// ═══════════════════════════════════════════════════════════════════════════════


// ═══════════════════════════════════════════════════════════════════════════════
// BADGERANK MODEL
// Holds all the data for one rank tier (e.g. "Legend")
// ═══════════════════════════════════════════════════════════════════════════════
class BadgeRank {
  final String name;           // display name e.g. "Legend"
  final String imagePath;      // path to the FRAME png (surrounds profile pic)
  final String badgeImagePath; // path to the BADGE png (small icon, no frame)
  final Color color;           // glow/ring color for this rank
  final Color bgColor;         // background color for rank pill/badge container
  final int minLikes;          // how many totalLikes needed to REACH this rank
  final int maxLikes;          // max likes before moving to next rank (-1 = no limit / top rank)

  const BadgeRank({
    required this.name,
    required this.imagePath,
    required this.badgeImagePath,
    required this.color,
    required this.bgColor,
    required this.minLikes,
    required this.maxLikes,
  });
}

// ═══════════════════════════════════════════════════════════════════════════════
// NARUTOTITLE MODEL
// Holds data for one Naruto ninja title (e.g. "Jonin")
// Mirrors the same like ranges as BadgeRank but shows a different label
// ═══════════════════════════════════════════════════════════════════════════════
class NarutoTitle {
  final String title;    // e.g. "Jonin"
  final Color color;     // color shown next to the title text
  final int minLikes;
  final int maxLikes;

  const NarutoTitle({
    required this.title,
    required this.color,
    required this.minLikes,
    required this.maxLikes,
  });
}

// ═══════════════════════════════════════════════════════════════════════════════
// RANK SYSTEM CLASS
//
// This class contains:
//   • All rank tier definitions (badgeRanks list)
//   • All Naruto title definitions (narutoTitles list)
//   • Helper methods to look up rank/title from a totalLikes number
//
// RANK TIERS AND LIKE THRESHOLDS:
//   Elite           → 1 – 100           (Student)
//   Master          → 101 – 625,087     (Genin)
//   Grandmaster     → 625,088 – 1.25M   (Chunin)
//   Epic            → 1.25M – 1.875M    (High Chunin)
//   Legend          → 1.875M – 2.5M     (Jonin)
//   Mythic          → 2.5M – 3.125M     (High Jonin)
//   Honor           → 3.125M – 3.75M    (ANBU)
//   Glory           → 3.75M – 5M        (Sannin)
//   Immortal        → 5M+               (Hokage)
// ═══════════════════════════════════════════════════════════════════════════════
class RankSystem {

  // ── ALL BADGE RANKS ───────────────────────────────────────────────────────────
  // Ordered from LOWEST to HIGHEST rank.
  // getBadgeRank() loops from the end (highest) downward to find your rank.
  static const List<BadgeRank> badgeRanks = [

    // ELITE — newcomer rank, requires just 1 like
    BadgeRank(
      name: 'Elite',
      imagePath: 'assets/ranks/elite_frame.png',
      badgeImagePath: 'assets/badges/elite.png',
      color: Color(0xFF78909C),   // grey-blue glow
      bgColor: Color(0xFF37474F),
      minLikes: 1,
      maxLikes: 100,
    ),

    // MASTER — first milestone after 100 likes
    BadgeRank(
      name: 'Master',
      imagePath: 'assets/ranks/master_frame.png',
      badgeImagePath: 'assets/badges/master.png',
      color: Color(0xFF8D6E63),   // brown glow
      bgColor: Color(0xFF4E342E),
      minLikes: 101,
      maxLikes: 625087,
    ),

    // GRANDMASTER
    BadgeRank(
      name: 'Grandmaster',
      imagePath: 'assets/ranks/grandmaster_frame.png',
      badgeImagePath: 'assets/badges/grandmaster.png',
      color: Color(0xFFB0BEC5),   // silver glow
      bgColor: Color(0xFF546E7A),
      minLikes: 625088,
      maxLikes: 1250075,
    ),

    // EPIC
    BadgeRank(
      name: 'Epic',
      imagePath: 'assets/ranks/epic_frame.png',
      badgeImagePath: 'assets/badges/epic.png',
      color: Color(0xFF9C27B0),   // purple glow
      bgColor: Color(0xFF4A148C),
      minLikes: 1250076,
      maxLikes: 1875062,
    ),

    // LEGEND
    BadgeRank(
      name: 'Legend',
      imagePath: 'assets/ranks/legend_frame.png',
      badgeImagePath: 'assets/badges/legend.png',
      color: Color(0xFFFFD700),   // gold glow
      bgColor: Color(0xFF827717),
      minLikes: 1875063,
      maxLikes: 2500050,
    ),

    // MYTHIC
    BadgeRank(
      name: 'Mythic',
      imagePath: 'assets/ranks/mythic_frame.png',
      badgeImagePath: 'assets/badges/mythic.png',
      color: Color(0xFF7C4DFF),   // deep purple glow
      bgColor: Color(0xFF311B92),
      minLikes: 2500051,
      maxLikes: 3125037,
    ),

    // HONOR (Mythical Honor)
    BadgeRank(
      name: 'Honor',
      imagePath: 'assets/ranks/mythicalhonor_frame.png',
      badgeImagePath: 'assets/badges/mythicalhonor.png',
      color: Color(0xFF00BCD4),   // cyan glow
      bgColor: Color(0xFF006064),
      minLikes: 3125038,
      maxLikes: 3750025,
    ),

    // GLORY (Mythical Glory)
    BadgeRank(
      name: 'Glory',
      imagePath: 'assets/ranks/glory_frame.png',
      badgeImagePath: 'assets/badges/mythicalglory.png',
      color: Color(0xFFFF6D00),   // orange glow
      bgColor: Color(0xFFBF360C),
      minLikes: 3750026,
      maxLikes: 4999999,
    ),

    // IMMORTAL — the highest rank, no upper limit (maxLikes = -1)
    BadgeRank(
      name: 'Immortal',
      imagePath: 'assets/ranks/immortal_frame.png',
      badgeImagePath: 'assets/badges/immortal.png',
      color: Color(0xFFFF4DB8),   // pink glow
      bgColor: Color(0xFF880E4F),
      minLikes: 5000000,
      maxLikes: -1, // -1 means no maximum — this is the top rank
    ),
  ];

  // ── ALL NARUTO TITLES ─────────────────────────────────────────────────────────
  // Shown alongside the badge rank on the profile screen
  // Same totalLikes thresholds as badgeRanks — just Naruto-themed names
  static const List<NarutoTitle> narutoTitles = [
    NarutoTitle(title: 'Student',    color: Color(0xFF9E9E9E), minLikes: 1,       maxLikes: 100),
    NarutoTitle(title: 'Genin',      color: Color(0xFF66BB6A), minLikes: 101,     maxLikes: 625087),
    NarutoTitle(title: 'Chunin',     color: Color(0xFF26A69A), minLikes: 625088,  maxLikes: 1250075),
    NarutoTitle(title: 'High Chunin',color: Color(0xFF42A5F5), minLikes: 1250076, maxLikes: 1875062),
    NarutoTitle(title: 'Jonin',      color: Color(0xFFAB47BC), minLikes: 1875063, maxLikes: 2500050),
    NarutoTitle(title: 'High Jonin', color: Color(0xFF7C4DFF), minLikes: 2500051, maxLikes: 3125037),
    NarutoTitle(title: 'ANBU',       color: Color(0xFF26C6DA), minLikes: 3125038, maxLikes: 3750025),
    NarutoTitle(title: 'Sannin',     color: Color(0xFFFF7043), minLikes: 3750026, maxLikes: 4999999),
    NarutoTitle(title: 'Hokage',     color: Color(0xFFFFD700), minLikes: 5000000, maxLikes: -1),
  ];

  // ── GET BADGE RANK ────────────────────────────────────────────────────────────
  // Takes totalLikes and returns the matching BadgeRank object.
  //
  // HOW IT WORKS:
  //   It loops the list from the END (highest rank = Immortal) backward.
  //   The first rank whose minLikes is <= totalLikes is returned.
  //   Example: totalLikes = 500
  //     → Check Immortal (5M)? No, 500 < 5M
  //     → Check Glory (3.75M)? No
  //     → ... keep going down ...
  //     → Check Master (101)? Yes! 500 >= 101 → return Master
  static BadgeRank getBadgeRank(int totalLikes) {
    if (totalLikes <= 0) return badgeRanks.first; // 0 likes = Elite (lowest)
    for (int i = badgeRanks.length - 1; i >= 0; i--) {
      if (totalLikes >= badgeRanks[i].minLikes) return badgeRanks[i];
    }
    return badgeRanks.first;
  }

  // ── GET NARUTO TITLE ──────────────────────────────────────────────────────────
  // Same lookup logic as getBadgeRank but for NarutoTitle objects
  static NarutoTitle getNarutoTitle(int totalLikes) {
    if (totalLikes <= 0) return narutoTitles.first;
    for (int i = narutoTitles.length - 1; i >= 0; i--) {
      if (totalLikes >= narutoTitles[i].minLikes) return narutoTitles[i];
    }
    return narutoTitles.first;
  }

  // ── FORMAT LIKES ─────────────────────────────────────────────────────────────
  // Converts a raw number to a readable string:
  //   1500      → "1.5K"
  //   2000000   → "2.0M"
  //   500       → "500"
  static String formatLikes(int likes) {
    if (likes >= 1000000) return '${(likes / 1000000).toStringAsFixed(1)}M';
    if (likes >= 1000) return '${(likes / 1000).toStringAsFixed(1)}K';
    return '$likes';
  }

  // ── RANK PROGRESS ─────────────────────────────────────────────────────────────
  // Returns a value between 0.0 and 1.0 showing how far through the current
  // rank tier the user is. Used to fill the progress bar in RankProgressCard.
  //
  // Example: User has 300 likes, in Master tier (101 to 625,087)
  //   range    = 625087 - 101 = 624,986
  //   progress = 300 - 101    = 199
  //   result   = 199 / 624,986 ≈ 0.0003  (very start of Master tier)
  static double rankProgress(int totalLikes) {
    final rank = getBadgeRank(totalLikes);
    if (rank.maxLikes == -1) return 1.0; // Immortal — always full bar
    final range = rank.maxLikes - rank.minLikes;
    final progress = totalLikes - rank.minLikes;
    return (progress / range).clamp(0.0, 1.0); // clamp keeps it between 0 and 1
  }
}


// ═══════════════════════════════════════════════════════════════════════════════
// RANKED PROFILE AVATAR WIDGET
//
// Displays a profile picture with the rank frame overlaid around it.
// The frame image is a PNG with a circular cutout in the middle where the
// profile photo shows through.
//
// Layout (layers from bottom to top):
//   [1] Rank frame PNG  (background, full size e.g. 2.8x radius)
//   [2] Glow ring       (colored border with blur around the profile circle)
//   [3] Profile photo   (CircleAvatar in the center)
//
// Usage in profile_screen.dart:
//   RankedProfileAvatar(
//     imageUrl: userData['profileImageUrl'],
//     totalLikes: userData['totalLikes'] ?? 0,
//     radius: 44,
//   )
// ═══════════════════════════════════════════════════════════════════════════════
class RankedProfileAvatar extends StatelessWidget {
  final String? imageUrl;
  final int totalLikes;   // used to look up the rank
  final double radius;    // radius of the inner profile picture circle
  final bool showGlow;    // whether to show the colored glow ring

  const RankedProfileAvatar({
    super.key,
    required this.imageUrl,
    required this.totalLikes,
    this.radius = 44,
    this.showGlow = true,
  });

  @override
  Widget build(BuildContext context) {
    // Look up the rank for this user's totalLikes
    final rank = RankSystem.getBadgeRank(totalLikes);

    // The frame PNG is displayed at 2.8x the avatar radius so it wraps around
    final frameSize = radius * 2.8;

    return SizedBox(
      width: frameSize,
      height: frameSize,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [

          // LAYER 1: Rank frame image (the decorative border/frame around the avatar)
          // This is a PNG asset from assets/ranks/ — each rank has its own frame
          Image.asset(
            rank.imagePath,   // e.g. assets/ranks/legend_frame.png
            width: frameSize,
            height: frameSize,
            fit: BoxFit.contain,
          ),

          // LAYER 2: Colored glow ring (matches the rank's color)
          // This is a Container with a circular border + box shadow
          if (showGlow)
            Container(
              width: radius * 2 + 6,
              height: radius * 2 + 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: rank.color.withValues(alpha: 0.6), // rank-colored glow
                    blurRadius: 12,
                    spreadRadius: 3,
                  ),
                ],
                border: Border.all(color: rank.color, width: 2.5),
              ),
            ),

          // LAYER 3: The actual profile photo in the center
          CircleAvatar(
            radius: radius,
            backgroundImage: imageUrl != null && imageUrl!.isNotEmpty
                ? NetworkImage(imageUrl!)
                : null,
            backgroundColor: const Color(0xFF12121A),
            // Show a person icon if no profile image is set
            child: imageUrl == null || imageUrl!.isEmpty
                ? Icon(Icons.person, color: Colors.white54, size: radius)
                : null,
          ),

        ],
      ),
    );
  }
}


// ═══════════════════════════════════════════════════════════════════════════════
// RANK PROGRESS CARD WIDGET
//
// The card shown on the profile screen that displays:
//   • Badge icon (small PNG, no frame)
//   • Rank name  (e.g. "Legend") in rank color
//   • Naruto title (e.g. "🍃 Jonin") in title color
//   • Total likes count (formatted e.g. "1.9M")
//   • Progress bar showing how close to the next rank
//   • "X more likes to next rank" hint text
//
// Used in profile_screen.dart like:
//   RankProgressCard(totalLikes: totalLikes)
// ═══════════════════════════════════════════════════════════════════════════════
class RankProgressCard extends StatelessWidget {
  final int totalLikes;

  const RankProgressCard({super.key, required this.totalLikes});

  @override
  Widget build(BuildContext context) {
    // Look up rank and title based on totalLikes
    final rank = RankSystem.getBadgeRank(totalLikes);
    final title = RankSystem.getNarutoTitle(totalLikes);

    // progress = 0.0 (just reached this rank) to 1.0 (about to rank up)
    final progress = RankSystem.rankProgress(totalLikes);

    // isMaxRank = true when user is Immortal (no higher rank exists)
    final isMaxRank = rank.maxLikes == -1;

    // How many more likes until the NEXT rank
    final likesNeeded = isMaxRank ? 0 : rank.maxLikes - totalLikes + 1;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF12121A),
        borderRadius: BorderRadius.circular(16),
        // The border and shadow use the rank's color for a themed look
        border: Border.all(color: rank.color.withValues(alpha: 0.4), width: 1),
        boxShadow: [
          BoxShadow(
            color: rank.color.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // ── TOP ROW: Badge icon + Rank name + Naruto title + Total likes ──────
          Row(
            children: [

              // Badge icon (the small badge PNG, NOT the frame)
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: rank.color.withValues(alpha: 0.5),
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Image.asset(
                  rank.badgeImagePath, // e.g. assets/badges/legend.png
                  width: 48,
                  height: 48,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 12),

              // Rank name + Naruto title stacked vertically
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Rank name in the rank's color e.g. "Legend" in gold
                    Text(
                      rank.name,
                      style: TextStyle(
                        color: rank.color,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    // Naruto title in the title's color e.g. "🍃 Jonin" in purple
                    Text(
                      '🍃 ${title.title}',
                      style: TextStyle(
                        color: title.color,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              // Total likes counter (top-right of the card)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Total Likes',
                    style: TextStyle(color: Colors.white38, fontSize: 10),
                  ),
                  Text(
                    RankSystem.formatLikes(totalLikes), // e.g. "1.9M"
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 14),

          // ── PROGRESS BAR (only shown if NOT at max rank) ──────────────────────
          if (!isMaxRank) ...[

            // Labels: current rank name on left, next rank name on right
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(rank.name,
                    style: const TextStyle(color: Colors.white54, fontSize: 10)),
                Builder(builder: (_) {
                  // Get the next rank in the list
                  final idx = RankSystem.badgeRanks.indexOf(rank);
                  final nextRank = idx < RankSystem.badgeRanks.length - 1
                      ? RankSystem.badgeRanks[idx + 1]
                      : null;
                  return Text(nextRank?.name ?? '',
                      style: const TextStyle(color: Colors.white54, fontSize: 10));
                }),
              ],
            ),
            const SizedBox(height: 4),

            // The actual progress bar — fills from left to right in rank color
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,          // 0.0 to 1.0
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(rank.color),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 6),

            // "X more likes to next rank" hint
            Text(
              '${RankSystem.formatLikes(likesNeeded)} more likes to next rank',
              style: const TextStyle(color: Colors.white38, fontSize: 11),
            ),

          ] else ...[
            // User is Immortal (max rank) — show a special message instead
            Center(
              child: Text(
                '⚡ You have reached the highest rank! ⚡',
                style: TextStyle(
                  color: rank.color,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ],

        ],
      ),
    );
  }
}