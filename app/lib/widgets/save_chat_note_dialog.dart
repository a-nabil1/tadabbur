import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/chat_provider.dart';
import '../providers/notes_provider.dart';

class SaveChatNoteDialog extends StatefulWidget {
  final int surahNumber;
  final List<int> initialAyahNumbers;

  const SaveChatNoteDialog({
    super.key,
    required this.surahNumber,
    required this.initialAyahNumbers,
  });

  @override
  State<SaveChatNoteDialog> createState() => _SaveChatNoteDialogState();
}

class _SaveChatNoteDialogState extends State<SaveChatNoteDialog> {
  final _contentController = TextEditingController();
  final _ayahInputController = TextEditingController();
  late List<int> _selectedAyahs;
  bool _isGenerating = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedAyahs = List.from(widget.initialAyahNumbers)..sort();
    _generateSummary();
  }

  Future<void> _generateSummary() async {
    try {
      final chatProvider = context.read<ChatProvider>();
      final summary = await chatProvider.generateSummary();
      if (mounted) {
        setState(() {
          _contentController.text = summary;
          _isGenerating = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to generate summary. You can write your own note below.';
          _isGenerating = false;
        });
      }
    }
  }

  void _addAyah() {
    final text = _ayahInputController.text.trim();
    if (text.isEmpty) return;

    // Parse comma-separated ayah numbers
    final numbers = text.split(',').map((s) => int.tryParse(s.trim())).whereType<int>();
    setState(() {
      for (final n in numbers) {
        if (!_selectedAyahs.contains(n)) {
          _selectedAyahs.add(n);
        }
      }
      _selectedAyahs.sort();
      _ayahInputController.clear();
    });
  }

  void _removeAyah(int ayahNumber) {
    if (_selectedAyahs.length <= 1) return; // Keep at least one
    setState(() {
      _selectedAyahs.remove(ayahNumber);
    });
  }

  Future<void> _save() async {
    final content = _contentController.text.trim();
    if (content.isEmpty || _selectedAyahs.isEmpty) return;

    setState(() => _isSaving = true);

    try {
      await context.read<NotesProvider>().createNote(
            surahNumber: widget.surahNumber,
            ayahNumbers: _selectedAyahs,
            noteContent: content,
          );
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Note saved')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _contentController.dispose();
    _ayahInputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Icon(Icons.bookmark_add, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Save to Notes',
                    style: theme.textTheme.titleLarge,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Ayah selection
              Text(
                'Ayahs to associate:',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: _selectedAyahs
                    .map((a) => Chip(
                          label: Text(
                            '${widget.surahNumber}:$a',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                          backgroundColor: theme.colorScheme.primaryContainer,
                          deleteIcon: _selectedAyahs.length > 1
                              ? const Icon(Icons.close, size: 14)
                              : null,
                          onDeleted: _selectedAyahs.length > 1
                              ? () => _removeAyah(a)
                              : null,
                          side: BorderSide.none,
                          visualDensity: VisualDensity.compact,
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ayahInputController,
                      decoration: InputDecoration(
                        hintText: 'Add ayah numbers (e.g. 5, 10)',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      keyboardType: TextInputType.number,
                      onSubmitted: (_) => _addAyah(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: _addAyah,
                    color: theme.colorScheme.primary,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Note content
              Text(
                'Note content:',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              if (_isGenerating)
                Container(
                  height: 150,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 12),
                      Text(
                        'Generating summary...',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: theme.colorScheme.error,
                        fontSize: 12,
                      ),
                    ),
                  ),
                TextField(
                  controller: _contentController,
                  maxLines: 8,
                  decoration: InputDecoration(
                    hintText: 'Write your note...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: (_isSaving || _isGenerating)
                        ? null
                        : _save,
                    child: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save Note'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
