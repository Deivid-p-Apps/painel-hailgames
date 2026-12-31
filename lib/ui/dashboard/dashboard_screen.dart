/// Dashboard de estatísticas — todos os números vêm do banco real.
/// Contador de leituras é indicativo (1 registro por sessão no site).
library;

import 'package:material_ui/material_ui.dart';

import '../../app.dart' show RepositoryScope, SessionScope;
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/content_repository.dart';
import '../../data/models.dart';
import '../widgets/common.dart';
import 'charts.dart';
import 'dashboard_controller.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => const _Body();
}

class _Body extends StatefulWidget {
  const _Body();

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  DashboardController? _controller;
  ContentRepository? _repo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repo = RepositoryScope.of(context);
    if (_controller == null || !identical(_repo, repo)) {
      _repo = repo;
      _controller = DashboardController(repo)..load();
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
          body: SafeArea(
            child: RefreshIndicator(
              color: HgColors.neon,
              onRefresh: () => c.load(pullToRefresh: true),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    sliver: SliverToBoxAdapter(child: _Header(offline: c.offline)),
                  ),
                  if (c.state == LoadState.loading)
                    const SliverPadding(
                      padding: EdgeInsets.all(20),
                      sliver: SliverToBoxAdapter(child: _Skeleton()),
                    )
                  else if (c.state == LoadState.error)
                    SliverPadding(
                      padding: const EdgeInsets.all(20),
                      sliver: SliverToBoxAdapter(
                        child: ErrorState(
                          message: c.error ?? 'Erro desconhecido.',
                          onRetry: () => c.load(),
                        ),
                      ),
                    )
                  else ...[
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: SliverToBoxAdapter(child: _Grid(stats: c.stats!)),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 16)),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: SliverToBoxAdapter(
                        child: _RankingCard(topPosts: c.stats!.topPosts),
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 16)),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: SliverToBoxAdapter(
                        child: _CategoryCard(byCategory: c.stats!.byCategory),
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 16)),
                    const SliverPadding(
                      padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
                      sliver: SliverToBoxAdapter(child: _Note()),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.offline});
  final bool offline;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Painel',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: HgColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: HgColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const StatusDot(HgColors.ok, size: 7),
                  const SizedBox(width: 6),
                  Text(
                    SessionScope.of(context).project?.name ?? '—',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (offline) ...[
          const SizedBox(height: 12),
          const NoticeBar(
              'Sem conexão agora — mostrando a última leitura salva no aparelho.'),
        ],
        const SizedBox(height: 10),
        const SectionLabel('Estatísticas do blog'),
      ],
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.stats});
  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _ViewsCard(stats: stats)),
            const SizedBox(width: 12),
            Expanded(child: _PostsCard(stats: stats)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _ChannelCard(stats: stats)),
            const SizedBox(width: 12),
            Expanded(child: _CatalogCard(stats: stats)),
          ],
        ),
      ],
    );
  }
}

class _ViewsCard extends StatelessWidget {
  const _ViewsCard({required this.stats});
  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final bars = stats.topPosts.map((p) => p.views.toDouble()).toList();
    return HgCard(
      child: SizedBox(
        height: 170,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel('Leituras no site'),
            const SizedBox(height: 6),
            Text(
              formatNumber(stats.siteViews),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const StatusDot(HgColors.ok, size: 7),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text('👁 indicativo',
                      style: TextStyle(
                          color: HgColors.textSecondary, fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(child: HgBarChart(values: bars, height: double.infinity)),
          ],
        ),
      ),
    );
  }
}

class _PostsCard extends StatelessWidget {
  const _PostsCard({required this.stats});
  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    return HgCard(
      child: SizedBox(
        height: 170,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel('Postagens'),
            const SizedBox(height: 6),
            Text(
              formatNumber(stats.published + stats.drafts),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const StatusDot(HgColors.ok, size: 7),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('${stats.published} publicadas',
                      style: const TextStyle(
                          color: HgColors.textSecondary, fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const StatusDot(HgColors.warn, size: 7),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('${stats.drafts} rascunhos',
                      style: const TextStyle(
                          color: HgColors.textSecondary, fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            const Spacer(),
            SizedBox(
              height: 30,
              child: HgBarChart(
                values: [
                  stats.published.toDouble(),
                  stats.drafts.toDouble(),
                ],
                height: double.infinity,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChannelCard extends StatelessWidget {
  const _ChannelCard({required this.stats});
  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    return HgCard(
      child: SizedBox(
        height: 170,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel('Views do canal'),
            const SizedBox(height: 6),
            Text(
              formatNumber(stats.channelViews),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'somadas no catálogo',
              style: TextStyle(color: HgColors.textSecondary, fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Expanded(
              child: Center(
                child: HgPieChart(
                  size: 62,
                  segments: [
                    for (var i = 0; i < stats.byMethod.length && i < 4; i++)
                      HgPieSegment(
                        stats.byMethod[i].name,
                        stats.byMethod[i].count,
                        HgPieChart.palette[i % HgPieChart.palette.length],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatalogCard extends StatelessWidget {
  const _CatalogCard({required this.stats});
  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    return HgCard(
      child: SizedBox(
        height: 170,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel('Catálogo'),
            const SizedBox(height: 6),
            Text(
              formatNumber(stats.games),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'jogos de PC/console no Android',
              style: TextStyle(color: HgColors.textSecondary, fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            const Icon(Icons.sports_esports, size: 30, color: HgColors.neonDim),
          ],
        ),
      ),
    );
  }
}

class _RankingCard extends StatelessWidget {
  const _RankingCard({required this.topPosts});
  final List<TopPost> topPosts;

  @override
  Widget build(BuildContext context) {
    return HgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Ranking de postagens (mais vistas)'),
          const SizedBox(height: 12),
          HgBarChart(values: topPosts.map((p) => p.views.toDouble()).toList()),
          const SizedBox(height: 14),
          for (var i = 0; i < topPosts.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Text(
                    '${i + 1}',
                    style: const TextStyle(
                        color: HgColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      topPosts[i].title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '👁 ${formatCompact(topPosts[i].views)}',
                    style: const TextStyle(
                        color: HgColors.textSecondary, fontSize: 12.5),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.byCategory});
  final List<NamedCount> byCategory;

  @override
  Widget build(BuildContext context) {
    return HgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Postagens por categoria'),
          const SizedBox(height: 12),
          Row(
            children: [
              HgPieChart(
                segments: [
                  for (var i = 0; i < byCategory.length; i++)
                    HgPieSegment(
                      byCategory[i].name,
                      byCategory[i].count,
                      HgPieChart.palette[i % HgPieChart.palette.length],
                    ),
                ],
                size: 110,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: PieLegend(
                  segments: [
                    for (var i = 0; i < byCategory.length; i++)
                      HgPieSegment(
                        kPostCategories[byCategory[i].name] ??
                            byCategory[i].name,
                        byCategory[i].count,
                        HgPieChart.palette[i % HgPieChart.palette.length],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note();

  @override
  Widget build(BuildContext context) {
    return const NoticeBar(
      'O contador de leituras é indicativo: o site registra 1 visualização '
      'por sessão por post. A RPC increment_post_view roda só no site — o '
      'painel nunca a chama.',
      color: HgColors.textSecondary,
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            const Expanded(child: Skeleton(height: 170)),
            const SizedBox(width: 12),
            const Expanded(child: Skeleton(height: 170)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Expanded(child: Skeleton(height: 170)),
            const SizedBox(width: 12),
            const Expanded(child: Skeleton(height: 170)),
          ],
        ),
        const SizedBox(height: 16),
        const Skeleton(height: 220),
      ],
    );
  }
}
