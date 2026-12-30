/// Validações do painel — regras do canal Hail Games.
library;

/// URL obrigatoriamente HTTPS e sem userinfo (mesma regra `httpsUrl`
/// do site para download e links).
bool isHttpsUrl(String s) {
  final v = s.trim();
  if (v.isEmpty) return false;
  final uri = Uri.tryParse(v);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;
  if (uri.userInfo.isNotEmpty) return false;
  return true;
}

/// Texto de conteúdo dentro do padrão enxuto do canal (200–450 palavras).
const int kMinWords = 200;
const int kMaxWords = 450;

/// Retorna mensagem de aviso se fugir do padrão enxuto (não bloqueia).
String? wordRangeWarning(int words) {
  if (words < kMinWords) return 'Conteúdo curto: padrão do canal é $kMinWords–$kMaxWords palavras.';
  if (words > kMaxWords) return 'Conteúdo longo: padrão do canal é $kMinWords–$kMaxWords palavras.';
  return null;
}

/// Resumo deve ser curto para a home do site.
String? summaryWarning(String summary) {
  final words = summary.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  if (words > 40) return 'Resumo muito longo — o site usa resumos de ~1–2 frases.';
  return null;
}

/// Detecta link cru de download no corpo de texto (regra do canal: download
/// só pelo botão oficial, nunca link cru dentro do conteúdo).
bool hasRawDownloadLink(String text) {
  final urls = RegExp(r'https?://\S+', caseSensitive: false).allMatches(text);
  return urls.any((m) {
    final u = m.group(0)!;
    // Ignora links comuns de contexto (YouTube, Telegram, site, imagens).
    if (u.contains('youtube.com') ||
        u.contains('youtu.be') ||
        u.contains('t.me') ||
        u.contains('hailgames.pages.dev') ||
        u.contains('i.ytimg.com')) {
      return false;
    }
    final lower = u.toLowerCase();
    return lower.contains('mediafire') ||
        lower.contains('drive.google') ||
        lower.contains('mega.nz') ||
        lower.contains('.apk') ||
        lower.contains('.zip') ||
        lower.contains('.iso') ||
        lower.contains('.rom');
  });
}

/// Valida o objeto download do post (todos opcionais, mas se tem qualquer
/// campo preenchido, url https é obrigatória).
String? validateDownload({
  required String url,
  required String label,
  required String sourceUrl,
}) {
  final hasAny = url.isNotEmpty || label.isNotEmpty || sourceUrl.isNotEmpty;
  if (!hasAny) return null;
  if (url.isEmpty) return 'Preencha a URL de download.';
  if (!isHttpsUrl(url)) return 'A URL de download precisa ser HTTPS (regra do canal).';
  if (sourceUrl.isNotEmpty && !isHttpsUrl(sourceUrl)) {
    return 'A URL da fonte precisa ser HTTPS.';
  }
  return null;
}
