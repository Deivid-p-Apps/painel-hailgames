import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../widgets/common.dart';

/// Tela de conexão (versão inicial do Marco 1; será ampliada no Marco 2
/// com OAuth do navegador + token de acesso).
class ConnectScreen extends StatelessWidget {
  const ConnectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 3),
              const Center(child: MascotHg(size: 110)),
              const SizedBox(height: 16),
              const Text(
                'Painel Hail Games',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                'Seu blog, no seu bolso.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: HgColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const Spacer(flex: 2),
              FilledButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text(
                        'Conexão em construção (Marco 2). Projeto alvo: $kProjectName.'),
                  ));
                },
                icon: const Icon(Icons.bolt),
                label: const Text('Conectar Supabase'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {},
                child: const Text('Usar um token de acesso'),
              ),
              const Spacer(flex: 3),
              Text(
                'Painel Hail Games é um app do dono e não tem afiliação com, '
                'apoio ou patrocínio da Supabase Inc.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 11.5, color: HgColors.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
