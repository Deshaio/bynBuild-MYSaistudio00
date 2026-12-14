import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'chat.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.init();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  ThemeData _theme(Brightness b) {
    final pal = Pal(b == Brightness.dark);
    final round = OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: pal.border));
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: ColorScheme.fromSeed(seedColor: Pal.accent, brightness: b, surface: pal.surface),
      scaffoldBackgroundColor: pal.bg,
      canvasColor: pal.bg,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: pal.surface,
        border: round,
        enabledBorder: round,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Pal.accent, width: 1.5),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
        valueListenable: store.themeMode,
        builder: (_, mode, __) => MaterialApp(
          title: 'شات ستوديو',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          themeMode: switch (mode) {
            'light' => ThemeMode.light,
            'system' => ThemeMode.system,
            _ => ThemeMode.dark,
          },
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          home: const ChatPage(),
        ),
      );
}
