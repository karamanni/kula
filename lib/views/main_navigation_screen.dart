import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'explore_screen.dart'; 
import 'add_listing_screen.dart';
import 'leaderboard_screen.dart';
import 'profile_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;

  // Sırasıyla alt menüdeki sayfalar
  final List<Widget> _screens = [
    const HomeScreen(),          // İndeks 0: Ana Sayfa
    const ExploreScreen(),       // İndeks 1: Keşfet
    const CreateListingScreen(), // İndeks 2: İlan Ver (add_listing_screen.dart içindeki class)
    const LeaderboardScreen(),   // İndeks 3: Sıralama
    const ProfileScreen(),       // İndeks 4: Profil
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed, // 5 ikon olduğu için sabit tip
        selectedItemColor: const Color(0xFF2A9D8F), // Teal rengi (Uygulama Teması)
        unselectedItemColor: Colors.grey, 
        showUnselectedLabels: true,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Ana Sayfa',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore),
            label: 'Keşfet',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline),
            activeIcon: Icon(Icons.add_circle),
            label: 'İlan Ver',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.emoji_events_outlined),
            activeIcon: Icon(Icons.emoji_events),
            label: 'Liderler',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}