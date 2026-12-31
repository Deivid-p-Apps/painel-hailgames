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
import 'package:painel_hailgames/ui/posts/posts_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Linha REAL capturada da Management API (post id=1) — embutida para o CI
/// não depender de arquivo externo.
const String realPostRowJson = r'''
{
  "id": 1,
  "source_id": "seed-ultimate-spider-man-android",
  "slug": "ultimate-spider-man-android",
  "title": "Ultimate Spider-Man no Android: o clássico de mundo aberto no celular",
  "summary": "Ultimate Spider-Man rodando no Android: o clássico de 2005 em mundo aberto, com Homem-Aranha e Venom, em gameplay no celular. Veja o teste do canal!",
  "lead": "O clássico Ultimate Spider-Man, de 2005, rodando direto no celular: mundo aberto, balanço de teia pela cidade e missões com o Homem-Aranha e com o Venom. Veja o gameplay no vídeo do canal e confira os detalhes no blog.",
  "post_date": "2026-12-27",
  "categories": [
    "classicos"
  ],
  "tags": [
    "Ultimate Spider-Man",
    "Homem-Aranha",
    "clássico",
    "Android"
  ],
  "featured": true,
  "seed": true,
  "status": "published",
  "video_id": "LGqLyEXz7GA",
  "cover_path": null,
  "download": null,
  "body": [
    {
      "t": "h2",
      "text": "O que é / como roda"
    },
    {
      "t": "p",
      "text": "Lançado em 2005 para os consoles da geração do PlayStation 2 e inspirado na linha Ultimate dos quadrinhos, o jogo mistura exploração urbana, missões do herói e do vilão e confrontos com personagens clássicos do universo do Aranha. É aquele mundo aberto que muita gente jogou na infância, agora em tela de celular."
    },
    {
      "t": "p",
      "text": "O vídeo mostra o gameplay no Android, mas não detalha método nem aparelho — então encare como uma prévia do jogo rodando, não como garantia de desempenho no seu celular."
    },
    {
      "t": "h2",
      "text": "Antes de baixar"
    },
    {
      "t": "ul",
      "items": [
        "Mundo aberto pesa mais nas cenas com a cidade toda na tela: compare sempre a mesma cena ao testar.",
        "Um gamepad Bluetooth ajuda muito em jogo de ação 3D dessa geração: ataque, esquiva e teia ficam em botões físicos.",
        "Jogue 10 a 15 minutos e observe a temperatura: celular quente reduz o desempenho e parece travamento.",
        "Use sua cópia do jogo obtida por meios oficiais; este site não distribui jogos nem APKs."
      ]
    },
    {
      "t": "h2",
      "text": "Links oficiais"
    },
    {
      "t": "links",
      "items": [
        {
          "url": "https://www.youtube.com/watch?v=LGqLyEXz7GA",
          "desc": "o gameplay do clássico no celular.",
          "label": "Vídeo no YouTube"
        },
        {
          "url": "https://hail-games.blogspot.com/2026/10/ultimate-spider-man-no-android.html",
          "desc": "página indicada na descrição do vídeo.",
          "label": "Detalhes no blog do canal"
        },
        {
          "url": "https://t.me/hailGamesCanal",
          "desc": "discussão e pedidos da comunidade.",
          "label": "Telegram do Hail Games"
        },
        {
          "url": "https://whatsapp.com/channel/0029Vb91CM20wajtfHygh30q",
          "desc": "novidades de ports e projetos em desenvolvimento.",
          "label": "WhatsApp — Android Ports BR"
        }
      ]
    }
  ],
  "faq": [
    {
      "a": "Este site não distribui jogos, ROMs ou APKs. A descrição do vídeo indica o blog do canal para os detalhes e pede cópia obtida por meios oficiais.",
      "q": "Onde baixo o jogo?"
    },
    {
      "a": "Sem aparelho de referência no vídeo, não dá para garantir. Comece com resolução mais baixa e teste as cenas abertas da cidade, que são as mais pesadas.",
      "q": "Meu celular fraco roda?"
    }
  ],
  "reading_time": 2,
  "published_at": "2026-12-27 00:00:00+00",
  "source_created_at": "2026-12-27 00:00:00+00",
  "source_updated_at": "2026-12-27 17:00:00+00",
  "sort_order": 1,
  "created_at": "2026-12-27 18:21:52.516856+00",
  "updated_at": "2026-12-30 14:41:04.271346+00"
}
''';

Map<String, dynamic> realRow() =>
    jsonDecode(realPostRowJson) as Map<String, dynamic>;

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
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final client = MockClient((req) async {
      final sql = (jsonDecode(req.body) as Map<String, dynamic>)['query']!;
      if (sql.contains('select p.id, p.slug, p.title')) {
        return http.Response.bytes(
            utf8.encode(jsonEncode([realListRow()])), 200);
      }
      if (sql.startsWith('select * from posts')) {
        return http.Response.bytes(utf8.encode(jsonEncode([realRow()])), 200);
      }
      if (sql.startsWith('select exists')) {
        return http.Response.bytes(
            utf8.encode(jsonEncode([{'taken': false}])), 200);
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

    await tester.tap(find.textContaining('Ultimate Spider-Man').first);
    await tester.pumpAndSettle();

    final textos = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .whereType<String>()
        .toList();
    debugPrint('POS-TAP: ${textos.take(14).join(' | ')}');
    expect(find.text('Editar postagem'), findsOneWidget);
    expect(find.text('BÁSICO'), findsOneWidget);
    expect(find.textContaining('CATEGORIA E DESTAQUE'), findsOneWidget);
  });
}
