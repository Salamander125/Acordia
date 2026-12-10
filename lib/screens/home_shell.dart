import 'package:flutter/material.dart';

import '../widgets/brand_mark.dart';
import 'chords_setup_screen.dart';
import 'home_screen.dart';
import 'library_screen.dart';

/// Marco principal de la app: une las tres secciones (Inicio, Canciones,
/// Acordes) con una navegación que se adapta al tamaño de pantalla.
///
///  - En pantallas estrechas (móvil) usa una barra inferior ([NavigationBar]).
///  - En pantallas anchas (escritorio/tablet) usa una barra lateral
///    ([NavigationRail]).
///
/// Cada sección es una pantalla completa con su propio `Scaffold`; aquí solo
/// vive el menú que las conmuta.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const double _railBreakpoint = 760;

  void _goTo(int index) => setState(() => _index = index);

  late final List<Widget> _sections = [
    HomeScreen(onOpenSection: _goTo),
    const ChordsSetupScreen(),
    const LibraryScreen(),
  ];

  static const List<_Section> _meta = [
    _Section('Inicio', Icons.home_outlined, Icons.home_rounded),
    _Section('Acordes', Icons.grid_view_outlined, Icons.grid_view_rounded),
    _Section('Canciones', Icons.library_music_outlined, Icons.library_music),
  ];

  @override
  Widget build(BuildContext context) {
    final body = IndexedStack(index: _index, children: _sections);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _railBreakpoint;
        if (wide) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: _goTo,
                  labelType: NavigationRailLabelType.all,
                  groupAlignment: -0.72,
                  // La marca remata la barra lateral en escritorio.
                  leading: const Padding(
                    padding: EdgeInsets.only(top: 16, bottom: 26),
                    child: BrandMark(size: 34),
                  ),
                  destinations: [
                    for (final s in _meta)
                      NavigationRailDestination(
                        icon: Icon(s.icon),
                        selectedIcon: Icon(s.selectedIcon),
                        label: Text(s.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            ),
          );
        }

        return Scaffold(
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _goTo,
            destinations: [
              for (final s in _meta)
                NavigationDestination(
                  icon: Icon(s.icon),
                  selectedIcon: Icon(s.selectedIcon),
                  label: s.label,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Section {
  const _Section(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
