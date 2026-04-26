import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';

import '../../providers/selection_provider.dart';
import '../../providers/notes_provider.dart';
import '../../providers/chat_provider.dart';
import '../../models/explanation.dart';
import '../../widgets/add_note_dialog.dart';
import '../chat/chat_screen.dart';

class ExploreScreen extends StatefulWidget {
  final int surahNumber;
  final List<int> ayahNumbers;

  const ExploreScreen({
    super.key,
    required this.surahNumber,
    required this.ayahNumbers,
  });

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadExplanation();
    });
  }

  Future<void> _loadExplanation() async {
    try {
      await context.read<SelectionProvider>().getExplanation(mode: 'explore');
    } catch (e) {
      // Error handled in provider
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectionProvider = context.watch<SelectionProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Explore ${widget.surahNumber}:${_formatAyahRange()}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat_outlined),
            onPressed: () => _openChat(context),
            tooltip: 'Ask questions',
          ),
          IconButton(
            icon: const Icon(Icons.note_add),
            onPressed: () => _showAddNoteDialog(context),
            tooltip: 'Add note',
          ),
        ],
      ),
      body: _buildBody(theme, selectionProvider),
    );
  }

  String _formatAyahRange() {
    if (widget.ayahNumbers.length == 1) {
      return '${widget.ayahNumbers.first}';
    }

    final sorted = List<int>.from(widget.ayahNumbers)..sort();
    bool isConsecutive = true;
    for (int i = 1; i < sorted.length; i++) {
      if (sorted[i] != sorted[i - 1] + 1) {
        isConsecutive = false;
        break;
      }
    }

    if (isConsecutive) {
      return '${sorted.first}-${sorted.last}';
    }
    return sorted.join(', ');
  }

  Widget _buildBody(ThemeData theme, SelectionProvider provider) {
    if (provider.isLoadingExplanation) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Could not load explanation',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                provider.error!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _loadExplanation,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final explanation = provider.currentExplanation?.explanation;
    if (explanation == null) {
      return const Center(child: Text('No explanation available'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSection(
            theme,
            icon: Icons.summarize,
            title: 'Summary',
            child: Text(
              explanation.summary,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
            ),
          ),

          if (explanation.contextOfRevelation != null) ...[
            const SizedBox(height: 24),
            _buildSection(
              theme,
              icon: Icons.history,
              title: 'Context of Revelation',
              child: Text(
                explanation.contextOfRevelation!,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
              ),
            ),
          ],

          if (explanation.keyLessons.isNotEmpty) ...[
            const SizedBox(height: 24),
            _buildSection(
              theme,
              icon: Icons.lightbulb_outline,
              title: 'Key Lessons',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: explanation.keyLessons.map((lesson) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.arrow_right,
                          color: theme.colorScheme.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            lesson,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],

          if (explanation.relatedHadith.isNotEmpty) ...[
            const SizedBox(height: 24),
            _buildSection(
              theme,
              icon: Icons.format_quote,
              title: 'Related Hadith',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: explanation.relatedHadith.map((hadith) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                      border: Border(
                        left: BorderSide(
                          color: theme.colorScheme.primary,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Text(
                      hadith,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],

          if (explanation.scholarlyDifferences != null) ...[
            const SizedBox(height: 24),
            _buildSection(
              theme,
              icon: Icons.compare_arrows,
              title: 'Scholarly Perspectives',
              child: Text(
                explanation.scholarlyDifferences!,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Sources
          _buildSection(
            theme,
            icon: Icons.source,
            title: 'Sources',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: explanation.sourcesUsed.map((source) {
                return Chip(
                  avatar: Icon(
                    Icons.book,
                    size: 16,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                  label: Text(_formatSourceName(source)),
                  backgroundColor: theme.colorScheme.secondaryContainer,
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSection(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        child,
      ],
    );
  }

  String _formatSourceName(String source) {
    switch (source) {
      case 'ibn-kathir':
        return 'Ibn Kathir';
      case 'jalalayn':
        return 'Jalalayn';
      case 'saadi':
        return "Sa'di";
      default:
        return source;
    }
  }

  void _openChat(BuildContext context) {
    final chatProvider = context.read<ChatProvider>();
    chatProvider.startConversation(widget.surahNumber, widget.ayahNumbers);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          surahNumber: widget.surahNumber,
          ayahNumbers: widget.ayahNumbers,
        ),
      ),
    );
  }

  void _showAddNoteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddNoteDialog(
        surahNumber: widget.surahNumber,
        ayahNumbers: widget.ayahNumbers,
        initialContent: context.read<SelectionProvider>()
            .currentExplanation?.explanation.summary,
      ),
    );
  }
}
