import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'core/utils/encryption_util.dart';
import 'providers/sms_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/history/history_screen.dart';
import 'screens/detail/detail_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/whitelist/whitelist_screen.dart';
import 'services/notification_service.dart';

import 'providers/keyword_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock orientation to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialize encryption (must happen before any DB read/write)
  await EncryptionUtil.instance.initialize();

  // Initialize notification service and channels
  await NotificationService.instance.initialize();

  runApp(const CamsApp());
}

class CamsApp extends StatelessWidget {
  const CamsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SmsProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => KeywordProvider()),
      ],
      child: MaterialApp(
        title: 'CAMS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        initialRoute: '/splash',
        routes: {
          '/splash':    (_) => const SplashScreen(),
          '/home':      (_) => const HomeScreen(),
          '/history':   (_) => const HistoryScreen(),
          '/settings':  (_) => const SettingsScreen(),
          '/whitelist': (_) => const WhitelistScreen(),
        },
        onGenerateRoute: (settings) {
          if (settings.name == '/detail') {
            return MaterialPageRoute(
              builder: (_) => DetailScreen(
                message: settings.arguments as dynamic,
              ),
            );
          }
          return null;
        },
      ),
    );
  }
}