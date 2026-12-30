import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:painel_hailgames/core/constants.dart';
import 'package:painel_hailgames/data/auth/session.dart';
import 'package:painel_hailgames/data/management_api.dart';

import 'fakes.dart';

http.Response _projectsOk() => http.Response(
      jsonEncode({
        'projects': [
          {'id': kProjectRef, 'name': 'hailgames', 'region': 'sa-east-1'},
        ],
      }),
      200,
    );

void main() {
  late FakeSecureStorage storage;
  late SessionController session;
  late MockClient client;

  setUp(() {
    storage = FakeSecureStorage();
    client = MockClient((req) async {
      if (req.url.path == '/v1/projects') {
        return _projectsOk();
      }
      if (req.url.path == '/v1/oauth/token') {
        return http.Response(
          jsonEncode({'access_token': 'at-oauth', 'refresh_token': 'rt-1'}),
          200,
        );
      }
      return http.Response('{}', 200);
    });
    session = SessionController(
      api: ManagementApi(client: client),
      secure: storage,
      client: client,
    );
  });

  test('connectWithToken válido conecta e guarda no storage', () async {
    final ok = await session.connectWithToken('  sbp_tok_abc  ');
    expect(ok, isTrue);
    expect(session.status, SessionStatus.connected);
    expect(session.project?.id, kProjectRef);
    expect(session.project?.name, 'hailgames');
    expect(storage.map['hg_mgmt_token'], 'sbp_tok_abc');
    expect(storage.map['hg_mgmt_mode'], 'pat');
  });

  test('token inválido fica desconectado e não guarda nada', () async {
    final failing = MockClient(
      (req) async => http.Response('{"message":"invalid token"}', 401),
    );
    final badSession = SessionController(
      api: ManagementApi(client: failing),
      secure: storage,
      client: failing,
    );
    final ok = await badSession.connectWithToken('errado');
    expect(ok, isFalse);
    expect(badSession.status, SessionStatus.disconnected);
    expect(badSession.error, isNotNull);
    expect(storage.map['hg_mgmt_token'], isNull);
  });

  test('restore com PAT salvo reconecta sem digitar nada', () async {
    await session.connectWithToken('sbp_ok');
    final other = SessionController(
      api: ManagementApi(client: client),
      secure: storage,
      client: client,
    );
    await other.restore();
    expect(other.status, SessionStatus.connected);
    expect(other.project?.id, kProjectRef);
  });

  test('restore sem token fica desconectado (sem erro pânico)', () async {
    await session.restore();
    expect(session.status, SessionStatus.disconnected);
  });

  test('handleCallback com state inválido é recusado', () async {
    await session.saveOAuthConfig('cid', 'cs');
    await storage.write('hg_oauth_state', 'estado-esperado');
    await storage.write('hg_oauth_verifier', 'verifier');
    final ours = await session.handleCallback(Uri.parse(
      '$kRedirectUri?code=abc&state=outro-state',
    ));
    expect(ours, isTrue);
    expect(session.status, SessionStatus.disconnected);
    expect(session.error, contains('inválido'));
  });

  test('handleCallback OAuth completo conecta', () async {
    await session.saveOAuthConfig('cid', 'cs');
    await storage.write('hg_oauth_state', 's1');
    await storage.write('hg_oauth_verifier', 'v1');
    final ours = await session.handleCallback(Uri.parse(
      '$kRedirectUri?code=abc&state=s1',
    ));
    expect(ours, isTrue);
    expect(session.status, SessionStatus.connected);
    expect(storage.map['hg_mgmt_token'], 'at-oauth');
    expect(storage.map['hg_mgmt_refresh'], 'rt-1');
    expect(storage.map['hg_mgmt_mode'], 'oauth');
    // pending limpo
    expect(storage.map['hg_oauth_state'], isNull);
    expect(storage.map['hg_oauth_verifier'], isNull);
  });

  test('handleCallback com error=access_denied explica ao dono', () async {
    final ours = await session.handleCallback(Uri.parse(
      '$kRedirectUri?error=access_denied',
    ));
    expect(ours, isTrue);
    expect(session.status, SessionStatus.disconnected);
    expect(session.error, contains('negada'));
  });

  test('handleCallback ignora links de outros apps', () async {
    final ours = await session.handleCallback(
        Uri.parse('https://example.com/callback?code=x'));
    expect(ours, isFalse);
  });

  test('disconnect apaga token/mode/refresh e revoga se OAuth', () async {
    await session.saveOAuthConfig('cid', 'cs');
    await storage.write('hg_mgmt_mode', 'oauth');
    await storage.write('hg_mgmt_token', 'at-oauth');
    await storage.write('hg_mgmt_refresh', 'rt-1');
    var revokeCalled = false;
    final revokingClient = MockClient((req) async {
      if (req.url.path == '/v1/oauth/revoke') {
        revokeCalled = true;
        return http.Response('{}', 200);
      }
      if (req.url.path == '/v1/projects') return _projectsOk();
      return http.Response('{}', 200);
    });
    final s2 = SessionController(
      api: ManagementApi(client: revokingClient),
      secure: storage,
      client: revokingClient,
    );
    await s2.restore();
    expect(s2.connected, isTrue);
    await s2.disconnect();
    expect(revokeCalled, isTrue);
    expect(storage.map['hg_mgmt_token'], isNull);
    expect(storage.map['hg_mgmt_refresh'], isNull);
    expect(storage.map['hg_mgmt_mode'], isNull);
    expect(s2.status, SessionStatus.disconnected);
  });
}
