/// Catálogo — placeholder do Marco 2; implementação real no Marco 5.
library;

import 'package:material_ui/material_ui.dart';

import '../widgets/common.dart';

class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: EmptyState(
          icon: Icons.sports_esports_outlined,
          title: 'Catálogo de jogos',
          message:
              'Em construção (Marco 5): lista ordenável e CRUD de jogos.',
        ),
      ),
    );
  }
}
