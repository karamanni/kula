import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:yardimsever/l10n/generated/app_localizations.dart';
import 'providers/auth_provider.dart';
import 'providers/listing_provider.dart';
import 'views/welcome_screen.dart';
import 'views/main_navigation_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    // Senin orijinal Firebase ayarlarını koruyoruz
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint("Firebase Başlatma Hatası: $e");
  }
  runApp(const YardimseverApp());
}

class YardimseverApp extends StatelessWidget {
  const YardimseverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ListingProvider()),
      ],
      child: MaterialApp(
        title: 'YARDIMSEVER',
        debugShowCheckedModeBanner: false,
        
        // --- MODERN TEMA AYARLARI ---
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF9FAFB),
          
          // Renk Paleti (Teal ve Hardal Uyumu)
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2A9D8F), 
            secondary: const Color(0xFFE9C46A), 
            surface: Colors.white,
          ),
          
          // AppBar Tasarımı
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            elevation: 0,
            centerTitle: true,
            titleTextStyle: TextStyle(color: Color(0xFF264653), fontWeight: FontWeight.bold, fontSize: 20),
            iconTheme: IconThemeData(color: Color(0xFF264653)),
            scrolledUnderElevation: 0,
          ),
          
          // Buton Tasarımı
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2A9D8F),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          
          // Metin Kutusu (Input) Tasarımı
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.all(16),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2A9D8F), width: 2)),
          ),
        ),

        // --- DİL AYARLARI ---
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('tr')],
        
        // --- AKILLI YÖNLENDİRME ---
        home: const MainNavigationWrapper(),
      ),
    );
  }
}

class MainNavigationWrapper extends StatelessWidget {
  const MainNavigationWrapper({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return auth.isAuthenticated ? const MainNavigationScreen() : const WelcomeScreen();
  }
}