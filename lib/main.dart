import 'dart:ui'; // PlatformDispatcher için gerekli
import 'views/splash_screen.dart';
import 'widgets/responsive_wrapper.dart';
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
  // --- 🛡️ MASTER HATA YAKALAYICI BAŞLANGIÇ ---
  
  // 1. Flutter Framework hatalarını yakalar
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint("❌ FRAMEWORK HATASI: ${details.exception}");
  };

  // 2. Asenkron (Future/Arka Plan) hatalarını yakalar
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint("❌ ASENKRON HATA: $error");
    // Hata anında ekranda bir şey görmek istersen burayı kullanabiliriz
    return true;
  };

  // 3. UI Çizim hatalarını yakalar (Siyah ekranı yeşile çeviren kısım)
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      child: Container(
        color: const Color(0xFF121212),
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.bug_report, color: Colors.red, size: 50),
              const SizedBox(height: 10),
              const Text(
                "HATA YAKALANDI! 🚀",
                style: TextStyle(color: Colors.red, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(
                "${details.exception}",
                style: const TextStyle(color: Colors.greenAccent, fontSize: 14, fontFamily: 'monospace'),
              ),
              const Divider(color: Colors.grey),
              Text(
                details.stack.toString(),
                style: const TextStyle(color: Colors.grey, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  };

  // --- 🛡️ MASTER HATA YAKALAYICI BİTİŞ ---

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
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('tr')],
        builder: (context, child) => ResponsiveWrapper(child: child),
        home: const SplashScreen(), 
      ),
    );
  }
}

class MainNavigationWrapper extends StatelessWidget {
  const MainNavigationWrapper({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    // isAuthenticated kontrolü sonrası yönlendirme
    return auth.isAuthenticated ? MainNavigationScreen() : WelcomeScreen();
  }
}







