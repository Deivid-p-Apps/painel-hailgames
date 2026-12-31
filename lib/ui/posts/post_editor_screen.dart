/// Editor completo de postagem no padrão do site.
///
/// Validações reais: slug válido/único, título obrigatório, vídeo YouTube,
/// download HTTPS (regra do canal), resumo curto, conteúdo no padrão enxuto
/// (200–450 palavras — aviso, não bloqueio), links crus fora do botão.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app.dart' show RepositoryScope;
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils/blocks.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/slugify.dart';
import '../../core/utils/validators.dart';
import '../../core/utils/youtube.dart';
import '../../data/auth/session.dart';
import '../../data/content_repository.dart';
import '../../data/models.dart';
import '../widgets/common.dart';
import '../widgets/lazy_text_field.dart';
import 'blocks_editor.dart';

class PostEditorScreen extends StatefulWidget {
  const PostEditorScreen({super.key, this.postId});
  final int? postId;

  @override
  State<PostEditorScreen> createState() => _PostEditorScreenState();
}

class _PostEditorScreenState extends State<PostEditorScreen> {
  // Inherited widgets SÓ em didChangeDependencies — no initState o scope
  // não está disponível (isso quebrava a abertura do editor).
  ContentRepository? _repo;
  bool _bootstrapped = false;

  final _titleC = TextEditingController();
  final _slugC = TextEditingController();
  final _summaryC = TextEditingController();
  final _leadC = TextEditingController();
  final _coverC = TextEditingController();
  final _videoC = TextEditingController();
  final _dlUrlC = TextEditingController();
  final _dlLabelC = TextEditingController();
  final _dlVersionC = TextEditingController();
  final _dlSourceUrlC = TextEditingController();
  final _dlSourceLabelC = TextEditingController();
  final _dlNoteC = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  bool _loading = false;
  bool _saving = false;
  bool _slugTouched = false;
  bool? _slugTaken;
  String? _loadError;
  Post? _existing;

  String _status = 'draft';
  final Set<String> _categories = {};
  String _tagsText = '';
  bool _featured = false;
  List<BodyBlock> _body = [];
  List<FaqItem> _faq = [];
  int _words = 0;

  bool get _isNew => widget.postId == null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _repo ??= RepositoryScope.of(context);
    if (!_bootstrapped) {
      _bootstrapped = true;
      if (_isNew) {
        // Atribuição direta antes do primeiro build (sem setState aqui).
        _body = [PBlock('')];
      } else {
        // setState dentro do build é proibido — carrega após o frame.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _load();
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _summaryC.addListener(_onTextsChanged);
    _leadC.addListener(_onTextsChanged);
    _slugC.addListener(_checkSlug);
    _videoC.addListener(() => setState(() {}));
  }

  void _onTextsChanged() {
    if (_isNew && !_slugTouched) {
      final slug = slugify(_titleC.text);
      if (_slugC.text != slug) {
        _slugC.value = TextEditingValue(
          text: slug,
          selection: TextSelection.collapsed(offset: slug.length),
        );
        _checkSlug();
      }
    }
  }

  Timer? _slugTimer;

  void _checkSlug() {
    if (_repo == null) return;
    _slugTimer?.cancel();
    _slugTimer = Timer(const Duration(milliseconds: 600), () async {
      final slug = _slugC.text.trim();
      if (!isValidSlug(slug)) {
        setState(() => _slugTaken = null);
        return;
      }
      try {
        final taken = await _repo!.slugTaken(slug, excludeId: widget.postId);
        if (slug == _slugC.text.trim() && mounted) {
          setState(() => _slugTaken = taken);
        }
      } catch (_) {
        if (mounted) setState(() => _slugTaken = null);
      }
    });
  }

  @override
  void dispose() {
    _slugTimer?.cancel();
    for (final c in [
      _titleC, _slugC, _summaryC, _leadC, _coverC, _videoC,
      _dlUrlC, _dlLabelC, _dlVersionC, _dlSourceUrlC, _dlSourceLabelC,
      _dlNoteC,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    Post? post;
    try {
      post = await _repo!.post(widget.postId!);
      _existing = post;
      _titleC.text = post.title;
      _slugC.text = post.slug;
      _summaryC.text = post.summary;
      _leadC.text = post.lead;
      _coverC.text = post.coverPath ?? '';
      _videoC.text = post.videoId ?? '';
      _status = post.status;
      _categories
        ..clear()
        ..addAll(post.categories);
      _tagsText = post.tags.join(', ');
      _featured = post.featured;
      _body = post.body.isEmpty ? [PBlock('')] : List.of(post.body);
      _faq = List.of(post.faq);
      final dl = post.download;
      if (dl != null) {
        _dlUrlC.text = dl.url;
        _dlLabelC.text = dl.label;
        _dlVersionC.text = dl.version;
        _dlSourceUrlC.text = dl.sourceUrl;
        _dlSourceLabelC.text = dl.sourceLabel;
        _dlNoteC.text = dl.note;
      }
      _recount();
    } catch (e) {
      if (mounted) {
        _loadError = SessionController.friendlyError(
          e,
          fallback: 'Não foi possível carregar a postagem.',
        );
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  void _recount() {
    setState(() {
      _words = wordCount(blocksPlainText(_body)) +
          wordCount(_leadC.text) +
          wordCount(_summaryC.text);
    });
  }

  Post _buildPost() {
    final videoId = extractYouTubeId(_videoC.text);
    final dlFilled = _dlUrlC.text.isNotEmpty ||
        _dlLabelC.text.isNotEmpty ||
        _dlVersionC.text.isNotEmpty ||
        _dlSourceUrlC.text.isNotEmpty ||
        _dlSourceLabelC.text.isNotEmpty ||
        _dlNoteC.text.isNotEmpty;
    final tags = _tagsText
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    return Post(
      id: _existing?.id ?? 0,
      sourceId: _existing?.sourceId ?? _slugC.text.trim(),
      slug: _slugC.text.trim(),
      title: _titleC.text.trim(),
      status: _status,
      summary: _summaryC.text.trim(),
      lead: _leadC.text.trim(),
      categories: _categories.toList(),
      tags: tags,
      featured: _featured,
      videoId: (videoId == null || videoId.isEmpty) ? null : videoId,
      coverPath: _coverC.text.trim().isEmpty ? null : _coverC.text.trim(),
      postDate: _existing?.postDate,
      download: dlFilled
          ? DownloadInfo(
              label: _dlLabelC.text.trim(),
              url: _dlUrlC.text.trim(),
              version: _dlVersionC.text.trim(),
              sourceUrl: _dlSourceUrlC.text.trim(),
              sourceLabel: _dlSourceLabelC.text.trim(),
              note: _dlNoteC.text.trim(),
            )
          : null,
      body: _body,
      faq: _faq,
      publishedAt: _existing?.publishedAt,
      sortOrder: _existing?.sortOrder ?? 0,
    );
  }

  String? _validate() {
    if (_titleC.text.trim().isEmpty) return 'O título é obrigatório.';
    final slug = _slugC.text.trim();
    if (!isValidSlug(slug)) {
      return 'Slug inválido: use letras minúsculas, números e hífens '
          '(ex.: meu-post-novo).';
    }
    if (_slugTaken == true) return 'Este slug já existe — escolha outro.';
    final videoId = extractYouTubeId(_videoC.text);
    if (_videoC.text.trim().isNotEmpty && videoId == null) {
      return 'Vídeo: informe um link do YouTube ou o id do vídeo.';
    }
    final dlError = validateDownload(
      url: _dlUrlC.text.trim(),
      label: _dlLabelC.text.trim(),
      sourceUrl: _dlSourceUrlC.text.trim(),
      version: _dlVersionC.text.trim(),
      note: _dlNoteC.text.trim(),
    );
    if (dlError != null) return dlError;
    if (_coverC.text.trim().isNotEmpty &&
        !isValidCoverPath(_coverC.text.trim())) {
      return 'A capa precisa ser URL HTTPS ou caminho assets/… do site.';
    }
    if (hasRawDownloadLink(blocksPlainText(_body))) {
      return 'O corpo tem link cru de download — use o botão oficial '
          '(campo "Download") conforme a regra do canal.';
    }
    return null;
  }

  Future<void> _save({required String status}) async {
    setState(() {
      _status = status;
      _saving = true;
    });
    final error = _validate();
    if (error != null) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }
    try {
      final post = _buildPost();
      final result = _isNew
          ? await _repo!.createPost(post)
          : await _repo!.updatePost(post);
      final slug = result['slug']?.toString() ?? post.slug;
      if (!mounted) return;
      if (status == 'published') {
        await _showPublished(context, slug);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rascunho salvo no Supabase.')),
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().contains('duplicate key')
          ? 'Este slug já existe no banco — escolha outro slug.'
          : SessionController.friendlyError(e);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _showPublished(BuildContext context, String slug) async {
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: HgColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('Postagem publicada 🎉'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              postPublicUrl(slug),
              style: const TextStyle(color: HgColors.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 8),
            const NoticeBar(
              'O site lê do Supabase em tempo de execução, então o conteúdo '
              'já aparece no leitor dinâmico. A página estática com OG '
              'próprio nasce no próximo deploy do repositório do site.',
              color: HgColors.textSecondary,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              launchUrl(Uri.parse(postDynamicUrl(slug)),
                  mode: LaunchMode.externalApplication);
            },
            child: const Text('Abrir no site'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Ok'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'Nova postagem' : 'Editar postagem'),
        actions: [
          TextButton(
            onPressed: () => _showPreview(context),
            child: const Text('Prévia'),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: HgColors.neon))
          : _loadError != null
              ? ErrorState(message: _loadError!, onRetry: _load)
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                    children: [
                      _section('Básico'),
                      TextFormField(
                        controller: _titleC,
                        maxLines: 1,
                        decoration: const InputDecoration(
                          labelText: 'Título *',
                          hintText: 'Ex.: Ultimate Spider-Man no Android',
                        ),
                        onChanged: (_) => _onTextsChanged(),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _slugC,
                        onChanged: (_) => _slugTouched = true,
                        decoration: InputDecoration(
                          labelText: 'Slug (URL) *',
                          helperText: _slugHelperText,
                          helperStyle: TextStyle(
                            color: _slugTaken == true
                                ? HgColors.error
                                : HgColors.textSecondary,
                          ),
                          prefixIcon: const Icon(Icons.link,
                              size: 20, color: HgColors.textSecondary),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _summaryC,
                        maxLines: 3,
                        maxLength: 240,
                        decoration: const InputDecoration(
                          labelText: 'Resumo (home do site)',
                          counterStyle:
                              TextStyle(color: HgColors.textSecondary),
                        ),
                        onChanged: (_) => _recount(),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _leadC,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Lead (abertura do post)',
                        ),
                        onChanged: (_) => _recount(),
                      ),
                      const SizedBox(height: 16),
                      _section('Categoria e destaque'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final entry in kPostCategories.entries)
                            FilterChip(
                              selected: _categories.contains(entry.key),
                              label: Text(entry.value),
                              selectedColor: HgColors.neon,
                              checkmarkColor: Colors.black,
                              labelStyle: TextStyle(
                                color: _categories.contains(entry.key)
                                    ? Colors.black
                                    : HgColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (sel) {
                                setState(() {
                                  if (sel) {
                                    _categories.add(entry.key);
                                  } else {
                                    _categories.remove(entry.key);
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _featured,
                        onChanged: (v) => setState(() => _featured = v),
                        title: const Text('Destacar na home'),
                      ),
                      const SizedBox(height: 8),
                      HgTextField(
                        hint: 'Sonic, Android, port nativo',
                        label: 'Tags (separadas por vírgula)',
                        initial: _tagsText,
                        onChanged: (v) => _tagsText = v,
                      ),
                      const SizedBox(height: 16),
                      _section('Vídeo e capa'),
                      TextField(
                        controller: _videoC,
                        decoration: const InputDecoration(
                          labelText: 'Vídeo do YouTube (link ou id)',
                          hintText: 'https://youtube.com/watch?v=…',
                        ),
                      ),
                      if (extractYouTubeId(_videoC.text) != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              youTubeThumb(extractYouTubeId(_videoC.text)!),
                              height: 150,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox(height: 0),
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _coverC,
                        decoration: const InputDecoration(
                          labelText: 'Capa (URL https)',
                          helperText:
                              'Sem bucket de storage ainda — use URL do site ou do vídeo.',
                        ),
                      ),
                      const SizedBox(height: 16),
                      _section('Download oficial (botão do post)'),
                      TextField(
                        controller: _dlUrlC,
                        decoration: const InputDecoration(
                          labelText: 'URL de download (https)',
                          hintText: 'https://github.com/projeto/releases',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _dlLabelC,
                        decoration: const InputDecoration(
                          labelText: 'Rótulo do botão',
                          hintText: 'Baixar o port (releases oficiais)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _dlVersionC,
                        decoration: const InputDecoration(
                          labelText: 'Versão (opcional)',
                          hintText: 'v0.9.3-beta — APK arm64',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _dlSourceUrlC,
                        decoration: const InputDecoration(
                          labelText: 'Fonte: URL do projeto (https, opcional)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _dlSourceLabelC,
                        decoration: const InputDecoration(
                          labelText: 'Fonte: rótulo (opcional)',
                          hintText: 'Repositório do projeto',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _dlNoteC,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Nota (aviso "jogo não incluído")',
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () {
                            _dlNoteC.text = kDownloadNoteSugerida;
                            setState(() {});
                          },
                          child: const Text('Usar nota sugerida do canal'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _section('Conteúdo ($_words palavras)'),
                      _WordChip(words: _words),
                      const SizedBox(height: 10),
                      BodyEditor(
                        blocks: _body,
                        onChanged: _recount,
                      ),
                      const SizedBox(height: 16),
                      _section('FAQ (opcional)'),
                      _FaqEditor(
                        items: _faq,
                        onChanged: () => setState(() {}),
                      ),
                      const SizedBox(height: 24),
                      _SaveButtons(
                        saving: _saving,
                        isPublished: _status == 'published',
                        onSaveDraft: () => _save(status: 'draft'),
                        onPublish: () => _save(status: 'published'),
                      ),
                      if (!_isNew) ...[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: HgColors.error,
                            side: const BorderSide(color: HgColors.error),
                          ),
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (dCtx) => AlertDialog(
                                backgroundColor: HgColors.surface,
                                title: const Text('Excluir postagem?'),
                                content: const Text(
                                  'Remove do Supabase e apaga a linha de '
                                  'leituras (post_views). Página estática '
                                  'só sai no próximo deploy do site.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dCtx, false),
                                    child: const Text('Cancelar'),
                                  ),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: HgColors.error,
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: () => Navigator.pop(dCtx, true),
                                    child: const Text('Excluir'),
                                  ),
                                ],
                              ),
                            );
                            if (ok != true || !context.mounted) return;
                            final navigator = Navigator.of(context);
                            try {
                              await _repo!.deletePost(widget.postId!);
                              navigator.pop(true);
                            } catch (e) {
                              messenger.showSnackBar(
                                SnackBar(
                                    content:
                                        Text(SessionController.friendlyError(
                                            e))),
                              );
                            }
                          },
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Excluir postagem'),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }

  String get _slugHelperText {
    final slug = _slugC.text.trim();
    if (slug.isEmpty) return 'Gerado do título — editável, precisa ser único.';
    if (!isValidSlug(slug)) {
      return 'Slug inválido: minúsculas, números e hífens.';
    }
    if (_slugTaken == null) return 'Verificando disponibilidade…';
    return _slugTaken! ? 'Slug já usado por outra postagem.' : 'Slug disponível ✓';
  }

  void _showPreview(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: HgColors.bg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.92,
        minChildSize: 0.6,
        builder: (ctx, scrollCtl) => Container(
          padding: const EdgeInsets.all(20),
          child: ListView(
            controller: scrollCtl,
            children: [
              PostPreview(
                title: _titleC.text.trim().isEmpty
                    ? 'Título do post'
                    : _titleC.text.trim(),
                lead: _leadC.text.trim(),
                summary: _summaryC.text.trim(),
                blocks: _body,
                faq: _faq,
                videoId: extractYouTubeId(_videoC.text),
                download: _dlUrlC.text.isNotEmpty
                    ? DownloadInfo(
                        label: _dlLabelC.text.trim(),
                        url: _dlUrlC.text.trim(),
                        version: _dlVersionC.text.trim(),
                        note: _dlNoteC.text.trim(),
                      )
                    : null,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SectionLabel(label),
    );
  }
}

class _WordChip extends StatelessWidget {
  const _WordChip({required this.words});
  final int words;

  @override
  Widget build(BuildContext context) {
    final warning = wordRangeWarning(words);
    final inRange = warning == null;
    return Row(
      children: [
        StatusDot(inRange ? HgColors.ok : HgColors.warn, size: 8),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            warning ?? 'No padrão enxuto do canal ($kMinWords–$kMaxWords).',
            style: TextStyle(
              fontSize: 12,
              color: inRange ? HgColors.textSecondary : HgColors.warn,
            ),
          ),
        ),
      ],
    );
  }
}

class _SaveButtons extends StatelessWidget {
  const _SaveButtons({
    required this.saving,
    required this.isPublished,
    required this.onSaveDraft,
    required this.onPublish,
  });
  final bool saving;
  final bool isPublished;
  final VoidCallback onSaveDraft;
  final VoidCallback onPublish;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: saving ? null : onPublish,
          icon: saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.2, color: Colors.black),
                )
              : const Icon(Icons.publish),
          label: Text(isPublished ? 'Salvar publicação' : 'Publicar agora'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: saving ? null : onSaveDraft,
          icon: const Icon(Icons.save_outlined),
          label: const Text('Salvar rascunho'),
        ),
      ],
    );
  }
}

class _FaqEditor extends StatefulWidget {
  const _FaqEditor({required this.items, required this.onChanged});
  final List<FaqItem> items;
  final VoidCallback onChanged;

  @override
  State<_FaqEditor> createState() => _FaqEditorState();
}

class _FaqEditorState extends State<_FaqEditor> {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < widget.items.length; i++)
          HgCard(
            key: ObjectKey(widget.items[i]),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                HgTextField(
                  hint: 'Pergunta',
                  initial: widget.items[i].q,
                  onChanged: (v) => widget.items[i].q = v,
                ),
                const SizedBox(height: 8),
                HgTextField(
                  hint: 'Resposta',
                  initial: widget.items[i].a,
                  onChanged: (v) => widget.items[i].a = v,
                  maxLines: 4,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      widget.items.removeAt(i);
                      widget.onChanged();
                    },
                    child: const Text('Remover'),
                  ),
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () {
              widget.items.add(FaqItem());
              widget.onChanged();
            },
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Pergunta'),
          ),
        ),
      ],
    );
  }
}

