import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'explore_screen.dart'; 
import 'create_listing_screen.dart'; 
import 'activity_screen.dart';
import 'profile_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  // 1. ADIM: Dışarıdan index alabilmek için parametreyi ekledik
  final int initialIndex;

  // 2. ADIM: Constructor'da bu parametreyi tanımladık (Varsayılan 0)
  const MainNavigationScreen({
    super.key, 
    this.initialIndex = 0
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  // 3. ADIM: Değişkeni 'late' yaparak başlangıçta widget'tan gelecek değere hazırladık
  late int _selectedIndex;

  // ARTIK ESKİ 'HomeTab' YOK. GERÇEK 'HomeScreen' VAR.
  final List<Widget> _screens = [
    const HomeScreen(),          // 0: Ana Sayfa
    const ExploreScreen(),       // 1: Keşfet
    const CreateListingScreen(), // 2: İlan Ver
    const ActivityScreen(),      // 3: Hareketler
    const ProfileScreen(),       // 4: Profil
  ];

  @override
  void initState() {
    super.initState();
    // 4. ADIM: Sayfa ilk açıldığında dışarıdan gelen index'i aktif index yapıyoruz
    _selectedIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      
      // IndexedStack: Sayfalar arası geçişte verileri korur
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      
      // MODERN ALT MENÜ
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (int index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        backgroundColor: Colors.white,
        elevation: 2,
        shadowColor: Colors.black12,
        indicatorColor: const Color(0xFF2A9D8F).withValues(alpha:0.2), // withValues yerine eski uyum için withOpacity
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: Color(0xFF264653)),
            label: 'Ana Sayfa',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore, color: Color(0xFF264653)),
            label: 'Keşfet',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle, color: Color(0xFF264653)),
            label: 'İlan Ver',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history, color: Color(0xFF264653)),
            label: 'Hareketler',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: Color(0xFF264653)),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}