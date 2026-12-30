/// Onboarding em telas escuras (estilo da referência enviada pelo dono),
/// com amarelo neon do Hail Games e prévias ilustrativas.
library;

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'widgets/common.dart';

class _Page {
  const _Page(this.title, this.desc, this.preview);
  final String title;
  final String desc;
  final Widget preview;
}

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key, required this.onFinish});
  final VoidCallback onFinish;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  final _controller = PageController();
  int _index = 0;

  static const _pages = <_Page>[
    _Page(
      'Seu blog, no seu bolso',
      'O Painel Hail Games conecta no Supabase que alimenta o site: você '
      'acompanha leituras e publica de qualquer lugar, sem computador.',
      _PreviewDashboard(),
    ),
    _Page(
      'Publicar em segundos',
      'Título, slug, vídeo, capa e conteúdo no padrão do canal — com prévia, '
      'validação de slug único e publicação imediata ou rascunho.',
      _PreviewEditor(),
    ),
    _Page(
      'Estatísticas que importam',
      'Leituras do site, posts mais vistos, categorias e catálogo de jogos em '
      'cards claros, atualizados puxando para baixo.',
      _PreviewStats(),
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_index == _pages.length - 1) {
      widget.onFinish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) {
                    final p = _pages[i];
                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 32),
                          Text(
                            p.title,
                            style: const TextStyle(
                              fontSize: 30,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            p.desc,
                            style: const TextStyle(
                              fontSize: 15.5,
                              height: 1.45,
                              color: HgColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 24),
                          p.preview,
                          const SizedBox(height: 8),
                          const Text(
                            'Prévia ilustrativa — os números reais aparecem no painel.',
                            style: TextStyle(
                              fontSize: 11,
                              color: HgColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _index
                            ? HgColors.neon
                            : HgColors.textSecondary.withValues(alpha: 0.4),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  SizedBox(
                    width: 52,
                    height: 52,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                      ),
                      onPressed: _index == 0
                          ? null
                          : () => _controller.previousPage(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                              ),
                      child: const Icon(Icons.chevron_left, size: 26),
                    ),
                  ),
                  const Spacer(),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(190, 52),
                    ),
                    onPressed: _next,
                    child: Text(
                      _index == _pages.length - 1 ? 'Começar' : 'Avançar',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
          ),
        ),
      ),
    );
  }
}

/// Barras ilustrativas (estáticas) das prévias.
class _MiniBars extends StatelessWidget {
  const _MiniBars(this.values);
  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final max = values.reduce((a, b) => a > b ? a : b);
    return SizedBox(
      height: 70,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final v in values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FractionallySizedBox(
                  heightFactor: v / max,
                  child: Container(
                    decoration: BoxDecoration(
                      color: HgColors.neon,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PreviewDashboard extends StatelessWidget {
  const _PreviewDashboard();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: HgCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionLabel('Leituras'),
                const SizedBox(height: 6),
                const Text('12.408',
                    style: TextStyle(
                        fontSize: 26, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                _MiniBars([3, 5, 4, 7, 6, 9, 8, 10, 7, 8]),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: HgCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionLabel('Postagens'),
                const SizedBox(height: 6),
                const Text('13',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                const Row(
                  children: [
                    StatusDot(HgColors.ok),
                    SizedBox(width: 6),
                    Text('publicadas',
                        style: TextStyle(color: HgColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PreviewEditor extends StatelessWidget {
  const _PreviewEditor();

  @override
  Widget build(BuildContext context) {
    return HgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Nova postagem'),
          const SizedBox(height: 10),
          Container(
            height: 42,
            decoration: BoxDecoration(
              color: HgColors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: HgColors.border),
            ),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: const Text('Ultimate Spider-Man no Android…',
                style: TextStyle(color: HgColors.textSecondary)),
          ),
          const SizedBox(height: 8),
          Container(
            height: 42,
            decoration: BoxDecoration(
              color: HgColors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: HgColors.neonDim),
            ),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: const Text('ultimate-spider-man-android',
                style: TextStyle(color: HgColors.textPrimary)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: HgColors.neon,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text('Publicar agora',
                    style: TextStyle(
                        color: Colors.black, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  border: Border.all(color: HgColors.border),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text('Rascunho',
                    style: TextStyle(color: HgColors.textSecondary)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreviewStats extends StatelessWidget {
  const _PreviewStats();

  @override
  Widget build(BuildContext context) {
    return HgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Ranking de postagens'),
          const SizedBox(height: 12),
          _MiniBars([10, 6, 4, 3, 2, 2, 1]),
          const SizedBox(height: 12),
          _RankLine('Ultimate Spider-Man no Android', '4.9 mil'),
          _RankLine('GTA V port (Snapdragon 888+)', '1.2 mil'),
          _RankLine('Resident Evil Village Machlator', '612'),
        ],
      ),
    );
  }
}

class _RankLine extends StatelessWidget {
  const _RankLine(this.title, this.views);
  final String title;
  final String views;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '👁 $views',
            style: const TextStyle(
              fontSize: 12.5,
              color: HgColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
