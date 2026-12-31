# Roteiro de teste no aparelho (5 minutos)

Objetivo: validar o fluxo real que o CI não consegue testar (login, toque,
publicação). Antes de começar, baixe o APK mais recente em
https://github.com/Deivid-p-Apps/painel-hailgames/releases/tag/apk-latest
e instale (autorize "instalar app desconhecido" se pedido).

## 1. Conectar (1 min)

1. Abra **Painel Hail Games** → onboarding → **Usar um token de acesso**.
2. Cole um personal access token do Supabase
   (supabase.com → Account → Access Tokens → Generate new token).
3. Toque **Validar e conectar**. ✅ Deve abrir o Painel com o selo
   **hailgames** e os números do blog (não precisa digitar senha nunca).

*Alternativa (uma vez só): cadastre um OAuth app na sua organização
(Settings → OAuth Apps → Publish) com redirect URI
`painelhailgames://auth-callback`, cole client_id/secret em Configurações →
"Editar client_id/secret" e use o botão **Conectar Supabase** (login pelo
navegador).*

## 2. Estatísticas (30s)

- No **Painel**, confira: leituras no site (👁 indicativo — 1 por sessão),
  postagens publicadas/rascunhos, views do canal e catálogo.
- **Puxe para baixo** para atualizar.

## 3. Rascunho e publicação (2 min)

1. Aba **Postagens** → **+** → preencha título (o slug se cria sozinho),
   categoria(s), um parágrafo no padrão enxuto, vídeo do YouTube (opcional).
2. Toque **Salvar rascunho** → volte e veja o rascunho na lista (dot amarelo).
3. Abra o rascunho → **Publicar agora** → anote o link
   `https://hailgames.pages.dev/posts/<slug>.html`.
4. No navegador do celular, abra
   `https://hailgames.pages.dev/post.html?slug=<slug>` — o leitor dinâmico
   mostra o conteúdo do Supabase em tempo real. ✅

*Honesto: a página estática com OG próprio só nasce no próximo deploy do
repositório do site (o app avisa isso ao publicar).*

## 4. Catálogo (1 min)

- Aba **Catálogo** → arraste um jogo para reordenar → confira no site
  (a ordem é o `sort_order` que o site lê).
- Toque num jogo → edite o método → salvar.

## 5. Despublicar e desconectar (30s)

- **Postagens** → menu (⋮) de um post → **Despublicar** → o site para de
  mostrá-lo no leitor dinâmico (a página estática continua até o próximo
  deploy — o app avisa).
- **Config** → **Desconectar** → o token sai do aparelho.

## O que fazer se algo falhar

- Erro de rede → confira a internet; o painel mostra a última leitura salva.
- Token expirado → gere outro e conecte de novo (Config → Desconectar antes).
- Qualquer travada → anote o que fez e reporte; nada de senha/token é pedido
  ou exibido no app.
