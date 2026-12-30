/// Dashboard — placeholder do Marco 2; implementação real no Marco 3.
library;

import 'package:material_ui/material_ui.dart';

import '../widgets/common.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: EmptyState(
          icon: Icons.insert_chart_outlined,
          title: 'Painel de estatísticas',
          message:
              'Em construção (Marco 3): leituras, posts mais vistos e catálogo.',
        ),
      ),
    );
  }
}
