import 'package:damier/features/home/home_screen.dart';
import 'package:damier/features/profile/profile_screen.dart';
import 'package:damier/features/rules/rules_screen.dart';
import 'package:flutter/material.dart';

/// Les trois onglets : Jouer, Règles, Profil.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [HomeScreen(), RulesScreen(), ProfileScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'Jouer'),
          NavigationDestination(icon: Icon(Icons.menu_book_rounded), label: 'Règles'),
          NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Profil'),
        ],
      ),
    );
  }
}
