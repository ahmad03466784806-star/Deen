import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'quran_audio_handler.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'offline_quran_service.dart';
import 'offline_quran_audio_service.dart';

const _qDeep = Color(0xFF062F2D);
const _qGreen = Color(0xFF0A403B);
const _qGold = Color(0xFFD9B66F);
const _qCream = Color(0xFFF4F0E6);

class QuranPage extends StatefulWidget {
  const QuranPage({super.key});

  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> {
  late Future<List<dynamic>> _surahs = _loadSurahs();
  final _search = TextEditingController();
  int? _lastSurah;
  int? _lastAyah;
  bool _downloading = false;
  bool _offlineComplete = false;
  int _downloadedSurahs = 0;

  @override
  void initState() {
    super.initState();
    _loadLastRead();
    _loadOfflineStatus();
  }

  Future<void> _loadLastRead() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _lastSurah = prefs.getInt('quran_last_surah');
      _lastAyah = prefs.getInt('quran_last_ayah');
    });
  }

  Future<void> _loadOfflineStatus() async {
    final count = await OfflineQuranService.instance.downloadedSurahCount();
    final complete = await OfflineQuranService.instance.isComplete();
    if (!mounted) return;
    setState(() {
      _downloadedSurahs = count;
      _offlineComplete = complete;
    });
  }

  Future<List<dynamic>> _loadSurahs() =>
      OfflineQuranService.instance.loadSurahList();

  Future<void> _downloadQuranForOffline() async {
    if (_downloading) return;
    setState(() {
      _downloading = true;
      _downloadedSurahs = 0;
    });
    try {
      await OfflineQuranService.instance.downloadCompleteQuran(
        onProgress: (completed, total) {
          if (mounted) setState(() => _downloadedSurahs = completed);
        },
      );
      if (mounted) {
        setState(() {
          _offlineComplete = true;
          _downloadedSurahs = 114;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(
            'Complete Quran text and selected translations are saved for offline reading.',
          )),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(
            'Download stopped. Please check internet and try again. $error',
          )),
        );
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Future<void> _removeOfflineQuran() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove offline Quran text?'),
        content: const Text(
          'This removes downloaded Arabic text and selected translations from this device. Your bookmarks and reading position will remain saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await OfflineQuranService.instance.clearOfflineQuran();
    if (!mounted) return;
    setState(() {
      _offlineComplete = false;
      _downloadedSurahs = 0;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Offline Quran text removed from this device.')),
    );
  }

  void _openSurah(Map<String, dynamic> surah, {int startAyah = 1}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuranSurahPage(
          number: surah['number'] as int,
          name: surah['englishName'] as String,
          arabicName: surah['name'] as String,
          startAyah: startAyah,
        ),
      ),
    ).then((_) => _loadLastRead());
  }

  Future<void> _openBookmarkLibrary() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = (prefs.getStringList('quran_bookmarks') ?? <String>[])
        .map((value) => int.tryParse(value))
        .whereType<int>()
        .toSet()
        .toList()
      ..sort();

    if (!mounted) return;
    if (saved.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Abhi koi Quran bookmark save nahi hai.')),
      );
      return;
    }

    try {
      final surahs = await _surahs;
      final locations = <int, Map<String, dynamic>>{};
      var firstGlobalAyah = 1;
      for (final item in surahs) {
        final surah = item as Map<String, dynamic>;
        final count = surah['numberOfAyahs'] as int;
        for (final global in saved.where((n) =>
            n >= firstGlobalAyah && n < firstGlobalAyah + count)) {
          locations[global] = {
            'surah': surah,
            'ayah': global - firstGlobalAyah + 1,
          };
        }
        firstGlobalAyah += count;
      }

      if (!mounted) return;
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: _qGreen,
        builder: (sheetContext) => SafeArea(
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * .72,
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(18),
                  child: Text('Saved Quran bookmarks',
                      style: TextStyle(color: _qCream, fontSize: 19,
                          fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  child: ListView(
                    children: saved.where(locations.containsKey).map((global) {
                      final location = locations[global]!;
                      final surah = location['surah'] as Map<String, dynamic>;
                      final ayah = location['ayah'] as int;
                      return ListTile(
                        leading: const Icon(Icons.bookmark, color: _qGold),
                        title: Text(surah['englishName'] as String,
                            style: const TextStyle(color: _qCream)),
                        subtitle: Text('Surah ${surah["number"]} • Ayah $ayah',
                            style: const TextStyle(color: Colors.white70)),
                        trailing: const Icon(Icons.arrow_forward,
                            color: _qGold),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _openSurah(surah, startAyah: ayah);
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Bookmarks load nahi ho sake: $error')),
        );
      }
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _qDeep,
        appBar: AppBar(
          title: const Text('Al-Quran Majeed'),
          backgroundColor: _qDeep,
          foregroundColor: _qCream,
          actions: [
            IconButton(
              tooltip: _downloading
                  ? 'Downloading Quran'
                  : _offlineComplete
                      ? 'Offline Quran saved — tap to remove'
                      : 'Download complete Quran for offline reading',
              onPressed: _downloading
                  ? null
                  : _offlineComplete
                      ? _removeOfflineQuran
                      : _downloadQuranForOffline,
              icon: _downloading
                  ? Padding(
                      padding: const EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        value: _downloadedSurahs / 114,
                        color: _qGold,
                      ),
                    )
                  : Icon(_offlineComplete ? Icons.offline_pin : Icons.download_for_offline_outlined),
            ),
            IconButton(
              tooltip: 'Saved bookmarks',
              onPressed: _openBookmarkLibrary,
              icon: const Icon(Icons.bookmarks_outlined),
            ),
          ],
        ),
        body: Column(
          children: [
            if (_lastSurah != null)
              FutureBuilder<List<dynamic>>(
                future: _surahs,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const SizedBox.shrink();
                  final matches = snapshot.data!
                      .where((s) => s['number'] == _lastSurah)
                      .toList();
                  if (matches.isEmpty) return const SizedBox.shrink();
                  final s = matches.first as Map<String, dynamic>;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Card(
                      color: _qGreen,
                      child: ListTile(
                        leading: const Icon(Icons.bookmark, color: _qGold),
                        title: const Text('Continue reading',
                            style: TextStyle(
                                color: _qCream, fontWeight: FontWeight.bold)),
                        subtitle: Text(
                          '${s['englishName']} • Ayah ${_lastAyah ?? 1}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        trailing:
                            const Icon(Icons.arrow_forward, color: _qGold),
                        onTap: () =>
                            _openSurah(s, startAyah: _lastAyah ?? 1),
                      ),
                    ),
                  );
                },
              ),
            if (_offlineComplete)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    Icon(Icons.offline_pin, color: _qGold, size: 16),
                    SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Complete Quran text is available offline on this device.',
                        style: TextStyle(color: _qGold, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            if (_downloading)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Saving offline Quran: $_downloadedSurahs / 114 Surahs',
                      style: const TextStyle(color: _qGold, fontSize: 12),
                    ),
                    const SizedBox(height: 5),
                    LinearProgressIndicator(
                      value: _downloadedSurahs / 114,
                      color: _qGold,
                      backgroundColor: Colors.white12,
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(color: _qCream),
                decoration: const InputDecoration(
                  hintText: 'Search Surah by name or number',
                  prefixIcon: Icon(Icons.search, color: _qGold),
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<dynamic>>(
                future: _surahs,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(color: _qGold));
                  }
                  if (snapshot.hasError) {
                    return _QuranMessage(
                      message:
                          'Quran data load nahi ho saka.\n${snapshot.error}',
                      action: 'Retry',
                      onTap: () =>
                          setState(() => _surahs = _loadSurahs()),
                    );
                  }
                  final query = _search.text.trim().toLowerCase();
                  final list = snapshot.data!.where((item) {
                    final s = item as Map<String, dynamic>;
                    return query.isEmpty ||
                        s['number'].toString() == query ||
                        (s['englishName'] as String)
                            .toLowerCase()
                            .contains(query) ||
                        (s['name'] as String).contains(query) ||
                        (s['englishNameTranslation'] as String)
                            .toLowerCase()
                            .contains(query);
                  }).toList();
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final s = list[index] as Map<String, dynamic>;
                      return Card(
                        color: _qGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                              color: _qGold.withValues(alpha: .18)),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _qGold,
                            foregroundColor: _qDeep,
                            child: Text('${s['number']}'),
                          ),
                          title: Text(
                            '${s['englishName']}',
                            style: const TextStyle(
                                color: _qCream, fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${s['englishNameTranslation']} • ${s['numberOfAyahs']} Ayat',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          trailing: Text(
                            '${s['name']}',
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(
                                color: _qGold, fontSize: 21),
                          ),
                          onTap: () => _openSurah(s),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                'Arabic text: Quran Uthmani • Urdu translation: Fateh Muhammad Jalandhry • English translation: Sahih International. Text and audio are provided by AlQuran Cloud.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 10),
              ),
            ),
          ],
        ),
      );
}

class QuranSurahPage extends StatefulWidget {
  final int number;
  final String name;
  final String arabicName;
  final int startAyah;

  const QuranSurahPage({
    super.key,
    required this.number,
    required this.name,
    required this.arabicName,
    this.startAyah = 1,
  });

  @override
  State<QuranSurahPage> createState() => _QuranSurahPageState();
}

class _QuranSurahPageState extends State<QuranSurahPage> {
  late Future<List<dynamic>> _verses = _loadVerses();
  StreamSubscription<PlaybackState>? _playbackSubscription;
  StreamSubscription<MediaItem?>? _mediaSubscription;
  final Set<int> _bookmarks = {};
  double _arabicSize = 27;
  double _translationSize = 17;
  bool _showUrdu = true;
  bool _showEnglish = true;
  int? _playingAyah;
  bool _isPlaying = false;
  final Set<int> _downloadingAudio = {};

  @override
  void initState() {
    super.initState();
    _loadBookmarks();
    _attachAudioHandler();
  }

  Future<void> _attachAudioHandler() async {
    try {
      await initializeQuranAudio();
      if (!mounted) return;
      _playbackSubscription = quranAudioHandler.playbackState.listen((state) {
        if (mounted) setState(() => _isPlaying = state.playing);
      });
      _mediaSubscription = quranAudioHandler.mediaItem.listen((item) {
        if (mounted) setState(() => _playingAyah = int.tryParse(item?.id ?? ''));
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Quran audio could not start: $error')),
        );
      }
    }
  }

  Future<void> _loadBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _bookmarks.addAll(
        prefs.getStringList('quran_bookmarks')?.map(int.parse) ?? []));
  }

  Future<List<dynamic>> _loadVerses() =>
      OfflineQuranService.instance.loadSurah(widget.number);

  Future<void> _saveLastRead(int ayah) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('quran_last_surah', widget.number);
    await prefs.setInt('quran_last_ayah', ayah);
  }

  Future<void> _toggleBookmark(int globalNumber) async {
    setState(() {
      if (!_bookmarks.add(globalNumber)) {
        _bookmarks.remove(globalNumber);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        'quran_bookmarks', _bookmarks.map((e) => e.toString()).toList());
  }

  Future<void> _downloadAyahAudio(int globalNumber) async {
    if (_downloadingAudio.contains(globalNumber)) return;
    setState(() => _downloadingAudio.add(globalNumber));
    try {
      await OfflineQuranAudioService.instance.downloadAyah(globalNumber);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ayah audio saved for offline listening.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Audio download nahi ho saka: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _downloadingAudio.remove(globalNumber));
    }
  }

  Future<void> _playAyah(int globalNumber, int ayahNumber) async {
    await _saveLastRead(ayahNumber);
    try {
      if (_playingAyah == globalNumber && _isPlaying) {
        await quranAudioHandler.pause();
        return;
      }
      if (_playingAyah == globalNumber) {
        await quranAudioHandler.play();
        return;
      }

      // Build a playlist from the selected ayah through the end of this
      // Surah. Playback then advances automatically after every ayah.
      final verses = await _verses;
      final remaining = verses
          .where((v) => (v['number'] as int) >= ayahNumber)
          .toList();
      final items = <MediaItem>[];
      final uris = <Uri>[];
      for (final rawVerse in remaining) {
        final verse = rawVerse as Map<String, dynamic>;
        final global = verse['globalNumber'] as int;
        final number = verse['number'] as int;
        final localAudio =
            await OfflineQuranAudioService.instance.localAyah(global);
        final uri = localAudio != null
            ? Uri.file(localAudio)
            : Uri.parse(
                'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$global.mp3',
              );
        items.add(MediaItem(
          id: global.toString(),
          title: '${widget.name} • Ayah $number',
          album: 'Al-Quran Majeed',
          artist: 'Mishary Rashid Alafasy',
        ));
        uris.add(uri);
      }
      final selectedIndex =
          items.indexWhere((item) => item.id == globalNumber.toString());
      if (selectedIndex < 0) return;
      await quranAudioHandler.playSurahFromAyah(
        items: items,
        uris: uris,
        startIndex: selectedIndex,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tilawat play nahi ho saki: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _playbackSubscription?.cancel();
    _mediaSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _qDeep,
        appBar: AppBar(
          title: Text(widget.name),
          backgroundColor: _qDeep,
          foregroundColor: _qCream,
          actions: [
            IconButton(
              tooltip: 'Text size',
              onPressed: _showTextSettings,
              icon: const Icon(Icons.text_fields),
            ),
            IconButton(
              tooltip: 'Reload',
              onPressed: () =>
                  setState(() => _verses = _loadVerses()),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: FutureBuilder<List<dynamic>>(
          future: _verses,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                  child: CircularProgressIndicator(color: _qGold));
            }
            if (snapshot.hasError) {
              return _QuranMessage(
                message: 'Ayat load nahi ho sakin.\n${snapshot.error}',
                action: 'Retry',
                onTap: () => setState(() => _verses = _loadVerses()),
              );
            }
            final verses = snapshot.data!;
            return Column(
              children: [
                _translationControls(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Card(
                        color: _qGreen,
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Text(
                                widget.arabicName,
                                textDirection: TextDirection.rtl,
                                style: const TextStyle(
                                    color: _qGold, fontSize: 30),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${widget.name} • Surah ${widget.number}',
                                style: const TextStyle(color: _qCream),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Reciter: Mishary Rashid Alafasy',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ),
                      for (final verse in verses.where((v) =>
                          (v['number'] as int) >= widget.startAyah))
                        _verseCard(verse as Map<String, dynamic>),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      );

  Widget _translationControls() => Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
        child: Wrap(
          spacing: 8,
          children: [
            FilterChip(
              label: const Text('اردو'),
              selected: _showUrdu,
              onSelected: (v) => setState(() => _showUrdu = v),
              selectedColor: _qGold,
            ),
            FilterChip(
              label: const Text('English'),
              selected: _showEnglish,
              onSelected: (v) => setState(() => _showEnglish = v),
              selectedColor: _qGold,
            ),
          ],
        ),
      );

  Widget _verseCard(Map<String, dynamic> verse) {
    final globalNumber = verse['globalNumber'] as int;
    final ayahNumber = verse['number'] as int;
    final isBookmarked = _bookmarks.contains(globalNumber);
    final isCurrent = _playingAyah == globalNumber;
    return Card(
      color: _qGreen,
      margin: const EdgeInsets.only(top: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: _qGold,
                  foregroundColor: _qDeep,
                  child: Text('$ayahNumber'),
                ),
                const Spacer(),
                IconButton(
                  tooltip: isCurrent && _isPlaying ? 'Pause ayah' : 'Play ayah',
                  onPressed: () => _playAyah(globalNumber, ayahNumber),
                  icon: Icon(
                    isCurrent && _isPlaying
                        ? Icons.pause_circle
                        : Icons.play_circle,
                    color: _qGold,
                    size: 28,
                  ),
                ),
                IconButton(
                  tooltip: _downloadingAudio.contains(globalNumber)
                      ? 'Downloading audio'
                      : 'Download ayah audio for offline listening',
                  onPressed: _downloadingAudio.contains(globalNumber)
                      ? null
                      : () => _downloadAyahAudio(globalNumber),
                  icon: _downloadingAudio.contains(globalNumber)
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _qGold,
                          ),
                        )
                      : const Icon(Icons.download_for_offline_outlined,
                          color: _qGold),
                ),
                IconButton(
                  tooltip: isBookmarked ? 'Remove bookmark' : 'Bookmark ayah',
                  onPressed: () => _toggleBookmark(globalNumber),
                  icon: Icon(
                    isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                    color: _qGold,
                  ),
                ),
                IconButton(
                  tooltip: 'Copy ayah',
                  onPressed: () async {
                    final text = '${verse['arabic']}\n\n'
                        '${verse['urdu']}\n\n${verse['english']}';
                    await Clipboard.setData(ClipboardData(text: text));
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Ayah copied')),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy, color: _qGold),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SelectableText(
              verse['arabic'] as String,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: TextStyle(
                  color: _qCream, fontSize: _arabicSize, height: 2),
            ),
            if (_showUrdu) ...[
              const Divider(color: Colors.white24, height: 26),
              const Text(
                'اردو ترجمہ — فتح محمد جالندھری',
                textDirection: TextDirection.rtl,
                style: TextStyle(color: _qGold, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              SelectableText(
                verse['urdu'] as String,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: TextStyle(
                    color: _qCream, fontSize: _translationSize, height: 1.8),
              ),
            ],
            if (_showEnglish) ...[
              const SizedBox(height: 12),
              const Text(
                'English translation — Sahih International',
                style: TextStyle(color: _qGold, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              SelectableText(
                verse['english'] as String,
                style: TextStyle(
                    color: _qCream, fontSize: _translationSize, height: 1.6),
              ),
            ],
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () async {
                  await _saveLastRead(ayahNumber);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(
                              'Reading position saved: ${widget.name} $ayahNumber')),
                    );
                  }
                },
                child: const Text('Save reading position',
                    style: TextStyle(color: _qGold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTextSettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _qGreen,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Reading text size',
                  style: TextStyle(
                      color: _qCream,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              const Text('Arabic text',
                  style: TextStyle(color: _qCream)),
              Slider(
                value: _arabicSize,
                min: 20,
                max: 42,
                activeColor: _qGold,
                onChanged: (v) {
                  setState(() => _arabicSize = v);
                  setSheetState(() {});
                },
              ),
              const Text('Translation text',
                  style: TextStyle(color: _qCream)),
              Slider(
                value: _translationSize,
                min: 14,
                max: 28,
                activeColor: _qGold,
                onChanged: (v) {
                  setState(() => _translationSize = v);
                  setSheetState(() {});
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuranMessage extends StatelessWidget {
  final String message;
  final String action;
  final VoidCallback onTap;

  const _QuranMessage({
    required this.message,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.menu_book_outlined,
                  color: _qGold, size: 56),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _qCream),
              ),
              const SizedBox(height: 14),
              FilledButton(onPressed: onTap, child: Text(action)),
            ],
          ),
        ),
      );
}
