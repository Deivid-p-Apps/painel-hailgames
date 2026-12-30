/// Slugify e validação — mesma regra do site
/// (`^[a-z0-9]+(-[a-z0-9]+)*$`, ver js/supabase-data.js).
library;

const String _from = 'àáâãäåèéêëìíîïòóôõöùúûüçñšžý';
const String _to = 'aaaaaaeeeeiiiiooooouuuucnszy';

String slugify(String input) {
  final lower = input.toLowerCase().trim().characters.map((c) {
    final i = _from.indexOf(c);
    return i >= 0 ? _to[i] : c;
  }).join();

  final slug = lower
      .replaceAll(RegExp(r"[^a-z0-9]+"), '-')
      .replaceAll(RegExp(r'-{2,}'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return slug;
}

bool isValidSlug(String slug) =>
    RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$').hasMatch(slug);

/// Extrai caracteres da string de forma segura (grapheme-aware).
extension _Chars on String {
  Iterable<String> get characters sync* {
    for (final rune in runes) {
      yield String.fromCharCode(rune);
    }
  }
}
