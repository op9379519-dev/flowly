import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/flowly_button.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_sheet.dart';
import '../../../core/widgets/flowly_swipe_tile.dart';
import '../../../core/widgets/flowly_text_field.dart';

class _ChecklistItem {
  _ChecklistItem({required this.id, required this.text, this.done = false});

  final String id;
  String text;
  bool done;

  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'done': done};

  static _ChecklistItem fromJson(Map<String, dynamic> j) => _ChecklistItem(
    id: j['id'] as String? ?? const Uuid().v4(),
    text: j['text'] as String? ?? '',
    done: j['done'] as bool? ?? false,
  );
}

Future<void> showNoteEditorSheet(
  BuildContext context, {
  Note? existing,
  int? initialFolderId,
  String initialTitle = '',
}) {
  return showFlowlySheet(
    context: context,
    builder: (_) => NoteEditorSheet(
      existing: existing,
      initialFolderId: initialFolderId,
      initialTitle: initialTitle,
    ),
  );
}

class NoteEditorSheet extends ConsumerStatefulWidget {
  const NoteEditorSheet({
    super.key,
    this.existing,
    this.initialFolderId,
    this.initialTitle = '',
  });

  final Note? existing;
  final int? initialFolderId;
  final String initialTitle;

  @override
  ConsumerState<NoteEditorSheet> createState() => _NoteEditorSheetState();
}

class _NoteEditorSheetState extends ConsumerState<NoteEditorSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;
  late final TextEditingController _tagsCtrl;
  final _checkCtrl = TextEditingController();

  int? _folderId;
  late bool _isPinned;
  late bool _isLocked;
  String? _voicePath;
  int _voiceDuration = 0;
  final List<_ChecklistItem> _checklist = [];

  final _recorder = AudioRecorder();
  final _player = AudioPlayer();
  bool _recording = false;
  bool _playing = false;
  int _recordSec = 0;
  Timer? _recTimer;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? widget.initialTitle);
    _bodyCtrl = TextEditingController(text: e?.body ?? '');
    _tagsCtrl = TextEditingController(text: e?.tagsCsv ?? '');
    _folderId = e?.folderId ?? widget.initialFolderId;
    _isPinned = e?.isPinned ?? false;
    _isLocked = e?.isLocked ?? false;
    _voicePath = e?.voiceNotePath;
    _voiceDuration = e?.voiceDurationSec ?? 0;
    if (e != null && e.checklistJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(e.checklistJson) as List<dynamic>;
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            _checklist.add(_ChecklistItem.fromJson(item));
          }
        }
      } catch (_) {}
    }
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
  }

  @override
  void dispose() {
    _recTimer?.cancel();
    _recorder.dispose();
    _player.dispose();
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    _tagsCtrl.dispose();
    _checkCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleRecord() async {
    try {
      if (_recording) {
        _recTimer?.cancel();
        final path = await _recorder.stop();
        setState(() {
          _recording = false;
          if (path != null) {
            _voicePath = path;
            _voiceDuration = _recordSec;
          }
        });
      } else {
        final ok = await _recorder.hasPermission();
        if (!ok) {
          if (mounted) {
            showFlowlyMessage(
              context,
              'Microphone permission required',
              isError: true,
            );
          }
          return;
        }
        final path = await ref.read(fileStorageProvider).newVoiceNotePath();
        await _recorder.start(const RecordConfig(), path: path);
        setState(() {
          _recording = true;
          _recordSec = 0;
        });
        _recTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _recordSec++);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _recording = false);
        showFlowlyMessage(context, 'Recording unavailable: $e', isError: true);
      }
    }
  }

  Future<void> _togglePlay() async {
    if (_voicePath == null) return;
    if (_playing) {
      await _player.stop();
      setState(() => _playing = false);
    } else {
      if (!File(_voicePath!).existsSync()) {
        showFlowlyMessage(context, 'Voice note file missing', isError: true);
        return;
      }
      await _player.play(DeviceFileSource(_voicePath!));
      setState(() => _playing = true);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      if (_recording) await _toggleRecord();
      final db = ref.read(databaseProvider);
      final encodedChecklist = jsonEncode(
        _checklist.map((c) => c.toJson()).toList(),
      );
      if (widget.existing == null) {
        await db.addNote(
          NotesCompanion.insert(
            folderId: Value(_folderId),
            title: Value(_titleCtrl.text.trim()),
            body: Value(_bodyCtrl.text.trim()),
            checklistJson: Value(encodedChecklist),
            tagsCsv: Value(_tagsCtrl.text.trim()),
            voiceNotePath: Value(_voicePath),
            voiceDurationSec: Value(_voiceDuration > 0 ? _voiceDuration : null),
            isPinned: Value(_isPinned),
            isLocked: Value(_isLocked),
          ),
        );
      } else {
        await db.updateNoteById(
          widget.existing!.id,
          NotesCompanion(
            folderId: Value(_folderId),
            title: Value(_titleCtrl.text.trim()),
            body: Value(_bodyCtrl.text.trim()),
            checklistJson: Value(encodedChecklist),
            tagsCsv: Value(_tagsCtrl.text.trim()),
            voiceNotePath: Value(_voicePath),
            voiceDurationSec: Value(_voiceDuration > 0 ? _voiceDuration : null),
            isPinned: Value(_isPinned),
            isLocked: Value(_isLocked),
          ),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final folders = ref.watch(noteFoldersProvider).value ?? const <NoteFolder>[];

    return FlowlySheetContainer(
      title: widget.existing == null ? 'New Note' : 'Edit Note',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _isPinned = !_isPinned);
            },
            icon: Icon(
              _isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              color: _isPinned ? AppColors.warning : null,
            ),
            tooltip: 'Pin note',
          ),
          IconButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _isLocked = !_isLocked);
            },
            icon: Icon(
              _isLocked ? Icons.lock_rounded : Icons.lock_open_outlined,
              color: _isLocked ? AppColors.accent : null,
            ),
            tooltip: 'Lock note',
          ),
          if (widget.existing != null)
            IconButton(
              onPressed: () async {
                await ref
                    .read(databaseProvider)
                    .deleteNoteById(widget.existing!.id);
                if (context.mounted) Navigator.of(context).pop();
              },
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.danger,
              ),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FlowlyTextField(
            controller: _titleCtrl,
            label: 'Title',
            hint: 'Note title...',
            autofocus: widget.existing == null,
          ),
          const SizedBox(height: AppTokens.s12),
          FlowlyTextField(
            controller: _bodyCtrl,
            label: 'Content',
            hint: 'Write freely...',
            maxLines: 6,
            minLines: 3,
          ),
          const SizedBox(height: AppTokens.s12),
          FlowlyTextField(
            controller: _tagsCtrl,
            label: 'Tags (comma separated)',
            hint: 'ideas, client, personal',
            prefixIcon: Icons.tag_rounded,
          ),
          const SizedBox(height: AppTokens.s12),
          if (folders.isNotEmpty) ...[
            Text('Folder', style: context.textStyles.labelMedium),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                FlowlyChip(
                  label: 'None',
                  compact: true,
                  selected: _folderId == null,
                  onTap: () => setState(() => _folderId = null),
                ),
                ...folders.map(
                  (f) => FlowlyChip(
                    label: f.name,
                    color: AppColors.fromHex(f.colorHex),
                    compact: true,
                    selected: _folderId == f.id,
                    onTap: () => setState(() => _folderId = f.id),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.s16),
          ],
          // Voice note recorder
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.cardElevatedColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.borderColor),
            ),
            child: Row(
              children: [
                IconButton.filled(
                  onPressed: _toggleRecord,
                  style: IconButton.styleFrom(
                    backgroundColor: _recording
                        ? AppColors.danger
                        : AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  icon: Icon(_recording ? Icons.stop_rounded : Icons.mic_rounded),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _recording
                        ? 'Recording ${FlowlyDateUtils.formatDuration(_recordSec)}'
                        : _voicePath != null
                        ? 'Voice note (${FlowlyDateUtils.formatDuration(_voiceDuration)})'
                        : 'Tap mic to record voice note',
                    style: context.textStyles.bodySmall?.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                ),
                if (_voicePath != null && !_recording) ...[
                  IconButton(
                    onPressed: _togglePlay,
                    icon: Icon(
                      _playing
                          ? Icons.stop_circle_rounded
                          : Icons.play_circle_fill_rounded,
                      color: AppColors.accent,
                      size: 28,
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() {
                      _voicePath = null;
                      _voiceDuration = 0;
                    }),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppTokens.s16),
          // Checklist
          Text('Checklist', style: context.textStyles.labelMedium),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: FlowlyTextField(
                  controller: _checkCtrl,
                  hint: 'Add checklist item...',
                  onSubmitted: (_) {
                    final t = _checkCtrl.text.trim();
                    if (t.isEmpty) return;
                    _checkCtrl.clear();
                    setState(
                      () => _checklist.add(
                        _ChecklistItem(id: const Uuid().v4(), text: t),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: () {
                  final t = _checkCtrl.text.trim();
                  if (t.isEmpty) return;
                  _checkCtrl.clear();
                  setState(
                    () => _checklist.add(
                      _ChecklistItem(id: const Uuid().v4(), text: t),
                    ),
                  );
                },
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          ..._checklist.asMap().entries.map(
            (e) => CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.accent,
              value: e.value.done,
              onChanged: (v) => setState(() => e.value.done = v ?? false),
              title: Text(
                e.value.text,
                style: TextStyle(
                  decoration: e.value.done ? TextDecoration.lineThrough : null,
                ),
              ),
              secondary: IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () => setState(() => _checklist.removeAt(e.key)),
              ),
            ),
          ),
          const SizedBox(height: AppTokens.s24),
          FlowlyButton(
            label: widget.existing == null ? 'Save Note' : 'Update Note',
            onPressed: _save,
            isLoading: _saving,
            icon: Icons.check_rounded,
          ),
        ],
      ),
    );
  }
}
