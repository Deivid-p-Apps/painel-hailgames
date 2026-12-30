/// Modelos do painel mapeados do schema REAL do Supabase (inspecionado via
/// Management API — nada presumido).
///
/// Nota: pg-meta serializa `bigint` como string no JSON; os parsers usam
/// helpers que aceitam número ou string.
library;

import '../core/utils/blocks.dart';
import '../core/utils/formatters.dart';

num _num(Object? v) {
  if (v == null) return 0;
  if (v is num) return v;
  return num.tryParse(v.toString()) ?? 0;
}

int _int(Object? v) => _num(v).round();

String _str(Object? v) => v?.toString() ?? '';

List<String> _strList(Object? v) =>
    v is List ? v.map((e) => e.toString()).toList() : const [];

// ---------------------------------------------------------------------------

/// Linha de post para lista/dashboard.
class PostSummary {
  PostSummary({
    required this.id,
    required this.slug,
    required this.title,
    required this.status,
    required this.categories,
    this.videoId,
    this.coverPath,
    this.postDate,
    this.publishedAt,
    required this.views,
  });

  final int id;
  final String slug;
  final String title;
  final String status;
  final List<String> categories;
  final String? videoId;
  final String? coverPath;
  final String? postDate;
  final DateTime? publishedAt;
  final int views;

  bool get published => status == 'published';

  factory PostSummary.fromRow(Map<String, dynamic> m) => PostSummary(
        id: _int(m['id']),
        slug: _str(m['slug']),
        title: _str(m['title']),
        status: _str(m['status']),
        categories: _strList(m['categories']),
        videoId: m['video_id']?.toString(),
        coverPath: m['cover_path']?.toString(),
        postDate: m['post_date']?.toString(),
        publishedAt: parseTz(m['published_at']?.toString()),
        views: _int(m['views'] ?? m['coalesce'] ?? 0),
      );
}

/// Post completo (edição).
class Post {
  Post({
    required this.id,
    required this.sourceId,
    required this.slug,
    required this.title,
    required this.status,
    this.summary = '',
    this.lead = '',
    this.categories = const [],
    this.tags = const [],
    this.featured = false,
    this.videoId,
    this.coverPath,
    this.postDate,
    this.download,
    this.body = const [],
    this.faq = const [],
    this.readingTime,
    this.publishedAt,
    this.sortOrder = 0,
  });

  final int id;
  String sourceId;
  String slug;
  String title;
  String status;
  String summary;
  String lead;
  List<String> categories;
  List<String> tags;
  bool featured;
  String? videoId;
  String? coverPath;
  String? postDate;
  DownloadInfo? download;
  List<BodyBlock> body;
  List<FaqItem> faq;
  int? readingTime;
  DateTime? publishedAt;
  int sortOrder;

  bool get published => status == 'published';

  factory Post.fromRow(Map<String, dynamic> m) => Post(
        id: _int(m['id']),
        sourceId: _str(m['source_id']),
        slug: _str(m['slug']),
        title: _str(m['title']),
        status: _str(m['status']),
        summary: _str(m['summary']),
        lead: _str(m['lead']),
        categories: _strList(m['categories']),
        tags: _strList(m['tags']),
        featured: m['featured'] == true,
        videoId: m['video_id']?.toString(),
        coverPath: m['cover_path']?.toString(),
        postDate: m['post_date']?.toString(),
        download: parseDownload(m['download']),
        body: parseBlocks(m['body']),
        faq: parseFaq(m['faq']),
        readingTime: m['reading_time'] == null ? null : _int(m['reading_time']),
        publishedAt: parseTz(m['published_at']?.toString()),
        sortOrder: _int(m['sort_order']),
      );
}

// ---------------------------------------------------------------------------

class CatalogGame {
  CatalogGame({
    required this.id,
    required this.title,
    this.videoTitle = '',
    required this.videoId,
    this.views = 0,
    this.methodKey = 'nao-informado',
    this.methodLabel = '',
    this.chipRef = '',
    this.platformOriginal = '',
    this.description = '',
    this.tags = const [],
    this.sortOrder = 0,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  String title;
  String videoTitle;
  String videoId;
  int views;
  String methodKey;
  String methodLabel;
  String chipRef;
  String platformOriginal;
  String description;
  List<String> tags;
  int sortOrder;
  DateTime? createdAt;
  DateTime? updatedAt;

  factory CatalogGame.fromRow(Map<String, dynamic> m) => CatalogGame(
        id: _int(m['id']),
        title: _str(m['title']),
        videoTitle: _str(m['video_title']),
        videoId: _str(m['video_id']),
        views: _int(m['views']),
        methodKey: _str(m['method_key']),
        methodLabel: _str(m['method_label']),
        chipRef: _str(m['chip_ref']),
        platformOriginal: _str(m['platform_original']),
        description: _str(m['description']),
        tags: _strList(m['tags']),
        sortOrder: _int(m['sort_order']),
        createdAt: parseTz(m['created_at']?.toString()),
        updatedAt: parseTz(m['updated_at']?.toString()),
      );
}

// ---------------------------------------------------------------------------

class TopPost {
  TopPost({required this.slug, required this.title, required this.views});
  final String slug;
  final String title;
  final int views;

  factory TopPost.fromRow(Map<String, dynamic> m) => TopPost(
        slug: _str(m['slug']),
        title: _str(m['title']),
        views: _int(m['views']),
      );
}

class NamedCount {
  NamedCount({required this.name, required this.count});
  final String name;
  final int count;

  factory NamedCount.fromRow(Map<String, dynamic> m) => NamedCount(
        name: _str(m['name']),
        count: _int(m['n'] ?? m['count']),
      );
}

/// Números do painel — todos vindos do banco, nenhum inventado.
class DashboardStats {
  DashboardStats({
    required this.published,
    required this.drafts,
    required this.siteViews,
    required this.games,
    required this.channelViews,
    required this.topPosts,
    required this.byCategory,
    required this.byMethod,
  });

  final int published;
  final int drafts;
  final int siteViews;
  final int games;
  final int channelViews;
  final List<TopPost> topPosts;
  final List<NamedCount> byCategory;
  final List<NamedCount> byMethod;

  factory DashboardStats.fromRow(Map<String, dynamic> m) {
    List<TopPost> parseTop(Object? v) => v is List
        ? v
            .whereType<Map>()
            .map((e) => TopPost.fromRow(Map<String, dynamic>.from(e)))
            .toList()
        : const [];
    List<NamedCount> parseNamed(Object? v) => v is List
        ? v
            .whereType<Map>()
            .map((e) => NamedCount.fromRow(Map<String, dynamic>.from(e)))
            .toList()
        : const [];
    return DashboardStats(
      published: _int(m['published']),
      drafts: _int(m['drafts']),
      siteViews: _int(m['site_views']),
      games: _int(m['games']),
      channelViews: _int(m['channel_views']),
      topPosts: parseTop(m['top_posts']),
      byCategory: parseNamed(m['by_category']),
      byMethod: parseNamed(m['by_method']),
    );
  }
}
