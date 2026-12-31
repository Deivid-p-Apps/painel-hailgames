/// Constantes de integração do Painel Hail Games.
///
/// NENHUM segredo é embutido no app/repositório: a chave publishable do
/// projeto e o token de acesso entram em tempo de execução, digitados pelo
/// dono ou obtidos via OAuth, e ficam apenas no armazenamento seguro.
library;

/// Base da Supabase Management API.
///
/// No Android aponta sempre para a URL oficial. O override por dart-define
/// existe só para builds de PREVIEW web (o navegador não tem acesso direto à
/// Management API por CORS e usa um proxy local que repassa ao Supabase real
/// — nada de dados simulados).
const String kSupabaseApiBase = String.fromEnvironment(
  'HG_API_BASE',
  defaultValue: 'https://api.supabase.com/v1',
);

/// Ref do projeto Supabase do blog (hailgames).
const String kProjectRef = 'osmyxjvtiaccsgnyxtrc';

/// Nome amigável do projeto padrão.
const String kProjectName = 'hailgames';

/// Base pública do site do blog.
const String kSiteBase = 'https://hailgames.pages.dev';

/// Deep link de retorno do OAuth (AndroidManifest.xml registra este scheme).
const String kDeepLinkScheme = 'painelhailgames';
const String kDeepLinkHost = 'auth-callback';
const String kRedirectUri = 'painelhailgames://auth-callback';

/// URL pública do post no site (página estática pré-gerada).
String postPublicUrl(String slug) => '$kSiteBase/posts/$slug.html';

/// URL do leitor dinâmico (funciona para posts que ainda não têm página
/// estática gerada no último deploy do site).
String postDynamicUrl(String slug) => '$kSiteBase/post.html?slug=$slug';

/// Mapa de categorias do blog — espelha `CATEGORIES` em js/helpers.js do site.
const Map<String, String> kPostCategories = {
  'port-nativo': 'Port Nativo',
  'machlator': 'Machlator LD',
  'machlator-app': 'Machlator',
  'lemon-native': 'Lemon Native',
  'bachata': 'Bachata S4',
  'hakux': 'hakuX',
  '3decker-nx': '3decker-NX',
  'classicos': 'Clássicos testados',
  'guias': 'Guias',
  'noticias': 'Notícias',
};

/// Sugerido como nota padrão do box de download (regra do canal).
const String kDownloadNoteSugerida =
    'Download direto das releases oficiais do projeto. O app não inclui o '
    'jogo: use a sua própria cópia, obtida por meios oficiais — este site '
    'não hospeda jogo, ROM nem APK modificado.';
