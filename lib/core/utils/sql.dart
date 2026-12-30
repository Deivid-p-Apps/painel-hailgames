/// Utilidades para construir SQL seguro a partir dos valores do editor.
///
/// A escrita no banco acontece via Management API (`database/query`) com o
/// token do dono. Como não há prepared statements nesse endpoint, TODOS os
/// valores passam por estes escapers — nunca monte SQL com interpolação
/// direta de strings de usuário.
library;

import 'dart:convert';

abstract final class Sql {
  /// String literal escapada (apóstrofos dobrados).
  static String lit(String s) {
    final escaped = s.replaceAll("'", "''").replaceAll('\u0000', '');
    return "'$escaped'";
  }

  /// String nullable — null do SQL quando vazia ("" é tratado como null).
  static String litNull(String? s) =>
      (s == null || s.isEmpty) ? 'null' : lit(s);

  /// Número nullable.
  static String numLit(num? n) => n == null ? 'null' : n.toString();

  /// Booleano.
  static String boolLit(bool b) => b ? 'true' : 'false';

  /// Array de texto (text[]). Lista vazia -> ARRAY vazio tipado.
  static String textArray(List<String> items) =>
      items.isEmpty
          ? "'{}'::text[]"
          : 'ARRAY[${items.map(lit).join(', ')}]::text[]';

  /// JSONB a partir de objeto Dart serializável.
  static String jsonb(Object? o) =>
      o == null ? 'null' : "${lit(jsonEncode(o))}::jsonb";

  /// Data ISO (yyyy-MM-dd) literal, ou null.
  static String date(String? iso) => (iso == null || iso.isEmpty)
      ? 'null'
      : "DATE ${lit(iso)}";
}

/// Erro amigável para falhas SQL retornadas pela Management API.
class SqlException implements Exception {
  SqlException(this.message, [this.raw]);
  final String message;
  final String? raw;

  @override
  String toString() => message;

  /// Traduz erros comuns do Postgres para mensagens úteis.
  static SqlException fromRaw(String raw) {
    if (raw.contains('duplicate key value') &&
        raw.contains('posts_slug_key')) {
      return SqlException(
        'Este slug já existe. Escolha outro slug único.',
        raw,
      );
    }
    if (raw.contains('duplicate key value') &&
        raw.contains('catalog_games_video_id_key')) {
      return SqlException(
        'Já existe um jogo do catálogo com este vídeo (video_id é único).',
        raw,
      );
    }
    if (raw.contains('posts_status_check')) {
      return SqlException(
        'Status inválido: use "published" ou "draft".',
        raw,
      );
    }
    return SqlException('Falha no banco: ${_shorten(raw)}', raw);
  }

  static String _shorten(String raw) {
    final m = RegExp(r'ERROR:\s*(.+?)(?:\n|$)').firstMatch(raw);
    final msg = m?.group(1) ?? raw;
    return msg.length > 180 ? '${msg.substring(0, 180)}…' : msg;
  }
}
