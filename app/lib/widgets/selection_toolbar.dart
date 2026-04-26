import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/selection_provider.dart';
import '../providers/chat_provider.dart';
import 'quick_explanation.dart';
import '../screens/quran/explore_screen.dart';
import '../screens/chat/chat_screen.dart';

class SelectionToolbar extends StatelessWidget {
  const SelectionToolbar({super.key});

  void _showModeDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => const _ExplainModeSelector(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectionProvider = context.watch<SelectionProvider>();
    final selectedCount = selectionProvider.selectedAyahs.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Selection count
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '$selectedCount selected',
                style: TextStyle(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const Spacer(),

            // Explain button
            FilledButton.icon(
              onPressed: () => _showModeDialog(context),
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Explain'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExplainModeSelector extends StatelessWidget {
  const _ExplainModeSelector();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Choose explanation mode',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 24),

          // Quick Mode
          _ModeCard(
            icon: Icons.flash_on,
            title: 'Quick',
            description: 'Brief summary of the main message',
            onTap: () {
              Navigator.pop(context);
              _showQuickExplanation(context);
            },
          ),

          const SizedBox(height: 12),

          // Explore Mode
          _ModeCard(
            icon: Icons.explore,
            title: 'Explore',
            description: 'Full breakdown with context, lessons, and sources',
            onTap: () {
              Navigator.pop(context);
              _openExploreMode(context);
            },
          ),

          const SizedBox(height: 12),

          // Chat Mode
          _ModeCard(
            icon: Icons.chat,
            title: 'Chat',
            description: 'Ask follow-up questions about these ayahs',
            onTap: () {
              Navigator.pop(context);
              _openChat(context);
            },
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _showQuickExplanation(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => const QuickExplanationSheet(),
    );
  }

  void _openExploreMode(BuildContext context) {
    final selectionProvider = context.read<SelectionProvider>();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExploreScreen(
          surahNumber: selectionProvider.currentSurah!,
          ayahNumbers: selectionProvider.selectedAyahsList,
        ),
      ),
    );
  }

  void _openChat(BuildContext context) {
    final selectionProvider = context.read<SelectionProvider>();
    final chatProvider = context.read<ChatProvider>();

    final surah = selectionProvider.currentSurah!;
    final ayahs = selectionProvider.selectedAyahsList;

    chatProvider.startConversation(surah, ayahs);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          surahNumber: surah,
          ayahNumbers: ayahs,
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
