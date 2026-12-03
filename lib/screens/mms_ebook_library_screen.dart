import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../audio/mms_ebook_repository.dart';
import 'mms_ebook_reader_screen.dart';

class MmsEbookLibraryScreen extends StatefulWidget {
  const MmsEbookLibraryScreen({
    super.key,
    this.resumeCurrentBook = false,
  });

  final bool resumeCurrentBook;
  @override
  State<MmsEbookLibraryScreen> createState() => _MmsEbookLibraryScreenState();
}

class _MmsEbookLibraryScreenState extends State<MmsEbookLibraryScreen> {
  final _repository = MmsEbookRepository();
  final _search = TextEditingController();
  String _language = 'bn', _genre = 'Mystery', _tab = 'Browse';
  List<MmsEbook> _books = [], _downloads = [];
  bool _loading = false;
  bool _loadingMore = false, _hasMoreBooks = false;
  int _cataloguePage = 1;
  String? _error;
  final Set<String> _downloading = {};
  final Map<String, double?> _downloadProgress = {};
  bool _resumeAttempted = false;
  int _searchGeneration = 0;

  static const _genres = ['Mystery', 'Detective', 'Adventure', 'Literature', 'Classics', 'Epics', 'Puranas', 'Vedic Texts', 'Religious Texts', 'Mythology', 'Poetry'];
  String get _query => _search.text.trim().isNotEmpty ? _search.text.trim() : _queryFor(_language, _genre);

  @override
  void initState() {
    super.initState();
    _loadDownloads();
    _searchBooks();
  }

  Future<void> _loadDownloads() async {
    try {
      final items = await _repository.downloads();
      if (mounted) setState(() => _downloads = items);
      if (widget.resumeCurrentBook && !_resumeAttempted) {
        _resumeAttempted = true;
        final preferences = await SharedPreferences.getInstance();
        final currentId = preferences.getString('mms.ebooks.currentBookId');
        MmsEbook? current;
        for (final book in items) {
          if (book.id == currentId) {
            current = book;
            break;
          }
        }
        if (current != null && mounted) {
          await _openBook(current);
        } else if (mounted) {
          _message('No saved Night Radio book is available to resume. Choose a book from the library.');
        }
      }
    } catch (e) {
      if (mounted && widget.resumeCurrentBook) {
        _message('Could not restore the last book: $e');
      }
    }
  }

  Future<void> _searchBooks() async {
    final generation = ++_searchGeneration;
    final language = _language;
    final query = _search.text.trim().isEmpty ? _queryFor(language, _genre) : _search.text.trim();
    setState(() { _loading = true; _loadingMore = false; _cataloguePage = 1; _hasMoreBooks = false; _error = null; _tab = 'Browse'; });
    try {
      final result = await _repository.search(query: query, language: language, page: 1);
      if (!mounted || generation != _searchGeneration) return;
      setState(() { _books = result.books; _hasMoreBooks = result.hasMore; });
    } catch (e) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted && generation == _searchGeneration) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadMoreBooks() async {
    if (_loading || _loadingMore || !_hasMoreBooks || _tab != 'Browse') return;
    final generation = _searchGeneration;
    final language = _language;
    final query = _search.text.trim().isEmpty ? _queryFor(language, _genre) : _search.text.trim();
    final nextPage = _cataloguePage + 1;
    setState(() { _loadingMore = true; _error = null; });
    try {
      final result = await _repository.search(query: query, language: language, page: nextPage);
      if (!mounted || generation != _searchGeneration) return;
      final existing = _books.map((book) => book.id).toSet();
      setState(() {
        _books = [..._books, ...result.books.where((book) => existing.add(book.id))];
        _cataloguePage = nextPage;
        _hasMoreBooks = result.hasMore;
      });
    } catch (e) {
      if (mounted && generation == _searchGeneration) {
        setState(() => _error = 'Could not load more books: ${e.toString().replaceFirst('Exception: ', '')}');
      }
    } finally {
      if (mounted && generation == _searchGeneration) setState(() => _loadingMore = false);
    }
  }

  String _queryFor(String language, String genre) {
    return switch (genre) {
      'Mystery' => language == 'en' ? 'Sherlock Holmes' : (language == 'bn' ? 'রহস্য OR গোয়েন্দা OR উপন্যাস' : 'रहस्य OR जासूसी OR कहानी'),
      'Detective' => language == 'en' ? 'detective fiction Sherlock Holmes' : (language == 'bn' ? 'গোয়েন্দা সাহিত্য রহস্য' : 'जासूसी साहित्य रहस्य'),
      'Adventure' => language == 'en' ? 'adventure stories' : (language == 'bn' ? 'অভিযান গল্প' : 'साहसिक कथा'),
      'Literature' => language == 'en' ? 'literature novels essays' : (language == 'bn' ? 'সাহিত্য উপন্যাস প্রবন্ধ' : 'साहित्य उपन्यास निबंध'),
      'Classics' => language == 'en' ? 'classic literature' : (language == 'bn' ? 'উপন্যাস সাহিত্য' : 'क्लासिक साहित्य'),
      'Epics' => language == 'en' ? 'Mahabharata Ramayana epic' : (language == 'bn' ? 'মহাভারত রামায়ণ মহাকাব্য' : 'महाभारत रामायण महाकाव्य'),
      'Puranas' => language == 'en' ? 'Puranas Bhagavata Purana' : (language == 'bn' ? 'পুরাণ ভাগবত পুরাণ' : 'पुराण भागवत पुराण'),
      'Vedic Texts' => language == 'en' ? 'Vedas Upanishads' : (language == 'bn' ? 'বেদ উপনিষদ' : 'वेद उपनिषद'),
      'Religious Texts' => language == 'en' ? 'religious scripture sacred texts' : (language == 'bn' ? 'ধর্মগ্রন্থ শাস্ত্র' : 'धार्मिक ग्रंथ शास्त्र'),
      'Mythology' => language == 'en' ? 'Mahabharata Ramayana' : (language == 'bn' ? 'মহাভারত OR রামায়ণ OR পুরাণ' : 'महाभारत OR रामायण OR पुराण'),
      _ => language == 'en' ? 'poetry' : (language == 'bn' ? 'কবিতা' : 'कविता'),
    };
  }

  Future<void> _showBookDetails(MmsEbook book) async {
    final shouldOpen = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF202542),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(
                width: 42, height: 4,
                decoration: BoxDecoration(
                  color: Colors.white30,
                  borderRadius: BorderRadius.circular(8),
                ),
              )),
              const SizedBox(height: 20),
              Text(book.title, style: const TextStyle(
                color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800,
              )),
              const SizedBox(height: 7),
              Text(book.author, style: const TextStyle(
                color: Colors.white70, fontSize: 13,
              )),
              const SizedBox(height: 12),
              Text('${book.source} · ${book.language.toUpperCase()}',
                style: const TextStyle(color: Color(0xFF9EDFCB), fontSize: 11)),
              if (book.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(book.description, style: const TextStyle(
                  color: Colors.white70, fontSize: 12, height: 1.5,
                )),
              ],
              const SizedBox(height: 18),
              Text(
                book.isDownloaded
                  ? 'Saved inside MMS. This edition is available offline.'
                  : 'This edition will be saved in MMS private storage for offline reading. Availability and reuse rights depend on the source edition and your location.',
                style: const TextStyle(color: Colors.white54, fontSize: 10, height: 1.45),
              ),
              const SizedBox(height: 18),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                onPressed: () => Navigator.pop(sheetContext, true),
                icon: Icon(book.isDownloaded ? Icons.menu_book_rounded : Icons.download_rounded),
                label: Text(book.isDownloaded ? 'Read book' : 'Download & read'),
              )),
            ],
          ),
        ),
      ),
    );
    if (shouldOpen == true && mounted) await _openBook(book);
  }


  Future<void> _deleteDownload(MmsEbook book) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove downloaded book?'),
        content: Text('“${book.title}” will be removed from MMS storage.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Remove')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.deleteDownload(book);
      await _loadDownloads();
      if (mounted) _message('Book removed from MMS downloads.');
    } catch (error) {
      if (mounted) _message('Could not remove this book: $error');
    }
  }

  Future<void> _openBook(MmsEbook book, {bool autoPlay = false}) async {
    MmsEbook saved = book;
    if (!book.isDownloaded) {
      if (book.source == 'Wikisource' && book.pageId == null) {
        _message('এই এন্ট্রির পড়ার মতো টেক্সট পাওয়া যায়নি। অন্য সংস্করণ খুঁজুন।');
        return;
      }
      setState(() { _downloading.add(book.id); _downloadProgress[book.id] = 0.0; });
      try {
        saved = await _repository.download(book, onProgress: (progress) {
          if (mounted) setState(() => _downloadProgress[book.id] = progress);
        });
        await _loadDownloads();
      } catch (e) {
        _message('Download হয়নি: ' + e.toString().replaceFirst('Exception: ', ''));
        return;
      } finally {
        if (mounted) setState(() {
          _downloading.remove(book.id);
          _downloadProgress.remove(book.id);
        });
      }
    }
    try {
      final text = await _repository.readText(saved);
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute<void>(
        builder: (_) => MmsEbookReaderScreen(book: saved, text: text, autoStartNarration: autoPlay),
      ));
    } catch (e) { _message('বইটি খোলা যায়নি: ' + e.toString()); }
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  void dispose() {
    _searchGeneration++;
    _search.dispose();
    _repository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = _tab == 'Downloads' ? _downloads : _books;
    return Scaffold(
      backgroundColor: const Color(0xFF10142A),
      appBar: AppBar(
        backgroundColor: Colors.transparent, foregroundColor: Colors.white,
        title: const Text('MMS Digital Library', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(tooltip: 'My downloads', onPressed: () => setState(() => _tab = 'Downloads'),
            icon: const Icon(Icons.download_done_rounded)),
        ],
      ),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 12), child: Column(children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(colors: [Color(0xFF35345D), Color(0xFF202945)]),
              border: Border.all(color: Colors.white12),
            ),
            child: const Row(children: [
              Icon(Icons.auto_stories_rounded, color: Color(0xFFFFD69A), size: 30),
              SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('One library. Three languages.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                SizedBox(height: 4),
                Text('Find a book, tap once to save it inside MMS, then read offline.',
                  style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.4)),
              ])),
            ]),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(
              controller: _search, onSubmitted: (_) { setState(() => _tab = 'Browse'); _searchBooks(); },
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search Sherlock Holmes, Mahabharata...',
                hintStyle: const TextStyle(color: Colors.white54, fontSize: 12),
                prefixIcon: const Icon(Icons.search, color: Colors.white70),
                filled: true, fillColor: Colors.white.withOpacity(.07),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            )),
            const SizedBox(width: 8),
            DropdownButton<String>(
              value: _language, dropdownColor: const Color(0xFF252947),
              style: const TextStyle(color: Colors.white, fontSize: 12),
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(value: 'bn', child: Text('বাংলা')),
                DropdownMenuItem(value: 'en', child: Text('EN')),
                DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() { _language = v; _tab = 'Browse'; });
                _searchBooks();
              },
            ),
            IconButton(onPressed: () { setState(() => _tab = 'Browse'); _searchBooks(); },
              icon: const Icon(Icons.search_rounded, color: Color(0xFFFFD69A))),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            _tabChip('Browse'), const SizedBox(width: 8), _tabChip('Downloads'),
            const Spacer(),
            Text(_tab == 'Downloads' ? _downloads.length.toString() + ' saved' : 'FREE TEXTS',
              style: const TextStyle(color: Colors.white54, fontSize: 9, letterSpacing: 1)),
          ]),
          if (_tab == 'Browse') ...[
            const SizedBox(height: 10),
            SizedBox(height: 34, child: ListView(scrollDirection: Axis.horizontal,
              children: _genres.map((genre) => Padding(
                padding: const EdgeInsets.only(right: 7),
                child: ChoiceChip(label: Text(genre), selected: _genre == genre,
                  onSelected: (_) { setState(() { _genre = genre; _tab = 'Browse'; }); _searchBooks(); },
                  selectedColor: const Color(0xFF7966C8),
                  backgroundColor: Colors.white.withOpacity(.07),
                  labelStyle: TextStyle(color: _genre == genre ? Colors.white : Colors.white70, fontSize: 10)),
              )).toList())),
          ],
        ])),
        if (_loading) const LinearProgressIndicator(minHeight: 2),
        if (_error != null)
          Padding(padding: const EdgeInsets.all(16), child: Text(_error!,
            style: const TextStyle(color: Color(0xFFFFB7B7), fontSize: 12))),
        Expanded(child: items.isEmpty && !_loading
          ? Center(child: Padding(padding: const EdgeInsets.all(28), child: Text(
              _tab == 'Downloads' ? 'No downloaded books yet.' : 'No books found. Try another title or language.',
              textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60))))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 28),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final book = items[index];
                final busy = _downloading.contains(book.id);
                final progress = _downloadProgress[book.id];
                return Material(
                  color: Colors.white.withOpacity(.065),
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    leading: Container(width: 44, height: 54,
                      decoration: BoxDecoration(color: const Color(0xFFFFD69A).withOpacity(.13),
                        borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white12)),
                      child: const Icon(Icons.menu_book_rounded, color: Color(0xFFFFD69A))),
                    title: Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                    subtitle: Text(book.author + ' · ' + book.source + '\n' + book.description,
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white60, fontSize: 10, height: 1.4)),
                    trailing: busy
                      ? SizedBox(width: 38, height: 38, child: progress == null
                          ? const CircularProgressIndicator(strokeWidth: 2)
                          : Stack(alignment: Alignment.center, children: [
                              CircularProgressIndicator(value: progress, strokeWidth: 3),
                              Text('${(progress * 100).round()}%', style: const TextStyle(color: Colors.white, fontSize: 8)),
                            ]))
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            tooltip: 'Play this book in Night Radio',
                            onPressed: () => _openBook(book, autoPlay: true),
                            icon: const Icon(Icons.play_circle_fill_rounded, color: Color(0xFFFFD69A)),
                          ),
                          if (_tab == 'Downloads')
                            IconButton(
                              tooltip: 'Remove downloaded book',
                              onPressed: () => _deleteDownload(book),
                              icon: const Icon(Icons.delete_outline_rounded, color: Colors.white70),
                            )
                          else
                            Icon(book.isDownloaded ? Icons.menu_book : Icons.download_rounded,
                              color: const Color(0xFFFFD69A)),
                        ]),
                    onTap: busy ? null : () => _showBookDetails(book),
                  ),
                );
              },
            )),
        if (_tab == 'Browse' && _books.isNotEmpty && (_hasMoreBooks || _loadingMore))
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _loadingMore ? null : _loadMoreBooks,
              icon: _loadingMore
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.expand_more_rounded),
              label: Text(_loadingMore ? 'Loading more titles…' : 'Load more books'),
            ),
          )),
        const Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Text('Sources: Project Gutenberg and Wikisource. Rights vary by edition and country; only use texts confirmed public domain or openly licensed for your location.',
            textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 9, height: 1.35))),
      ]),
    );
  }

  Widget _tabChip(String value) {
    final selected = _tab == value;
    return ChoiceChip(label: Text(value), selected: selected,
      onSelected: (_) => setState(() => _tab = value),
      selectedColor: const Color(0xFF7966C8), backgroundColor: Colors.white.withOpacity(.07),
      labelStyle: TextStyle(color: selected ? Colors.white : Colors.white70, fontSize: 10));
  }
}
