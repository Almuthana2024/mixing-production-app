import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'data/app_store.dart';
import 'screens/auth/login_screen.dart';
import 'screens/shell/main_shell.dart';

class MixingApp extends StatelessWidget {
  const MixingApp({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'إدارة الخلط والإنتاج',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        // اتجاه RTL كامل للواجهة العربية.
        return Directionality(textDirection: TextDirection.rtl, child: child!);
      },
      home: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (!store.loaded) {
            return const Scaffold(
              body: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('جارٍ تحميل البيانات…'),
                ]),
              ),
            );
          }
          return store.currentUser == null
              ? LoginScreen(store: store)
              : MainShell(store: store);
        },
      ),
    );
  }
}
