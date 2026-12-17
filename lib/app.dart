import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'data/app_store.dart';
import 'screens/auth/login_screen.dart';
import 'screens/shell/main_shell.dart';

class MixingApp extends StatelessWidget {
  const MixingApp({super.key, required this.store});
  final AppStore store;

  ThemeMode _themeMode() {
    switch (store.settings['themeMode'] ?? 'light') {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => MaterialApp(
        title: 'إدارة الخلط والإنتاج',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: _themeMode(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          return Directionality(textDirection: TextDirection.rtl, child: child!);
        },
        home: !store.loaded
            ? const Scaffold(
                body: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    CircularProgressIndicator(color: AppColors.gold),
                    SizedBox(height: 16),
                    Text('جارٍ تحميل البيانات…'),
                  ]),
                ),
              )
            : store.currentUser == null
                ? LoginScreen(store: store)
                : MainShell(store: store),
      ),
    );
  }
}
