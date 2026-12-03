import 'dart:ui';

import 'mind_space_reader_screen.dart';

import 'package:flutter/material.dart';

const _ink = Color(0xFFF9F7FF);
const _muted = Color(0xFFD7D7F2);
const _violet = Color(0xFF9A83F5);

class MindSpaceScreen extends StatelessWidget {
  const MindSpaceScreen({super.key});

  static const _books = <_MindBook>[
    _MindBook('The Bible', 'Scripture', 'Old and New Testament collections', Icons.menu_book_rounded, Color(0xFFD8B77B)),
    _MindBook('The Quran', 'Scripture', 'Surah and ayah-based reading structure', Icons.auto_stories_rounded, Color(0xFF8FD4C1)),
    _MindBook('Tripitaka', 'Buddhist texts', 'Vinaya, Sutta and Abhidhamma traditions', Icons.spa_rounded, Color(0xFFE7B56F)),
    _MindBook('Mahabharata', 'Indian epic', 'Parvas and their internal sections', Icons.account_balance_rounded, Color(0xFFE5A18C)),
    _MindBook('Ramayana', 'Indian epic', 'Kandas and narrative sections', Icons.temple_hindu_rounded, Color(0xFFE9C47D)),
    _MindBook('Bhagavad Gita', 'Wisdom', 'Chapters and verses', Icons.self_improvement_rounded, Color(0xFFA9B8F5)),
    _MindBook('Chanakya Neeti', 'Wisdom', 'Thematic teachings and chapters', Icons.lightbulb_outline_rounded, Color(0xFFE3C18B)),
    _MindBook('The Vedas', 'Vedic knowledge', 'Rig, Sama, Yajur and Atharva Veda', Icons.waves_rounded, Color(0xFF9ED2E5)),
    _MindBook('Upanishads', 'Vedic knowledge', 'Individual Upanishad collections', Icons.blur_on_rounded, Color(0xFFC4A7F5)),
    _MindBook('The Puranas', 'Vedic knowledge', 'Individual Purana collections', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Dhammapada', 'Buddhist wisdom', 'Verses arranged by chapter', Icons.local_florist_rounded, Color(0xFF9BCBAA)),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF11152D),
      body: Stack(
        children: [
          const Positioned.fill(child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(center: Alignment(-.8, -.8), radius: 1.5,
                colors: [Color(0xFF41416E), Color(0xFF191D3B), Color(0xFF0D1022)]),
            ),
          )),
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        IconButton(
                          onPressed: () => Navigator.maybePop(context),
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _ink),
                        ),
                        const Spacer(),
                        const Icon(Icons.nights_stay_rounded, color: Color(0xFFE7D5A6)),
                        const SizedBox(width: 8),
                        const Text('NIGHT RADIO', style: TextStyle(color: _muted, letterSpacing: 2, fontSize: 10, fontWeight: FontWeight.w800)),
                      ]),
                      const SizedBox(height: 18),
                      const Text('Mind Space', style: TextStyle(color: _ink, fontSize: 32, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 7),
                      const Text('A quieter way to listen, reflect and return to the page where you paused.',
                        style: TextStyle(color: _muted, fontSize: 13, height: 1.5)),
                      const SizedBox(height: 18),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(.09),
                              border: Border.all(color: Colors.white.withOpacity(.16)),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: const Row(children: [
                              Icon(Icons.headphones_rounded, color: Color(0xFFE7D5A6), size: 30),
                              SizedBox(width: 13),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('Night Radio listening', style: TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w800)),
                                SizedBox(height: 4),
                                Text('Calm narration · gentle ambient sound · sleep timer · saved bookmark',
                                  style: TextStyle(color: _muted, fontSize: 11, height: 1.4)),
                              ])),
                            ]),
                          ),
                        ),
                      ),
                      const SizedBox(height: 23),
                      const Text('EXPLORE THE LIBRARY', style: TextStyle(color: _muted, letterSpacing: 1.6, fontSize: 10, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 34),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: .92,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final book = _books[index];
                        return _BookCard(book: book, onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => MindSpaceReaderScreen(bookTitle: book.title, bookStructure: book.structure))));
                      },
                      childCount: _books.length,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showBookInfo(BuildContext context, _MindBook book) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF252947),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 26),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(book.icon, color: book.accent, size: 30),
              const SizedBox(width: 12),
              Expanded(child: Text(book.title, style: const TextStyle(color: _ink, fontSize: 21, fontWeight: FontWeight.w800))),
            ]),
            const SizedBox(height: 10),
            Text(book.structure, style: const TextStyle(color: _muted, fontSize: 12)),
            const SizedBox(height: 18),
            const Text('Reading edition is being prepared', style: TextStyle(color: _ink, fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 7),
            const Text('This title will become listenable after its text edition, translation rights and source details are verified. We will not show a play button until the reading content is ready.',
              style: TextStyle(color: _muted, height: 1.5, fontSize: 12)),
            const SizedBox(height: 18),
            Align(alignment: Alignment.centerRight, child: TextButton(
              onPressed: () => Navigator.pop(sheetContext),
              child: const Text('Close'),
            )),
          ]),
        ),
      ),
    );
  }
}

class _MindBook {
  const _MindBook(this.title, this.category, this.structure, this.icon, this.accent);
  final String title;
  final String category;
  final String structure;
  final IconData icon;
  final Color accent;
}

class _BookCard extends StatelessWidget {
  const _BookCard({required this.book, required this.onTap});
  final _MindBook book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white.withOpacity(.075),
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withOpacity(.14)),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [book.accent.withOpacity(.18), Colors.white.withOpacity(.025)]),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 48, height: 58,
            decoration: BoxDecoration(
              color: book.accent.withOpacity(.17),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: book.accent.withOpacity(.45)),
            ),
            child: Icon(book.icon, color: book.accent, size: 27),
          ),
          const Spacer(),
          Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _ink, fontSize: 15, height: 1.2, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text(book.category, style: const TextStyle(color: _muted, fontSize: 10)),
          const SizedBox(height: 8),
          const Row(children: [
            Text('Explore book', style: TextStyle(color: Color(0xFFD9C8FF), fontSize: 10, fontWeight: FontWeight.w700)),
            SizedBox(width: 5),
            Icon(Icons.arrow_forward_rounded, color: Color(0xFFD9C8FF), size: 13),
          ]),
        ]),
      ),
    ),
  );
}
