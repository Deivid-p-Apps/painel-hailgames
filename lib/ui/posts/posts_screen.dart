/// Lista de postagens com busca, filtros, capa, data e leituras.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app.dart' show RepositoryScope;
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/youtube.dart';
import '../../data/auth/session.dart';
import '../../data/content_repository.dart';
import '../../data/models.dart';
import '../widgets/common.dart';
import 'post_editor_screen.dart';
import 'posts_controller.dart';

class PostsScreen extends StatelessWidget {
  const PostsScreen({super.key});

  @override
  Widget build(BuildContext context) => const _Body();
}

class _Body extends StatefulWidget {
  const _Body();

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  PostsController? _controller;
  ContentRepository? _repo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repo = RepositoryScope.of(context);
    if (_controller == null || !identical(_repo, repo)) {
      _repo = repo;
      _controller = PostsController(repo)..load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        return Scaffold(
          floatingActionButton: FloatingActionButton(
            heroTag: 'posts-fab',
            backgroundColor: HgColors.neon,
            foregroundColor: Colors.black,
            onPressed: () => _openEditorAndWait(context, c),
            child: const Icon(Icons.add),
          ),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: _Header(offline: c.offline, count: c.posts.length),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                  child: _Filters(c: c),
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: HgColors.neon,
                    onRefresh: () => c.load(pullToRefresh: true),
                    child: _List(controller: c),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.offline, required this.count});
  final bool offline;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Postagens',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
            ),
            Text(
              '$count no banco',
              style: const TextStyle(
                  color: HgColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
        if (offline) ...[
          const SizedBox(height: 10),
          const NoticeBar(
              'Sem conexão agora — lista da última leitura salva.'),
        ],
      ],
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.c});
  final PostsController c;

  @override
  Widget build(BuildContext context) {
    final categories = <String>{
      for (final p in c.posts) ...p.categories,
      ...kPostCategories.keys,
    }.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          onChanged: c.setQuery,
          decoration: const InputDecoration(
            hintText: 'Buscar por título ou slug…',
            prefixIcon: Icon(Icons.search, color: HgColors.textSecondary),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 8,
                children: [
                  for (final f in const [
                    ('all', 'Todos'),
                    ('published', 'Publicados'),
                    ('draft', 'Rascunhos'),
                  ])
                    ChoiceChip(
                      selected: c.statusFilter == f.$1,
                      label: Text(f.$2),
                      selectedColor: HgColors.neon,
                      labelStyle: TextStyle(
                        color: c.statusFilter == f.$1
                            ? Colors.black
                            : HgColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => c.setStatusFilter(f.$1),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: c.categoryFilter,
          isDense: true,
          decoration: const InputDecoration(
            labelText: 'Categoria',
            contentPadding:
                EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          items: [
            const DropdownMenuItem(value: null, child: Text('Todas')),
            for (final cat in categories)
              DropdownMenuItem(
                value: cat,
                child: Text(kPostCategories[cat] ?? cat),
              ),
          ],
          onChanged: (v) => c.setCategoryFilter(v),
        ),
      ],
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.controller});
  final PostsController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    if (c.state == LoadState.loading) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (var i = 0; i < 5; i++)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Skeleton(height: 92),
            ),
        ],
      );
    }
    if (c.state == LoadState.error) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ErrorState(message: c.error ?? 'Erro.', onRetry: () => c.load()),
        ],
      );
    }
    final list = c.filtered;
    if (list.isEmpty) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(32),
            child: EmptyState(
              icon: Icons.article_outlined,
              title: c.posts.isEmpty ? 'Nenhuma postagem' : 'Nada aqui',
              message: c.posts.isEmpty
                  ? 'Toque no + para criar a primeira postagem do blog.'
                  : 'Ajuste a busca ou os filtros para encontrar postagens.',
            ),
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) => PostRow(
        post: list[i],
        onOpen: () => _openEditorWith(context, controller, list[i].id),
        onMenu: (action) async {
          final repo = RepositoryScope.of(context);
          final messenger = ScaffoldMessenger.of(context);
          switch (action) {
            case 'edit':
              await _openEditorWith(context, controller, list[i].id);
              return;
            case 'publish':
            case 'unpublish':
              final to = action == 'publish' ? 'published' : 'draft';
              try {
                await repo.setPostStatus(list[i].id, to);
                await controller.reloadAfterMutation();
                messenger.showSnackBar(SnackBar(
                  content: Text(to == 'published'
                      ? 'Postagem publicada no Supabase — o site já lê o conteúdo.'
                      : 'Postagem despublicada (vira rascunho).'),
                ));
              } catch (e) {
                messenger.showSnackBar(SnackBar(
                    content: Text(
                        SessionController.friendlyError(e))));
              }
              return;
            case 'link':
              await showPublicLinkActions(context, list[i].slug);
              return;
            case 'share':
              await SharePlus.instance.share(
                ShareParams(
                  text: postPublicUrl(list[i].slug),
                  title: list[i].title,
                ),
              );
              return;
            case 'delete':
              final ok = await _confirmDelete(context, list[i].title);
              if (!ok) return;
              try {
                await repo.deletePost(list[i].id);
                await controller.reloadAfterMutation();
                messenger.showSnackBar(const SnackBar(
                    content: Text(
                        'Postagem excluída (a linha de leituras em post_views também saiu).')));
              } catch (e) {
                messenger.showSnackBar(SnackBar(
                    content: Text(
                        SessionController.friendlyError(e))));
              }
              return;
          }
        },
      ),
    );
  }
}

Future<bool> _confirmDelete(BuildContext context, String title) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      backgroundColor: HgColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: const Text('Excluir postagem?'),
      content: Text(
        '"$title" sai do Supabase e a linha de leituras (post_views) '
        'também é removida. A página estática posts/<slug>.html continua '
        'no site até o próximo deploy do repositório do site.',
        style: const TextStyle(color: HgColors.textSecondary, height: 1.45),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogCtx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: HgColors.error,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(dialogCtx, true),
          child: const Text('Excluir'),
        ),
      ],
    ),
  );
  return result == true;
}

/// Abre o editor e recarrega a lista quando ele fecha com mutação.
Future<void> _openEditorAndWait(BuildContext context, PostsController c) async {
  final changed = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => const PostEditorScreen()),
  );
  if (changed == true) {
    await c.reloadAfterMutation();
  }
}

Future<void> _openEditorWith(
  BuildContext context,
  PostsController c,
  int postId,
) async {
  final changed = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => PostEditorScreen(postId: postId)),
  );
  if (changed == true) {
    await c.reloadAfterMutation();
  }
}

class PostRow extends StatelessWidget {
  const PostRow({
    super.key,
    required this.post,
    required this.onOpen,
    required this.onMenu,
  });
  final PostSummary post;
  final VoidCallback onOpen;
  final ValueChanged<String> onMenu;

  @override
  Widget build(BuildContext context) {
    final catLabels =
        post.categories.map((c) => kPostCategories[c] ?? c).join(' · ');
    return InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(20),
      child: HgCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            _Cover(post: post),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    post.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${formatDateBr(post.postDate ?? post.publishedAt?.toIso8601String())}'
                    '${catLabels.isEmpty ? '' : '  ·  $catLabels'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: HgColors.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      StatusDot(
                        post.published ? HgColors.ok : HgColors.warn,
                        size: 7,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        post.published ? 'publicado' : 'rascunho',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      const Spacer(),
                      Text(
                        '👁 ${formatCompact(post.views)}',
                        style: const TextStyle(
                            color: HgColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 40,
              height: 44,
              child: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                color: HgColors.surfaceAlt,
                icon: const Icon(Icons.more_vert,
                    color: HgColors.textSecondary, size: 20),
                onSelected: onMenu,
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Editar')),
                  PopupMenuItem(
                    value: post.published ? 'unpublish' : 'publish',
                    child: Text(post.published
                        ? 'Despublicar'
                        : 'Publicar no site'),
                  ),
                  const PopupMenuItem(
                      value: 'link', child: Text('Link público')),
                  const PopupMenuItem(
                      value: 'share', child: Text('Compartilhar')),
                  const PopupMenuItem(value: 'delete', child: Text('Excluir')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.post});
  final PostSummary post;

  @override
  Widget build(BuildContext context) {
    final url = (post.coverPath != null &&
            (post.coverPath!.startsWith('http') ||
                post.coverPath!.startsWith('assets/')))
        ? (post.coverPath!.startsWith('assets/')
            ? '$kSiteBase/${post.coverPath!}'
            : post.coverPath!)
        : (post.videoId != null ? youTubeThumb(post.videoId!) : null);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 64,
        height: 84,
        color: HgColors.surfaceAlt,
        child: url == null
            ? const Icon(Icons.image_outlined,
                color: HgColors.textSecondary)
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                    Icons.videocam_outlined,
                    color: HgColors.textSecondary),
              ),
      ),
    );
  }
}

/// Copia/compartilha/abre o link público do post.
Future<void> showPublicLinkActions(
  BuildContext context,
  String slug, {
  bool dynamicOnly = false,
}) async {
  final url = dynamicOnly ? postDynamicUrl(slug) : postPublicUrl(slug);
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: HgColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Link público no site',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Text(
            url,
            style: const TextStyle(
                color: HgColors.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 6),
          if (!dynamicOnly)
            const NoticeBar(
              'A página estática com OG próprio nasce no próximo deploy do '
              'site. Até lá, o leitor dinâmico (/post.html?slug=…) abre o '
              'conteúdo do Supabase em tempo real.',
              color: HgColors.textSecondary,
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: url));
                    Navigator.pop(sheetCtx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Link copiado ✓')),
                    );
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('Copiar'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    launchUrl(Uri.parse(url),
                        mode: LaunchMode.externalApplication);
                  },
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Abrir'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
