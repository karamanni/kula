import 'package:flutter/material.dart';
// AZ ÖNCE HAZIRLADIĞIMIZ DOSYALARI BURAYA ÇAĞIRIYORUZ
import 'home_screen.dart';
import 'explore_screen.dart'; 
import 'create_listing_screen.dart'; // Dosya adın 'add_listing_screen.dart' ise düzelt
import 'activity_screen.dart';
import 'profile_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;

  // ARTIK ESKİ 'HomeTab' YOK. GERÇEK 'HomeScreen' VAR.
  final List<Widget> _screens = [
    const HomeScreen(),          // 0: Ana Sayfa (Gerçek Verili)
    const ExploreScreen(),       // 1: Keşfet
    const CreateListingScreen(), // 2: İlan Ver
    const ActivityScreen(),      // 3: Hareketler
    const ProfileScreen(),       // 4: Profil
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Klavye açılınca tasarım bozulmasın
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
        indicatorColor: const Color(0xFF2A9D8F).withValues(alpha: 0.2),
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