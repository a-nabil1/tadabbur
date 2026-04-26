import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../providers/selection_provider.dart';
import '../providers/notes_provider.dart';
import '../models/ayah.dart';

class AyahTile extends StatelessWidget {
  final Ayah ayah;
  final int surahNumber;

  const AyahTile({
    super.key,
    required this.ayah,
    required this.surahNumber,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectionProvider = context.watch<SelectionProvider>();
    final notesProvider = context.watch<NotesProvider>();

    final isSelected = selectionProvider.isSelected(ayah.ayahNumber);
    final hasNote = notesProvider.hasNote(surahNumber, ayah.ayahNumber);
    final isSelectionMode = selectionProvider.isSelectionMode;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      clipBehavior: Clip.antiAlias,
      color: isSelected
          ? theme.colorScheme.primaryContainer.withOpacity(0.5)
          : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left accent border for annotated ayahs
            if (hasNote)
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.tertiary,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                  ),
                ),
              ),
            // Main content
            Expanded(
              child: InkWell(
                onTap: () {
                  if (isSelectionMode) {
                    selectionProvider.toggleAyah(ayah.ayahNumber);
                  }
                },
                onLongPress: () {
                  if (!isSelectionMode) {
                    selectionProvider.startSelection(
                        surahNumber, ayah.ayahNumber);
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Ayah number, note indicator, and select button
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              '${ayah.ayahNumber}',
                              style: TextStyle(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          if (hasNote) ...[
                            const SizedBox(width: 8),
                            Icon(
                              Icons.bookmark,
                              size: 16,
                              color: theme.colorScheme.tertiary,
                            ),
                          ],
                          const Spacer(),
                          // Selection checkbox or select button
                          if (isSelectionMode)
                            Icon(
                              isSelected
                                  ? Icons.check_circle
                                  : Icons.circle_outlined,
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outline,
                            )
                          else
                            IconButton(
                              icon: const Icon(Icons.check_circle_outline,
                                  size: 20),
                              tooltip: 'Select ayah',
                              onPressed: () {
                                selectionProvider.startSelection(
                                    surahNumber, ayah.ayahNumber);
                              },
                              visualDensity: VisualDensity.compact,
                              color: theme.colorScheme.outline,
                            ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Arabic text
                      Text(
                        ayah.arabicText,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: GoogleFonts.amiri(
                          fontSize: 24,
                          height: 2,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Divider
                      Divider(color: theme.colorScheme.outlineVariant),

                      const SizedBox(height: 8),

                      // Translation
                      Text(
                        ayah.translation,
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.6,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
