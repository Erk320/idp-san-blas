import 'package:chords/chords.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/widgets/form_dialog.dart';
import '../../core/widgets/form_layout.dart';
import 'data/song.dart';
import 'songs_providers.dart';
import 'widgets/chord_sheet.dart';

// ---- Validaciones (mismas reglas que la API) ----

String? validateSongTitle(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return 'El título es obligatorio.';
  if (t.length > 200) return 'Máximo 200 caracteres.';
  return null;
}

String? validateBpm(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return null;
  final n = int.tryParse(t);
  if (n == null) return 'Escribe un número entero.';
  if (n < 20 || n > 300) return 'Entre 20 y 300.';
  return null;
}

String? validateTimeSignature(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty || RegExp(r'^\d{1,2}/\d{1,2}$').hasMatch(t)) return null;
  return 'Ejemplo: 4/4 o 6/8.';
}

/// "Adoración, lenta , adoración" → ["adoración", "lenta"]
List<String> parseTags(String text) => {
      for (final t in text.split(','))
        if (t.trim().isNotEmpty) t.trim().toLowerCase(),
    }.toList();

String? validateTags(String? v) {
  final tags = parseTags(v ?? '');
  if (tags.length > 20) return 'Máximo 20 etiquetas.';
  if (tags.any((t) => t.length > 30)) return 'Cada etiqueta puede tener hasta 30 caracteres.';
  return null;
}

String? validateReferenceUrl(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return null;
  final uri = Uri.tryParse(t);
  if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https') || uri.host.isEmpty) {
    return 'Escribe un enlace completo, que empiece con https://';
  }
  if (t.length > 500) return 'El enlace es demasiado largo.';
  return null;
}

/// Tonos que acepta la API (nombres canónicos).
final List<String> kAllKeys = [
  for (final k in MusicKey.all(minor: false)) k.name,
  for (final k in MusicKey.all(minor: true)) k.name,
];

// ---- Pantalla ----

/// Crear ([songId] null) o editar una alabanza. Solo administradores.
class SongEditorScreen extends ConsumerWidget {
  const SongEditorScreen({super.key, this.songId});

  final String? songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (songId == null) return const _SongForm();
    return ref.watch(songProvider(songId!)).when(
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Editar alabanza')),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: const Text('Editar alabanza')),
            body: SafeArea(child: Center(child: Text(errorMessage(e)))),
          ),
          data: (song) => _SongForm(song: song),
        );
  }
}

class _SongForm extends ConsumerStatefulWidget {
  const _SongForm({this.song});

  final Song? song;

  @override
  ConsumerState<_SongForm> createState() => _SongFormState();
}

class _SongFormState extends ConsumerState<_SongForm> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.song?.title);
  late final _author = TextEditingController(text: widget.song?.author);
  late final _bpm = TextEditingController(text: widget.song?.bpm?.toString());
  late final _timeSignature = TextEditingController(text: widget.song?.timeSignature);
  late final _tags = TextEditingController(text: widget.song?.tags.join(', '));
  late final _url = TextEditingController(text: widget.song?.referenceUrl);
  late final _content = TextEditingController(text: widget.song?.content);
  late String? _key = _initialKey();
  bool _preview = false;
  bool _dirty = false;
  bool _saving = false;
  String? _error;

  bool get _isNew => widget.song == null;

  String? _initialKey() {
    final original = widget.song?.originalKey;
    if (original == null) return null;
    return MusicKey.parse(original)?.name ?? original;
  }

  List<TextEditingController> get _controllers =>
      [_title, _author, _bpm, _timeSignature, _tags, _url, _content];

  @override
  void initState() {
    super.initState();
    for (final c in _controllers) {
      c.addListener(_markDirty);
    }
  }

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  String? _orNull(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _save() async {
    if (_preview) setState(() => _preview = false);
    // Espera un cuadro para que el formulario vuelva a estar visible antes de validar.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = SongInput(
      title: _title.text.trim(),
      author: _orNull(_author),
      originalKey: _key!,
      bpm: int.tryParse(_bpm.text.trim()),
      timeSignature: _orNull(_timeSignature),
      tags: parseTags(_tags.text),
      referenceUrl: _orNull(_url),
      content: _content.text.trimRight(),
    );
    try {
      final repo = ref.read(songsRepositoryProvider);
      final saved = _isNew ? await repo.create(input) : await repo.update(widget.song!.id, input);
      invalidateSongs(ref, saved.id);
      if (!mounted) return;
      _dirty = false;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(_isNew ? 'Alabanza agregada.' : 'Cambios guardados.')),
        );
      context.go('/inicio/alabanza/${saved.id}');
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _import() async {
    final replacing = _content.text.trim().isNotEmpty;
    await showFormDialog(
      context,
      title: 'Importar acordes sobre la letra',
      submitLabel: 'Convertir',
      fieldCount: 1,
      fields: (c) => [
        Text(
          'Pega la alabanza tal como se copia de internet, con los acordes en la línea '
          'de arriba de la letra. Se convertirá a ChordPro.'
          '${replacing ? ' Reemplazará la letra actual.' : ''}',
        ),
        TextFormField(
          key: const Key('import_input'),
          controller: c[0],
          minLines: 8,
          maxLines: 16,
          style: const TextStyle(fontFamily: 'monospace'),
          decoration: const InputDecoration(
            hintText: 'G        D\nCuán grande es Él',
            border: OutlineInputBorder(),
          ),
          validator: (v) => (v ?? '').trim().isEmpty ? 'Pega la letra con acordes.' : null,
        ),
      ],
      onSubmit: (v) async => _content.text = importChordsOverLyrics(v[0]),
    );
  }

  Future<void> _confirmDiscard() async {
    final ok = await confirmDialog(
      context,
      title: 'Descartar cambios',
      message: 'Tienes cambios sin guardar. ¿Salir sin guardarlos?',
      confirmLabel: 'Descartar',
    );
    if (ok && mounted) {
      _dirty = false;
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final original = MusicKey.parse(_key ?? '');
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isNew ? 'Nueva alabanza' : 'Editar alabanza'),
          actions: [
            TextButton(
              key: const Key('song_save'),
              onPressed: _saving ? null : _save,
              child: const Text('Guardar'),
            ),
          ],
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Fijos arriba: el cambio de vista y el error de la API siempre se ven.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, icon: Icon(Icons.edit), label: Text('Editar')),
                      ButtonSegment(
                        value: true,
                        icon: Icon(Icons.visibility),
                        label: Text('Vista previa'),
                      ),
                    ],
                    selected: {_preview},
                    onSelectionChanged: (s) => setState(() => _preview = s.first),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FormErrorText(_error),
                ),
                Expanded(
                  // No perezoso: el formulario valida todos los campos aunque no estén a la vista.
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_preview)
                          ChordSheet(
                            document: parseChordPro(_content.text),
                            spelling: original?.spelling ?? Spelling.sharps,
                          )
                        else
                          ..._fields(),
                        const SizedBox(height: 24),
                        PrimaryButton(
                          label: _isNew ? 'Agregar alabanza' : 'Guardar cambios',
                          loading: _saving,
                          onPressed: _save,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _fields() {
    const gap = SizedBox(height: 16);
    return [
      TextFormField(
        key: const Key('song_title'),
        controller: _title,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Título *', border: OutlineInputBorder()),
        validator: validateSongTitle,
      ),
      gap,
      TextFormField(
        key: const Key('song_author'),
        controller: _author,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Autor', border: OutlineInputBorder()),
        validator: (v) => (v ?? '').trim().length > 200 ? 'Máximo 200 caracteres.' : null,
      ),
      gap,
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              key: const Key('song_key'),
              value: _key,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Tono original *',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final k in kAllKeys) DropdownMenuItem(value: k, child: Text(k)),
              ],
              onChanged: (k) => setState(() {
                _key = k;
                _dirty = true;
              }),
              validator: (k) => k == null ? 'Elige el tono.' : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              key: const Key('song_bpm'),
              controller: _bpm,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'BPM', border: OutlineInputBorder()),
              validator: validateBpm,
            ),
          ),
        ],
      ),
      gap,
      TextFormField(
        controller: _timeSignature,
        decoration: const InputDecoration(
          labelText: 'Compás',
          hintText: '4/4',
          border: OutlineInputBorder(),
        ),
        validator: validateTimeSignature,
      ),
      gap,
      TextFormField(
        key: const Key('song_tags'),
        controller: _tags,
        decoration: const InputDecoration(
          labelText: 'Etiquetas',
          hintText: 'adoración, lenta',
          helperText: 'Separadas por comas.',
          border: OutlineInputBorder(),
        ),
        validator: validateTags,
      ),
      gap,
      TextFormField(
        controller: _url,
        keyboardType: TextInputType.url,
        decoration: const InputDecoration(
          labelText: 'Enlace de referencia (YouTube, etc.)',
          border: OutlineInputBorder(),
        ),
        validator: validateReferenceUrl,
      ),
      gap,
      Row(
        children: [
          Expanded(
            child: Text('Letra con acordes *', style: Theme.of(context).textTheme.titleSmall),
          ),
          TextButton.icon(
            key: const Key('song_import'),
            onPressed: _import,
            icon: const Icon(Icons.content_paste),
            label: const Text('Importar'),
          ),
        ],
      ),
      TextFormField(
        key: const Key('song_content'),
        controller: _content,
        minLines: 10,
        maxLines: null,
        keyboardType: TextInputType.multiline,
        style: const TextStyle(fontFamily: 'monospace'),
        decoration: const InputDecoration(
          hintText: '{start_of_chorus}\n[G]Cuán grande es [D]Él\n{end_of_chorus}',
          helperText: 'Formato ChordPro: el acorde va entre corchetes antes de la sílaba.',
          helperMaxLines: 2,
          border: OutlineInputBorder(),
        ),
        validator: (v) {
          if ((v ?? '').trim().isEmpty) return 'La letra es obligatoria.';
          if (v!.length > 50000) return 'La letra es demasiado larga.';
          return null;
        },
      ),
    ];
  }
}
