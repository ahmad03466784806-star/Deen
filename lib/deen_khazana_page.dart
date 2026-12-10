import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'hadith_library_service.dart';

const Color _deep = Color(0xFF062F2D);
const Color _green = Color(0xFF0A403B);
const Color _gold = Color(0xFFD9B66F);
const Color _cream = Color(0xFFF4F0E6);

class DeenKhazanaPage extends StatefulWidget {
  const DeenKhazanaPage({super.key});

  @override
  State<DeenKhazanaPage> createState() => _DeenKhazanaPageState();
}

class _DeenKhazanaPageState extends State<DeenKhazanaPage> {
  final _search = TextEditingController();
  late Future<Map<String, HadithBook>> _books =
      HadithLibraryService.instance.loadBooks();

  Future<void> _openSavedBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('hadith_bookmarks') ?? <String>[];
    final books = await _books;
    final entries = <({HadithBook book, int section, int number})>[];

    for (final key in saved) {
      final parts = key.split(':');
      if (parts.length != 2) continue;
      final book = books[parts[0]];
      final number = int.tryParse(parts[1]);
      if (book == null || number == null) continue;
      for (final entry in book.sectionDetails.entries) {
        final first = int.tryParse(
          entry.value['hadithnumber_first']?.toString() ?? '',
        );
        final last = int.tryParse(
          entry.value['hadithnumber_last']?.toString() ?? '',
        );
        if (first != null && last != null &&
            number >= first && number <= last) {
          entries.add((book: book, section: entry.key, number: number));
          break;
        }
      }
    }

    if (!mounted) return;
    if (entries.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Abhi koi Hadith bookmark save nahi hai.')),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _green,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .72,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(18),
                child: Text('Saved Hadith bookmarks',
                    style: TextStyle(color: _cream, fontSize: 19,
                        fontWeight: FontWeight.bold)),
              ),
              Expanded(
                child: ListView(
                  children: entries.map((entry) => ListTile(
                    leading: const Icon(Icons.bookmark, color: _gold),
                    title: Text(entry.book.title,
                        style: const TextStyle(color: _cream)),
                    subtitle: Text('Hadith ${entry.number}',
                        style: const TextStyle(color: Colors.white70)),
                    trailing: const Icon(Icons.arrow_forward, color: _gold),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      Navigator.push(context, MaterialPageRoute(
                        builder: (_) => HadithSectionPage(
                          book: entry.book,
                          sectionNumber: entry.section,
                          startNumber: entry.number,
                        ),
                      ));
                    },
                  )).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _deep,
      appBar: AppBar(
        title: const Text('Deen ka Khazana'),
        backgroundColor: _deep,
        foregroundColor: _cream,
        actions: [
          IconButton(
            tooltip: 'Saved Hadith bookmarks',
            onPressed: _openSavedBookmarks,
            icon: const Icon(Icons.bookmarks_outlined),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, HadithBook>>(
        future: _books,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: _gold));
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return _ErrorView(
              message: 'Hadith books load nahi ho sakin. Internet check karein.',
              retry: () => setState(
                () => _books = HadithLibraryService.instance.loadBooks(),
              ),
            );
          }
          final query = _search.text.trim().toLowerCase();
          final books = snapshot.data!.values.where((book) =>
              query.isEmpty ||
              book.title.toLowerCase().contains(query) ||
              book.id.contains(query)).toList();

          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _green,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _gold.withValues(alpha: .35)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('احادیثِ مبارکہ',
                        textDirection: TextDirection.rtl,
                        style: TextStyle(color: _gold, fontSize: 26, height: 1.8)),
                    SizedBox(height: 8),
                    Text('Authentic Hadith Library',
                        style: TextStyle(color: _cream, fontSize: 20, fontWeight: FontWeight.bold)),
                    SizedBox(height: 6),
                    Text('Arabic matn • Urdu tarjuma • English translation',
                        style: TextStyle(color: _cream, height: 1.5)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(color: _cream),
                decoration: InputDecoration(
                  hintText: 'Search collection',
                  hintStyle: TextStyle(color: _cream.withValues(alpha: .55)),
                  prefixIcon: const Icon(Icons.search, color: _gold),
                  filled: true,
                  fillColor: _green,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text('Sahih collections',
                  style: TextStyle(color: _gold, fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              for (final book in books) ...[
                _CollectionCard(
                  title: book.title,
                  arabic: book.id == 'bukhari' ? 'صحيح البخاري' : 'صحيح مسلم',
                  subtitle: book.id == 'bukhari'
                      ? 'Imam Muhammad ibn Isma‘il al-Bukhari (رحمه الله)'
                      : 'Imam Muslim ibn al-Hajjaj (رحمه الله)',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => HadithBookPage(book: book)),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (books.isEmpty)
                const Text('Koi collection nahi mili.', style: TextStyle(color: _cream)),
              const SizedBox(height: 12),
              const Text(
                'Kitab → bab → hadith. Har riwayat mein Arabic, Urdu aur English matn, copy/share, bookmarks, text zoom aur chapter offline cache available hai.',
                style: TextStyle(color: _cream, fontSize: 12, height: 1.6),
              ),
              const SizedBox(height: 8),
              Text(
                'Data source: fawazahmed0/hadith-api. English editions list Muhammad Muhsin Khan (Bukhari) and Abdul Hamid Siddiqui (Muslim). Urdu edition metadata does not identify its translator; this is disclosed in the reader.',
                style: TextStyle(color: _cream.withValues(alpha: .65), fontSize: 11, height: 1.5),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CollectionCard extends StatelessWidget {
  final String title;
  final String arabic;
  final String subtitle;
  final VoidCallback onTap;

  const _CollectionCard({
    required this.title,
    required this.arabic,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: _green,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: _gold,
                  child: Icon(Icons.menu_book, color: _deep),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(color: _cream, fontSize: 17, fontWeight: FontWeight.bold)),
                      Text(arabic, textDirection: TextDirection.rtl, style: const TextStyle(color: _gold, fontSize: 19)),
                      Text(subtitle, style: TextStyle(color: _cream.withValues(alpha: .7), fontSize: 11)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: _gold),
              ],
            ),
          ),
        ),
      );
}

class HadithBookPage extends StatefulWidget {
  final HadithBook book;
  const HadithBookPage({super.key, required this.book});

  @override
  State<HadithBookPage> createState() => _HadithBookPageState();
}

class _HadithBookPageState extends State<HadithBookPage> {
  final _search = TextEditingController();
  String _lastRead = '';
  bool _downloadingBook = false;
  int _downloadedSections = 0;
  int _totalSections = 0;
  int _cachedSections = 0;

  @override
  void initState() {
    super.initState();
    _loadLastRead();
    _loadOfflineStatus();
  }

  Future<void> _loadOfflineStatus() async {
    final count = await HadithLibraryService.instance.cachedSectionCount(widget.book.id);
    if (mounted) setState(() => _cachedSections = count);
  }

  Future<void> _downloadBookOffline() async {
    if (_downloadingBook) return;
    setState(() {
      _downloadingBook = true;
      _downloadedSections = 0;
      _totalSections = widget.book.sections.length;
    });
    try {
      await HadithLibraryService.instance.downloadWholeBook(
        widget.book,
        onProgress: (completed, total) {
          if (mounted) setState(() {
            _downloadedSections = completed;
            _totalSections = total;
          });
        },
      );
      if (mounted) {
        setState(() => _cachedSections = _totalSections);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Collection ke tamam chapters offline save ho gaye.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download mukammal nahi hua. Internet check karein aur dobara koshish karein. $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _downloadingBook = false);
    }
  }

  Future<void> _loadLastRead() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    if (prefs.getString('hadith_last_book') == widget.book.id) {
      setState(() => _lastRead = prefs.getString('hadith_last_location') ?? '');
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openSection(int section, {int startNumber = 0}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HadithSectionPage(
          book: widget.book,
          sectionNumber: section,
          startNumber: startNumber,
        ),
      ),
    ).then((_) => _loadLastRead());
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final sections = widget.book.sections.entries.where((entry) =>
        query.isEmpty ||
        entry.value.toLowerCase().contains(query) ||
        entry.key.toString() == query).toList();

    return Scaffold(
      backgroundColor: _deep,
      appBar: AppBar(title: Text(widget.book.title), backgroundColor: _deep, foregroundColor: _cream),
      body: Column(
        children: [
          if (_lastRead.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Card(
                color: _green,
                child: ListTile(
                  leading: const Icon(Icons.bookmark, color: _gold),
                  title: const Text('Continue reading', style: TextStyle(color: _cream, fontWeight: FontWeight.bold)),
                  subtitle: Text(_lastRead, style: const TextStyle(color: Colors.white70)),
                  trailing: const Icon(Icons.arrow_forward, color: _gold),
                  onTap: () async {
                    final prefs = await SharedPreferences.getInstance();
                    final section = prefs.getInt('hadith_last_section');
                    final number = prefs.getInt('hadith_last_number') ?? 0;
                    if (section != null && mounted) {
                      _openSection(section, startNumber: number);
                    }
                  },
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
            child: Card(
              color: _green,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.download_for_offline_outlined, color: _gold),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Offline chapters: $_cachedSections / ${widget.book.sections.length}',
                          style: const TextStyle(color: _cream, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ]),
                    if (_downloadingBook) ...[
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: _totalSections == 0 ? null : _downloadedSections / _totalSections,
                        color: _gold,
                        backgroundColor: Colors.white12,
                      ),
                      const SizedBox(height: 5),
                      Text('Downloading $_downloadedSections / $_totalSections chapters',
                          style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    ],
                    const SizedBox(height: 9),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _downloadingBook ? null : _downloadBookOffline,
                        icon: Icon(_downloadingBook ? Icons.downloading : Icons.download),
                        label: Text(_downloadingBook ? 'Downloading…' : 'Download complete book for offline reading'),
                        style: OutlinedButton.styleFrom(foregroundColor: _gold),
                      ),
                    ),
                    const Text(
                      'Arabic, Urdu aur English chapters is device par cache honge. Storage aur internet ki zaroorat hogi.',
                      style: TextStyle(color: Colors.white60, fontSize: 11, height: 1.4),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(color: _cream),
              decoration: InputDecoration(
                hintText: 'Search kitab / chapter / number',
                hintStyle: TextStyle(color: _cream.withValues(alpha: .55)),
                prefixIcon: const Icon(Icons.search, color: _gold),
                filled: true,
                fillColor: _green,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: sections.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final entry = sections[index];
                final detail = widget.book.sectionDetails[entry.key] ?? {};
                final first = detail['hadithnumber_first'] ?? '—';
                final last = detail['hadithnumber_last'] ?? '—';
                return Card(
                  color: _green,
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: _gold, foregroundColor: _deep, child: Text(entry.key.toString())),
                    title: Text(entry.value.isEmpty ? 'Introduction' : entry.value, style: const TextStyle(color: _cream, fontWeight: FontWeight.w600)),
                    subtitle: Text('Hadith ' + first.toString() + ' – ' + last.toString(), style: const TextStyle(color: Colors.white70)),
                    trailing: const Icon(Icons.chevron_right, color: _gold),
                    onTap: () => _openSection(entry.key),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class HadithSectionPage extends StatefulWidget {
  final HadithBook book;
  final int sectionNumber;
  final int startNumber;

  const HadithSectionPage({
    super.key,
    required this.book,
    required this.sectionNumber,
    this.startNumber = 0,
  });

  @override
  State<HadithSectionPage> createState() => _HadithSectionPageState();
}

class _HadithSectionPageState extends State<HadithSectionPage> {
  late Future<HadithSectionData> _section = _loadSection();
  final _search = TextEditingController();
  final Set<String> _bookmarks = {};
  bool _showArabic = true;
  bool _showUrdu = true;
  bool _showEnglish = true;
  bool _offlineSaved = false;
  bool _didInitialJump = false;
  int _resumeNumber = 0;
  final ScrollController _readingController = ScrollController();
  final Map<int, GlobalKey> _hadithKeys = {};
  double _fontSize = 24;

  Future<HadithSectionData> _loadSection() async {
    final prefs = await SharedPreferences.getInstance();
    final previousNumber = prefs.getInt('hadith_last_number') ?? 0;
    final sameReadingPosition =
        prefs.getString('hadith_last_book') == widget.book.id &&
        prefs.getInt('hadith_last_section') == widget.sectionNumber;
    final data = await HadithLibraryService.instance.loadSection(
      widget.book.id,
      widget.sectionNumber,
    );
    if (mounted) {
      _resumeNumber = widget.startNumber > 0
          ? widget.startNumber
          : (sameReadingPosition && previousNumber > 0
              ? previousNumber
              : (data.hadiths.isEmpty ? 0 : data.hadiths.first.number));
      await prefs.setString('hadith_last_book', widget.book.id);
      await prefs.setInt('hadith_last_section', widget.sectionNumber);
      await prefs.setInt('hadith_last_number', _resumeNumber);
      await prefs.setString(
        'hadith_last_location',
        widget.book.title + ' • Hadith ' + _resumeNumber.toString(),
      );
      _offlineSaved = await HadithLibraryService.instance.isSectionCached(
        widget.book.id,
        widget.sectionNumber,
      );
      if (mounted) {
        setState(() {});
        _loadBookmarks();
      }
    }
    return data;
  }

  Future<void> _loadBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _bookmarks
        ..clear()
        ..addAll((prefs.getStringList('hadith_bookmarks') ?? const [])
            .where((key) => key.startsWith('${widget.book.id}:')));
    });
  }

  Future<void> _toggleBookmark(int number) async {
    final key = '${widget.book.id}:$number';
    setState(() {
      if (!_bookmarks.add(key)) _bookmarks.remove(key);
    });
    final prefs = await SharedPreferences.getInstance();
    final all = prefs.getStringList('hadith_bookmarks') ?? <String>[];
    all.removeWhere((value) => value == key);
    all.addAll(_bookmarks);
    await prefs.setStringList('hadith_bookmarks', all.toSet().toList());
    await _saveLastRead(number);
  }

  Future<void> _saveLastRead(int number) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('hadith_last_book', widget.book.id);
    await prefs.setInt('hadith_last_section', widget.sectionNumber);
    await prefs.setInt('hadith_last_number', number);
    await prefs.setString('hadith_last_location', widget.book.title + ' • Hadith ' + number.toString());
  }

  String _hadithText(HadithEntry hadith) {
    final parts = <String>[widget.book.title + ' • Hadith ' + hadith.number.toString()];
    if (_showArabic && hadith.arabic.isNotEmpty) parts.add(hadith.arabic);
    if (_showUrdu && hadith.urdu.isNotEmpty) parts.add(hadith.urdu);
    if (_showEnglish && hadith.english.isNotEmpty) parts.add(hadith.english);
    return parts.join('\n\n');
  }

  Future<void> _copyHadith(HadithEntry hadith) async {
    await Clipboard.setData(ClipboardData(text: _hadithText(hadith)));
    await _saveLastRead(hadith.number);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hadith ' + hadith.number.toString() + ' copied')));
  }

  Future<void> _shareHadith(HadithEntry hadith) async {
    await _saveLastRead(hadith.number);
    await SharePlus.instance.share(ShareParams(text: _hadithText(hadith)));
  }

  Future<void> _saveOffline() async {
    try {
      await _section;
      if (!mounted) return;
      setState(() => _offlineSaved = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Yeh chapter is device par offline reading ke liye save hai.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Chapter save nahi ho saka: ' + error.toString())));
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _readingController.dispose();
    super.dispose();
  }

  void _jumpToResumePosition(List<HadithEntry> hadiths) {
    if (_didInitialJump || _resumeNumber <= 0) return;
    final target = hadiths.firstWhere(
      (item) => item.number >= _resumeNumber,
      orElse: () => hadiths.isEmpty ? const HadithEntry(
        number: 0, arabic: '', urdu: '', english: '',
      ) : hadiths.last,
    );
    if (target.number == 0) return;
    _didInitialJump = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final targetContext = _hadithKeys[target.number]?.currentContext;
      if (targetContext != null && mounted) {
        Scrollable.ensureVisible(
          targetContext,
          alignment: 0.05,
          duration: const Duration(milliseconds: 250),
        );
      }
    });
  }

  bool _saveVisibleReadingPosition(ScrollNotification notification,
      List<HadithEntry> hadiths) {
    if (notification is! ScrollEndNotification) return false;
    for (final hadith in hadiths) {
      final itemContext = _hadithKeys[hadith.number]?.currentContext;
      if (itemContext == null) continue;
      final renderObject = itemContext.findRenderObject();
      if (renderObject is! RenderBox || !renderObject.hasSize) continue;
      final top = renderObject.localToGlobal(Offset.zero).dy;
      final screenTop = MediaQuery.of(context).padding.top +
          kToolbarHeight + 8;
      if (top + renderObject.size.height > screenTop) {
        _saveLastRead(hadith.number);
        break;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _deep,
      appBar: AppBar(
        title: Text(widget.book.title),
        backgroundColor: _deep,
        foregroundColor: _cream,
        actions: [
          IconButton(
            tooltip: 'Save chapter offline',
            onPressed: _saveOffline,
            icon: Icon(_offlineSaved ? Icons.offline_pin : Icons.download_for_offline, color: _gold),
          ),
          IconButton(
            tooltip: 'Decrease text size',
            onPressed: () => setState(() => _fontSize = (_fontSize - 1).clamp(16, 36).toDouble()),
            icon: const Icon(Icons.text_decrease),
          ),
          IconButton(
            tooltip: 'Increase text size',
            onPressed: () => setState(() => _fontSize = (_fontSize + 1).clamp(16, 36).toDouble()),
            icon: const Icon(Icons.text_increase),
          ),
        ],
      ),
      body: FutureBuilder<HadithSectionData>(
        future: _section,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: _gold));
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return _ErrorView(
              message: 'Hadith chapter load nahi ho saka. Internet check karein.',
              retry: () => setState(() => _section = _loadSection()),
            );
          }
          final data = snapshot.data!;
          final query = _search.text.trim().toLowerCase();
          final hadiths = data.hadiths.where((h) =>
              query.isEmpty ||
              h.number.toString().contains(query) ||
              h.arabic.toLowerCase().contains(query) ||
              h.urdu.toLowerCase().contains(query) ||
              h.english.toLowerCase().contains(query)).toList();
          if (query.isEmpty) _jumpToResumePosition(hadiths);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(data.title.isEmpty ? 'Introduction' : data.title, style: const TextStyle(color: _gold, fontSize: 18, fontWeight: FontWeight.bold)),
                    Text('Hadith ' + data.firstNumber.toString() + ' – ' + data.lastNumber.toString(), style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      children: [
                        FilterChip(label: const Text('العربية'), selected: _showArabic, onSelected: (v) => setState(() => _showArabic = v), selectedColor: _gold),
                        FilterChip(label: const Text('اردو'), selected: _showUrdu, onSelected: (v) => setState(() => _showUrdu = v), selectedColor: _gold),
                        FilterChip(label: const Text('English'), selected: _showEnglish, onSelected: (v) => setState(() => _showEnglish = v), selectedColor: _gold),
                      ],
                    ),
                    TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(color: _cream),
                      decoration: InputDecoration(
                        hintText: 'Search in this chapter / hadith number',
                        hintStyle: const TextStyle(color: Colors.white54),
                        prefixIcon: const Icon(Icons.search, color: _gold),
                        isDense: true,
                        filled: true,
                        fillColor: _green,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) =>
                      _saveVisibleReadingPosition(notification, hadiths),
                  child: ListView.builder(
                    controller: _readingController,
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                    itemCount: hadiths.length,
                    itemBuilder: (context, index) {
                      final hadith = hadiths[index];
                      final hadithKey = _hadithKeys.putIfAbsent(
                        hadith.number,
                        () => GlobalKey(),
                      );
                      return _HadithCard(
                        key: hadithKey,
                        hadith: hadith,
                        fontSize: _fontSize,
                        showArabic: _showArabic,
                        showUrdu: _showUrdu,
                        showEnglish: _showEnglish,
                        bookmarked: _bookmarks.contains(
                          '${widget.book.id}:${hadith.number}',
                        ),
                        onBookmark: () => _toggleBookmark(hadith.number),
                        onCopy: () => _copyHadith(hadith),
                        onShare: () => _shareHadith(hadith),
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                child: Text(
                  'Source: fawazahmed0/hadith-api. Urdu translator is not identified in source metadata; verify the printed edition for scholarly citation.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _cream.withValues(alpha: .55), fontSize: 10),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HadithCard extends StatelessWidget {
  final HadithEntry hadith;
  final double fontSize;
  final bool showArabic;
  final bool showUrdu;
  final bool showEnglish;
  final bool bookmarked;
  final VoidCallback onBookmark;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  const _HadithCard({
    super.key,
    required this.hadith,
    required this.fontSize,
    required this.showArabic,
    required this.showUrdu,
    required this.showEnglish,
    required this.bookmarked,
    required this.onBookmark,
    required this.onCopy,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: _green,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: BorderSide(color: _gold.withValues(alpha: .18)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Hadith ' + hadith.number.toString(), style: const TextStyle(color: _gold, fontWeight: FontWeight.bold, fontSize: 15))),
                IconButton(tooltip: bookmarked ? 'Remove bookmark' : 'Bookmark', onPressed: onBookmark, icon: Icon(bookmarked ? Icons.bookmark : Icons.bookmark_border, color: _gold)),
                IconButton(tooltip: 'Copy hadith', onPressed: onCopy, icon: const Icon(Icons.copy, color: _cream)),
                IconButton(tooltip: 'Share hadith', onPressed: onShare, icon: const Icon(Icons.share_outlined, color: _cream)),
              ],
            ),
            if (showArabic && hadith.arabic.isNotEmpty) ...[
              const Divider(color: Colors.white12),
              SelectableText(
                hadith.arabic,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: TextStyle(color: _cream, fontSize: fontSize, height: 2),
              ),
            ],
            if (showUrdu && hadith.urdu.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text('اردو ترجمہ', textDirection: TextDirection.rtl, style: TextStyle(color: _gold, fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              SelectableText(
                hadith.urdu,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: TextStyle(color: _cream, fontSize: fontSize - 5, height: 1.9),
              ),
            ],
            if (showEnglish && hadith.english.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text('English translation', style: TextStyle(color: _gold, fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              SelectableText(
                hadith.english,
                style: TextStyle(color: _cream, fontSize: fontSize - 6, height: 1.65),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback retry;

  const _ErrorView({required this.message, required this.retry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.menu_book, color: _gold, size: 42),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: _cream, height: 1.5)),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: retry,
                style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor: _deep),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
}
