# Painel Hail Games

App Android (Flutter) de administração do blog **Hail Games**
(https://hailgames.pages.dev/) — publicação, edição, estatísticas e catálogo,
direto do celular, conectado ao Supabase que alimenta o site.

> Projeto em construção (Marco 1/6). Este README evolui junto com o código.
> Nenhum segredo é embutido no app: tokens ficam no armazenamento seguro do
> Android e nunca vão para o repositório.

## Status

| Marco | Escopo | Estado |
|---|---|---|
| 1 | Estrutura, tema Hail Games, utilitários, CI do APK | ✅ |
| 2 | Acesso (OAuth navegador + token de acesso) e navegação | 🚧 |
| 3 | Dashboard de estatísticas | ⏳ |
| 4 | Postagens (lista + editor completo) | ⏳ |
| 5 | Catálogo de jogos + Configurações + cache offline | ⏳ |
| 6 | Testes, SQL de migração, Gauntlet Loop | ⏳ |

## Baixar o APK

A cada push na `main` o GitHub Actions compila o APK release
(arm64-v8a + armeabi-v7a) e publica:

- **Release rolling (sempre o mais recente):** https://github.com/Deivid-p-Apps/painel-hailgames/releases/tag/apk-latest
- **Artefatos de cada run:** seção *Artifacts* da run no Actions.

⚠️ Enquanto o dono não cadastrar um keystore próprio nos secrets do
repositório, o APK é assinado com chave de **debug** (instalável, serve
para teste). Como gerar e cadastrar o keystore:

```bash
# gerar localmente (não commite o arquivo!)
keytool -genkey -v -keystore painel-hailgames.keystore \
  -alias painel-hailgames -keyalg RSA -keysize 2048 -validity 10000

# encode e cadastre NOS SECRETS DO GITHUB (Settings → Secrets and variables → Actions):
base64 -w0 painel-hailgames.keystore   # -> KEYSTORE_BASE64
# KEYSTORE_PASSWORD, KEY_ALIAS, KEY_PASSWORD
```

## Compilar localmente

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64,android-arm
# APK em build/app/outputs/flutter-apk/app-release.apk
```

## Stack

- 100% Flutter/Dart, Material 3 com tema próprio (preto `#0A0A0A` + amarelo
  neon `#FFE500`), sem WebView e sem bibliotecas de gráfico pesadas
  (gráficos feitos à mão com CustomPaint).
- Integração: **Supabase Management API** com o token do dono (armazenado
  em `flutter_secure_storage`/Keystore). Escrita no banco só via SQL
  revisado com escapers — nunca SQL montado com string crua.

## Licença e afiliação

Painel Hail Games é um app do dono do blog e **não** tem afiliação com,
apoio ou patrocínio da Supabase Inc. Hail Games é o canal/blog do Deivid.
