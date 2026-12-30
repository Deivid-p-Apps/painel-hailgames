/// Configurações: conexão, projeto, OAuth app, sobre e roteiro de teste.
library;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app.dart' show RepositoryScope, SessionScope;
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/auth/session.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Text(
            'Configurações',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          ListenableBuilder(
            listenable: session,
            builder: (context, _) => _ConnectionCard(session: session),
          ),
          const SizedBox(height: 16),
          _OAuthConfigCard(session: session),
          const SizedBox(height: 16),
          HgCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionLabel('Aparência'),
                const SizedBox(height: 10),
                const Row(
                  children: [
                    Icon(Icons.dark_mode, size: 18, color: HgColors.neon),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Tema escuro premium com amarelo neon — padrão do '
                        'Hail Games (fixo nesta versão).',
                        style: TextStyle(
                            color: HgColors.textSecondary, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          HgCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionLabel('Roteiro de teste no aparelho'),
                const SizedBox(height: 10),
                const Text(
                  '1. Conecte com o token (Configurações já mostra o projeto);\n'
                  '2. Abra o Painel e puxe para atualizar as estatísticas;\n'
                  '3. Crie um rascunho e depois publique um post de teste;\n'
                  '4. Confira no site (leitor dinâmico) e despublique;\n'
                  '5. Reordene o catálogo e veja no site.',
                  style: TextStyle(
                    color: HgColors.textSecondary,
                    height: 1.6,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          HgCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionLabel('Sobre'),
                const SizedBox(height: 10),
                const Text('Painel Hail Games 1.0.0'),
                const SizedBox(height: 6),
                const Text(
                  'App do dono do blog. Não tem afiliação com, apoio ou '
                  'patrocínio da Supabase Inc. Token guardado apenas neste '
                  'aparelho; nada de logs, analytics ou envio a terceiros.',
                  style: TextStyle(
                    color: HgColors.textSecondary,
                    fontSize: 12.5,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => launchUrl(
                        Uri.parse(kSiteBase),
                        mode: LaunchMode.externalApplication,
                      ),
                      child: const Text('Site'),
                    ),
                    TextButton(
                      onPressed: () => launchUrl(
                        Uri.parse('$kSiteBase/post.html'),
                        mode: LaunchMode.externalApplication,
                      ),
                      child: const Text('Leitor dinâmico'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConnectionCard extends StatelessWidget {
  const _ConnectionCard({required this.session});
  final SessionController session;

  @override
  Widget build(BuildContext context) {
    final repo = RepositoryScope.of(context);
    final project = session.project;
    return HgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Conexão Supabase'),
          const SizedBox(height: 10),
          Row(
            children: [
              const StatusDot(HgColors.ok),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  project == null
                      ? '—'
                      : '${project.name} (${project.id})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            session.usingOAuth
                ? 'Conectado por OAuth (navegador) — token com refresh automático'
                : 'Conectado por token de acesso (guardado no armazenamento seguro)',
            style: const TextStyle(
                color: HgColors.textSecondary, fontSize: 12.5),
          ),
          if (session.projects.length > 1) ...[
            const SizedBox(height: 12),
            const Text('Trocar projeto conectado:'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final p in session.projects)
                  ChoiceChip(
                    selected: p.id == project?.id,
                    label: Text(p.name),
                    selectedColor: HgColors.neon,
                    labelStyle: TextStyle(
                      color: p.id == project?.id
                          ? Colors.black
                          : HgColors.textPrimary,
                    ),
                    onSelected: (_) {
                      session.setProject(p);
                      repo.projectRef = p.id;
                    },
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: HgColors.error,
              side: const BorderSide(color: HgColors.error),
            ),
            onPressed: () => _confirmDisconnect(context, session),
            icon: const Icon(Icons.link_off),
            label: const Text('Desconectar (apaga o token do aparelho)'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDisconnect(
    BuildContext context,
    SessionController session,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: HgColors.surface,
        title: const Text('Desconectar do Supabase?'),
        content: const Text(
          'O token sai do armazenamento seguro deste aparelho (e, no caso de '
          'OAuth, o grant é revogado). Você precisa conectar de novo para '
          'usar o painel.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: HgColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dCtx, true),
            child: const Text('Desconectar'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await session.disconnect();
    }
  }
}

class _OAuthConfigCard extends StatefulWidget {
  const _OAuthConfigCard({required this.session});
  final SessionController session;

  @override
  State<_OAuthConfigCard> createState() => _OAuthConfigCardState();
}

class _OAuthConfigCardState extends State<_OAuthConfigCard> {
  final _clientIdC = TextEditingController();
  final _clientSecretC = TextEditingController();
  bool _hasConfig = false;
  bool _busy = false;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _hasConfig = await widget.session.hasOAuthConfig();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _clientIdC.dispose();
    _clientSecretC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Conexão pelo navegador (OAuth app)'),
          const SizedBox(height: 10),
          Text(
            _hasConfig
                ? 'Configurado neste aparelho ✓ — o botão "Conectar Supabase" '
                    'abre o navegador.'
                : 'Opcional: cadastre um OAuth app na sua organização '
                    '(Settings → OAuth Apps → Publish) com redirect URI '
                    'painelhailgames://auth-callback e cole os dados aqui.',
            style: const TextStyle(
                color: HgColors.textSecondary, height: 1.45, fontSize: 12.5),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Text(_expanded ? 'Fechar campos' : 'Editar client_id/secret'),
          ),
          if (_expanded) ...[
            TextField(
              controller: _clientIdC,
              decoration: const InputDecoration(
                labelText: 'client_id',
                hintText: 'sbp_oauth_…',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _clientSecretC,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'client_secret (fica só no aparelho)',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy
                  ? null
                  : () async {
                      if (_clientIdC.text.trim().isEmpty ||
                          _clientSecretC.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Preencha client_id e client_secret.')),
                        );
                        return;
                      }
                      setState(() => _busy = true);
                      await widget.session.saveOAuthConfig(
                        _clientIdC.text,
                        _clientSecretC.text,
                      );
                      _hasConfig = true;
                      if (mounted) {
                        setState(() {
                          _busy = false;
                          _expanded = false;
                        });
                      }
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Configuração salva no armazenamento seguro.')),
                        );
                      }
                    },
              child: const Text('Salvar configuração'),
            ),
          ],
        ],
      ),
    );
  }
}
