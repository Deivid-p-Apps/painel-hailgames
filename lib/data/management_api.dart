/// Cliente da Supabase Management API + helpers de OAuth (PKCE).
///
/// Requisitos de segurança atendidos aqui:
/// - O token de acesso nunca é escrito em log, analytics ou repositório;
///   fica em `flutter_secure_storage` e é injetado por callback.
/// - Em 401, o callback `onAuthFailure` permite renovar (OAuth) e tentar
///   de novo uma única vez.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../core/utils/sql.dart';

/// Projeto Supabase da conta do dono.
class ProjectInfo {
  const ProjectInfo({required this.id, required this.name, this.region});
  final String id;
  final String name;
  final String? region;

  factory ProjectInfo.fromJson(Map<String, dynamic> m) => ProjectInfo(
        id: (m['id'] ?? '').toString(),
        name: (m['name'] ?? '').toString(),
        region: m['region']?.toString(),
      );
}

/// Token expirado/revogado — requer reconexão ou refresh.
class MgmtAuthException implements Exception {
  MgmtAuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Falha HTTP da Management API.
class MgmtApiException implements Exception {
  MgmtApiException(this.statusCode, this.detail);
  final int statusCode;
  final String detail;

  @override
  String toString() {
    switch (statusCode) {
      case 401:
      case 403:
        return 'Acesso negado pelo Supabase ($statusCode). Reconecte a conta ou confira o token.';
      case 404:
        return 'Recurso não encontrado na Management API.';
      case 429:
        return 'Muitas requisições seguidas (429). Tente de novo em instantes.';
      default:
        return 'Erro $statusCode na Management API: $detail';
    }
  }
}

/// Tokens OAuth recebidos do Supabase.
class OAuthTokens {
  OAuthTokens({required this.accessToken, this.refreshToken});
  final String accessToken;
  final String? refreshToken;

  factory OAuthTokens.fromJson(Map<String, dynamic> m) => OAuthTokens(
        accessToken: (m['access_token'] ?? '').toString(),
        refreshToken: m['refresh_token']?.toString(),
      );
}

/// Callback opcional para renovar o token em 401 e retentar uma vez.
typedef AuthFailureHandler = Future<String?> Function();

class ManagementApi {
  ManagementApi({http.Client? client, this.onAuthFailure})
      : _http = client ?? http.Client();

  final http.Client _http;

  /// Callback para renovar o token em 401 e retentar uma vez.
  AuthFailureHandler? onAuthFailure;

  /// Injetado pela sessão — retorna o token corrente (PAT ou OAuth).
  String? Function() getAccessToken = () => null;

  Future<http.Response> _request(
    Future<http.Response> Function(String token) make,
  ) async {
    final token = getAccessToken();
    if (token == null || token.isEmpty) {
      throw MgmtAuthException('Sem conexão: nenhum token de acesso.');
    }
    var resp = await make(token);
    if (resp.statusCode == 401 && onAuthFailure != null) {
      final fresh = await onAuthFailure!();
      if (fresh != null && fresh.isNotEmpty) {
        resp = await make(fresh);
      }
    }
    return resp;
  }

  Future<Object?> _requestJson(
    Future<http.Response> Function(String token) make,
  ) async {
    final resp = await _request(make);
    final decoded = resp.bodyBytes.isEmpty
        ? null
        : jsonDecode(utf8.decode(resp.bodyBytes));
    if (resp.statusCode >= 400) {
      final msg = decoded is Map
          ? ((decoded['message'] ?? decoded['error_description'] ?? decoded['error'])?.toString() ?? '')
          : decoded?.toString() ?? resp.reasonPhrase ?? '';
      if (resp.statusCode == 401 || resp.statusCode == 403) {
        throw MgmtAuthException(msg.isEmpty
            ? 'Acesso negado (${resp.statusCode}).'
            : msg);
      }
      throw MgmtApiException(resp.statusCode, msg);
    }
    return decoded;
  }

  /// Lista os projetos da conta conectada.
  /// GET /v1/projects responde um ARRAY puro de projetos.
  Future<List<ProjectInfo>> listProjects() async {
    final decoded = await _requestJson(
      (t) => _http.get(
        Uri.parse('$kSupabaseApiBase/projects'),
        headers: {'Authorization': 'Bearer $t'},
      ),
    );
    List list;
    if (decoded is List) {
      list = decoded;
    } else if (decoded is Map && decoded['projects'] is List) {
      list = decoded['projects'] as List;
    } else {
      return const [];
    }
    return list
        .whereType<Map>()
        .map((m) => ProjectInfo.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  /// Executa SQL (SELECT e CRUD do painel) no projeto e devolve as linhas.
  Future<List<dynamic>> query(String sql, {String? projectRef}) async {
    final ref = projectRef ?? kProjectRef;
    final resp = await _request(
      (t) => _http.post(
        Uri.parse('$kSupabaseApiBase/projects/$ref/database/query'),
        headers: {
          'Authorization': 'Bearer $t',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'query': sql}),
      ),
    );
    final decoded = resp.bodyBytes.isEmpty
        ? null
        : jsonDecode(utf8.decode(resp.bodyBytes));
    if (resp.statusCode >= 400) {
      final msg = decoded is Map ? (decoded['message'] ?? '').toString() : '$decoded';
      if (resp.statusCode == 401 || resp.statusCode == 403) {
        throw MgmtAuthException(msg.isEmpty ? 'Acesso negado.' : msg);
      }
      // Erros de SQL (400) ganham tradução amigável na origem:
      throw SqlException.fromRaw(msg);
    }
    return decoded is List ? decoded : const [];
  }

  Future<Map<String, dynamic>?> queryOne(String sql, {String? projectRef}) async {
    final rows = await query(sql, projectRef: projectRef);
    return rows.isEmpty ? null : Map<String, dynamic>.from(rows.first as Map);
  }

  void dispose() => _http.close();
}

// ---------------------------------------------------------------------------
// OAuth (PKCE) — fluxo oficial da Management API.
// ---------------------------------------------------------------------------

/// Gera par code_verifier / code_challenge (S256) e um state aleatório.
class PkcePair {
  PkcePair._(this.verifier, this.challenge, this.state);
  final String verifier;
  final String challenge;
  final String state;

  static PkcePair generate() {
    final rnd = Random.secure();
    final bytes = List<int>.generate(64, (_) => rnd.nextInt(256));
    final verifier = _b64url(bytes);
    final challenge = _b64url(sha256.convert(utf8.encode(verifier)).bytes);
    final state = _b64url(List<int>.generate(24, (_) => rnd.nextInt(256)));
    return PkcePair._(verifier, challenge, state);
  }

  static String _b64url(List<int> bytes) => base64Url
      .encode(bytes)
      .replaceAll('=', '')
      .replaceAll('+', '-')
      .replaceAll('/', '_');
}

/// URL de autorização oficial:
/// https://api.supabase.com/v1/oauth/authorize
String buildAuthorizeUrl({
  required String clientId,
  required PkcePair pkce,
  String redirectUri = kRedirectUri,
  String? projectRef,
}) {
  final params = <String, String>{
    'response_type': 'code',
    'client_id': clientId,
    'redirect_uri': redirectUri,
    'state': pkce.state,
    'code_challenge': pkce.challenge,
    'code_challenge_method': 'S256',
    if (projectRef != null && projectRef.isNotEmpty) 'project_ref': projectRef,
  };
  return Uri.parse('$kSupabaseApiBase/oauth/authorize')
      .replace(queryParameters: params)
      .toString();
}

/// Troca do código por token — POST https://api.supabase.com/v1/oauth/token
/// com Basic Auth (client_id + client_secret) e code_verifier (PKCE).
Future<OAuthTokens> exchangeCode({
  required http.Client client,
  required String clientId,
  required String clientSecret,
  required String code,
  required String codeVerifier,
  String redirectUri = kRedirectUri,
}) async {
  final basic = base64Encode(utf8.encode('$clientId:$clientSecret'));
  final resp = await client.post(
    Uri.parse('$kSupabaseApiBase/oauth/token'),
    headers: {
      'Content-Type': 'application/x-www-form-urlencoded',
      'Authorization': 'Basic $basic',
    },
    body: {
      'grant_type': 'authorization_code',
      'code': code,
      'redirect_uri': redirectUri,
      'code_verifier': codeVerifier,
      // A referência do endpoint documenta client_id/secret no corpo
      // (form); o Basic Auth do guia vai junto — o servidor aceita ambos.
      'client_id': clientId,
      'client_secret': clientSecret,
    },
  );
  return _parseTokenResponse(resp);
}

/// Renovação — mesmo endpoint com grant_type=refresh_token.
Future<OAuthTokens> refreshTokens({
  required http.Client client,
  required String clientId,
  required String clientSecret,
  required String refreshToken,
}) async {
  final basic = base64Encode(utf8.encode('$clientId:$clientSecret'));
  final resp = await client.post(
    Uri.parse('$kSupabaseApiBase/oauth/token'),
    headers: {
      'Content-Type': 'application/x-www-form-urlencoded',
      'Authorization': 'Basic $basic',
    },
    body: {
      'grant_type': 'refresh_token',
      'refresh_token': refreshToken,
      'client_id': clientId,
      'client_secret': clientSecret,
    },
  );
  return _parseTokenResponse(resp);
}

/// Revoga o grant (best effort no logout).
Future<void> revokeToken({
  required http.Client client,
  required String clientId,
  required String clientSecret,
  required String token,
}) async {
  final basic = base64Encode(utf8.encode('$clientId:$clientSecret'));
  try {
    await client.post(
      Uri.parse('$kSupabaseApiBase/oauth/revoke'),
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        'Authorization': 'Basic $basic',
      },
      body: {'token': token},
    );
  } catch (_) {
    // Best effort: se falhar, o dono pode revogar pelo dashboard.
  }
}

OAuthTokens _parseTokenResponse(http.Response resp) {
  final decoded = resp.bodyBytes.isEmpty
      ? <String, dynamic>{}
      : jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
  if (resp.statusCode >= 400) {
    final msg =
        (decoded['error_description'] ?? decoded['error'] ?? decoded['message'] ?? '')
            .toString();
    throw MgmtAuthException(
      msg.isEmpty ? 'Falha ao trocar o código de autorização.' : msg,
    );
  }
  final tokens = OAuthTokens.fromJson(decoded);
  if (tokens.accessToken.isEmpty) {
    throw MgmtAuthException('Resposta de token sem access_token.');
  }
  return tokens;
}
