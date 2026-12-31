/// Catálogo de jogos: lista ordenável (arrastar), CRUD e cache offline.
library;

import 'package:material_ui/material_ui.dart';

import '../../app.dart' show RepositoryScope;
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/youtube.dart';
import '../../data/auth/session.dart';
import '../../data/content_repository.dart';
import '../../data/models.dart';
import '../widgets/common.dart';
import '../widgets/lazy_text_field.dart';
import 'catalog_controller.dart';

class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context) => const _Body();
}

class _Body extends StatefulWidget {
  const _Body();

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  CatalogController? _controller;
  ContentRepository? _repo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repo = RepositoryScope.of(context);
    if (_controller == null || !identical(_repo, repo)) {
      _repo = repo;
      _controller = CatalogController(repo)..load();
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
            heroTag: 'catalog-fab',
            backgroundColor: HgColors.neon,
            foregroundColor: Colors.black,
            onPressed: () => _openGameSheet(context, c, null),
            child: const Icon(Icons.add),
          ),
          body: SafeArea(
            child: RefreshIndicator(
              color: HgColors.neon,
              onRefresh: () => c.load(pullToRefresh: true),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Catálogo',
                                  style: TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800),
                                ),
                              ),
                              Text(
                                '${c.games.length} jogos',
                                style: const TextStyle(
                                    color: HgColors.textSecondary,
                                    fontSize: 12),
                              ),
                            ],
                          ),
                          if (c.offline) ...[
                            const SizedBox(height: 10),
                            const NoticeBar(
                                'Sem conexão — catálogo da última leitura.'),
                          ],
                          const SizedBox(height: 8),
                          const SectionLabel(
                              'Arraste para reordenar (sort_order do site)'),
                        ],
                      ),
                    ),
                  ),
                  if (c.state == LoadState.loading)
                    SliverPadding(
                      padding: const EdgeInsets.all(20),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (_, _) => const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: Skeleton(height: 88),
                          ),
                          childCount: 6,
                        ),
                      ),
                    )
                  else if (c.state == LoadState.error)
                    SliverPadding(
                      padding: const EdgeInsets.all(20),
                      sliver: SliverToBoxAdapter(
                        child: ErrorState(
                          message: c.error ?? 'Erro.',
                          onRetry: () => c.load(),
                        ),
                      ),
                    )
                  else if (c.games.isEmpty)
                    const SliverPadding(
                      padding: EdgeInsets.all(32),
                      sliver: SliverToBoxAdapter(
                        child: EmptyState(
                          icon: Icons.sports_esports_outlined,
                          title: 'Catálogo vazio',
                          message:
                              'Toque no + para adicionar o primeiro jogo.',
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
                      sliver: SliverToBoxAdapter(
                        child: ReorderableListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: c.games.length,
                          buildDefaultDragHandles: true,
                          proxyDecorator: (child, index, animation) =>
                              AnimatedBuilder(
                            animation: animation,
                            builder: (ctx, _) => Material(
                              color: HgColors.surfaceAlt.withValues(
                                alpha: 0.9,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              child: child,
                            ),
                          ),
                          onReorderItem: (oldI, newI) async {
                            final messenger = ScaffoldMessenger.of(context);
                            await c.reorder(oldI, newI);
                            if (c.error != null) {
                              messenger.showSnackBar(
                                  SnackBar(content: Text(c.error!)));
                            }
                          },
                          itemBuilder: (context, i) {
                            final g = c.games[i];
                            return _GameTile(
                              key: ValueKey('game-${g.id}'),
                              game: g,
                              onEdit: () =>
                                  _openGameSheet(context, c, g),
                            );
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GameTile extends StatelessWidget {
  const _GameTile({super.key, required this.game, required this.onEdit});
  final CatalogGame game;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final methodLabel = game.methodLabel.isEmpty
        ? (kPostCategories[game.methodKey] ?? game.methodKey)
        : game.methodLabel;
    return InkWell(
      onTap: onEdit,
      borderRadius: BorderRadius.circular(20),
      child: HgCard(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 62,
                height: 84,
                color: HgColors.surfaceAlt,
                child: Image.network(
                  youTubeThumb(game.videoId),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(
                      Icons.videocam_outlined,
                      color: HgColors.textSecondary),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    methodLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: HgColors.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '👁 ${formatCompact(game.views)}',
                    style: const TextStyle(
                        color: HgColors.textSecondary, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined,
                  size: 20, color: HgColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _openGameSheet(
  BuildContext context,
  CatalogController controller,
  CatalogGame? existing,
) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: HgColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => _GameEditorSheet(
      controller: controller,
      existing: existing,
    ),
  );
}

class _GameEditorSheet extends StatefulWidget {
  const _GameEditorSheet({required this.controller, this.existing});
  final CatalogController controller;
  final CatalogGame? existing;

  @override
  State<_GameEditorSheet> createState() => _GameEditorSheetState();
}

class _GameEditorSheetState extends State<_GameEditorSheet> {
  late final CatalogGame _game = widget.existing ?? CatalogGame(id: 0, title: '', videoId: '');

  static const _methodKeys = [
    'nao-informado',
    'port-nativo',
    'machlator',
    'lemon-native',
    'bachata',
    'hakux',
    'navegador',
  ];

  @override
  Widget build(BuildContext context) {
    final isNew = widget.existing == null;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isNew ? 'Novo jogo no catálogo' : 'Editar jogo',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            HgTextField(
              hint: 'Título do jogo *',
              initial: _game.title,
              onChanged: (v) => _game.title = v,
            ),
            const SizedBox(height: 10),
            HgTextField(
              hint: 'video_id do YouTube *',
              initial: _game.videoId,
              onChanged: (v) => _game.videoId = v.trim(),
            ),
            const SizedBox(height: 10),
            HgTextField(
              hint: 'Título do vídeo no canal',
              initial: _game.videoTitle,
              onChanged: (v) => _game.videoTitle = v,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: HgTextField(
                    hint: 'views (indicativo)',
                    initial: _game.views == 0 ? '' : '${_game.views}',
                    onChanged: (v) =>
                        _game.views = int.tryParse(v.trim()) ?? 0,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: HgTextField(
                    hint: 'chip (chip_ref)',
                    initial: _game.chipRef,
                    onChanged: (v) => _game.chipRef = v,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _methodKeys.contains(_game.methodKey)
                  ? _game.methodKey
                  : 'nao-informado',
              decoration: const InputDecoration(labelText: 'Método (key)'),
              items: [
                for (final k in _methodKeys)
                  DropdownMenuItem(
                      value: k, child: Text(kPostCategories[k] ?? k)),
              ],
              onChanged: (v) => setState(() => _game.methodKey = v ?? 'nao-informado'),
            ),
            const SizedBox(height: 10),
            HgTextField(
              hint: 'method_label (descrição do método)',
              initial: _game.methodLabel,
              onChanged: (v) => _game.methodLabel = v,
            ),
            const SizedBox(height: 10),
            HgTextField(
              hint: 'Plataforma original',
              initial: _game.platformOriginal,
              onChanged: (v) => _game.platformOriginal = v,
            ),
            const SizedBox(height: 10),
            HgTextField(
              hint: 'Descrição',
              initial: _game.description,
              maxLines: 4,
              onChanged: (v) => _game.description = v,
            ),
            const SizedBox(height: 10),
            HgTextField(
              hint: 'Tags (separadas por vírgula)',
              initial: _game.tags.join(', '),
              onChanged: (v) => _game.tags = v
                  .split(',')
                  .map((t) => t.trim())
                  .where((t) => t.isNotEmpty)
                  .toList(),
            ),
            const SizedBox(height: 16),
            ListenableBuilder(
              listenable: widget.controller,
              builder: (context, _) => FilledButton(
                onPressed: widget.controller.saving
                    ? null
                    : () => _save(context),
                child: widget.controller.saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    : Text(isNew ? 'Adicionar' : 'Salvar'),
              ),
            ),
            if (!isNew) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: HgColors.error,
                  side: const BorderSide(color: HgColors.error),
                ),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (dCtx) => AlertDialog(
                      backgroundColor: HgColors.surface,
                      title: const Text('Excluir jogo?'),
                      content: Text('"${_game.title}" sai do catálogo do site.'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(dCtx, false),
                            child: const Text('Cancelar')),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: HgColors.error,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(dCtx, true),
                          child: const Text('Excluir'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true && context.mounted) {
                    Navigator.pop(context);
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await widget.controller.deleteGame(_game.id);
                    } catch (e) {
                      messenger.showSnackBar(SnackBar(
                          content:
                              Text(SessionController.friendlyError(e))));
                    }
                  }
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Excluir do catálogo'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    if (_game.title.trim().isEmpty || _game.videoId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Título e video_id são obrigatórios.'),
      ));
      return;
    }
    if (!looksLikeYouTubeId(_game.videoId.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'video_id inválido — o site descarta jogos fora do padrão '
            'do YouTube (letras, números, - e _, 6–20 caracteres).'),
      ));
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await widget.controller.saveGame(_game);
      navigator.pop();
    } catch (_) {
      // Falha de escrita NUNCA é silenciosa: o controller guarda a mensagem
      // amigável (ex.: video_id duplicado) e ela vai para o dono agora.
      messenger.showSnackBar(SnackBar(
        content: Text(
            widget.controller.error ?? 'Falha ao salvar o jogo no catálogo.'),
      ));
    }
  }
}
