/// Configurações — placeholder do Marco 2; implementação real no Marco 5.
library;

import 'package:material_ui/material_ui.dart';

import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: EmptyState(
          icon: Icons.settings_outlined,
          title: 'Configurações',
          message:
              'Em construção (Marco 5): conta, projeto, tema e sobre.',
        ),
      ),
    );
  }
}
