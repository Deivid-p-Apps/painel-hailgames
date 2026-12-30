/// Blocos de conteúdo do post (`posts.body` — JSONB array).
///
/// O site renderiza blocos tipados (`t`): h2, h3, p, ul, ol, quote, note,
/// links, table, proscons, faq — ver js/post.js. Blocos conhecidos são
/// editáveis visualmente no app; blocos avançados (table, proscons e
/// desconhecidos futuros) são preservados como JSON cru para nunca perder
/// dados ao editar.
library;

import 'dart:convert';

sealed class BodyBlock {
  String get type;
  Map<String, dynamic> toJson();

  Map<String, dynamic> _withType(Map<String, dynamic> m) => {'t': type, ...m};
}

class H2Block extends BodyBlock {
  H2Block(this.text);
  String text;
  @override
  String get type => 'h2';
  @override
  Map<String, dynamic> toJson() => _withType({'text': text});
}

class H3Block extends BodyBlock {
  H3Block(this.text);
  String text;
  @override
  String get type => 'h3';
  @override
  Map<String, dynamic> toJson() => _withType({'text': text});
}

class PBlock extends BodyBlock {
  PBlock(this.text);
  String text;
  @override
  String get type => 'p';
  @override
  Map<String, dynamic> toJson() => _withType({'text': text});
}

class ListItemBlock extends BodyBlock {
  ListItemBlock(this.items, {required this.ordered});
  List<String> items;
  final bool ordered;
  @override
  String get type => ordered ? 'ol' : 'ul';
  @override
  Map<String, dynamic> toJson() => _withType({'items': items});
}

class QuoteBlock extends BodyBlock {
  QuoteBlock(this.text, this.cite);
  String text;
  String cite;
  @override
  String get type => 'quote';
  @override
  Map<String, dynamic> toJson() =>
      _withType({'text': text, if (cite.isNotEmpty) 'cite': cite});
}

class NoteBlock extends BodyBlock {
  NoteBlock(this.text, {this.variant = 'info'});
  String text;
  String variant;
  @override
  String get type => 'note';
  @override
  Map<String, dynamic> toJson() => _withType({'variant': variant, 'text': text});
}

class BodyLink {
  BodyLink({this.label = '', this.url = '', this.desc = ''});
  String label;
  String url;
  String desc;
  Map<String, dynamic> toJson() => {'label': label, 'url': url, 'desc': desc};
  static BodyLink fromJson(Map<String, dynamic> m) => BodyLink(
        label: (m['label'] ?? '').toString(),
        url: (m['url'] ?? '').toString(),
        desc: (m['desc'] ?? '').toString(),
      );
}

class LinksBlock extends BodyBlock {
  LinksBlock(this.items);
  List<BodyLink> items;
  @override
  String get type => 'links';
  @override
  Map<String, dynamic> toJson() =>
      _withType({'items': items.map((e) => e.toJson()).toList()});
}

/// Bloco avançado/desconhecido — preservado como JSON cru.
class RawBlock extends BodyBlock {
  RawBlock(Map<String, dynamic> json)
      : type = (json['t'] ?? 'raw').toString(),
        json = Map<String, dynamic>.from(json);
  @override
  final String type;
  Map<String, dynamic> json;
  @override
  Map<String, dynamic> toJson() => json;
}

/// Faz o parse de um bloco JSONB para o modelo tipado.
BodyBlock blockFromJson(Map<String, dynamic> m) {
  final t = (m['t'] ?? '').toString();
  switch (t) {
    case 'h2':
      return H2Block((m['text'] ?? '').toString());
    case 'h3':
      return H3Block((m['text'] ?? '').toString());
    case 'p':
      return PBlock((m['text'] ?? '').toString());
    case 'ul':
    case 'ol':
      final items = (m['items'] as List? ?? [])
          .map((e) => e.toString())
          .toList();
      return ListItemBlock(items, ordered: t == 'ol');
    case 'quote':
      return QuoteBlock(
        (m['text'] ?? '').toString(),
        (m['cite'] ?? '').toString(),
      );
    case 'note':
      return NoteBlock(
        (m['text'] ?? '').toString(),
        variant: (m['variant'] ?? 'info').toString(),
      );
    case 'links':
      final items = (m['items'] as List? ?? [])
          .whereType<Map>()
          .map((e) => BodyLink.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return LinksBlock(items);
    default:
      return RawBlock(m);
  }
}

List<BodyBlock> parseBlocks(Object? jsonb) {
  if (jsonb is! List) return [];
  return jsonb
      .whereType<Map>()
      .map((m) => blockFromJson(Map<String, dynamic>.from(m)))
      .toList();
}

List<Map<String, dynamic>> blocksToJson(List<BodyBlock> blocks) =>
    blocks.map((b) => b.toJson()).toList();

/// FAQ do post: array de {q, a}.
class FaqItem {
  FaqItem({this.q = '', this.a = ''});
  String q;
  String a;
  Map<String, dynamic> toJson() => {'q': q, 'a': a};
  static FaqItem fromJson(Map<String, dynamic> m) =>
      FaqItem(q: (m['q'] ?? '').toString(), a: (m['a'] ?? '').toString());
}

List<FaqItem> parseFaq(Object? jsonb) {
  if (jsonb is! List) return [];
  return jsonb
      .whereType<Map>()
      .map((m) => FaqItem.fromJson(Map<String, dynamic>.from(m)))
      .toList();
}

/// Download do post (JSONB nullable).
class DownloadInfo {
  DownloadInfo({
    this.label = '',
    this.url = '',
    this.version = '',
    this.sourceUrl = '',
    this.sourceLabel = '',
    this.note = '',
  });
  String label;
  String url;
  String version;
  String sourceUrl;
  String sourceLabel;
  String note;

  bool get isEmpty =>
      label.isEmpty &&
      url.isEmpty &&
      version.isEmpty &&
      sourceUrl.isEmpty &&
      sourceLabel.isEmpty &&
      note.isEmpty;

  Map<String, dynamic> toJson() => {
        'label': label,
        'url': url,
        'version': version,
        'sourceUrl': sourceUrl,
        'sourceLabel': sourceLabel,
        'note': note,
      };

  static DownloadInfo fromJson(Map<String, dynamic> m) => DownloadInfo(
        label: (m['label'] ?? '').toString(),
        url: (m['url'] ?? '').toString(),
        version: (m['version'] ?? '').toString(),
        sourceUrl: (m['sourceUrl'] ?? '').toString(),
        sourceLabel: (m['sourceLabel'] ?? '').toString(),
        note: (m['note'] ?? '').toString(),
      );
}

DownloadInfo? parseDownload(Object? jsonb) {
  if (jsonb is! Map || jsonb.isEmpty) return null;
  return DownloadInfo.fromJson(Map<String, dynamic>.from(jsonb));
}

/// Texto plano de todos os blocos — usado na contagem de palavras.
String blocksPlainText(List<BodyBlock> blocks) {
  final buf = StringBuffer();

  void add(Object? o) {
    if (o is String) {
      buf.write(' $o');
    } else if (o is List) {
      for (final e in o) {
        add(e);
      }
    } else if (o is Map) {
      // Visita as chaves de conteúdo; ignora chaves estruturais
      // (t, url, variant...) para não contar endereços como palavras.
      for (final k in const [
        'text', 'cite', 'label', 'desc', 'items', 'rows', 'head', 'pros',
        'cons', 'title',
      ]) {
        add(o[k]);
      }
    }
  }

  for (final b in blocks) {
    add(b.toJson());
  }
  return buf.toString();
}

/// Serializa um objeto qualquer para exibição/edição cru (JSON formatado).
String prettyJson(Object? o) {
  try {
    const enc = JsonEncoder.withIndent('  ');
    return enc.convert(o);
  } catch (_) {
    return o?.toString() ?? '';
  }
}
