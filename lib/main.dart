import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/app_theme.dart';
import 'data/services/db_service.dart';
import 'data/services/notification_service.dart';
import 'views/main_navigation_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DBService.init();
  await NotificationService.init();
  runApp(const ProviderScope(child: ThakerProApp()));
}

class ThakerProApp extends StatelessWidget {
  const ThakerProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ذاكر Pro',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      locale: const Locale('ar'),
      home: const Directionality(textDirection: TextDirection.rtl, child: MainNavigationScreen()),
    );
  }
}
