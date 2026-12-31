/// Editor de blocos do corpo do post + prévia no padrão do site.
///
/// Blocos conhecidos são editados visualmente (h2, h3, p, ul, ol, quote,
/// note, links). Blocos avançados do schema (table, proscons, faq no body)
/// são preservados como JSON cru para nada se perder na edição.
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../core/utils/blocks.dart';
import '../../core/utils/validators.dart';
import '../widgets/common.dart';
import '../widgets/lazy_text_field.dart';

const _blockTypeLabels = <String, String>{
  'h2': 'Seção (H2)',
  'h3': 'Subseção (H3)',
  'p': 'Parágrafo',
  'ul': 'Lista de pontos',
  'ol': 'Lista numerada',
  'quote': 'Citação',
  'note': 'Nota destacada',
  'links': 'Lista de links',
};

class BodyEditor extends StatelessWidget {
  const BodyEditor({
    super.key,
    required this.blocks,
    required this.onChanged,
  });

  final List<BodyBlock> blocks;
  final VoidCallback onChanged;

  void _edit(void Function() fn) {
    fn();
    onChanged();
  }

  void _move(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= blocks.length) return;
    _edit(() {
      final b = blocks.removeAt(index);
      blocks.insert(target, b);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < blocks.length; i++)
          _BlockCard(
            key: ObjectKey(blocks[i]),
            index: i,
            total: blocks.length,
            block: blocks[i],
            onEdited: onChanged,
            onMove: (delta) => _move(i, delta),
            onRemove: () => _edit(() => blocks.removeAt(i)),
          ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => _showAddSheet(context),
          icon: const Icon(Icons.add),
          label: const Text('Adicionar bloco'),
        ),
      ],
    );
  }

  void _showAddSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: HgColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final t in _blockTypeLabels.keys)
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    _edit(() {
                      switch (t) {
                        case 'h2':
                          blocks.add(H2Block(''));
                        case 'h3':
                          blocks.add(H3Block(''));
                        case 'p':
                          blocks.add(PBlock(''));
                        case 'ul':
                          blocks.add(ListItemBlock([''], ordered: false));
                        case 'ol':
                          blocks.add(ListItemBlock([''], ordered: true));
                        case 'quote':
                          blocks.add(QuoteBlock('', ''));
                        case 'note':
                          blocks.add(NoteBlock(''));
                        case 'links':
                          blocks.add(LinksBlock([BodyLink()]));
                      }
                    });
                  },
                  child: Text(_blockTypeLabels[t]!),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BlockCard extends StatelessWidget {
  const _BlockCard({
    super.key,
    required this.index,
    required this.total,
    required this.block,
    required this.onEdited,
    required this.onMove,
    required this.onRemove,
  });

  final int index;
  final int total;
  final BodyBlock block;
  final VoidCallback onEdited;
  final ValueChanged<int> onMove;
  final VoidCallback onRemove;

  String get _label =>
      _blockTypeLabels[block.type] ?? 'Bloco avançado (${block.type})';

  @override
  Widget build(BuildContext context) {
    return HgCard(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: SectionLabel(_label)),
              IconButton(
                onPressed: index == 0 ? null : () => onMove(-1),
                icon: const Icon(Icons.arrow_upward, size: 18),
              ),
              IconButton(
                onPressed: index == total - 1 ? null : () => onMove(1),
                icon: const Icon(Icons.arrow_downward, size: 18),
              ),
              IconButton(
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline,
                    size: 18, color: HgColors.error),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _BlockFields(block: block, onEdited: onEdited),
        ],
      ),
    );
  }
}

class _BlockFields extends StatelessWidget {
  const _BlockFields({required this.block, required this.onEdited});
  final BodyBlock block;
  final VoidCallback onEdited;

  @override
  Widget build(BuildContext context) {
    final h2 = block is H2Block ? block as H2Block : null;
    if (h2 != null) {
      return HgTextField(
        hint: 'Título da seção',
        initial: h2.text,
        onChanged: (v) {
          h2.text = v;
          onEdited();
        },
      );
    }
    final h3 = block is H3Block ? block as H3Block : null;
    if (h3 != null) {
      return HgTextField(
        hint: 'Título da subseção',
        initial: h3.text,
        onChanged: (v) {
          h3.text = v;
          onEdited();
        },
      );
    }
    final p = block is PBlock ? block as PBlock : null;
    if (p != null) {
      return HgTextField(
        hint: 'Texto do parágrafo…',
        initial: p.text,
        maxLines: 5,
        onChanged: (v) {
          p.text = v;
          onEdited();
        },
      );
    }
    final list = block is ListItemBlock ? block as ListItemBlock : null;
    if (list != null) {
      return _ItemsEditor(items: list.items, onEdited: onEdited);
    }
    final quote = block is QuoteBlock ? block as QuoteBlock : null;
    if (quote != null) {
      return Column(
        children: [
          HgTextField(
            hint: 'Texto da citação',
            initial: quote.text,
            maxLines: 3,
            onChanged: (v) {
              quote.text = v;
              onEdited();
            },
          ),
          const SizedBox(height: 8),
          HgTextField(
            hint: 'Fonte (opcional)',
            initial: quote.cite,
            onChanged: (v) {
              quote.cite = v;
              onEdited();
            },
          ),
        ],
      );
    }
    final note = block is NoteBlock ? block as NoteBlock : null;
    if (note != null) {
      return HgTextField(
        hint: 'Texto da nota destacada',
        initial: note.text,
        maxLines: 3,
        onChanged: (v) {
          note.text = v;
          onEdited();
        },
      );
    }
    final links = block is LinksBlock ? block as LinksBlock : null;
    if (links != null) {
      return _LinksEditor(items: links.items, onEdited: onEdited);
    }
    final raw = block is RawBlock ? block as RawBlock : null;
    if (raw != null) {
      return _RawEditor(block: raw, onEdited: onEdited);
    }
    return const SizedBox.shrink();
  }
}

class _ItemsEditor extends StatefulWidget {
  const _ItemsEditor({required this.items, required this.onEdited});
  final List<String> items;
  final VoidCallback onEdited;

  @override
  State<_ItemsEditor> createState() => _ItemsEditorState();
}

class _ItemsEditorState extends State<_ItemsEditor> {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < widget.items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: HgTextField(
                    hint: 'Item ${i + 1}',
                    initial: widget.items[i],
                    onChanged: (v) {
                      widget.items[i] = v;
                      widget.onEdited();
                    },
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() => widget.items.removeAt(i));
                    widget.onEdited();
                  },
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () {
              setState(() => widget.items.add(''));
              widget.onEdited();
            },
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Item'),
          ),
        ),
      ],
    );
  }
}

class _LinksEditor extends StatefulWidget {
  const _LinksEditor({required this.items, required this.onEdited});
  final List<BodyLink> items;
  final VoidCallback onEdited;

  @override
  State<_LinksEditor> createState() => _LinksEditorState();
}

class _LinksEditorState extends State<_LinksEditor> {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < widget.items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: HgCard(
              padding: const EdgeInsets.all(10),
              radius: 14,
              child: Column(
                children: [
                  HgTextField(
                    hint: 'Rótulo (ex.: Vídeo no YouTube)',
                    initial: widget.items[i].label,
                    onChanged: (v) {
                      widget.items[i].label = v;
                      widget.onEdited();
                    },
                  ),
                  const SizedBox(height: 8),
                  HgTextField(
                    hint: 'https://…',
                    initial: widget.items[i].url,
                    onChanged: (v) {
                      widget.items[i].url = v;
                      setState(() {});
                      widget.onEdited();
                    },
                  ),
                  if (widget.items[i].url.isNotEmpty &&
                      !isHttpsUrl(widget.items[i].url))
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: NoticeBar(
                        'Link precisa ser HTTPS (regra do site).',
                        color: HgColors.error,
                      ),
                    ),
                  const SizedBox(height: 8),
                  HgTextField(
                    hint: 'Descrição curta (opcional)',
                    initial: widget.items[i].desc,
                    onChanged: (v) {
                      widget.items[i].desc = v;
                      widget.onEdited();
                    },
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        setState(() => widget.items.removeAt(i));
                        widget.onEdited();
                      },
                      child: const Text('Remover link'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () {
              setState(() => widget.items.add(BodyLink()));
              widget.onEdited();
            },
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Link'),
          ),
        ),
      ],
    );
  }
}

class _RawEditor extends StatefulWidget {
  const _RawEditor({required this.block, required this.onEdited});
  final RawBlock block;
  final VoidCallback onEdited;

  @override
  State<_RawEditor> createState() => _RawEditorState();
}

class _RawEditorState extends State<_RawEditor> {
  late final TextEditingController _c =
      TextEditingController(text: prettyJson(widget.block.json));
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const NoticeBar(
          'Bloco avançado do schema — editado como JSON cru. Ele é '
          'preservado exatamente no banco para nada se perder.',
          color: HgColors.textSecondary,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _c,
          maxLines: 8,
          style: const TextStyle(fontSize: 12, height: 1.35),
          onChanged: (v) {
            try {
              final decoded = jsonDecode(v);
              if (decoded is Map) {
                widget.block.json = Map<String, dynamic>.from(decoded);
                _error = null;
                widget.onEdited();
              } else {
                _error = 'O JSON precisa ser um objeto.';
              }
            } catch (_) {
              _error = 'JSON inválido (última versão válida é mantida).';
            }
            setState(() {});
          },
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: _error == null ? HgColors.border : HgColors.error,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: _error == null ? HgColors.border : HgColors.error,
              ),
            ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: NoticeBar(_error!, color: HgColors.error),
          ),
      ],
    );
  }
}

/// Prévia do post no espírito do site (leitor dinâmico).
class PostPreview extends StatelessWidget {
  const PostPreview({
    super.key,
    required this.title,
    required this.lead,
    required this.summary,
    required this.blocks,
    required this.faq,
    this.download,
    this.videoId,
  });

  final String title;
  final String lead;
  final String summary;
  final List<BodyBlock> blocks;
  final List<FaqItem> faq;
  final DownloadInfo? download;
  final String? videoId;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (videoId != null && videoId!.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              'https://i.ytimg.com/vi/$videoId/maxresdefault.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        const SizedBox(height: 14),
        Text(
          title,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (lead.isNotEmpty)
          Text(
            lead,
            style: const TextStyle(
                color: HgColors.textSecondary, height: 1.5, fontSize: 14.5),
          ),
        const SizedBox(height: 8),
        if (summary.isNotEmpty)
          Text(
            summary,
            style: const TextStyle(
                color: HgColors.textSecondary, height: 1.5, fontSize: 14),
          ),
        const SizedBox(height: 16),
        for (final b in blocks) _PreviewBlock(block: b),
        if (download != null && !download!.isEmpty) ...[
          const SizedBox(height: 12),
          HgCard(
            borderColor: HgColors.neonDim,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  download!.label.isEmpty
                      ? 'Baixar (link oficial)'
                      : download!.label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (download!.version.isNotEmpty)
                  Text(
                    download!.version,
                    style: const TextStyle(
                        color: HgColors.textSecondary, fontSize: 12),
                  ),
                if (download!.note.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      download!.note,
                      style: const TextStyle(
                          color: HgColors.textSecondary,
                          fontSize: 12,
                          height: 1.4),
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (faq.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text(
            'Perguntas frequentes',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final f in faq)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ${f.q}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(f.a,
                      style: const TextStyle(
                          color: HgColors.textSecondary,
                          fontSize: 13.5,
                          height: 1.4)),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _PreviewBlock extends StatelessWidget {
  const _PreviewBlock({required this.block});
  final BodyBlock block;

  @override
  Widget build(BuildContext context) {
    final b = block;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: switch (b) {
        H2Block() => Text(
            b.text,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        H3Block() => Text(
            b.text,
            style: const TextStyle(
                fontSize: 15.5, fontWeight: FontWeight.w700),
          ),
        PBlock() => Text(
            b.text,
            style: const TextStyle(height: 1.5, fontSize: 14),
          ),
        ListItemBlock() => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < b.items.length; i++)
                Text(
                  b.ordered ? '${i + 1}. ${b.items[i]}' : '• ${b.items[i]}',
                  style: const TextStyle(height: 1.45, fontSize: 13.5),
                ),
            ],
          ),
        QuoteBlock() => Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: HgColors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
              border: const Border(
                  left: BorderSide(color: HgColors.neon, width: 3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('“${b.text}”',
                    style: const TextStyle(fontStyle: FontStyle.italic)),
                if (b.cite.isNotEmpty)
                  Text('— ${b.cite}',
                      style: const TextStyle(
                          color: HgColors.textSecondary, fontSize: 12)),
              ],
            ),
          ),
        NoteBlock() => NoticeBar(b.text),
        LinksBlock() => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final l in b.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '🔗 ${l.label}${l.desc.isEmpty ? '' : ' — ${l.desc}'}',
                    style: const TextStyle(fontSize: 13.5),
                  ),
                ),
            ],
          ),
        RawBlock() => Text(
            prettyJson(b.json),
            style: const TextStyle(
                fontSize: 11, color: HgColors.textSecondary),
          ),
      },
    );
  }
}
