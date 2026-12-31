import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:painel_hailgames/app.dart';
import 'package:painel_hailgames/data/auth/session.dart';
import 'package:painel_hailgames/data/cache.dart';
import 'package:painel_hailgames/data/content_repository.dart';
import 'package:painel_hailgames/data/management_api.dart';
import 'package:painel_hailgames/ui/dashboard/dashboard_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

/// Shape REAL capturado da Management API (dashboard 1 roundtrip).
Map<String, dynamic> realDashboardRow() => {
      'published': '13',
      'drafts': 0,
      'site_views': '8',
      'games': '28',
      'channel_views': '12040',
      'top_posts': [
        {'slug': 'marvels-spider-man-remastered-android', 'title': 'Marvel’s Spider-Man Remastered no Android (Machlator)', 'views': '3'},
        {'slug': 'ultimate-spider-man-android', 'title': 'Ultimate Spider-Man no Android', 'views': '2'},
        {'slug': 'gta-v-port-android-888-mais', 'title': 'GTA V port Android', 'views': '1'},
        {'slug': 'resident-evil-village-machlator-ld', 'title': 'Resident Evil Village Machlator LD', 'views': '1'},
      ],
      'by_category': [
        {'name': 'machlator', 'n': 3},
        {'name': 'classicos', 'n': 2},
        {'name': 'port-nativo', 'n': 1},
      ],
      'by_method': [
        {'name': 'nao-informado', 'n': 13},
        {'name': 'port-nativo', 'n': 6},
      ],
    };

void main() {
  testWidgets('dashboard renderiza com dados reais sem exceção', (tester) async {
    tester.view.physicalSize = const Size(412, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final client = MockClient((req) async {
      final body = utf8.encode(jsonEncode([realDashboardRow()]));
      return http.Response.bytes(body, 200);
    });
    final session = SessionController(
      api: ManagementApi(client: client),
      secure: FakeSecureStorage(),
      client: client,
    );
    session.setProjectForTest();

    final api = ManagementApi(client: client)..getAccessToken = () => 't';
    await tester.pumpWidget(RepositoryScope(
      repo: ContentRepository(api, CacheStore(prefs)),
      child: CacheScope(
        cache: CacheStore(prefs),
        child: SessionScope(
          notifier: session,
          child: const MaterialApp(home: DashboardScreen()),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final textos = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .whereType<String>()
        .toList();
    debugPrint('TEXTOS NA TELA: ${textos.take(20).join(' | ')}');
    expect(find.text('LEITURAS NO SITE'), findsOneWidget);
    expect(find.text('POSTAGENS'), findsOneWidget);
    expect(find.text('VIEWS DO CANAL'), findsOneWidget);
    expect(find.text('CATÁLOGO'), findsOneWidget);
    expect(find.textContaining('RANKING DE POSTAGENS'), findsOneWidget);
    expect(find.textContaining('POSTAGENS POR CATEGORIA'), findsOneWidget);
  });
}
