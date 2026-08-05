import 'package:flutter/material.dart';
import 'package:movcheck/providers/theme_provider.dart';
import 'package:movcheck/providers/wishlist_provider.dart';
import 'package:movcheck/Screens/intro_page.dart';
import 'package:movcheck/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => WishlistProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'MovCheck',
          debugShowCheckedModeBanner: false,
          themeMode: themeProvider.themeMode,
          theme: AppTheme.light(themeProvider.accent),
          darkTheme: AppTheme.dark(themeProvider.accent),
          home: const IntroPage(),
        );
      },
    );
  }
}
