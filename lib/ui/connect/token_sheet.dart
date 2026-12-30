/// Sheet para colar o personal access token do Supabase.
/// O token vai direto para o armazenamento seguro e só é enviado à API
/// oficial api.supabase.com.
library;

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../app.dart' show SessionScope;
import '../widgets/common.dart';

class TokenSheet extends StatefulWidget {
  const TokenSheet({super.key});

  @override
  State<TokenSheet> createState() => _TokenSheetState();
}

class _TokenSheetState extends State<TokenSheet> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Cole o token de acesso para conectar.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final session = SessionScope.of(context);
    final ok = await session.connectWithToken(text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _error = session.error ?? 'Não foi possível validar o token.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Token de acesso',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'supabase.com → Account → Access Tokens → Generate new token. '
            'Ele fica só no armazenamento seguro deste aparelho.',
            style: TextStyle(color: HgColors.textSecondary, height: 1.45),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            focusNode: _focus,
            autofocus: true,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            maxLines: 1,
            onSubmitted: (_) => _connect(),
            decoration: const InputDecoration(
              labelText: 'sbp_v0_…',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            NoticeBar(_error!, color: HgColors.error),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _connect,
            child: _busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  )
                : const Text('Validar e conectar'),
          ),
        ],
      ),
    );
  }
}
