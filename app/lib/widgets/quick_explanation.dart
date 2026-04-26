import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../providers/selection_provider.dart';
import '../screens/quran/explore_screen.dart';

class QuickExplanationSheet extends StatefulWidget {
  const QuickExplanationSheet({super.key});

  @override
  State<QuickExplanationSheet> createState() => _QuickExplanationSheetState();
}

class _QuickExplanationSheetState extends State<QuickExplanationSheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadExplanation();
    });
  }

  Future<void> _loadExplanation() async {
    try {
      await context.read<SelectionProvider>().getExplanation(mode: 'quick');
    } catch (e) {
      // Error is handled in provider
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectionProvider = context.watch<SelectionProvider>();

    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Icon(
                      Icons.flash_on,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Quick Explanation',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ExploreScreen(
                              surahNumber: selectionProvider.currentSurah!,
                              ayahNumbers: selectionProvider.selectedAyahsList,
                            ),
                          ),
                        );
                      },
                      child: const Text('Explore More'),
                    ),
                  ],
                ),
              ),

              const Divider(),

              // Content
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  child: _buildContent(theme, selectionProvider),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContent(ThemeData theme, SelectionProvider provider) {
    if (provider.isLoadingExplanation) {
      return _buildShimmer(theme);
    }

    if (provider.error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Could not load explanation',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              provider.error!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _loadExplanation,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final explanation = provider.currentExplanation?.explanation;
    if (explanation == null) {
      return const Center(child: Text('No explanation available'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Ayah reference
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            'Surah ${provider.currentSurah}:${provider.selectedAyahsList.join(", ")}',
            style: TextStyle(
              color: theme.colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Summary
        Text(
          explanation.summary,
          style: theme.textTheme.bodyLarge?.copyWith(
            height: 1.6,
          ),
        ),

        const SizedBox(height: 16),

        // Sources
        if (explanation.sourcesUsed.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            children: explanation.sourcesUsed.map((source) {
              return Chip(
                label: Text(
                  _formatSourceName(source),
                  style: const TextStyle(fontSize: 12),
                ),
                backgroundColor: theme.colorScheme.secondaryContainer,
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildShimmer(ThemeData theme) {
    return Shimmer.fromColors(
      baseColor: theme.colorScheme.surfaceContainerHighest,
      highlightColor: theme.colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 100,
            height: 24,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            height: 16,
            color: Colors.white,
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            height: 16,
            color: Colors.white,
          ),
          const SizedBox(height: 8),
          Container(
            width: 200,
            height: 16,
            color: Colors.white,
          ),
        ],
      ),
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
}
