import 'package:flutter_test/flutter_test.dart';
import 'package:painel_hailgames/core/utils/formatters.dart';
import 'package:painel_hailgames/core/utils/slugify.dart';
import 'package:painel_hailgames/core/utils/sql.dart';
import 'package:painel_hailgames/core/utils/validators.dart';
import 'package:painel_hailgames/core/utils/youtube.dart';

void main() {
  group('slugify', () {
    test('gera slug do título pt-BR', () {
      expect(
        slugify('Ultimate Spider-Man no Android: o clássico no celular!'),
        'ultimate-spider-man-no-android-o-classico-no-celular',
      );
    });
    test('acentos e ç', () {
      expect(slugify('Açãoção ção ãéí'), 'acaocao-cao-aei');
    });
    test('colapsa separadores', () {
      expect(slugify('  GTA  V  --- port  '), 'gta-v-port');
    });
    test('valida regra do site', () {
      expect(isValidSlug('port-nativo'), isTrue);
      expect(isValidSlug('Port-Nativo'), isFalse);
      expect(isValidSlug('-x'), isFalse);
      expect(isValidSlug('x-'), isFalse);
      expect(isValidSlug('a--b'), isFalse);
      expect(isValidSlug('ab12'), isTrue);
    });
  });

  group('youtube', () {
    test('id puro', () {
      expect(extractYouTubeId('LGqLyEXz7GA'), 'LGqLyEXz7GA');
    });
    test('watch?v=', () {
      expect(extractYouTubeId('https://www.youtube.com/watch?v=LGqLyEXz7GA'),
          'LGqLyEXz7GA');
    });
    test('youtu.be', () {
      expect(extractYouTubeId('https://youtu.be/zvUGD0IX828'), 'zvUGD0IX828');
    });
    test('shorts', () {
      expect(
          extractYouTubeId('https://youtube.com/shorts/aBcD-123456'),
          'aBcD-123456');
    });
    test('inválido', () {
      expect(extractYouTubeId('https://vimeo.com/123'), isNull);
      expect(extractYouTubeId(''), isNull);
      expect(extractYouTubeId('abc'), isNull); // curto demais
    });
    test('looksLikeYouTubeId', () {
      expect(looksLikeYouTubeId('wx39XY31VYA'), isTrue);
      expect(looksLikeYouTubeId('tem espaço'), isFalse);
    });
  });

  group('validators', () {
    test('https obrigatório', () {
      expect(isHttpsUrl('https://github.com/x/releases'), isTrue);
      expect(isHttpsUrl('http://github.com/x'), isFalse);
      expect(isHttpsUrl('github.com/x'), isFalse);
      expect(isHttpsUrl('https://user@host.com/x'), isFalse);
    });
    test('aviso de faixa de palavras', () {
      expect(wordRangeWarning(150), contains('curto'));
      expect(wordRangeWarning(500), contains('longo'));
      expect(wordRangeWarning(300), isNull);
    });
    test('link cru de download no corpo', () {
      expect(
        hasRawDownloadLink(
            'Baixe aqui: https://mediafire.com/arquivo.apk direto no texto.'),
        isTrue,
      );
      expect(
        hasRawDownloadLink(
            'Veja o gameplay https://youtube.com/watch?v=LGqLyEXz7GA e o Telegram https://t.me/hailGamesCanal.'),
        isFalse,
      );
    });
    test('valida download', () {
      expect(
        validateDownload(
            url: 'https://github.com/x/releases',
            label: 'Baixar',
            sourceUrl: ''),
        isNull,
      );
      expect(
        validateDownload(url: 'http://x.com', label: 'B', sourceUrl: ''),
        contains('HTTPS'),
      );
      expect(
        validateDownload(url: '', label: 'B', sourceUrl: ''),
        contains('URL'),
      );
    });
  });

  group('sql', () {
    test('escapa apóstrofo', () {
      expect(Sql.lit("d'água"), "'d''água'");
    });
    test('nullable', () {
      expect(Sql.litNull(''), 'null');
      expect(Sql.litNull('x'), "'x'");
    });
    test('array vazio e tipado', () {
      expect(Sql.textArray([]), "'{}'::text[]");
      expect(Sql.textArray(['a', "b'c"]), "ARRAY['a', 'b''c']::text[]");
    });
    test('jsonb', () {
      expect(Sql.jsonb({'a': 1}), "'{\"a\":1}'::jsonb");
      expect(Sql.jsonb(null), 'null');
    });
    test('erro slug duplicado vira mensagem amigável', () {
      final e = SqlException.fromRaw(
          'ERROR: duplicate key value violates unique constraint "posts_slug_key"');
      expect(e.message, contains('slug'));
    });
  });

  group('formatters', () {
    test('formatNumber pt-BR', () {
      expect(formatNumber(4877), '4.877');
      expect(formatNumber(1200500), '1.200.500');
      expect(formatNumber(5), '5');
    });
    test('formatCompact', () {
      expect(formatCompact(4877), '4,9 mil');
      expect(formatCompact(1500000), '1,5 mi');
      expect(formatCompact(180), '180');
    });
    test('parseTz aceita offset +00', () {
      final d = parseTz('2026-12-27 18:21:52.516856+00');
      expect(d, isNotNull);
      expect(d!.year, 2026);
    });
    test('formatDateBr', () {
      expect(formatDateBr('2026-12-27'), '27/12/2026');
      expect(formatDateBr(null), '—');
    });
    test('wordCount', () {
      expect(wordCount('um dois  três\nquatro'), 4);
      expect(wordCount('   '), 0);
    });
  });
}
