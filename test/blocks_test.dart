import 'package:flutter_test/flutter_test.dart';
import 'package:painel_hailgames/core/utils/blocks.dart';

void main() {
  group('blocks', () {
    test('parse dos blocos reais do schema', () {
      final json = [
        {'t': 'h2', 'text': 'O que é / como roda'},
        {'t': 'p', 'text': 'Lançado em 2005 para os consoles.'},
        {
          't': 'ul',
          'items': ['item 1', 'item 2'],
        },
        {
          't': 'links',
          'items': [
            {
              'url': 'https://www.youtube.com/watch?v=LGqLyEXz7GA',
              'desc': 'o gameplay do clássico no celular.',
              'label': 'Vídeo no YouTube',
            },
          ],
        },
        {
          't': 'table',
          'head': ['Chip', 'Roda?'],
          'rows': [['888+', 'sim']],
        },
      ];
      final blocks = parseBlocks(json);
      expect(blocks.length, 5);
      expect(blocks[0], isA<H2Block>());
      expect((blocks[0] as H2Block).text, 'O que é / como roda');
      expect(blocks[2], isA<ListItemBlock>());
      expect((blocks[2] as ListItemBlock).ordered, isFalse);
      expect(blocks[3], isA<LinksBlock>());
      expect((blocks[3] as LinksBlock).items.first.label, 'Vídeo no YouTube');
      // Bloco avançado (table) é preservado como cru:
      expect(blocks[4], isA<RawBlock>());
    });

    test('roundtrip não perde dados (inclusive blocos cruos)', () {
      final json = [
        {'t': 'p', 'text': 'Olá \'mundo\''},
        {
          't': 'proscons',
          'pros': ['rápido'],
          'cons': ['quente'],
        },
      ];
      final blocks = parseBlocks(json);
      final out = blocksToJson(blocks);
      expect(out[0], equals(json[0]));
      expect(out[1], equals(json[1]));
    });

    test('ol roundtrip', () {
      final b = ListItemBlock(['um', 'dois'], ordered: true);
      expect(b.toJson(), {'t': 'ol', 'items': ['um', 'dois']});
    });

    test('faq parse', () {
      final faq = parseFaq([
        {'q': 'Onde baixo o jogo?', 'a': 'Este site não distribui jogos.'},
      ]);
      expect(faq.single.q, 'Onde baixo o jogo?');
      expect(faq.single.toJson(), {
        'q': 'Onde baixo o jogo?',
        'a': 'Este site não distribui jogos.',
      });
    });

    test('download parse', () {
      final d = parseDownload({
        'url': 'https://github.com/x/releases',
        'note': 'não inclui o jogo',
        'label': 'Baixar o port',
        'version': '0.1.3',
        'sourceUrl': 'https://github.com/x',
        'sourceLabel': 'Repositório',
      })!;
      expect(d.url, 'https://github.com/x/releases');
      expect(d.isEmpty, isFalse);
      expect(parseDownload(null), isNull);
      expect(parseDownload(const {}), isNull);
    });

    test('plain text para contagem de palavras', () {
      final blocks = parseBlocks([
        {'t': 'p', 'text': 'um dois três'},
        {'t': 'ul', 'items': ['quatro', 'cinco']},
        {'t': 'links', 'items': [{'label': 'seis', 'url': 'https://x.y', 'desc': 'sete'}]},
      ]);
      final t = blocksPlainText(blocks);
      final words = t.trim().split(RegExp(r'\s+')).length;
      expect(words, 7);
    });
  });
}
