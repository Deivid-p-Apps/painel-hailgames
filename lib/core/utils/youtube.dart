/// Utilidades de YouTube — extração/validação de vídeo.
/// Regra do site: id valida com `^[A-Za-z0-9_-]{6,20}$`.
library;

final RegExp _videoIdRe = RegExp(r'^[A-Za-z0-9_-]{6,20}$');

/// Extrai o id de vídeo de link (watch, youtu.be, shorts, embed, live)
/// ou aceita o id puro. Retorna null se não reconhecer.
String? extractYouTubeId(String input) {
  final s = input.trim();
  if (s.isEmpty) return null;
  if (_videoIdRe.hasMatch(s)) return s;

  final uri = Uri.tryParse(s);
  if (uri == null || uri.host.isEmpty) return null;

  if (uri.host.contains('youtu.be')) {
    final id = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : '';
    return _videoIdRe.hasMatch(id) ? id : null;
  }
  if (!uri.host.contains('youtube.com')) return null;

  final v = uri.queryParameters['v'];
  if (v != null && _videoIdRe.hasMatch(v)) return v;

  final segs = uri.pathSegments;
  // /shorts/<id>, /embed/<id>, /live/<id>
  if (segs.length >= 2 &&
      const {'shorts', 'embed', 'live'}.contains(segs.first)) {
    final id = segs[1];
    return _videoIdRe.hasMatch(id) ? id : null;
  }
  return null;
}

/// Thumbnail do vídeo em alta (mesma fonte de OG usada pelo site).
String youTubeThumb(String videoId) =>
    'https://i.ytimg.com/vi/$videoId/maxresdefault.jpg';

bool looksLikeYouTubeId(String s) => _videoIdRe.hasMatch(s);
