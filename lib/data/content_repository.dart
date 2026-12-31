/// Camada de dados do painel: todas as operações de banco do app.
///
/// Caminho escolhido (e documentado no README): a escrita acontece pela
/// **Management API** (`POST /v1/projects/{ref}/database/query`) com o token
/// do dono. Não é preciso enfraquecer RLS nem embutir service_role; a leitura
/// pública do site segue intacta. Todo SQL é montado com escapers
/// (`lib/core/utils/sql.dart`) — nunca com interpolação crua.
library;

import 'dart:math';

import '../core/constants.dart';
import '../core/utils/blocks.dart';
import '../core/utils/sql.dart';
import '../core/utils/formatters.dart';
import 'cache.dart';
import 'management_api.dart';
import 'models.dart';

class ContentRepository {
  ContentRepository(this._api, this._cache, {String? projectRef})
      : projectRef = projectRef ?? kProjectRef;
  final ManagementApi _api;
  final CacheStore _cache;

  /// Ref do projeto usado nas queries (troca de projeto em Configurações).
  String projectRef;

  String _ck(String base) => '${base}_$projectRef';

  // -------------------------------------------------------------------------
  // Dashboard
  // -------------------------------------------------------------------------

  Future<DashboardStats> dashboard() async {
    final sql = '''
select
 (select count(*) from posts where status = 'published') as published,
 (select count(*) from posts where status = 'draft') as drafts,
 (select coalesce(sum(views), 0) from post_views) as site_views,
 (select count(*) from catalog_games) as games,
 (select coalesce(sum(views), 0) from catalog_games) as channel_views,
 (select coalesce(json_agg(x), '[]'::json) from (
    select p.slug, p.title, coalesce(pv.views, 0) as views
    from posts p left join post_views pv on pv.slug = p.slug
    order by coalesce(pv.views, 0) desc
    limit 10
 ) x) as top_posts,
 (select coalesce(json_agg(x), '[]'::json) from (
    select unnest(categories) as name, count(*) as n
    from posts where status = 'published'
    group by 1 order by 2 desc limit 8
 ) x) as by_category,
 (select coalesce(json_agg(x), '[]'::json) from (
    select method_key as name, count(*) as n
    from catalog_games group by 1 order by 2 desc
 ) x) as by_method''';
    final rows = await _api.query(sql, projectRef: projectRef);
    if (rows.isEmpty) throw StateError('Resposta vazia do dashboard.');
    final m = Map<String, dynamic>.from(rows.first as Map);
    final stats = DashboardStats.fromRow(m);
    await _cache.put(_ck(CacheStore.dashboardKey), rows);
    return stats;
  }

  DashboardStats? dashboardFromCache() {
    final entry = _cache.get(_ck(CacheStore.dashboardKey));
    if (entry == null || entry.rows.isEmpty) return null;
    return DashboardStats.fromRow(
      Map<String, dynamic>.from(entry.rows.first as Map),
    );
  }

  // -------------------------------------------------------------------------
  // Postagens
  // -------------------------------------------------------------------------

  Future<List<PostSummary>> postsList() async {
    final sql = '''
select p.id, p.slug, p.title, p.status, p.categories, p.video_id,
       p.cover_path, p.post_date, p.published_at,
       coalesce(pv.views, 0) as views
from posts p left join post_views pv on pv.slug = p.slug
order by coalesce(p.published_at, p.created_at) desc''';
    final rows = await _api.query(sql, projectRef: projectRef);
    final posts =
        rows.map((r) => PostSummary.fromRow(Map<String, dynamic>.from(r as Map))).toList();
    await _cache.put(_ck(CacheStore.postsKey), rows);
    return posts;
  }

  List<PostSummary>? postsFromCache() {
    final entry = _cache.get(_ck(CacheStore.postsKey));
    if (entry == null) return null;
    return entry.rows
        .map((r) => PostSummary.fromRow(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<Post> post(int id) async {
    final rows = await _api.query(
      'select * from posts where id = ${Sql.numLit(id)}',
      projectRef: projectRef,
    );
    if (rows.isEmpty) throw StateError('Postagem $id não encontrada.');
    return Post.fromRow(Map<String, dynamic>.from(rows.first as Map));
  }

  Future<bool> slugTaken(String slug, {int? excludeId}) async {
    final row = await _api.queryOne(
      "select exists(select 1 from posts where slug = ${Sql.lit(slug)} "
      'and id is distinct from ${Sql.numLit(excludeId)}) as taken',
      projectRef: projectRef,
    );
    return row?['taken'] == true;
  }

  /// Tempo de leitura no padrão do site: ~200 palavras por minuto.
  static int estimateReadingTime(List<BodyBlock> body, String summary) {
    final words = wordCount(blocksPlainText(body)) + wordCount(summary);
    return max(1, (words / 200).ceil());
  }

  Future<Map<String, dynamic>> createPost(Post p) async {
    final isPublish = p.status == 'published';
    final download = (p.download == null || p.download!.isEmpty)
        ? 'null'
        : Sql.jsonb(p.download!.toJson());
    final sql = '''
insert into posts
 (source_id, slug, title, summary, lead, post_date, categories, tags,
  featured, seed, status, video_id, cover_path, download, body, faq,
  reading_time, published_at, sort_order)
values
 (${Sql.lit(p.slug)}, ${Sql.lit(p.slug)}, ${Sql.lit(p.title)},
  ${Sql.litNull(p.summary)}, ${Sql.litNull(p.lead)},
  ${isPublish ? 'CURRENT_DATE' : 'null'},
  ${Sql.textArray(p.categories)}, ${Sql.textArray(p.tags)},
  ${Sql.boolLit(p.featured)}, false, ${Sql.lit(p.status)},
  ${Sql.litNull(p.videoId)}, ${Sql.litNull(p.coverPath)},
  $download,
  ${Sql.jsonb(blocksToJson(p.body))},
  ${Sql.jsonb(p.faq.map((f) => f.toJson()).toList())},
  ${Sql.numLit(estimateReadingTime(p.body, p.summary))},
  ${isPublish ? 'now()' : 'null'},
  (select coalesce(max(sort_order), 0) + 1 from posts))
returning id, slug, status, published_at''';
    final row = await _api.queryOne(sql, projectRef: projectRef);
    if (row == null) throw StateError('Inserção não retornou o post.');
    return Map<String, dynamic>.from(row);
  }

  Future<Map<String, dynamic>> updatePost(Post p) async {
    final isPublish = p.status == 'published';
    final download = (p.download == null || p.download!.isEmpty)
        ? 'null'
        : Sql.jsonb(p.download!.toJson());
    final sql = '''
update posts set
 slug = ${Sql.lit(p.slug)},
 title = ${Sql.lit(p.title)},
 summary = ${Sql.litNull(p.summary)},
 lead = ${Sql.litNull(p.lead)},
 post_date = ${isPublish ? 'coalesce(post_date, CURRENT_DATE)' : 'post_date'},
 categories = ${Sql.textArray(p.categories)},
 tags = ${Sql.textArray(p.tags)},
 featured = ${Sql.boolLit(p.featured)},
 status = ${Sql.lit(p.status)},
 video_id = ${Sql.litNull(p.videoId)},
 cover_path = ${Sql.litNull(p.coverPath)},
 download = $download,
 body = ${Sql.jsonb(blocksToJson(p.body))},
 faq = ${Sql.jsonb(p.faq.map((f) => f.toJson()).toList())},
 reading_time = ${Sql.numLit(estimateReadingTime(p.body, p.summary))},
 published_at = case when ${Sql.lit(p.status)} = 'published' then coalesce(published_at, now()) else published_at end,
 updated_at = now()
where id = ${Sql.numLit(p.id)}
returning id, slug, status''';
    final row = await _api.queryOne(sql, projectRef: projectRef);
    if (row == null) throw StateError('Postagem ${p.id} não encontrada.');
    return Map<String, dynamic>.from(row);
  }

  Future<void> setPostStatus(int id, String to) async {
    final sql = '''
update posts set
 status = ${Sql.lit(to)},
 updated_at = now(),
 published_at = case when ${Sql.lit(to)} = 'published' then coalesce(published_at, now()) else published_at end,
 post_date = case when ${Sql.lit(to)} = 'published' then coalesce(post_date, CURRENT_DATE) else post_date end
where id = ${Sql.numLit(id)}''';
    await _api.query(sql, projectRef: projectRef);
  }

  /// Exclui o post e a linha agregada em post_views (um statement só,
  /// atômico). Retorna o slug excluído.
  Future<String> deletePost(int id) async {
    final sql = '''
with d as (
  delete from posts where id = ${Sql.numLit(id)} returning slug
), pv as (
  delete from post_views where slug in (select slug from d)
)
select slug from d''';
    final rows = await _api.query(sql, projectRef: projectRef);
    if (rows.isEmpty) throw StateError('Postagem $id não encontrada.');
    return (rows.first as Map)['slug'].toString();
  }

  // -------------------------------------------------------------------------
  // Catálogo
  // -------------------------------------------------------------------------

  Future<List<CatalogGame>> catalog() async {
    final sql =
        'select * from catalog_games order by sort_order asc, id asc';
    final rows = await _api.query(sql, projectRef: projectRef);
    final games = rows
        .map((r) => CatalogGame.fromRow(Map<String, dynamic>.from(r as Map)))
        .toList();
    await _cache.put(_ck(CacheStore.catalogKey), rows);
    return games;
  }

  List<CatalogGame>? catalogFromCache() {
    final entry = _cache.get(_ck(CacheStore.catalogKey));
    if (entry == null) return null;
    return entry.rows
        .map((r) => CatalogGame.fromRow(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<int> createGame(CatalogGame g) async {
    final sql = '''
insert into catalog_games
 (title, video_title, video_id, views, method_key, method_label,
  chip_ref, platform_original, description, tags, sort_order)
values
 (${Sql.lit(g.title)}, ${Sql.litNull(g.videoTitle)}, ${Sql.lit(g.videoId)},
  ${Sql.numLit(g.views)}, ${Sql.lit(g.methodKey)}, ${Sql.litNull(g.methodLabel)},
  ${Sql.litNull(g.chipRef)}, ${Sql.litNull(g.platformOriginal)},
  ${Sql.litNull(g.description)}, ${Sql.textArray(g.tags)},
  (select coalesce(max(sort_order), 0) + 1 from catalog_games))
returning id''';
    final row = await _api.queryOne(sql, projectRef: projectRef);
    if (row == null) throw StateError('Inserção não retornou o jogo.');
    return int.tryParse(row['id'].toString()) ?? 0;
  }

  Future<void> updateGame(CatalogGame g) async {
    final sql = '''
update catalog_games set
 title = ${Sql.lit(g.title)},
 video_title = ${Sql.litNull(g.videoTitle)},
 video_id = ${Sql.lit(g.videoId)},
 views = ${Sql.numLit(g.views)},
 method_key = ${Sql.lit(g.methodKey)},
 method_label = ${Sql.litNull(g.methodLabel)},
 chip_ref = ${Sql.litNull(g.chipRef)},
 platform_original = ${Sql.litNull(g.platformOriginal)},
 description = ${Sql.litNull(g.description)},
 tags = ${Sql.textArray(g.tags)},
 updated_at = now()
where id = ${Sql.numLit(g.id)}''';
    await _api.query(sql, projectRef: projectRef);
  }

  Future<void> deleteGame(int id) async {
    await _api.query(
      'delete from catalog_games where id = ${Sql.numLit(id)}',
      projectRef: projectRef,
    );
  }

  /// Reordena o catálogo inteiro na nova ordem (um statement).
  Future<void> reorderGames(List<int> orderedIds) async {
    if (orderedIds.isEmpty) return;
    final values = <String>[];
    for (var i = 0; i < orderedIds.length; i++) {
      values.add('(${Sql.numLit(orderedIds[i])}, $i::bigint)');
    }
    final sql = '''
update catalog_games g
set sort_order = t.pos, updated_at = now()
from (values ${values.join(', ')}) as t(id, pos)
where g.id = t.id''';
    await _api.query(sql, projectRef: projectRef);
  }
}
