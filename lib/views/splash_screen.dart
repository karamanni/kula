import 'package:flutter/material.dart';
import 'dart:async';
import '../main.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

// Animasyon kontrolcüsü için 'SingleTickerProviderStateMixin' ekledik
class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    // 1. Animasyon Kontrolcüsünü Başlat (Toplam 2.5 saniye sürecek)
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    // 2. Animasyon Eğrisi (Daha yumuşak ve organik bir hareket için)
    // easeOutBack: Hedefe varınca hafifçe dışarı taşıp geri gelir, çok modern bir histir.
    final curvedAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);

    // 3. Animasyonları Tanımla
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(curvedAnimation);
    // Aşağıdan (0.2) yukarıya (0.0) kayma
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(curvedAnimation);
    // Hafifçe küçükten (0.8) normal boyuta (1.0) gelme
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(curvedAnimation);

    // Animasyonu başlat
    _controller.forward();

    // 4. Yönlendirme Zamanlayıcısı (3.5 saniye sonra - animasyon bitiminden biraz sonra)
    Timer(const Duration(seconds: 3, milliseconds: 500), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainNavigationWrapper()),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose(); // Kontrolcüyü hafızadan silmeyi unutma
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Temadaki ana rengi alalım (Gölgelendirme için)
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: Colors.white, // Veya çok açık bir gri: Color(0xFFF8F9FA)
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // --- LOGO KARTI ---
            FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Container(
                    // Kartın iç dolgusu
                    padding: const EdgeInsets.all(24),
                    // Kartın dekorasyonu (Yuvarlak köşeler ve gölge)
                    decoration: BoxDecoration(
                      color: Colors.white,
                      // KARE LOGOYU YUMUŞATAN KISIM BURASI:
                      borderRadius: BorderRadius.circular(35), 
                      boxShadow: [
                        BoxShadow(
                          color: primaryColor.withValues(alpha:0.15), // Teman renginde hafif gölge
                          blurRadius: 30, // Gölge bulanıklığı
                          offset: const Offset(0, 15), // Gölgenin konumu (hafif aşağıda)
                          spreadRadius: -5,
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'assets/images/kula_logo.png',
                      width: 120, // Logonun kart içindeki boyutu
                      height: 120,
                    ),
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 30), // Logo ile slogan arası boşluk

            // --- SLOGAN (STAGGERED/GECİKMELİ ANİMASYON) ---
            // Sloganın logodan biraz daha geç belirmesi için ayrı bir FadeTransition
            FadeTransition(
               // Ana animasyonun %40'ından sonra başlasın (Gecikme efekti)
              opacity: CurvedAnimation(
                parent: _controller,
                curve: const Interval(0.4, 1.0, curve: Curves.easeIn),
              ),
              child: Column(
                children: [
                  Text(
                    "Kula",
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Yardımlaşmanın Yeni Adı", // Burayı kendi sloganına göre değiştir
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}