# Painel Hail Games

App Android (Flutter) de administração do blog **Hail Games**
(https://hailgames.pages.dev/) — estatísticas, publicação/edição de postagens,
catálogo de jogos e configurações, direto do celular, conectado ao Supabase
que alimenta o site.

> App do dono. Nenhum segredo é embutido no app/repositório: o token fica no
> armazenamento seguro do Android (Keystore) e nunca vai para logs, analytics
> ou para o GitHub. Sem `service_role`, sem enfraquecer o RLS do site.

## Baixar o APK

A cada push na `main` o GitHub Actions roda `flutter analyze` + `flutter test`,
compila o APK release (arm64-v8a + armeabi-v7a) e publica:

- **Release rolling (APK mais recente):** https://github.com/Deivid-p-Apps/painel-hailgames/releases/tag/apk-latest
- **Artefato de cada run:** seção *Artifacts* no Actions.

⚠️ Assinatura: enquanto o dono não cadastrar um keystore próprio nos secrets
(`KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`), o APK
é assinado com chave de **debug** (instalável, serve para teste). Como gerar:

```bash
keytool -genkey -v -keystore painel-hailgames.keystore \
  -alias painel-hailgames -keyalg RSA -keysize 2048 -validity 10000
base64 -w0 painel-hailgames.keystore   # cole nos secrets como KEYSTORE_BASE64
```
(Nunca commite o keystore nem as senhas.)

## Como entrar (sem digitar senha no app)

**Opção A — Token de acesso (funciona hoje):**
1. supabase.com → Account → **Access Tokens** → Generate new token.
2. No app: **Usar um token de acesso** → cole → Validar e conectar.
3. O token fica só no armazenamento seguro do aparelho.

**Opção B — Login pelo navegador (OAuth, uma vez só):**
1. No Supabase, abra sua **organização → Settings → OAuth Apps → Publish
   OAuth app**; preencha os dados e use o redirect URI:
   `painelhailgames://auth-callback`.
2. Copie o `client_id` e o `client_secret` gerados.
3. No app: Configurações → **Conexão pelo navegador (OAuth app)** → cole os
   dois campos (ficam só no aparelho, criptografados pelo Keystore).
4. Voltando na tela inicial, **Conectar Supabase** abre o navegador oficial
   do Supabase; o retorno pelo deep link conclui a conexão.
   - Observação honesta: a referência oficial exige `client_secret` — ele é
     informado pelo dono em tempo de execução (nunca compilado). PKCE S256 é
     usado em toda a troca/renovação; token expirado renova sozinho.

## O que o app faz

- **Painel:** leituras do site (👁 indicativo — 1 registro por sessão),
  postagens publicadas/rascunhos, views do canal, catálogo, ranking de posts
  com barras, pizza por categoria — tudo com pull-to-refresh e cache offline
  da última leitura. Nenhum número inventado: todos vêm das tabelas reais
  (`post_views`, `posts`, `catalog_games`).
- **Postagens:** busca e filtros (status/categoria), capa com fallback de
  thumbnail, editor completo no padrão do site: título, slug gerado/editável
  com checagem de unicidade, resumo/lead, categorias do mapa do site, tags,
  vídeo YouTube, capa (URL ou `assets/…`), **download oficial** com nota
  sugerida ("o app não inclui o jogo…"), conteúdo em blocos
  (`h2/h3/p/ul/ol/quote/note/links`) com JSON cru preservado para blocos
  avançados (`table/proscons`), FAQ, contagem de palavras com aviso do padrão
  enxuto (200–450), prévia, publicar/rascunho, despublicar, excluir (com
  limpeza da linha em `post_views`) e link público com copiar/abrir.
- **Catálogo:** lista dos 28+ jogos ordenável por arrastar (`sort_order`),
  CRUD com `video_id` único validado.
- **Config:** projeto conectado, troca de projeto, OAuth app, desconectar
  (apaga token e revoga grant), sobre/versão.

## Como o app conversa com o Supabase (escolha documentada)

- **Leitura/escrita:** tudo via **Management API** com o token do dono —
  `POST /v1/projects/{ref}/database/query`. SQL sempre montado com escapers
  (`lib/core/utils/sql.dart`), nunca com string crua; erros do Postgres são
  traduzidos para mensagens claras.
  - Por quê: não exige senha no app, não enfraquece RLS, não usa
    `service_role` e funciona de ponta a ponta hoje. Risco: o token de
    management é poderoso — por isso só Keystore, sem logs, sem analytics,
    revogável na hora (Account → Access Tokens).
- **Leitura pública do site segue intacta** (anon só lê o que o site mostra).
- **RPC `increment_post_view` nunca é chamada pelo app** — estatística é só
  leitura.

## Migração SQL (opcional, aplicada pelo dono)

Arquivo [`supabase/migrations/0001_owner_write_rls_and_capas.sql`](supabase/migrations/0001_owner_write_rls_and_capas.sql):
policies de **escrita** para a conta autenticada do dono (`posts`,
`catalog_games`, `post_views`) e criação do bucket `capas` (leitura pública,
escrita do dono). **O app atual não depende disso** (usa a Management API);
aplique quando quiser o caminho PostgREST autenticado ou upload de capas.

Passo a passo:
1. Abra https://supabase.com/dashboard → projeto **hailgames** → **SQL Editor**.
2. Cole o conteúdo do arquivo e rode (é idempotente; `begin/commit`).
3. Confira com o SELECT de verificação no fim do arquivo.
4. Para o caminho autenticado, cadastre o e-mail ADM
   (`hailplay7@gmail.com`) em Authentication → Users → Add user.

## Compilar localmente

```bash
flutter pub get
flutter analyze     # exit 0 — CI é fatal a infos
flutter test        # 65 testes
flutter build apk --release --target-platform android-arm64,android-arm
# build/app/outputs/flutter-apk/app-release.apk
```

Preview web (opcional, para screenshots): `flutter build web --release
--dart-define=HG_API_BASE=<proxy>/v1 --dart-define=HG_PREVIEW_WEB=true` — o
navegador não acessa a Management API por CORS; um proxy local repassa ao
Supabase real (scripts/cors_proxy.py). `HG_PREVIEW_WEB` troca o Keystore por
localStorage **só** nesse build de preview; o APK de produção sempre usa
flutter_secure_storage.

## Estrutura

```
lib/core/          tema (preto #0A0A0A + amarelo neon #FFE500), constantes, escapers, validadores
lib/data/          Management API + OAuth PKCE, sessão (Keystore), cache offline, repositório
lib/ui/            onboarding, conexão, shell (4 abas), dashboard, postagens+editor, catálogo, config
test/              65 testes unitários/widget (shapes reais capturados do banco)
.github/workflows  build-apk.yml (analyze + test + APK + release rolling)
```

## Limitações honestas

1. **OAuth ponta a ponta** só fecha no aparelho do dono (deep link + navegador)
   — o caminho por token foi testado de ponta a ponta com dados reais.
2. **Upload de capas** ainda não implementado (não há bucket); capas por URL
   funcionam — o SQL do bucket `capas` está pronto para o próximo passo.
3. **Página estática/OG do site**: nasce só no deploy do repositório do site;
   o app avisa e usa o leitor dinâmico em tempo real.
4. Verde no CI ≠ testado no celular: ver
   [`docs/roteiro-teste-5min.md`](docs/roteiro-teste-5min.md).
5. Bloco avançado (`table`, `proscons`) é preservado como JSON cru (não
   perde, mas não tem editor visual ainda).

## Afiliação

Painel Hail Games é um app do dono e **não** tem afiliação com, apoio ou
patrocínio da Supabase Inc.
