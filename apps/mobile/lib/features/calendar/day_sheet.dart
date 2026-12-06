import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dates.dart';
import '../../core/network/api_exception.dart';
import '../../core/widgets/form_dialog.dart';
import '../../core/widgets/form_layout.dart';
import '../auth/auth_controller.dart';
import '../comments/comments_screen.dart';
import '../comments/data/comment.dart';
import '../setlists/planning_providers.dart';
import '../setlists/setlist_detail_screen.dart' show validateEventTitle;
import '../setlists/setlists_screen.dart' show validateSetlistName;
import 'data/calendar_event.dart';

/// Hoja inferior de un día: sus eventos y setlists; el admin asigna setlists.
Future<void> showDaySheet(BuildContext context, DateTime day) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => DaySheet(day: day),
    );

class DaySheet extends ConsumerWidget {
  const DaySheet({super.key, required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isAdmin = ref.watch(currentUserProvider)?.isAdmin ?? false;
    final today = ref.watch(todayProvider);
    final month = ref.watch(calendarMonthProvider(monthOf(day)));
    final events = [
      for (final e in month.valueOrNull ?? const <CalendarEvent>[])
        if (e.date == dayKey(day)) e,
    ];

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(
            _capitalize(formatDayLong(day, today: today)),
            key: const Key('day_sheet_title'),
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          if (month.isLoading && !month.hasValue)
            const Center(child: CircularProgressIndicator())
          else if (month.hasError)
            Text(errorMessage(month.error!))
          else if (events.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('No hay eventos este día.', style: theme.textTheme.bodyLarge),
            ),
          for (final e in events) _EventTile(event: e, isAdmin: isAdmin),
          if (isAdmin) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('assign_setlist'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              icon: const Icon(Icons.playlist_add),
              label: const Text('Asignar setlist'),
              onPressed: () => _assign(context, ref, day),
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('day_chat'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            icon: const Icon(Icons.forum_outlined),
            label: const Text('Comentarios del día'),
            onPressed: () {
              final router = GoRouter.of(context);
              Navigator.of(context).pop();
              router.push(chatLocation(
                CommentTarget.day(dayKey(day)),
                _capitalize(formatDayLong(day, today: today)),
              ));
            },
          ),
        ],
      ),
    );
  }
}

String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class _EventTile extends ConsumerWidget {
  const _EventTile({required this.event, required this.isAdmin});

  final CalendarEvent event;
  final bool isAdmin;

  Future<void> _run(BuildContext context, WidgetRef ref, Future<void> Function() action) async {
    try {
      await action();
      invalidatePlanning(ref);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(errorMessage(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setlist = event.setlist;
    final repo = ref.read(planningRepositoryProvider);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        minVerticalPadding: 12,
        leading: Icon(setlist == null ? Icons.event : Icons.queue_music),
        title: Text(event.title),
        subtitle: Text(
          setlist == null
              ? 'Sin setlist'
              : '${setlist.name} · ${setlist.itemCount == 1 ? '1 alabanza' : '${setlist.itemCount} alabanzas'}',
        ),
        onTap: setlist == null
            ? null
            : () {
                Navigator.of(context).pop();
                context.go('/setlists/${setlist.id}');
              },
        trailing: !isAdmin
            ? (setlist == null ? null : const Icon(Icons.chevron_right))
            : PopupMenuButton<String>(
                tooltip: 'Opciones del evento',
                onSelected: (action) async {
                  switch (action) {
                    case 'assign':
                      await _assign(context, ref, event.day, event: event);
                    case 'unlink':
                      await _run(context, ref, () => repo.updateEvent(event.id, setlistId: () => null));
                    case 'rename':
                      final ok = await showFormDialog(
                        context,
                        title: 'Renombrar evento',
                        fieldCount: 1,
                        initialValues: [event.title],
                        fields: (c) => [
                          TextFormField(
                            controller: c[0],
                            autofocus: true,
                            validator: validateEventTitle,
                          ),
                        ],
                        onSubmit: (v) => repo.updateEvent(event.id, title: v[0].trim()),
                      );
                      if (ok) invalidatePlanning(ref);
                    case 'delete':
                      final ok = await confirmDialog(
                        context,
                        title: 'Borrar evento',
                        message: 'Se borrará "${event.title}" de este día. '
                            '${setlist == null ? '' : 'El setlist seguirá en la pestaña Setlists.'}',
                        confirmLabel: 'Borrar',
                      );
                      if (ok && context.mounted) {
                        await _run(context, ref, () => repo.deleteEvent(event.id));
                      }
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'assign',
                    child: Text(setlist == null ? 'Asignar setlist' : 'Cambiar setlist'),
                  ),
                  if (setlist != null)
                    const PopupMenuItem(value: 'unlink', child: Text('Quitar setlist')),
                  const PopupMenuItem(value: 'rename', child: Text('Renombrar evento')),
                  const PopupMenuItem(value: 'delete', child: Text('Borrar evento')),
                ],
              ),
      ),
    );
  }
}

/// Asignar setlist a un día (nuevo evento) o a un evento existente.
/// Si se crea un setlist nuevo, se abre su editor para agregar alabanzas.
Future<void> _assign(BuildContext context, WidgetRef ref, DateTime day, {CalendarEvent? event}) async {
  final newSetlistId = await showDialog<String?>(
    context: context,
    builder: (_) => _AssignDialog(day: day, event: event),
  );
  invalidatePlanning(ref);
  if (newSetlistId != null && context.mounted) {
    Navigator.of(context).pop(); // cierra la hoja del día
    context.go('/setlists/$newSetlistId/editar');
  }
}

enum _Mode { create, existing, none }

class _AssignDialog extends ConsumerStatefulWidget {
  const _AssignDialog({required this.day, this.event});

  final DateTime day;
  final CalendarEvent? event;

  @override
  ConsumerState<_AssignDialog> createState() => _AssignDialogState();
}

class _AssignDialogState extends ConsumerState<_AssignDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(
    text: widget.event?.title ?? defaultEventTitle(widget.day),
  );
  late final _name = TextEditingController(
    text: '${widget.event?.title ?? defaultEventTitle(widget.day)} ${formatDayShort(widget.day)}',
  );
  _Mode _mode = _Mode.create;
  String? _existingId;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final repo = ref.read(planningRepositoryProvider);
    final date = dayKey(widget.day);
    final title = _title.text.trim();
    final event = widget.event;
    try {
      String? openEditor;
      switch (_mode) {
        case _Mode.create:
          final created = await repo.createSetlist(
            _name.text.trim(),
            date: event == null ? date : null,
            eventTitle: event == null ? title : null,
            eventId: event?.id,
          );
          openEditor = created.id;
        case _Mode.existing:
          if (event == null) {
            await repo.createEvent(date, title, setlistId: _existingId);
          } else {
            await repo.updateEvent(event.id, setlistId: () => _existingId);
          }
        case _Mode.none:
          await repo.createEvent(date, title);
      }
      if (mounted) Navigator.of(context).pop(openEditor);
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final setlists = ref.watch(setlistsProvider);
    final isNewEvent = widget.event == null;
    return AlertDialog(
      title: Text(isNewEvent ? 'Asignar setlist' : 'Setlist de "${widget.event!.title}"'),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(formatDayLong(widget.day, today: ref.watch(todayProvider))),
            const SizedBox(height: 16),
            if (isNewEvent) ...[
              TextFormField(
                key: const Key('event_title'),
                controller: _title,
                decoration: const InputDecoration(labelText: 'Evento'),
                validator: validateEventTitle,
              ),
              const SizedBox(height: 16),
            ],
            SegmentedButton<_Mode>(
              showSelectedIcon: false,
              segments: [
                const ButtonSegment(value: _Mode.create, label: Text('Nuevo')),
                const ButtonSegment(value: _Mode.existing, label: Text('Existente')),
                if (isNewEvent) const ButtonSegment(value: _Mode.none, label: Text('Ninguno')),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() => _mode = s.first),
            ),
            const SizedBox(height: 16),
            if (_mode == _Mode.create)
              TextFormField(
                key: const Key('new_setlist_name'),
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nombre del setlist'),
                validator: validateSetlistName,
              )
            else if (_mode == _Mode.existing)
              setlists.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text(errorMessage(e)),
                data: (list) => DropdownButtonFormField<String>(
                  key: const Key('existing_setlist'),
                  value: _existingId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Setlist'),
                  items: [
                    for (final s in list)
                      DropdownMenuItem(
                        value: s.id,
                        child: Text(s.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (id) => setState(() => _existingId = id),
                  validator: (id) => id == null ? 'Elige un setlist.' : null,
                ),
              )
            else
              const Text('Se agrega el evento sin setlist (por ejemplo, un ensayo).'),
            FormErrorText(_error),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('assign_submit'),
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(_mode == _Mode.create ? 'Crear y agregar alabanzas' : 'Guardar'),
        ),
      ],
    );
  }
}
