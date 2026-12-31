/// Sessão do dono com a Supabase Management API.
///
/// Duas formas de conectar (a senha nunca é digitada no app):
/// 1. Token de acesso pessoal (PAT) colado e validado — guardado só no
///    armazenamento seguro do Android (Keystore), nunca em texto puro.
/// 2. OAuth pelo navegador: app registrado na conta do dono (client_id +
///    client_secret informados pelo dono em Configurações, também no
///    armazenamento seguro) + PKCE + deep link `painelhailgames://auth-callback`.
///
/// O token é tratado como senha: sem log, sem analytics, sem compartilhar.
library;

import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../management_api.dart';

enum SessionStatus { loading, disconnected, connected }

/// Interface mínima de armazenamento seguro (injetável para testes).
abstract class SecureStore {
  Future<String?> read(String key);
  Future<void> write(String key, String? value);
  Future<void> delete(String key);
}

/// Adaptador do flutter_secure_storage (Keystore/EncryptedSharedPreferences).
class SecureStoreAdapter implements SecureStore {
  const SecureStoreAdapter();
  final FlutterSecureStorage _s = const FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _s.read(key: key);

  @override
  Future<void> write(String key, String? value) =>
      _s.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _s.delete(key: key);
}

/// Store em localStorage — SOMENTE para builds de preview web
/// (`--dart-define=HG_PREVIEW_WEB=1`), onde o worker de cripto do plugin
/// não roda no navegador headless. NÃO é o caminho de produção: o app
/// Android usa `SecureStoreAdapter` (Keystore). Builds de preview existem
/// apenas para capturar screenshots reais no sandbox.
class PreviewLocalSecureStore implements SecureStore {
  Future<SharedPreferences>? _prefsFuture;
  Future<SharedPreferences> _p() =>
      _prefsFuture ??= SharedPreferences.getInstance();

  @override
  Future<String?> read(String key) async =>
      (await _p()).getString('hgsec_$key');

  @override
  Future<void> write(String key, String? value) async {
    if (value == null) return delete(key);
    await (await _p()).setString('hgsec_$key', value);
  }

  @override
  Future<void> delete(String key) async {
    await (await _p()).remove('hgsec_$key');
  }
}

/// Escolhe o store conforme o tipo de build.
SecureStore defaultSecureStore() =>
    const bool.fromEnvironment('HG_PREVIEW_WEB')
        ? PreviewLocalSecureStore()
        : const SecureStoreAdapter();

/// Resultado do início do OAuth.
class StartOAuthResult {
  const StartOAuthResult(this.ok, this.message);
  final bool ok;
  final String message;
}

class SessionController extends ChangeNotifier {
  SessionController({
    ManagementApi? api,
    SecureStore? secure,
    http.Client? client,
  })  : api = api ?? ManagementApi(),
        _secure = secure ?? defaultSecureStore(),
        client = client ?? http.Client() {
    wireApi();
  }

  final ManagementApi api;
  final SecureStore _secure;
  final http.Client client;

  SessionStatus status = SessionStatus.loading;
  ProjectInfo? project;
  List<ProjectInfo> projects = const [];
  String? error;

  /// 'none' | 'pat' | 'oauth'
  String mode = 'none';

  bool get connected => status == SessionStatus.connected;
  bool get usingOAuth => mode == 'oauth';

  String? _token;
  Future<String?>? _refreshInFlight;

  static const _kToken = 'hg_mgmt_token';
  static const _kRefresh = 'hg_mgmt_refresh';
  static const _kMode = 'hg_mgmt_mode';
  static const _kClientId = 'hg_oauth_client_id';
  static const _kClientSecret = 'hg_oauth_client_secret';
  static const _kVerifier = 'hg_oauth_verifier';
  static const _kState = 'hg_oauth_state';
  static const _kProjectRef = 'hg_project_ref';

  void wireApi() {
    api.getAccessToken = () => _token;
    api.onAuthFailure = () async {
      try {
        return await _refreshAccessToken();
      } catch (_) {
        return null;
      }
    };
  }

  // -------------------------------------------------------------------------
  // Ciclo de vida
  // -------------------------------------------------------------------------

  Future<void> restore() async {
    status = SessionStatus.loading;
    error = null;
    notifyListeners();
    try {
      _token = await _secure.read(_kToken);
      mode = await _secure.read(_kMode) ?? 'none';
      final stored = _token;
      if (stored == null || stored.isEmpty) {
        mode = 'none';
        status = SessionStatus.disconnected;
        notifyListeners();
        return;
      }
      projects = await api.listProjects();
      if (projects.isEmpty) {
        status = SessionStatus.disconnected;
        error = 'A conta Supabase conectada não tem projetos.';
        _token = null;
        notifyListeners();
        return;
      }
      _selectProject();
      status = SessionStatus.connected;
    } catch (e) {
      status = SessionStatus.disconnected;
      error = friendlyError(e, fallback: 'Sessão anterior expirada. Conecte de novo.');
    }
    notifyListeners();
  }

  Future<bool> connectWithToken(String pat) async {
    final trimmed = pat.trim();
    status = SessionStatus.loading;
    error = null;
    notifyListeners();
    try {
      _token = trimmed;
      projects = await api.listProjects();
      if (projects.isEmpty) {
        throw MgmtApiException(0, 'A conta não tem projetos no Supabase.');
      }
      mode = 'pat';
      await _secure.write(_kToken, trimmed);
      await _secure.write(_kMode, 'pat');
      _selectProject();
      status = SessionStatus.connected;
    } catch (e) {
      _token = null;
      mode = 'none';
      status = SessionStatus.disconnected;
      error = friendlyError(e, fallback: 'Token inválido ou sem acesso.');
      // Sessão anterior do Keystore também sai: quem digitou um token
      // novo espera um estado novo (o app não reconecta sozinho com o
      // token antigo no próximo boot).
      await _secure.delete(_kToken);
      await _secure.delete(_kMode);
      await _secure.delete(_kRefresh);
    }
    notifyListeners();
    return status == SessionStatus.connected;
  }

  Future<void> disconnect() async {
    // OAuth: revoga o grant (best effort).
    if (mode == 'oauth' && _token != null) {
      try {
        final cid = await _secure.read(_kClientId);
        final cs = await _secure.read(_kClientSecret);
        if (cid != null && cid.isNotEmpty && cs != null && cs.isNotEmpty) {
          await revokeToken(
            client: client,
            clientId: cid,
            clientSecret: cs,
            token: _token!,
          );
        }
      } catch (_) {
        // Sem segredo salvo, revogação fica para o dashboard do Supabase.
      }
    }
    _token = null;
    mode = 'none';
    projects = const [];
    project = null;
    error = null;
    status = SessionStatus.disconnected;
    for (final k in [_kToken, _kRefresh, _kMode, _kVerifier, _kState]) {
      await _secure.delete(k);
    }
    notifyListeners();
  }

  /// Para testes: conecta sem rede.
  void setProjectForTest() {
    project = const ProjectInfo(id: 'test', name: 'hailgames');
    projects = [project!];
    status = SessionStatus.connected;
  }

  void setProject(ProjectInfo p) {
    project = p;
    _secure.write(_kProjectRef, p.id);
    notifyListeners();
  }

  void _selectProject() {
    final saved = project?.id;
    final ref = saved ?? _cachedRef ?? kProjectRef;
    project = projects.firstWhere(
      (p) => p.id == ref,
      orElse: () => projects.first,
    );
  }

  String? _cachedRef; // lido de prefs apenas quando a UI pede troca

  Future<void> loadSavedProjectRef() async {
    try {
      _cachedRef = await _secure.read(_kProjectRef);
    } catch (_) {
      _cachedRef = null;
    }
  }

  // -------------------------------------------------------------------------
  // OAuth pelo navegador
  // -------------------------------------------------------------------------

  Future<bool> hasOAuthConfig() async {
    final cid = await _secure.read(_kClientId);
    final cs = await _secure.read(_kClientSecret);
    return (cid?.isNotEmpty ?? false) && (cs?.isNotEmpty ?? false);
  }

  Future<void> saveOAuthConfig(String clientId, String clientSecret) async {
    await _secure.write(_kClientId, clientId.trim());
    await _secure.write(_kClientSecret, clientSecret.trim());
  }

  /// Abre o navegador na autorização oficial do Supabase.
  Future<StartOAuthResult> startOAuth() async {
    final cid = await _secure.read(_kClientId) ?? '';
    final cs = await _secure.read(_kClientSecret) ?? '';
    if (cid.isEmpty || cs.isEmpty) {
      return const StartOAuthResult(
        false,
        'Para conectar pelo navegador, cadastre um OAuth app na sua conta '
        'Supabase e informe client_id e client_secret em Configurações '
        '(passo a passo no README). Enquanto isso, use um token de acesso.',
      );
    }
    final pkce = PkcePair.generate();
    await _secure.write(_kVerifier, pkce.verifier);
    await _secure.write(_kState, pkce.state);
    final url = buildAuthorizeUrl(
      clientId: cid,
      pkce: pkce,
      projectRef: kProjectRef,
    );
    try {
      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!ok) {
        return const StartOAuthResult(
            false, 'Não consegui abrir o navegador neste aparelho.');
      }
    } catch (_) {
      return const StartOAuthResult(
          false, 'Não consegui abrir o navegador neste aparelho.');
    }
    return const StartOAuthResult(
        true, 'Conclua o login no navegador — o app volta sozinho.');
  }

  /// Trata o deep link de retorno. Retorna true se o link é nosso.
  Future<bool> handleCallback(Uri uri) async {
    if (uri.scheme != kDeepLinkScheme || uri.host != kDeepLinkHost) {
      return false;
    }
    final q = uri.queryParameters;
    if (q.containsKey('error') || q.containsKey('error_description')) {
      status = SessionStatus.disconnected;
      error =
          'Autorização negada no navegador: ${q['error_description'] ?? q['error'] ?? 'acesso recusado'}';
      await _clearPending();
      notifyListeners();
      return true;
    }
    final expectedState = await _secure.read(_kState);
    final verifier = await _secure.read(_kVerifier);
    final code = q['code'];
    if (expectedState == null ||
        expectedState != q['state'] ||
        code == null ||
        verifier == null) {
      status = SessionStatus.disconnected;
      error = 'Retorno de autorização inválido (state/código).';
      await _clearPending();
      notifyListeners();
      return true;
    }

    status = SessionStatus.loading;
    error = null;
    notifyListeners();
    try {
      final cid = await _secure.read(_kClientId) ?? '';
      final cs = await _secure.read(_kClientSecret) ?? '';
      final tokens = await exchangeCode(
        client: client,
        clientId: cid,
        clientSecret: cs,
        code: code,
        codeVerifier: verifier,
      );
      _token = tokens.accessToken;
      mode = 'oauth';
      await _secure.write(_kToken, tokens.accessToken);
      if (tokens.refreshToken != null && tokens.refreshToken!.isNotEmpty) {
        await _secure.write(_kRefresh, tokens.refreshToken!);
      }
      await _secure.write(_kMode, 'oauth');
      projects = await api.listProjects();
      if (projects.isEmpty) {
        throw MgmtApiException(0, 'A conta não tem projetos no Supabase.');
      }
      _selectProject();
      status = SessionStatus.connected;
    } catch (e) {
      _token = null;
      mode = 'none';
      status = SessionStatus.disconnected;
      error = friendlyError(e, fallback: 'Falha ao concluir a autorização.');
    } finally {
      await _clearPending();
    }
    notifyListeners();
    return true;
  }

  Future<void> _clearPending() async {
    await _secure.delete(_kVerifier);
    await _secure.delete(_kState);
  }

  Future<String?> _refreshAccessToken() {
    // Single-flight: requisições simultâneas (abas em paralelo) compartilham
    // a mesma renovação para não invalidar refresh tokens em rotação.
    final existing = _refreshInFlight;
    if (existing != null) return existing;
    final future = _doRefresh();
    _refreshInFlight = future;
    return future.whenComplete(() => _refreshInFlight = null);
  }

  Future<String?> _doRefresh() async {
    if (mode != 'oauth') return null;
    final rt = await _secure.read(_kRefresh);
    if (rt == null || rt.isEmpty) return null;
    final cid = await _secure.read(_kClientId) ?? '';
    final cs = await _secure.read(_kClientSecret) ?? '';
    final tokens = await refreshTokens(
      client: client,
      clientId: cid,
      clientSecret: cs,
      refreshToken: rt,
    );
    _token = tokens.accessToken;
    if (tokens.refreshToken != null && tokens.refreshToken!.isNotEmpty) {
      await _secure.write(_kRefresh, tokens.refreshToken!);
    }
    notifyListeners();
    return _token;
  }

  /// Chamado pela UI ao receber um link (initial link e stream).
  Future<bool> handleLink(Uri? uri) async {
    if (uri == null) return false;
    final ours = await handleCallback(uri);
    return ours;
  }

  // -------------------------------------------------------------------------
  // Erros
  // -------------------------------------------------------------------------

  static String friendlyError(Object e, {String? fallback}) {
    if (e is MgmtAuthException || e is MgmtApiException) {
      final msg = e.toString();
      if (msg.toLowerCase().contains('invalid') ||
          msg.toLowerCase().contains('unauthorized') ||
          msg.toLowerCase().contains('token')) {
        return 'Token inválido, expirado ou revogado. Gere um novo e tente de novo.';
      }
      if (msg.toLowerCase().contains('socket') ||
          msg.toLowerCase().contains('network')) {
        return 'Sem rede para falar com o Supabase. Confira a conexão.';
      }
      return msg;
    }
    if (e.toString().contains('SocketException') ||
        e.toString().contains('Failed host lookup')) {
      return 'Sem rede para falar com o Supabase. Confira a conexão.';
    }
    return fallback ?? 'Falha inesperada: tente de novo.';
  }
}

/// Escuta deep links (Android) e repassa à sessão.
class DeepLinkBinder {
  DeepLinkBinder(this.session);
  final SessionController session;
  StreamSubscription<Uri>? _sub;

  Future<void> start() async {
    try {
      final links = AppLinks();
      final initial = await links.getInitialLink();
      if (initial != null) await session.handleLink(initial);
      _sub = links.uriLinkStream.listen(
        (uri) => session.handleLink(uri),
        onError: (_) {},
      );
    } catch (_) {
      // Plataforma sem suporte (ex.: build web de preview).
    }
  }

  void stop() => _sub?.cancel();
}
