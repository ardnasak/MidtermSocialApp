import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ─── Reaction Model ───────────────────────────────────────────────────────────
enum AnimeReaction { angry, like, heart, haha, sad, wow }

class ReactionData {
  final AnimeReaction type;
  final String label;
  final String asset;
  final Color labelColor;

  const ReactionData({
    required this.type,
    required this.label,
    required this.asset,
    required this.labelColor,
  });
}

const List<ReactionData> kReactions = [

  ReactionData(
    type: AnimeReaction.like,
    label: 'Like',
    asset: 'assets/reactions/Naruto.png',
    labelColor: Color(0xFF2196F3),
  ),
  ReactionData(
    type: AnimeReaction.heart,
    label: 'Heart',
    asset: 'assets/reactions/Gojo.png',
    labelColor: Color(0xFFE91E63),
  ),
  ReactionData(
    type: AnimeReaction.haha,
    label: 'Haha',
    asset: 'assets/reactions/Luffy.png',
    labelColor: Color(0xFFFF9800),
  ),
  ReactionData(
    type: AnimeReaction.sad,
    label: 'Sad',
    asset: 'assets/reactions/saitama.png',
    labelColor: Color(0xFF9E9E9E),
  ),
  ReactionData(
    type: AnimeReaction.wow,
    label: 'Wow',
    asset: 'assets/reactions/baki.png',
    labelColor: Color(0xFF7C4DFF),
  ),
  ReactionData(
    type: AnimeReaction.angry,
    label: 'Angry',
    asset: 'assets/reactions/Tanjiro.png',
    labelColor: Color(0xFFFF5722),
  ),
];

ReactionData reactionDataFor(AnimeReaction r) =>
    kReactions.firstWhere((e) => e.type == r);

// ─────────────────────────────────────────────────────────────────────────────
// AnimeReactionButton
// ─────────────────────────────────────────────────────────────────────────────
class AnimeReactionButton extends StatefulWidget {
  final AnimeReaction? currentReaction;
  final void Function(AnimeReaction? reaction) onReactionChanged;
  final bool compact;

  const AnimeReactionButton({
    super.key,
    required this.currentReaction,
    required this.onReactionChanged,
    this.compact = false,
  });

  @override
  State<AnimeReactionButton> createState() => _AnimeReactionButtonState();
}

class _AnimeReactionButtonState extends State<AnimeReactionButton>
    with TickerProviderStateMixin {
  OverlayEntry? _overlayEntry;
  bool _barVisible = false;
  Timer? _showTimer;
  Timer? _hideTimer;

  late AnimationController _barCtrl;
  late Animation<double> _barScale;
  late Animation<double> _barFade;
  late AnimationController _bounceCtrl;
  late Animation<double> _bounceAnim;

  @override
  void initState() {
    super.initState();
    _barCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 200));
    _barScale = CurvedAnimation(parent: _barCtrl, curve: Curves.easeOutBack);
    _barFade = CurvedAnimation(parent: _barCtrl, curve: Curves.easeIn);

    _bounceCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 280));
    _bounceAnim = TweenSequence([
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 1.35)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 50),
      TweenSequenceItem(
          tween: Tween(begin: 1.35, end: 1.0)
              .chain(CurveTween(curve: Curves.easeIn)),
          weight: 50),
    ]).animate(_bounceCtrl);
  }

  @override
  void dispose() {
    _showTimer?.cancel();
    _hideTimer?.cancel();
    _overlayEntry?.remove();
    _overlayEntry = null;
    _barCtrl.dispose();
    _bounceCtrl.dispose();
    super.dispose();
  }

  void _openBar() {
    _hideTimer?.cancel();
    if (_barVisible) return;
    setState(() => _barVisible = true);
    HapticFeedback.mediumImpact();

    final renderBox = context.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    _overlayEntry = OverlayEntry(
      builder: (_) => _ReactionBarOverlay(
        anchorOffset: offset,
        anchorSize: size,
        scaleAnim: _barScale,
        fadeAnim: _barFade,
        onSelected: (r) {
          _closeBar();
          final next = widget.currentReaction == r ? null : r;
          _bounceCtrl.forward(from: 0);
          widget.onReactionChanged(next);
        },
        onTapOutside: _closeBar,
        onBarMouseEnter: () => _hideTimer?.cancel(),
        onBarMouseExit: _scheduleHide,
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
    _barCtrl.forward(from: 0);
  }

  void _closeBar() {
    _showTimer?.cancel();
    _hideTimer?.cancel();
    if (!_barVisible) return;
    setState(() => _barVisible = false);
    _barCtrl.reverse().then((_) {
      _overlayEntry?.remove();
      _overlayEntry = null;
    });
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _closeBar();
    });
  }

  void _onButtonMouseEnter(PointerEvent _) {
    _hideTimer?.cancel();
    _showTimer = Timer(const Duration(milliseconds: 400), () {
      if (mounted) _openBar();
    });
  }

  void _onButtonMouseExit(PointerEvent _) {
    _showTimer?.cancel();
    _scheduleHide();
  }

  void _onTap() {
    if (_barVisible) {
      _closeBar();
      return;
    }
    _bounceCtrl.forward(from: 0);
    HapticFeedback.lightImpact();
    final next = widget.currentReaction == null ? AnimeReaction.like : null;
    widget.onReactionChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.currentReaction;
    final data = r != null ? reactionDataFor(r) : null;

    // ── EASY SIZE EDITOR ───────────────────────────────────────────────
    // Selected reaction image on the button after clicking:
    const double buttonReactionSize = 44.0;   // post feed
    const double buttonCompactSize  = 44.0;   // reels sidebar
    // Default heart icon — original size to match other action icons:
    const double heartIconSize = 26.0;
    // ──────────────────────────────────────────────────────────────────

    final reactSize = widget.compact ? buttonCompactSize : buttonReactionSize;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: _onButtonMouseEnter,
      onExit: _onButtonMouseExit,
      child: GestureDetector(
        onTap: _onTap,
        onLongPress: _openBar,
        child: ScaleTransition(
          scale: _bounceAnim,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: data != null
                  ? Column(
                key: ValueKey(r),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    data.asset,
                    width: reactSize,
                    height: reactSize,
                    fit: BoxFit.contain,
                  ),
                  if (!widget.compact)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(
                        data.label,
                        style: TextStyle(
                          color: data.labelColor,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              )
                  : Column(
                key: const ValueKey('default'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.favorite_border,
                    color: Colors.white,
                    size: heartIconSize,
                  ),
                  if (!widget.compact)
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Text(
                        'Like',
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ReactionBarOverlay
// ─────────────────────────────────────────────────────────────────────────────
class _ReactionBarOverlay extends StatefulWidget {
  final Offset anchorOffset;
  final Size anchorSize;
  final Animation<double> scaleAnim;
  final Animation<double> fadeAnim;
  final void Function(AnimeReaction) onSelected;
  final void Function() onTapOutside;
  final void Function() onBarMouseEnter;
  final void Function() onBarMouseExit;

  const _ReactionBarOverlay({
    required this.anchorOffset,
    required this.anchorSize,
    required this.scaleAnim,
    required this.fadeAnim,
    required this.onSelected,
    required this.onTapOutside,
    required this.onBarMouseEnter,
    required this.onBarMouseExit,
  });

  @override
  State<_ReactionBarOverlay> createState() => _ReactionBarOverlayState();
}

class _ReactionBarOverlayState extends State<_ReactionBarOverlay> {
  int? _hoveredIndex;

  @override
  Widget build(BuildContext context) {
    // ── EASY SIZE EDITOR ──────────────────────────────────────────────
    // Emote sizes inside the reaction bar pill:
    const double emoteNormalSize = 56.0;  // size when NOT hovered
    const double emoteHoverSize  = 72.0;  // size when hovered
    const double itemWidth       = 70.0;  // width of each emote slot
    const double labelFontSize   = 11.0;  // character name font size
    // ─────────────────────────────────────────────────────────────────

    const double slotHeight = emoteHoverSize + 26.0;
    final double totalW = itemWidth * kReactions.length + 28.0;
    final double screenW = MediaQuery.of(context).size.width;

    double left = widget.anchorOffset.dx +
        widget.anchorSize.width / 2 -
        totalW / 2;
    double top = widget.anchorOffset.dy - slotHeight - 20;
    left = left.clamp(8.0, screenW - totalW - 8);
    if (top < 50) {
      top = widget.anchorOffset.dy + widget.anchorSize.height + 8;
    }

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: widget.onTapOutside,
            behavior: HitTestBehavior.translucent,
            child: const SizedBox.expand(),
          ),
        ),
        Positioned(
          left: left,
          top: top,
          child: FadeTransition(
            opacity: widget.fadeAnim,
            child: ScaleTransition(
              scale: widget.scaleAnim,
              alignment: Alignment.bottomLeft,
              child: MouseRegion(
                onEnter: (_) => widget.onBarMouseEnter(),
                onExit: (_) => widget.onBarMouseExit(),
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A2E),
                      borderRadius: BorderRadius.circular(60),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black54,
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        ),
                      ],
                      border: Border.all(color: Colors.white12, width: 0.8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: List.generate(kReactions.length, (i) {
                        final data = kReactions[i];
                        final isHov = _hoveredIndex == i;
                        return GestureDetector(
                          onTap: () => widget.onSelected(data.type),
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            onEnter: (_) =>
                                setState(() => _hoveredIndex = i),
                            onExit: (_) =>
                                setState(() => _hoveredIndex = null),
                            child: SizedBox(
                              width: itemWidth,
                              height: slotHeight,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AnimatedContainer(
                                    duration:
                                    const Duration(milliseconds: 160),
                                    curve: Curves.easeOutBack,
                                    width: isHov
                                        ? emoteHoverSize
                                        : emoteNormalSize,
                                    height: isHov
                                        ? emoteHoverSize
                                        : emoteNormalSize,
                                    transform: isHov
                                        ? (Matrix4.identity()
                                      ..translate(0.0, -6.0))
                                        : Matrix4.identity(),
                                    child: Image.asset(
                                      data.asset,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  AnimatedOpacity(
                                    duration:
                                    const Duration(milliseconds: 120),
                                    opacity: isHov ? 1.0 : 0.0,
                                    child: Padding(
                                      padding:
                                      const EdgeInsets.only(top: 4),
                                      child: Text(
                                        data.label,
                                        style: TextStyle(
                                          color: data.labelColor,
                                          fontSize: labelFontSize,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ReactionSplash  —  big character pop on screen when reacting
// ─────────────────────────────────────────────────────────────────────────────
class ReactionSplash extends StatefulWidget {
  final AnimeReaction reaction;
  final VoidCallback onDone;

  const ReactionSplash({
    super.key,
    required this.reaction,
    required this.onDone,
  });

  @override
  State<ReactionSplash> createState() => _ReactionSplashState();
}

class _ReactionSplashState extends State<ReactionSplash>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 750));

    _scale = TweenSequence([
      TweenSequenceItem(
          tween: Tween(begin: 0.2, end: 1.5)
              .chain(CurveTween(curve: Curves.easeOutBack)),
          weight: 55),
      TweenSequenceItem(
          tween: Tween(begin: 1.5, end: 1.1)
              .chain(CurveTween(curve: Curves.easeIn)),
          weight: 45),
    ]).animate(_ctrl);

    _fade = TweenSequence([
      TweenSequenceItem(
          tween: Tween(begin: 0.0, end: 1.0), weight: 15),
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 1.0), weight: 55),
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 0.0), weight: 30),
    ]).animate(_ctrl);

    _ctrl.forward().then((_) => widget.onDone());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = reactionDataFor(widget.reaction);
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Opacity(
        opacity: _fade.value,
        child: Transform.scale(
          scale: _scale.value,
          child: Image.asset(data.asset, width: 110, height: 110),
        ),
      ),
    );
  }
}