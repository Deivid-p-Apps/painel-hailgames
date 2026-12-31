/// Campo de texto com controller estável (não recria a cada rebuild,
/// preservando cursor/estado de digitação).
///
/// O controller se sincroniza com `initial` quando o texto externo muda e o
/// campo não está em foco — corrige reordenação/remoção de itens sem
/// "vazar" texto de um bloco para outro.
library;

import 'package:material_ui/material_ui.dart';

class HgTextField extends StatefulWidget {
  const HgTextField({
    super.key,
    required this.hint,
    required this.initial,
    required this.onChanged,
    this.maxLines = 1,
    this.label,
  });

  final String hint;
  final String initial;
  final ValueChanged<String> onChanged;
  final int maxLines;
  final String? label;

  @override
  State<HgTextField> createState() => _HgTextFieldState();
}

class _HgTextFieldState extends State<HgTextField> {
  late final TextEditingController _c =
      TextEditingController(text: widget.initial);
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _c.addListener(() => widget.onChanged(_c.text));
  }

  @override
  void didUpdateWidget(HgTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sincroniza texto externo (ex.: item removido/reordenado) sem brigar
    // com o usuário digitando.
    if (widget.initial != _c.text && !_focus.hasFocus) {
      _c.value = TextEditingValue(
        text: widget.initial,
        selection: TextSelection.collapsed(offset: widget.initial.length),
      );
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _c,
      focusNode: _focus,
      maxLines: widget.maxLines,
      decoration: InputDecoration(
        hintText: widget.hint,
        labelText: widget.label,
      ),
    );
  }
}
