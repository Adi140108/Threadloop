import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/splash_screen.dart';
import 'services/threadloop_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThreadLoopStore.instance.initFirebase();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );
  runApp(const ThreadLoopApp());
}

class ThreadLoopApp extends StatelessWidget {
  const ThreadLoopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ThreadLoop',
      debugShowCheckedModeBanner: false,
      theme: ThreadLoopTheme.light,
      home: const SplashScreen(),
    );
  }
}
