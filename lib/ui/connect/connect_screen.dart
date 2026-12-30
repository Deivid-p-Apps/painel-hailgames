/// Tela de conexão: login do ADM na conta Supabase pelo navegador (OAuth)
/// ou token de acesso pessoal — nunca senha digitada no app.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/auth/session.dart';
import '../../app.dart' show SessionScope;
import '../widgets/common.dart';
import 'token_sheet.dart';

class ConnectScreen extends StatelessWidget {
  const ConnectScreen({super.key});

  Future<void> _connectBrowser(BuildContext context) async {
    final session = SessionScope.of(context);
    final result = await session.startOAuth();
    if (!context.mounted) return;
    if (result.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
    } else {
      await _showBrowserHelp(context, session, result.message);
    }
  }

  Future<void> _showBrowserHelp(
    BuildContext context,
    SessionController session,
    String reason,
  ) async {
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
              'Conectar pelo navegador',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Text(
              reason,
              style: const TextStyle(
                color: HgColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Passo a passo (uma vez só):',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              '1. No supabase.com, abra sua organização → Settings → '
              'OAuth Apps → Publish OAuth app;\n'
              '2. No redirect URI use: painelhailgames://auth-callback\n'
              '3. Copie o client_id e o client_secret;\n'
              '4. Abra Configurações → Conexão pelo navegador e cole os dois '
              'campos (ficam só no armazenamento seguro do aparelho).\n'
              '5. Volte aqui e toque em "Conectar Supabase".',
              style: TextStyle(
                color: HgColors.textSecondary,
                height: 1.55,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                Navigator.pop(sheetCtx);
                showModalBottomSheet<void>(
                  context: context,
                  backgroundColor: HgColors.surface,
                  builder: (_) => const TokenSheet(),
                );
              },
              child: const Text('Usar token de acesso agora'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(sheetCtx),
              child: const Text('Fechar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 3),
              const Center(child: MascotHg(size: 104)),
              const SizedBox(height: 16),
              const Text(
                'Painel Hail Games',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'Seu blog, no seu bolso.\nPublique postagens, acompanhe leituras '
                'e gerencie o catálogo do Hail Games direto do celular.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.5,
                  color: HgColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const Spacer(flex: 2),
              if (session.error != null) ...[
                NoticeBar(session.error!),
                const SizedBox(height: 14),
              ],
              FilledButton.icon(
                onPressed: () => _connectBrowser(context),
                icon: const Icon(Icons.bolt),
                label: const Text('Conectar Supabase'),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () {
                  showModalBottomSheet<void>(
                    context: context,
                    backgroundColor: HgColors.surface,
                    isScrollControlled: true,
                    builder: (_) => const TokenSheet(),
                  );
                },
                child: const Text('Usar um token de acesso'),
              ),
              const Spacer(flex: 3),
              const Text(
                'Painel Hail Games é um app do dono e não tem afiliação com, '
                'apoio ou patrocínio da Supabase Inc. Seu token fica guardado '
                'apenas neste aparelho, sem logs e sem analytics.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  color: HgColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
