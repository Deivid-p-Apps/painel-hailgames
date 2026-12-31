import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:painel_hailgames/core/utils/blocks.dart';
import 'package:painel_hailgames/data/cache.dart';
import 'package:painel_hailgames/data/content_repository.dart';
import 'package:painel_hailgames/data/management_api.dart';
import 'package:painel_hailgames/data/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCache implements CacheStore {
  final Map<String, List<dynamic>> _rows = {};
  @override
  Future<void> put(String key, List<dynamic> rows) async {
    _rows[key] = rows;
  }

  @override
  CacheEntry? get(String key) => null;
  @override
  Future<void> clearAll() async {}
}

void main() {
  late http.Client client;
  late String? lastSql;
  late ContentRepository repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    lastSql = null;
    client = MockClient((req) async {
      if (req.url.path.endsWith('/database/query')) {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        lastSql = body['query'] as String;
        // Respostas mínimas para os fluxos chamados nos testes.
        if (lastSql!.startsWith('select exists')) {
          return http.Response(jsonEncode([{'taken': false}]), 200);
        }
        if (lastSql!.startsWith('select\n (select count(*)')) {
          return http.Response(
            jsonEncode([
              {
                'published': '13',
                'drafts': 0,
                'site_views': '5',
                'games': '28',
                'channel_views': '12040',
                'top_posts': [
                  {'slug': 'ultimate-spider-man-android', 'title': 'Ultimate Spider-Man', 'views': '3'},
                ],
                'by_category': [
                  {'name': 'classicos', 'n': 4},
                ],
                'by_method': [
                  {'name': 'nao-informado', 'n': 13},
                ],
              },
            ]),
            200,
          );
        }
        if (lastSql!.startsWith('with d as')) {
          return http.Response(
              jsonEncode([{'slug': 'post-apagado'}]), 200);
        }
        return http.Response(jsonEncode([
          {'id': '99', 'slug': 'novo-post', 'status': 'draft'},
        ]), 200);
      }
      return http.Response('{}', 200);
    });
    final api = ManagementApi(client: client)..getAccessToken = () => 't';
    repo = ContentRepository(api, _FakeCache());
  });

  Post novoPost({int id = 0}) => Post(
        id: id,
        sourceId: 'meu-post',
        slug: "meu-post-d'água",
        title: "Meu post d'água",
        status: 'draft',
        summary: 'Resumo',
        lead: 'Lead',
        categories: ['port-nativo'],
        tags: ['tag1'],
        body: [PBlock("Texto com apóstrofo d'água")],
        faq: [FaqItem(q: 'Q?', a: 'A')],
      );

  test('createPost monta SQL escapado com published_at nulo para rascunho',
      () async {
    await repo.createPost(novoPost());
    final sql = lastSql!;
    expect(sql, startsWith('insert into posts'));
    expect(sql, contains("'meu-post-d''água'"));
    expect(sql, contains("apóstrofo d''água"));
    expect(sql, contains("'draft'"));
    expect(sql, contains("'Lead',\n  null,"));
    expect(sql, contains("ARRAY['port-nativo']::text[]"));
    expect(sql, contains(r'"t":"p"'));
    expect(sql, contains("(select coalesce(max(sort_order), 0) + 1 from posts)"));
  });

  test('createPost publicado usa CURRENT_DATE/now()', () async {
    final p = novoPost()..status = 'published';
    await repo.createPost(p);
    expect(lastSql!, contains('CURRENT_DATE'));
    expect(lastSql!, contains(' now(),'));
  });

  test('updatePost atualiza por id e mantém coalesce do published_at',
      () async {
    final p = novoPost(id: 42)..status = 'published';
    await repo.updatePost(p);
    final sql = lastSql!;
    expect(sql, startsWith('update posts set'));
    expect(sql, contains('where id = 42'));
    expect(sql, contains('coalesce(published_at, now())'));
    expect(sql, contains('updated_at = now()'));
  });

  test('setPostStatus baseia published_at no NOVO status', () async {
    await repo.setPostStatus(7, 'draft');
    // Despublicar mantém published_at original (não zera).
    expect(lastSql!, contains("published_at = case when 'draft' = 'published' then coalesce(published_at, now()) else published_at end"));
    await repo.setPostStatus(7, 'published');
    expect(lastSql!, contains("published_at = case when 'published' = 'published' then coalesce(published_at, now())"));
  });

  test('deletePost remove post + linha de leituras num statement só',
      () async {
    await repo.deletePost(10);
    final sql = lastSql!;
    expect(sql, startsWith('with d as'));
    expect(sql, contains('delete from posts where id = 10 returning slug'));
    expect(sql, contains('delete from post_views where slug in (select slug from d)'));
    // Última instrução devolve o slug MESMO sem linha em post_views.
    expect(sql.trimRight(), endsWith('select slug from d'));
  });

  test('slugTaken consulta com exclusão do próprio id', () async {
    final taken = await repo.slugTaken('x', excludeId: 9);
    expect(taken, isFalse);
    expect(lastSql!, contains('id is distinct from 9'));
  });

  test('dashboard parses bigint como string', () async {
    final stats = await repo.dashboard();
    expect(stats.siteViews, 5);
    expect(stats.published, 13);
    expect(stats.games, 28);
    expect(stats.channelViews, 12040);
    expect(stats.topPosts.first.views, 3);
    expect(stats.byCategory.first.name, 'classicos');
  });

  test('reorderGames gera values tipado por posição', () async {
    await repo.reorderGames([5, 3, 8]);
    expect(lastSql!, contains('from (values (5, 0::bigint), (3, 1::bigint), (8, 2::bigint))'));
    expect(lastSql!, contains('where g.id = t.id'));
  });

  test('estimateReadingTime: palavras/200, mínimo 1', () {
    final body = List.generate(3, (i) => PBlock('palavra ' * 100));
    expect(ContentRepository.estimateReadingTime(body, ''), 2); // 300 palavras
    final big = List.generate(2, (i) => PBlock('x ' * 400));
    expect(ContentRepository.estimateReadingTime(big, ''), 4);
  });

  test('createGame/updateGame/deleteGame montam SQL', () async {
    await repo.createGame(CatalogGame(
      id: 0,
      title: 'Sonic Rush',
      videoId: 'zvUGD0IX828',
      methodKey: 'port-nativo',
      tags: ['Sonic'],
    ));
    expect(lastSql!, startsWith('insert into catalog_games'));
    expect(lastSql!, contains("'zvUGD0IX828'"));
    expect(lastSql!, contains('coalesce(max(sort_order), 0) + 1'));

    await repo.updateGame(CatalogGame(
      id: 2,
      title: 'Sonic Rush',
      videoId: 'zvUGD0IX828',
      views: 180,
    ));
    expect(lastSql!, startsWith('update catalog_games set'));
    expect(lastSql!, contains('where id = 2'));

    await repo.deleteGame(2);
    expect(lastSql!, contains('delete from catalog_games where id = 2'));
  });
}
