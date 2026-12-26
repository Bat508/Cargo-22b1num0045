import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../provider/cargo_provider.dart';
import 'cargo_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

/// Доод NavigationBar бүхий үндсэн бүтэц. IndexedStack нь таб солиход
/// дэлгэц бүрийн төлөвийг (хайлтын текст, scroll) хадгална.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.username,
    required this.darkMode,
    required this.onDarkModeChanged,
  });

  final String username;
  final bool darkMode;
  final ValueChanged<bool> onDarkModeChanged;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CargoProvider>().load(widget.username);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(username: widget.username),
          CargoScreen(username: widget.username),
          ProfileScreen(
            darkMode: widget.darkMode,
            onDarkModeChanged: widget.onDarkModeChanged,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() => _index = i);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Нүүр',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_shipping_outlined),
            selectedIcon: Icon(Icons.local_shipping),
            label: 'Карго',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Профайл',
          ),
        ],
      ),
    );
  }
}
