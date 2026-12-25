import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/flowly_button.dart';
import '../../../core/widgets/flowly_card.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_empty_state.dart';
import '../../../core/widgets/flowly_sheet.dart';
import '../../../core/widgets/flowly_swipe_tile.dart';
import '../../../core/widgets/flowly_text_field.dart';
import 'note_editor_sheet.dart';

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _searchCtrl = TextEditingController();
  int? _selectedFolderId;
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _addFolder() async {
    final ctrl = TextEditingController();
    await showFlowlySheet(
      context: context,
      builder: (ctx) => FlowlySheetContainer(
        title: 'New Folder',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FlowlyTextField(
              controller: ctrl,
              label: 'Folder name',
              hint: 'e.g. Client Briefs',
              autofocus: true,
            ),
            const SizedBox(height: AppTokens.s20),
            FlowlyButton(
              label: 'Create Folder',
              onPressed: () async {
                if (ctrl.text.trim().isEmpty) return;
                await ref
                    .read(databaseProvider)
                    .addNoteFolder(ctrl.text.trim());
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
  }

  Future<void> _openNote(Note note) async {
    if (note.isLocked && !ref.read(unlockedNotesProvider).contains(note.id)) {
      final auth = ref.read(authServiceProvider);
      final supported = await auth.isDeviceSupported();
      if (!supported) {
        if (mounted) {
          showFlowlyMessage(
            context,
            'Set up device PIN or biometric to open locked notes',
            isError: true,
          );
        }
        return;
      }
      final ok = await auth.authenticate(
        reason: 'Unlock "${note.title.isNotEmpty ? note.title : 'private note'}"',
      );
      if (!ok) return;
      ref.read(unlockedNotesProvider.notifier).unlock(note.id);
    }
    if (mounted) {
      await showNoteEditorSheet(context, existing: note);
    }
  }

  @override
  Widget build(BuildContext context) {
    final folders = ref.watch(noteFoldersProvider).value ?? const <NoteFolder>[];
    final allNotes = ref.watch(notesProvider).value ?? const <Note>[];
    final unlockedIds = ref.watch(unlockedNotesProvider);

    final q = _query.trim().toLowerCase();
    final filtered = allNotes.where((n) {
      if (_selectedFolderId != null && n.folderId != _selectedFolderId) {
        return false;
      }
      if (q.isEmpty) return true;
      final inTitle = n.title.toLowerCase().contains(q);
      final inTags = n.tagsCsv.toLowerCase().contains(q);
      if (n.isLocked && !unlockedIds.contains(n.id)) return inTitle || inTags;
      return inTitle ||
          inTags ||
          n.body.toLowerCase().contains(q) ||
          n.checklistJson.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes'),
        actions: [
          IconButton(
            onPressed: _addFolder,
            icon: const Icon(Icons.create_new_folder_outlined),
            tooltip: 'New Folder',
          ),
          IconButton(
            onPressed: () =>
                showNoteEditorSheet(context, initialFolderId: _selectedFolderId),
            icon: const Icon(Icons.note_add_outlined),
            tooltip: 'New Note',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: AppTokens.screenPadding,
            child: FlowlyTextField(
              controller: _searchCtrl,
              hint: 'Search title, tags, notes...',
              prefixIcon: Icons.search_rounded,
              onChanged: (v) => setState(() => _query = v),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: AppTokens.s12),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: AppTokens.screenPadding,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FlowlyChip(
                    label: 'All',
                    compact: true,
                    selected: _selectedFolderId == null,
                    onTap: () => setState(() => _selectedFolderId = null),
                  ),
                ),
                ...folders.map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FlowlyChip(
                      label: f.name,
                      color: AppColors.fromHex(f.colorHex),
                      compact: true,
                      selected: _selectedFolderId == f.id,
                      onTap: () => setState(() => _selectedFolderId = f.id),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.s12),
          Expanded(
            child: filtered.isEmpty
                ? FlowlyEmptyState(
                    icon: Icons.sticky_note_2_outlined,
                    title: 'No notes found',
                    message:
                        'Capture ideas, checklists, voice notes, or lock private thoughts.',
                    actionLabel: 'New Note',
                    onAction: () => showNoteEditorSheet(
                      context,
                      initialFolderId: _selectedFolderId,
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppTokens.s16,
                      0,
                      AppTokens.s16,
                      AppTokens.s32,
                    ),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final note = filtered[i];
                      final isHidden =
                          note.isLocked && !unlockedIds.contains(note.id);
                      var checkCount = 0;
                      if (!isHidden && note.checklistJson != '[]') {
                        try {
                          checkCount =
                              (jsonDecode(note.checklistJson) as List).length;
                        } catch (_) {}
                      }
                      final tags = note.tagsCsv
                          .split(',')
                          .map((s) => s.trim())
                          .where((s) => s.isNotEmpty)
                          .toList();

                      return FlowlySwipeTile(
                        tileKey: ValueKey('note_${note.id}'),
                        onDelete: () =>
                            ref.read(databaseProvider).deleteNoteById(note.id),
                        child: FlowlyCard(
                          onTap: () => _openNote(note),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (note.isPinned) ...[
                                    const Icon(
                                      Icons.push_pin_rounded,
                                      size: 16,
                                      color: AppColors.warning,
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  if (note.isLocked) ...[
                                    const Icon(
                                      Icons.lock_rounded,
                                      size: 16,
                                      color: AppColors.accent,
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Expanded(
                                    child: Text(
                                      note.title.isNotEmpty
                                          ? note.title
                                          : 'Untitled note',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.textStyles.titleSmall,
                                    ),
                                  ),
                                  Text(
                                    FlowlyDateUtils.friendlyDate(note.updatedAt),
                                    style: context.textStyles.labelSmall,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              if (isHidden)
                                Text(
                                  'Locked content • Tap to unlock with biometrics/PIN',
                                  style: context.textStyles.bodySmall?.copyWith(
                                    fontStyle: FontStyle.italic,
                                  ),
                                )
                              else if (note.body.isNotEmpty)
                                Text(
                                  note.body,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.textStyles.bodySmall,
                                ),
                              if (tags.isNotEmpty ||
                                  note.voiceNotePath != null ||
                                  checkCount > 0) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    if (note.voiceNotePath != null)
                                      const FlowlyBadge(
                                        label: 'Voice note',
                                        color: AppColors.primary,
                                        icon: Icons.mic_rounded,
                                      ),
                                    if (checkCount > 0)
                                      FlowlyBadge(
                                        label: '$checkCount items',
                                        color: AppColors.accent,
                                        icon: Icons.checklist_rounded,
                                      ),
                                    ...tags.map(
                                      (t) => FlowlyBadge(
                                        label: '#$t',
                                        color: AppColors.info,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
