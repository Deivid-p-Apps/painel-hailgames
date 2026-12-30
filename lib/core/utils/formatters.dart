/// Formatação leve (pt-BR) sem dependência de locale do intl.
library;

/// 4877 -> "4.877" ; 1200500 -> "1.200.500"
String formatNumber(num n) {
  final neg = n < 0;
  var s = n.abs().toString();
  final hasDot = s.contains('.');
  String intPart = s, decPart = '';
  if (hasDot) {
    final i = s.indexOf('.');
    intPart = s.substring(0, i);
    decPart = s.substring(i + 1);
  }
  final buf = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    final remaining = intPart.length - i;
    buf.write(intPart[i]);
    if (remaining > 1 && (remaining - 1) % 3 == 0) buf.write('.');
  }
  if (hasDot) buf..write(',')..write(decPart);
  return (neg ? '-' : '') + buf.toString();
}

/// 4877 -> "4,8 mil"; 1500000 -> "1,5 mi"
String formatCompact(num n) {
  if (n >= 1000000) {
    final v = n / 1000000;
    return '${_trim(v)} mi';
  }
  if (n >= 1000) {
    final v = n / 1000;
    return '${_trim(v)} mil';
  }
  return n.round().toString();
}

String _trim(double v) =>
    v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 1).replaceAll('.', ',');

/// "2026-12-27 18:21:52.516856+00" -> DateTime (normaliza o offset "+00").
DateTime? parseTz(String? s) {
  if (s == null || s.isEmpty) return null;
  var v = s.trim();
  v = v.replaceFirst(RegExp(r'\+00$'), '+00:00');
  v = v.replaceFirst(' ', 'T');
  return DateTime.tryParse(v);
}

/// "2026-12-27" -> "27/12/2026"
String formatDateBr(String? isoDate) {
  if (isoDate == null || isoDate.isEmpty) return '—';
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(isoDate);
  if (m == null) return isoDate;
  return '${m.group(3)}/${m.group(2)}/${m.group(1)}';
}

/// Contagem de palavras de um texto (separado por espaços).
int wordCount(String text) {
  final t = text.trim();
  if (t.isEmpty) return 0;
  return t.split(RegExp(r'\s+')).length;
}
