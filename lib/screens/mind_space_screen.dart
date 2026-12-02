import 'dart:ui';

import 'package:flutter/material.dart';

import 'mind_space_reader_screen.dart';

const _ink = Color(0xFFF9F7FF);
const _muted = Color(0xFFD7D7F2);

class MindSpaceScreen extends StatefulWidget {
  const MindSpaceScreen({super.key});

  @override
  State<MindSpaceScreen> createState() => _MindSpaceScreenState();
}

class _MindSpaceScreenState extends State<MindSpaceScreen> {
  final TextEditingController _search = TextEditingController();
  String _category = 'All';

  static const _muktikaUpanishads = <String>[
    'Isha',
    'Kena',
    'Katha',
    'Prashna',
    'Mundaka',
    'Mandukya',
    'Taittiriya',
    'Aitareya',
    'Chandogya',
    'Brihadaranyaka',
    'Brahma',
    'Kaivalya',
    'Jabala',
    'Shvetashvatara',
    'Hamsa',
    'Aruneya',
    'Garbha',
    'Narayana',
    'Paramahamsa',
    'Amritabindu',
    'Amritanada',
    'Atharvashiras',
    'Atharvashikha',
    'Maitrayaniya',
    'Kaushitaki',
    'Brihajjabala',
    'Nrisimha Tapaniya',
    'Kalagni Rudra',
    'Maitreya',
    'Subala',
    'Kshurika',
    'Mantrika',
    'Sarvasara',
    'Niralamba',
    'Shukarahasya',
    'Vajrasuchi',
    'Tejobindu',
    'Nada Bindu',
    'Dhyanabindu',
    'Brahmavidya',
    'Yogatattva',
    'Atmabodha',
    'Naradaparivrajaka',
    'Trishikhibrahmana',
    'Sita',
    'Yogachudamani',
    'Nirvana',
    'Mandala-brahmana',
    'Dakshinamurti',
    'Sharabha',
    'Skanda',
    'Mahanarayana',
    'Advayataraka',
    'Rama Rahasya',
    'Rama tapaniya',
    'Vasudeva',
    'Mudgala',
    'Shandilya',
    'Paingala',
    'Bhikshuka',
    'Maha',
    'Sariraka',
    'Yogashikha',
    'Turiyatitavadhuta',
    'Brihat-Sannyasa',
    'Paramahamsa Parivrajaka',
    'Malika',
    'Avyakta',
    'Ekakshara',
    'Annapurna',
    'Surya',
    'Akshi',
    'Adhyatma',
    'Kundika',
    'Savitri',
    'Atma',
    'Pashupatabrahma',
    'Parabrahma',
    'Avadhuta',
    'Tripuratapini',
    'Devi',
    'Tripura',
    'Kathashruti',
    'Bhavana',
    'Rudrahridaya',
    'Yoga-Kundalini',
    'Bhasma',
    'Rudraksha',
    'Ganapati',
    'Darshana',
    'Tarasara',
    'Mahavakya',
    'Pancabrahma',
    'Pranagnihotra',
    'Gopala Tapani',
    'Krishna',
    'Yajnavalkya',
    'Varaha',
    'Shatyayaniya',
    'Hayagriva',
    'Dattatreya',
    'Garuda',
    'Kali-Santarana',
    'Jabali',
    'Saubhagyalakshmi',
    'Sarasvati-rahasya',
    'Bahvricha',
    'Muktika',
  ];

  static const _books = <_MindBook>[
    _MindBook('Rigveda', 'Vedas', 'Four Vedas · Hymns and mandalas', Icons.waves_rounded, Color(0xFF9ED2E5)),
    _MindBook('Yajurveda', 'Vedas', 'Four Vedas · Ritual formulae', Icons.waves_rounded, Color(0xFF9ED2E5)),
    _MindBook('Samaveda', 'Vedas', 'Four Vedas · Melodic chants', Icons.waves_rounded, Color(0xFF9ED2E5)),
    _MindBook('Atharvaveda', 'Vedas', 'Four Vedas · Hymns and prayers', Icons.waves_rounded, Color(0xFF9ED2E5)),
    _MindBook('Vishnu Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Shiva Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Bhagavata Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Brahma Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Padma Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Skanda Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Garuda Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Markandeya Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Agni Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Matsya Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Kurma Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Linga Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Varaha Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Vamana Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Narada Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Brahmavaivarta Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Brahmanda Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Bhavishya Purana', '18 Mahapuranas', 'Mahapurana', Icons.auto_awesome_rounded, Color(0xFFE6A5C5)),
    _MindBook('Bhagavad Gita', 'Itihasa & Wisdom', '18 chapters · 700 verses', Icons.self_improvement_rounded, Color(0xFFA9B8F5)),
    _MindBook('Ramayana', 'Itihasa & Wisdom', 'Seven kandas · Epic', Icons.temple_hindu_rounded, Color(0xFFE9C47D)),
    _MindBook('Mahabharata', 'Itihasa & Wisdom', 'Eighteen parvas · Download pending', Icons.account_balance_rounded, Color(0xFFE5A18C), downloadPending: true),
    _MindBook('Dharmashastra', 'Dharma & Stotras', 'Dharma texts and traditions', Icons.menu_book_rounded, Color(0xFFD8B77B)),
    _MindBook('Stotras & Prayers', 'Dharma & Stotras', 'Hymns, stotras and daily prayers', Icons.local_florist_rounded, Color(0xFFE7B56F)),
    _MindBook('The Bible', 'World Scriptures', 'Old and New Testament collections', Icons.menu_book_rounded, Color(0xFFD8B77B)),
    _MindBook('The Quran', 'World Scriptures', 'Surah and ayah-based reading', Icons.auto_stories_rounded, Color(0xFF8FD4C1)),
    _MindBook('Tripitaka', 'World Scriptures', 'Vinaya, Sutta and Abhidhamma traditions', Icons.spa_rounded, Color(0xFFE7B56F)),
  ];

  static const _categories = [
    'All', 'Vedas', 'Upanishads', '18 Mahapuranas',
    'Itihasa & Wisdom', 'Dharma & Stotras', 'World Scriptures',
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<_MindBook> get _allBooks => [
    ..._books,
    ..._muktikaUpanishads.map((name) => _MindBook(
      '$name Upanishad',
      'Upanishads',
      'Muktika canon · edition verification pending',
      Icons.blur_on_rounded,
      const Color(0xFFC4A7F5),
    )),
  ];

  List<_MindBook> get _visibleBooks {
    final query = _search.text.trim().toLowerCase();
    return _allBooks.where((book) {
      final categoryMatches = _category == 'All' || book.category == _category;
      final queryMatches = query.isEmpty ||
          book.title.toLowerCase().contains(query) ||
          book.category.toLowerCase().contains(query) ||
          book.structure.toLowerCase().contains(query);
      return categoryMatches && queryMatches;
    }).toList();
  }

  void _openBook(_MindBook book) {
    Navigator.push(context, MaterialPageRoute<void>(
      builder: (_) => MindSpaceReaderScreen(
        bookTitle: book.title,
        bookStructure: book.structure,
        sourceUrl: book.sourceUrl,
        sourceEdition: book.sourceEdition,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final books = _visibleBooks;
    return Scaffold(
      backgroundColor: const Color(0xFF11152D),
      body: Stack(children: [
        const Positioned.fill(child: DecoratedBox(
          decoration: BoxDecoration(gradient: RadialGradient(
            center: Alignment(-.8, -.8), radius: 1.5,
            colors: [Color(0xFF41416E), Color(0xFF191D3B), Color(0xFF0D1022)],
          )),
        )),
        SafeArea(child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: Padding(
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
                  const Text('NIGHT RADIO', style: TextStyle(
                    color: _muted, letterSpacing: 2, fontSize: 10, fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 18),
                const Text('Mind Space', style: TextStyle(
                  color: _ink, fontSize: 32, fontWeight: FontWeight.w800)),
                const SizedBox(height: 7),
                const Text('A quieter way to read, listen and return to where you paused.',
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
                          Text('Late Night Radio', style: TextStyle(
                            color: _ink, fontSize: 14, fontWeight: FontWeight.w800)),
                          SizedBox(height: 4),
                          Text('Soft, gentle storytelling · Bengali · English · Hindi',
                            style: TextStyle(color: _muted, fontSize: 11, height: 1.4)),
                        ])),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: _ink, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Search scriptures and books',
                    hintStyle: const TextStyle(color: _muted, fontSize: 12),
                    prefixIcon: const Icon(Icons.search_rounded, color: _muted),
                    filled: true,
                    fillColor: Colors.white.withOpacity(.07),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withOpacity(.13))),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withOpacity(.13))),
                  ),
                ),
                const SizedBox(height: 17),
                const Text('COLLECTIONS', style: TextStyle(
                  color: _muted, letterSpacing: 1.6, fontSize: 10, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                SizedBox(height: 38, child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 7),
                  itemBuilder: (context, index) {
                    final category = _categories[index];
                    final selected = category == _category;
                    return ChoiceChip(
                      label: Text(category),
                      selected: selected,
                      onSelected: (_) => setState(() => _category = category),
                      selectedColor: const Color(0xFF7966C8),
                      backgroundColor: Colors.white.withOpacity(.07),
                      side: BorderSide(color: Colors.white.withOpacity(.14)),
                      labelStyle: TextStyle(color: selected ? Colors.white : _muted, fontSize: 10, fontWeight: FontWeight.w600),
                    );
                  },
                )),
                const SizedBox(height: 15),
                Text('${books.length} titles in this collection', style: const TextStyle(color: _muted, fontSize: 11)),
              ]),
            )),
            if (books.isEmpty)
              const SliverFillRemaining(hasScrollBody: false, child: Center(
                child: Text('No matching books found', style: TextStyle(color: _muted))))
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 34),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: .92,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _BookCard(book: books[index], onTap: () => _openBook(books[index])),
                    childCount: books.length,
                  ),
                ),
              ),
          ],
        )),
      ]),
    );
  }
}

class _MindBook {
  const _MindBook(this.title, this.category, this.structure, this.icon, this.accent, {this.downloadPending = false});
  final String title;
  final String category;
  final String structure;
  final IconData icon;
  final Color accent;
  final bool downloadPending;

  String? get _hreemCode {
    const direct = <String, String>{
      'Rigveda': 'RV',
      'Yajurveda': 'VS',
      'Samaveda': 'SV',
      'Atharvaveda': 'AVŚ',
      'Bhagavad Gita': 'BG',
      'Ramayana': 'Ram',
      'Mahabharata': 'MBh',
      'Dharmashastra': 'Manu',
      'Vishnu Purana': 'ViP',
      'Shiva Purana': 'ŚivP',
      'Bhagavata Purana': 'BhP',
      'Brahma Purana': 'BrP',
      'Padma Purana': 'PadP',
      'Skanda Purana': 'SkP',
      'Garuda Purana': 'GarP',
      'Markandeya Purana': 'MarkP',
      'Agni Purana': 'AP',
      'Matsya Purana': 'MatsP',
      'Kurma Purana': 'KūrmP',
      'Linga Purana': 'LiP',
      'Varaha Purana': 'VarP',
      'Vamana Purana': 'VamP',
      'Narada Purana': 'NarP',
      'Brahmavaivarta Purana': 'BvP',
      'Brahmanda Purana': 'BndP',
      'Bhavishya Purana': 'BhvP',
    };
    if (direct.containsKey(title)) return direct[title];
    if (title.endsWith(' Upanishad')) {
      final name = title.substring(0, title.length - ' Upanishad'.length);
      const upanishads = <String, String>{
        'Isha': 'IsU', 'Kena': 'KeU', 'Katha': 'KaU', 'Prashna': 'PrU',
        'Mundaka': 'MuU', 'Mandukya': 'MaU', 'Taittiriya': 'TU',
        'Aitareya': 'AU', 'Chandogya': 'ChU',
        'Brihadaranyaka': 'BU', 'Maitrayaniya': 'MaiU',
        'Atharvashiras': 'SirUp', 'Brahmabindu': 'BrbUp',
        'Nadabindu': 'NbiUp', 'Garbha': 'GarUp',
      };
      return upanishads[name];
    }
    return null;
  }

  String? get sourceUrl {
    if (title == 'Stotras & Prayers') return 'https://hreem.cc/library';
    if (title == 'The Bible') return 'https://ebible.org/engwebp/';
    if (title == 'The Quran') return 'https://quran.com/';
    if (title == 'Tripitaka') return 'https://suttacentral.net/';
    final code = _hreemCode;
    return code == null ? null : 'https://hreem.cc/library/$code';
  }

  String get sourceEdition {
    if (title == 'Stotras & Prayers') return 'HREEM · browse the source catalogue';
    if (title == 'The Bible') return 'World English Bible · Public domain text';
    if (title == 'The Quran') return 'Quran.com · online reading edition';
    if (title == 'Tripitaka') return 'SuttaCentral · Buddhist text collection';
    if (title == 'Yajurveda') return 'Vājasaneyi Saṃhitā · Śukla Yajurveda';
    return 'HREEM · edition and source licence shown on text page';
  }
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
          const SizedBox(height: 7),
          Row(children: [
            Expanded(child: Text(
              book.downloadPending ? 'Read online · Download pending' : (book.sourceUrl != null ? 'Read online · Source linked' : 'Edition verification pending'),
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: book.downloadPending ? const Color(0xFFFFD69A) : const Color(0xFFD9C8FF), fontSize: 9, fontWeight: FontWeight.w700),
            )),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_forward_rounded, color: Color(0xFFD9C8FF), size: 13),
          ]),
        ]),
      ),
    ),
  );
}
