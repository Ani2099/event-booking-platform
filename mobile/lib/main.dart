import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'constants/theme.dart';
import 'services/auth_provider.dart';
import 'services/movie_provider.dart';
import 'screens/splash_screen.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    final messaging = FirebaseMessaging.instance;
    
    // Request push permissions
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    debugPrint('Notification permission authorization state: ${settings.authorizationStatus}');

    // Subscribe to public notification channel
    await messaging.subscribeToTopic('broadcast');

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Received FCM foreground notification: ${message.notification?.title} - ${message.notification?.body}');
    });
  } catch (e) {
    debugPrint('Firebase/FCM core initialization bypassed (sandbox runtime): $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => MovieProvider()),
      ],
      child: MaterialApp(
        title: 'Epic Pass',
        theme: AppTheme.darkTheme,
        debugShowCheckedModeBanner: false,
        home: const SplashScreen(),
      ),
    );
  }
}
