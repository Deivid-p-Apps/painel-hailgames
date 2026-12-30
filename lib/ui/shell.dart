/// Shell do painel: navegação inferior discreta sobre o preto.
/// Dashboard, Postagens, Catálogo, Configurações.
library;

import 'package:material_ui/material_ui.dart';

import '../app.dart' show CacheScope, RepositoryScope, SessionScope;
import '../data/content_repository.dart';
import 'catalog/catalog_screen.dart';
import 'dashboard/dashboard_screen.dart';
import 'posts/posts_screen.dart';
import 'settings/settings_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;
  ContentRepository? _repo;

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.insert_chart_outlined),
      selectedIcon: Icon(Icons.insert_chart),
      label: 'Painel',
    ),
    NavigationDestination(
      icon: Icon(Icons.article_outlined),
      selectedIcon: Icon(Icons.article),
      label: 'Postagens',
    ),
    NavigationDestination(
      icon: Icon(Icons.sports_esports_outlined),
      selectedIcon: Icon(Icons.sports_esports),
      label: 'Catálogo',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: 'Config',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    _repo ??= ContentRepository(
      SessionScope.of(context).api,
      CacheScope.of(context),
    );
    return RepositoryScope(
      repo: _repo!,
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: const [
            DashboardScreen(),
            PostsScreen(),
            CatalogScreen(),
            SettingsScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          height: 66,
          destinations: _destinations,
        ),
      ),
    );
  }
}
