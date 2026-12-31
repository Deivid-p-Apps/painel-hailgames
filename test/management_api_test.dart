import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:painel_hailgames/data/management_api.dart';
import 'package:painel_hailgames/core/constants.dart';
import 'package:painel_hailgames/core/utils/sql.dart';

void main() {
  group('ManagementApi', () {
    test('listProjects faz parse dos projetos', () async {
      final client = MockClient((req) async {
        expect(req.url.toString(), 'https://api.supabase.com/v1/projects');
        expect(req.headers['Authorization'], 'Bearer tok-123');
        // GET /v1/projects responde um ARRAY puro (formato real da API).
        return http.Response(
          jsonEncode([
            {'id': kProjectRef, 'name': 'hailgames', 'region': 'sa-east-1'},
            {'id': 'outro', 'name': 'outro projeto'},
          ]),
          200,
        );
      });
      final api = ManagementApi(client: client)..getAccessToken = () => 'tok-123';
      final projects = await api.listProjects();
      expect(projects.length, 2);
      expect(projects.first.name, 'hailgames');
      expect(projects.first.region, 'sa-east-1');
    });

    test('query devolve linhas', () async {
      final client = MockClient((req) async {
        expect(req.url.path, '/v1/projects/$kProjectRef/database/query');
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['query'], contains('select'));
        return http.Response(jsonEncode([
          {'slug': 'a', 'views': '5'},
        ]), 200);
      });
      final api = ManagementApi(client: client)..getAccessToken = () => 't';
      final rows = await api.query('select 1');
      expect(rows.single['views'], '5');
    });

    test('query com erro de SQL vira SqlFriendlyException', () async {
      final client = MockClient((req) async => http.Response(
            jsonEncode({
              'message':
                  'Failed to run sql query: ERROR: duplicate key value violates unique constraint "posts_slug_key"',
            }),
            400,
          ));
      final api = ManagementApi(client: client)..getAccessToken = () => 't';
      expect(
        () => api.query('insert ...'),
        throwsA(isA<SqlException>()),
      );
    });

    test('401 dispara refresh via onAuthFailure e retenta uma vez', () async {
      var calls = 0;
      final client = MockClient((req) async {
        calls++;
        final auth = req.headers['Authorization']!;
        if (auth == 'Bearer velho') {
          return http.Response('{"message":"expired"}', 401);
        }
        return http.Response(jsonEncode([
          {'ok': true},
        ]), 200);
      });
      final api = ManagementApi(
        client: client,
        onAuthFailure: () async => 'novo',
      )..getAccessToken = () => 'velho';
      final rows = await api.query('select 1');
      expect(rows.single['ok'], isTrue);
      expect(calls, 2);
    });

    test('MgmtAuthException em 401 sem refresh', () async {
      final client = MockClient(
        (req) async => http.Response('{"message":"no"}', 401),
      );
      final api = ManagementApi(client: client)..getAccessToken = () => 'x';
      expect(() => api.listProjects(), throwsA(isA<MgmtAuthException>()));
    });
  });

  group('OAuth helpers', () {
    test('buildAuthorizeUrl tem PKCE e deep link', () {
      final pkce = PkcePair.generate();
      final url = buildAuthorizeUrl(clientId: 'cid-1', pkce: pkce);
      final uri = Uri.parse(url);
      expect(uri.host, 'api.supabase.com');
      expect(uri.path, '/v1/oauth/authorize');
      expect(uri.queryParameters['client_id'], 'cid-1');
      expect(uri.queryParameters['response_type'], 'code');
      expect(uri.queryParameters['redirect_uri'], kRedirectUri);
      expect(uri.queryParameters['code_challenge_method'], 'S256');
      expect(uri.queryParameters['state'], pkce.state);
      expect(pkce.verifier.length, greaterThan(40));
      expect(pkce.verifier, isNot(contains('=')));
    });

    test('PkcePair.generate gera valores distintos', () {
      final a = PkcePair.generate();
      final b = PkcePair.generate();
      expect(a.verifier, isNot(b.verifier));
      expect(a.state, isNot(b.state));
    });

    test('exchangeCode faz Basic Auth e parse do token', () async {
      final client = MockClient((req) async {
        expect(req.url.toString(), 'https://api.supabase.com/v1/oauth/token');
        expect(req.headers['Authorization'], startsWith('Basic '));
        final form = Uri(query: req.body).queryParameters;
        expect(form['grant_type'], 'authorization_code');
        expect(form['code'], 'abc');
        expect(form['code_verifier'], 'verifier-1');
        expect(form['client_id'], 'cid');
        expect(form['client_secret'], 'cs');
        return http.Response(
          jsonEncode({
            'access_token': 'at-1',
            'refresh_token': 'rt-1',
            'token_type': 'bearer',
          }),
          200,
        );
      });
      final tokens = await exchangeCode(
        client: client,
        clientId: 'cid',
        clientSecret: 'cs',
        code: 'abc',
        codeVerifier: 'verifier-1',
      );
      expect(tokens.accessToken, 'at-1');
      expect(tokens.refreshToken, 'rt-1');
    });

    test('erro no token vira MgmtAuthException legível', () async {
      final client = MockClient(
        (req) async => http.Response(
            jsonEncode({'error': 'invalid_grant'}), 400),
      );
      expect(
        () => exchangeCode(
          client: client,
          clientId: 'c',
          clientSecret: 's',
          code: 'x',
          codeVerifier: 'v',
        ),
        throwsA(isA<MgmtAuthException>()),
      );
    });
  });
}
