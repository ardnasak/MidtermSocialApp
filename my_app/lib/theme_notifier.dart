// ═══════════════════════════════════════════════════════════════════════════════
// THEME NOTIFIER
//
// A simple ChangeNotifier that holds the currently selected AniTheme.
// Wrap your MaterialApp with AniThemeProvider (an InheritedNotifier) so any
// widget in the tree can read/update the theme with:
//
//   final theme = AniThemeProvider.of(context).currentTheme;
//   AniThemeProvider.of(context).setTheme('naruto');
//
// Usage in main.dart:
//   runApp(AniThemeProvider(notifier: ThemeNotifier(), child: const AniGramApp()));
// ═══════════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'screens/settings_screen.dart'; // AniTheme + kAniThemes live here

// ── Notifier ──────────────────────────────────────────────────────────────────
class ThemeNotifier extends ChangeNotifier {
  AniTheme _current = kAniThemes.first; // default: Dark

  AniTheme get currentTheme => _current;

  void setTheme(String id) {
    final found = kAniThemes.firstWhere(
          (t) => t.id == id,
      orElse: () => kAniThemes.first,
    );
    if (found.id == _current.id) return; // no-op if same theme
    _current = found;
    notifyListeners();
  }
}

// ── InheritedNotifier — provides ThemeNotifier to the whole widget tree ───────
class AniThemeProvider extends InheritedNotifier<ThemeNotifier> {
  const AniThemeProvider({
    super.key,
    required ThemeNotifier super.notifier,
    required super.child,
  });

  /// Access the notifier from anywhere:
  ///   AniThemeProvider.of(context).setTheme('naruto');
  ///   AniThemeProvider.of(context).currentTheme.primary
  static ThemeNotifier of(BuildContext context) {
    final provider =
    context.dependOnInheritedWidgetOfExactType<AniThemeProvider>();
    assert(provider != null, 'No AniThemeProvider found in widget tree');
    return provider!.notifier!;
  }
}