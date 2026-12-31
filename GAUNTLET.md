# GAUNTLET — Criador × Crítico Rigoroso

Registro dos ciclos de auditoria do Painel Hail Games. Cada ciclo: o Criador
implementa uma fatia; um Crítico Rigoroso independente (contexto fresco, sem
acesso às conversas do Criador) audita código, UX, segurança, performance e
atendimento ao escopo, com nota 1–10 (precisão 0–2, qualidade técnica 0–2,
robustez 0–2, eficiência 0–2, requisitos 0–2). Nota < 9,5 → correção e
reauditoria.

---

## Ciclo 1 — Criador: estrutura completa (Marcos 1–6)

**Entregue ao Crítico:** app inteiro (acesso OAuth+token, dashboard, postagens
com editor de blocos, catálogo, configurações), 63 testes, CI do APK,
migração SQL, README.

**Nota: 7,5/10** — Precisão 1,5 · Qualidade técnica 1,5 · Robustez 1,5 ·
Eficiência 1,5 · Requisitos 1,5.

**Falhas apontadas pelo Crítico (com evidência) e correções:**

| # | Sev. | Falha | Correção aplicada |
|---|------|-------|-------------------|
| 1 | Crítica | Editor de blocos usava `ValueKey` por índice + controller imutável → mover/remover bloco do mesmo tipo mostrava texto errado e escrevia no bloco errado | `ObjectKey` por instância de bloco + `HgTextField` sincroniza controller em `didUpdateWidget` (com guarda de foco) |
| 2 | Crítica | Campo de Tags sem controller → abrir post existente mostrava vazio e substituía as tags | `HgTextField` com `initial: _tagsText` |
| 3 | Média | `deletePost` devolvia "não encontrada" quando o post não tinha linha em `post_views` | CTE final `select slug from d` (statement único) |
| 4 | Média | OAuth trocava código só via Basic Auth; a referência do endpoint documenta client_id/secret no corpo | Ambos enviados (Basic + corpo form) |
| 5 | Média | Refresh sem single-flight (3 abas em paralelo disputam o refresh_token) | `_refreshInFlight` memoizado |
| 6 | Média | Troca de projeto não recarregava abas e cache era global | Cache escopado por `projectRef`, repositório recriado por projeto, telas recarregam |
| 7 | Média | Botão "Copiar" só fechava o sheet | `Clipboard.setData` + snackbar |
| 8 | Média | Catálogo aceitava `video_id` fora do padrão → jogo sumiria do site silenciosamente | Validação `looksLikeYouTubeId` (mesma regex do site) |
| 9 | Média | Mensagens SQL amigáveis existiam mas não eram conectadas | `SqlException.fromRaw` lançado na origem (ManagementApi) |
| 10 | Média | Capa só aceitava HTTPS; o site também aceita `assets/…` | `isValidCoverPath` (https ou `assets/…` sem `..`) |
| 11 | Baixa | Despublicar zerava `published_at` (post saltava ao topo na republicação) | `published_at`/`post_date` preservados ao despublicar |
| 12 | Baixa | Download com versão/nota sem URL era salvo mas o site descartaria | `validateDownload` exige URL quando qualquer campo preenchido |
| 13 | Baixa | Código morto (`Sql.date`, `summaryWarning`); pizza repetia cor com >8 categorias | Removidos; limite de categorias da pizza = 8 |
| 14 | Baixa | README marcava marcos feitos como pendentes e faltava passo a passo OAuth | README reescrito (Ciclo 2) |

**Extras achados pelo Criador ao rodar o app com dados REAIS no navegador
(preview web + proxy local, não simulação) — o Crítico não os pegou:**

| Sev. | Falha | Correção |
|------|-------|----------|
| Crítica | `GET /v1/projects` responde **array puro**; o parser esperava `{projects:[...]}` → conexão sempre falhava | Parser aceita os dois formatos + teste com o shape real |
| Crítica | `SessionScope`/`RepositoryScope` dentro do `home` do MaterialApp — **rotas da Navigator raiz** (bottom sheets, editor) não enxergam os escopos → `NullError` e app morto | Escopos movidos para cima do `MaterialApp` |
| Crítica | Editor resolvia `RepositoryScope` via `late` no `initState` → scope indisponível no initState | Resolvido em `didChangeDependencies`; carga via `addPostFrameCallback` (setState durante build matava o app) |
| Crítica | Dois `FloatingActionButton` com hero tag padrão (Postagens + Catálogo vivos no IndexedStack) → **"multiple heroes"** ao navegar | `heroTag` único por FAB |
| Alta | `Row` com `CrossAxisAlignment.stretch` dentro de sliver → constraints de altura infinitos → linha de cards inteira não pintava | Stretch removido (cards têm altura fixa) |
| Média | `listProjects` formato do token… (ver #extra) — textos com overflow de 2–13px em telas estreitas | `Expanded` + `ellipsis` nos cards |

**Verificação:** 65 testes verdes, `flutter analyze` com exit 0 (CI roda fatal
a infos), telas reais renderizadas com os números reais do projeto
(hailgames: 13 postagens, 28 jogos) — ver `screenshots/`.

---

## Ciclo 2 — Criador: correções do Ciclo 1 + documentação

**Entregue ao Crítico:** código corrigido (todas as 14 falhas + extras),
GAUNTLET.md, README final, roteiro de teste, 65 testes, CI.

**Nota: 8,5/10** — Precisão 1,5 · Qualidade técnica 1,5 · Robustez 1,5 ·
Eficiência 2,0 · Requisitos 2,0.

**Verificação do Crítico:** 13 das 14 correções OK linha a linha (#6
parcial); sem regressões críticas; suíte e analyze verificados
independentemente (65/65, exit 0).

**Novas falhas apontadas e correções:**

| # | Sev. | Falha | Correção aplicada |
|---|------|-------|-------------------|
| N1 | Média | Lista não recarrega após salvar/publicar/excluir pelo editor (push ignorava `pop(true)`) | `_openEditorAndWait/_openEditorWith` aguardam resultado e chamam `reloadAfterMutation()` |
| N2 | Média | Troca de projeto não recriava repo nem recarregava abas (build raiz não ouvia a sessão) | `session.addListener(_onSessionChanged)` com setState → repo recriado → escopo notifica telas |
| N3 | Baixa | `_load()` sem guarda `mounted` após awaits | Guards aplicados |
| N4 | Baixa | Contador de palavras não atualizava ao digitar em blocos/listas/links/JSON | `onEdited` repassado até os campos internos → `_recount` |
| N5 | Baixa | Reorder sem rollback em falha | Recarrega ordem real do banco no catch |
| N6 | Baixa | README citava cors_proxy.py fora do repo | Arquivo incluído em scripts/ |
| N7 | Baixa | Pull-to-refresh do catálogo trocava lista por skeleton | Flag `refreshing` mantém a lista |
| N8 | Baixa | Token falho deixava token antigo no Keystore (reconexão silenciosa) | Falha limpa token/mode/refresh do storage |

---

## Ciclo 3 — Auditoria de fechamento

**Nota: 9,25/10** — Precisão 2,0 · Qualidade técnica 2,0 · Robustez 1,5 ·
Eficiência 2,0 · Requisitos 1,75.

N1–N8 verificados OK linha a linha. Falhas restantes (2):
1. Média — salvar jogo com falha era silencioso (`catch (_) {}` vazio no sheet).
2. Baixa — erro pós-mutação em posts não aparecia com `state==ready`.

**Correções:** snackbar com a mensagem amigável do controller no salvar do
catálogo; `reloadAfterMutation` marca `offline=true` (NoticeBar na lista).

---

## Ciclo 4 — Verificação de fechamento

**Nota: 9,6/10** — Precisão 2,0 · Qualidade técnica 2,0 · Robustez 1,6 ·
Eficiência 2,0 · Requisitos 2,0.

As duas falhas do Ciclo 3 verificadas corrigidas no código e na suíte
(65/65 verdes, `flutter analyze` exit 0). Nenhum defeito novo introduzido.
**Ciclo fechado ≥ 9,5** ✅ — o que resta é o teto honesto abaixo (só o
aparelho do dono fecha).

---

## Teto honesto declarado (não é falha de código)

Só o teste no aparelho do dono fecha (documentado no README/roteiro):
1. OAuth ponta a ponta no navegador → deep link → troca de código (precisa
   do OAuth app registrado na conta do dono).
2. Persistência real do token no Keystore (flutter_secure_storage) após
   reboot/desinstalar-reinstalar.
3. Ergonomia de toque (alvos de 48dp, teclado cobrindo campos).
4. Publicar/excluir um post de verdade e conferir o site.
