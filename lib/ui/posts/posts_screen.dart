/// Postagens — placeholder do Marco 2; implementação real no Marco 4.
library;

import 'package:material_ui/material_ui.dart';

import '../widgets/common.dart';

class PostsScreen extends StatelessWidget {
  const PostsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: EmptyState(
          icon: Icons.article_outlined,
          title: 'Postagens',
          message:
              'Em construção (Marco 4): lista, busca, editor e publicação.',
        ),
      ),
    );
  }
}
