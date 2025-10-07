import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:mod_cloths/provider/theme_provider.dart';
import 'package:provider/provider.dart';
import 'provider/user_provider.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()..initializeUser()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context); // <-- FIXED

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Clothify',
      themeMode: themeProvider.currentTheme,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      home: userProvider.firebaseUser != null
          ? const HomeScreen()
          : const LoginScreen(),
    );
  }
}
