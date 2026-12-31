import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:painel_hailgames/app.dart';
import 'package:painel_hailgames/data/auth/session.dart';
import 'package:painel_hailgames/data/cache.dart';
import 'package:painel_hailgames/data/content_repository.dart';
import 'package:painel_hailgames/data/management_api.dart';
import 'package:painel_hailgames/ui/posts/posts_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';


/// Linha real capturada do Supabase (posts list + post completo).
Map<String, dynamic> realListRow() => {
      'id': '1',
      'slug': 'ultimate-spider-man-android',
      'title': 'Ultimate Spider-Man no Android: o clássico de mundo aberto',
      'status': 'published',
      'categories': ['classicos'],
      'video_id': 'LGqLyEXz7GA',
      'cover_path': null,
      'post_date': '2026-12-27',
      'published_at': '2026-12-27 00:00:00+00',
      'views': '2',
    };

void main() {
  testWidgets('abre editor de post real sem quebrar', (tester) async {
    final rowJson =
        jsonDecode(File('/tmp/real_post_row.json').readAsStringSync());
    final realRow = (rowJson is List && rowJson.isNotEmpty)
        ? Map<String, dynamic>.from(rowJson.first as Map)
        : null;

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final client = MockClient((req) async {
      final sql = (jsonDecode(req.body) as Map<String, dynamic>)['query']!;
      if (sql.contains('select p.id, p.slug, p.title')) {
        return http.Response.bytes(
            utf8.encode(jsonEncode([realListRow()])), 200);
      }
      if (sql.startsWith('select * from posts')) {
        return http.Response.bytes(utf8.encode(jsonEncode([realRow])), 200);
      }
      if (sql.startsWith('select exists')) {
        return http.Response.bytes(utf8.encode(jsonEncode([{'taken': false}])),
            200);
      }
      return http.Response.bytes(utf8.encode(jsonEncode([])), 200);
    });
    final api = ManagementApi(client: client)..getAccessToken = () => 't';

    tester.view.physicalSize = const Size(412, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(RepositoryScope(
      repo: ContentRepository(api, CacheStore(prefs)),
      child: CacheScope(
        cache: CacheStore(prefs),
        child: SessionScope(
          notifier: SessionController()..setProjectForTest(),
          child: const MaterialApp(home: PostsScreen()),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // Abre o editor pelo card do post.
    await tester.tap(find.textContaining('Ultimate Spider-Man').first);
    await tester.pumpAndSettle();

    expect(find.text('Editar postagem'), findsOneWidget);
    expect(find.textContaining('RANKING'), findsNothing);
    // Campos do editor com conteúdo real carregado.
    expect(find.text('BÁSICO'), findsOneWidget);
    expect(find.textContaining('CATEGORIA'), findsWidgets);
  });
}
