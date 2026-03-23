import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/auth_wrapper.dart';
import 'theme_notifier.dart'; // ← NEW

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(
    // Wrap everything so any widget can read/change the theme
    AniThemeProvider(
      notifier: ThemeNotifier(),
      child: const AniGramApp(),
    ),
  );
}

class AniGramApp extends StatelessWidget {
  const AniGramApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Re-builds whenever ThemeNotifier calls notifyListeners()
    final aniTheme = AniThemeProvider.of(context).currentTheme;

    return MaterialApp(
      title: 'AniGram',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: aniTheme.bgDark.computeLuminance() > 0.2
            ? Brightness.light
            : Brightness.dark,
        scaffoldBackgroundColor: aniTheme.bgDark,
        colorScheme: ColorScheme(
          brightness: aniTheme.bgDark.computeLuminance() > 0.2
              ? Brightness.light
              : Brightness.dark,
          primary: aniTheme.primary,
          onPrimary: Colors.white,
          secondary: aniTheme.secondary,
          onSecondary: Colors.white,
          surface: aniTheme.bgCard,
          onSurface: aniTheme.bgDark.computeLuminance() > 0.2
              ? Colors.black87
              : Colors.white,
          error: Colors.red,
          onError: Colors.white,
          background: aniTheme.bgDark,
          onBackground: aniTheme.bgDark.computeLuminance() > 0.2
              ? Colors.black87
              : Colors.white,
        ),
        fontFamily: 'Roboto',
        appBarTheme: AppBarTheme(
          backgroundColor: aniTheme.bgDark,
          elevation: 0,
          iconTheme: IconThemeData(
            color: aniTheme.bgDark.computeLuminance() > 0.2
                ? Colors.black87
                : Colors.white,
          ),
          titleTextStyle: TextStyle(
            color: aniTheme.bgDark.computeLuminance() > 0.2
                ? Colors.black87
                : Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: aniTheme.bgCard,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          hintStyle: TextStyle(
              color: aniTheme.bgDark.computeLuminance() > 0.2
                  ? Colors.black38
                  : Colors.white38),
          labelStyle: TextStyle(color: aniTheme.primary),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: aniTheme.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
      home: const AuthWrapper(),
    );
  }
}