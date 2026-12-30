/// Campo de texto com controller estável (não recria a cada rebuild,
/// preservando cursor/estado de digitação).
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

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _c,
      maxLines: widget.maxLines,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        hintText: widget.hint,
        labelText: widget.label,
      ),
    );
  }
}
