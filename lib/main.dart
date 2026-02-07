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
        title: 'Kula',
        debugShowCheckedModeBanner: false,
        
        // --- TEMA AYARLARI ---
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF9FAFB),
          
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2A9D8F), 
            secondary: const Color(0xFFE9C46A), 
            surface: Colors.white,
          ), 
          
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            elevation: 0,
            centerTitle: false,
            titleTextStyle: TextStyle(
              color: Color(0xFF264653), 
              fontWeight: FontWeight.bold, 
              fontSize: 22
            ),
            iconTheme: IconThemeData(color: Color(0xFF264653)),
            scrolledUnderElevation: 2,
          ),
          
          // SORUNLU OLAN 'cardTheme' KISMINI KALDIRDIK
          // Kart tasarımlarını zaten widget'ların içinde (home_screen vb.) özel olarak yaptık.
          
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
          
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: Colors.white,
            indicatorColor: const Color(0xFF2A9D8F).withValues(alpha: 0.2),
            labelTextStyle: WidgetStateProperty.all(
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
            ),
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
        
        // --- YÖNLENDİRME ---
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
    
    // DÜZELTME: 'const' kelimelerini kaldırdık.
    return auth.isAuthenticated ? MainNavigationScreen() : WelcomeScreen();
  }
}