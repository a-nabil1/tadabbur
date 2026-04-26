import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../providers/quran_provider.dart';
import '../../providers/selection_provider.dart';
import '../../providers/notes_provider.dart';
import '../../models/ayah.dart';
import '../../widgets/ayah_tile.dart';
import '../../widgets/selection_toolbar.dart';

class SurahScreen extends StatefulWidget {
  final int surahNumber;
  final int? scrollToAyah;

  const SurahScreen({
    super.key,
    required this.surahNumber,
    this.scrollToAyah,
  });

  @override
  State<SurahScreen> createState() => _SurahScreenState();
}

class _SurahScreenState extends State<SurahScreen> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _ayahKeys = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final quranProvider = context.read<QuranProvider>();
    final notesProvider = context.read<NotesProvider>();

    await quranProvider.loadAyahs(widget.surahNumber);
    await notesProvider.loadNotesForSurah(widget.surahNumber);

    // Scroll to specific ayah if requested
    if (widget.scrollToAyah != null) {
      _scrollToAyah(widget.scrollToAyah!);
    }
  }

  void _scrollToAyah(int ayahNumber) {
    final key = _ayahKeys[ayahNumber];
    if (key?.currentContext != null) {
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectionProvider = context.watch<SelectionProvider>();

    return PopScope(
      canPop: !selectionProvider.isSelectionMode,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && selectionProvider.isSelectionMode) {
          selectionProvider.clearSelection();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Consumer<QuranProvider>(
            builder: (context, provider, _) {
              final surah = provider.currentSurah;
              if (surah == null) return const Text('Loading...');
              return Column(
                children: [
                  Text(surah.nameEnglish),
                  Text(
                    surah.nameArabic,
                    style: GoogleFonts.amiri(
                      fontSize: 14,
                    ),
                  ),
                ],
              );
            },
          ),
          actions: [
            if (selectionProvider.isSelectionMode)
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => selectionProvider.clearSelection(),
              ),
          ],
        ),
        body: Consumer<QuranProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            final ayahs = provider.getAyahs(widget.surahNumber);

            if (ayahs.isEmpty) {
              return const Center(child: Text('No ayahs found'));
            }

            return Stack(
              children: [
                ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.only(
                    bottom: selectionProvider.isSelectionMode ? 100 : 16,
                  ),
                  itemCount: ayahs.length,
                  itemBuilder: (context, index) {
                    final ayah = ayahs[index];
                    _ayahKeys[ayah.ayahNumber] = GlobalKey();

                    return AyahTile(
                      key: _ayahKeys[ayah.ayahNumber],
                      ayah: ayah,
                      surahNumber: widget.surahNumber,
                    );
                  },
                ),
                if (selectionProvider.isSelectionMode)
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: SelectionToolbar(),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
