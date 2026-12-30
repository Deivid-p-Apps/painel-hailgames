import 'package:material_ui/material_ui.dart';

import 'core/theme.dart';
import 'ui/connect/connect_screen.dart';

void main() {
  runApp(const PainelHailGamesApp());
}

class PainelHailGamesApp extends StatelessWidget {
  const PainelHailGamesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Painel Hail Games',
      debugShowCheckedModeBanner: false,
      theme: buildHgTheme(),
      home: const ConnectScreen(),
    );
  }
}
