import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Color _deep = Color(0xFF062F2D);
const Color _gold = Color(0xFFD9B66F);
const Color _cream = Color(0xFFF4F0E6);

class DuasPage extends StatefulWidget {
  const DuasPage({super.key});

  static const duas = <_DuaItem>[
    _DuaItem(
      id: 'baqarah_201',
      title: 'Duniya aur Aakhirat ki bhalai',
      arabic: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
      transliteration: 'Rabbana atina fid-dunya hasanatan wa fil-akhirati hasanatan wa qina adhaban-nar.',
      meaning: 'Aye hamare Rabb! Humein duniya mein bhalai de aur aakhirat mein bhi bhalai de, aur humein aag ke azaab se bacha.',
      source: 'Surah Al-Baqarah 2:201',
    ),
    _DuaItem(
      id: 'taha_114',
      title: 'Ilm mein izafa',
      arabic: 'رَبِّ زِدْنِي عِلْمًا',
      transliteration: 'Rabbi zidni ilma.',
      meaning: 'Aye mere Rabb! Mere ilm mein izafa farma.',
      source: 'Surah Taha 20:114',
    ),
    _DuaItem(
      id: 'ibrahim_41',
      title: 'Apne aur walidain ke liye maghfirat',
      arabic: 'رَبَّنَا اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُؤْمِنِينَ يَوْمَ يَقُومُ الْحِسَابُ',
      transliteration: 'Rabbanaghfir li wa liwalidayya wa lil-mu’minina yawma yaqumul-hisab.',
      meaning: 'Aye hamare Rabb! Mujhe, mere walidain ko aur momineen ko hisaab ke din bakhsh de.',
      source: 'Surah Ibrahim 14:41',
    ),
    _DuaItem(
      id: 'anbiya_87',
      title: 'Pareshani aur tangi mein dua',
      arabic: 'لَا إِلَٰهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ',
      transliteration: 'La ilaha illa Anta, subhanaka inni kuntu minaz-zalimin.',
      meaning: 'Tere siwa koi mabood nahi; Tu paak hai. Beshak mujh se hi kotahi hui.',
      source: 'Surah Al-Anbiya 21:87',
    ),
    _DuaItem(
      id: 'fatihah_6',
      title: 'Hidayat ki dua',
      arabic: 'اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ',
      transliteration: 'Ihdinas-siratal-mustaqim.',
      meaning: 'Humein seedha raasta dikha.',
      source: 'Surah Al-Fatihah 1:6',
    ),
    _DuaItem(
      id: 'araf_23',
      title: 'Tauba aur maghfirat',
      arabic: 'رَبَّنَا ظَلَمْنَا أَنْفُسَنَا وَإِنْ لَمْ تَغْفِرْ لَنَا وَتَرْحَمْنَا لَنَكُونَنَّ مِنَ الْخَاسِرِينَ',
      transliteration: 'Rabbana zalamna anfusana wa illam taghfir lana wa tarhamna lanakunanna minal-khasirin.',
      meaning: 'Aye hamare Rabb! Hum ne apni jaanon par zulm kiya; agar Tu humein na bakhshe aur hum par rahm na farmaye to hum nuqsan uthane walon mein ho jayenge.',
      source: 'Surah Al-Araf 7:23',
    ),
    _DuaItem(
      id: 'isra_24',
      title: 'Walidain ke liye rahmat',
      arabic: 'رَبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا',
      transliteration: 'Rabbir-hamhuma kama rabbayani saghira.',
      meaning: 'Aye mere Rabb! Mere walidain par rahm farma, jis tarah unhon ne bachpan mein meri parwarish ki.',
      source: 'Surah Al-Isra 17:24',
    ),
    _DuaItem(
      id: 'qasas_24',
      title: 'Allah ki khair ka mohtaj hona',
      arabic: 'رَبِّ إِنِّي لِمَا أَنْزَلْتَ إِلَيَّ مِنْ خَيْرٍ فَقِيرٌ',
      transliteration: 'Rabbi inni lima anzalta ilayya min khayrin faqir.',
      meaning: 'Aye mere Rabb! Jo bhi bhalai Tu meri taraf nazil farmaye, main us ka mohtaj hoon.',
      source: 'Surah Al-Qasas 28:24',
    ),
    _DuaItem(
      id: 'ibrahim_40',
      title: 'Namaz qayam rakhne ki dua',
      arabic: 'رَبِّ اجْعَلْنِي مُقِيمَ الصَّلَاةِ وَمِنْ ذُرِّيَّتِي رَبَّنَا وَتَقَبَّلْ دُعَاءِ',
      transliteration: 'Rabbij-alni muqimas-salati wa min dhurriyati rabbana wa taqabbal dua.',
      meaning: 'Aye mere Rabb! Mujhe aur meri aulaad mein se bhi namaz qayam rakhne wala bana. Aye hamare Rabb! Meri dua qubool farma.',
      source: 'Surah Ibrahim 14:40',
    ),
    _DuaItem(
      id: 'hashr_10',
      title: 'Pehle momineen ke liye dua',
      arabic: 'رَبَّنَا اغْفِرْ لَنَا وَلِإِخْوَانِنَا الَّذِينَ سَبَقُونَا بِالْإِيمَانِ وَلَا تَجْعَلْ فِي قُلُوبِنَا غِلًّا لِلَّذِينَ آمَنُوا رَبَّنَا إِنَّكَ رَءُوفٌ رَحِيمٌ',
      transliteration: 'Rabbanaghfir lana wa li-ikhwaninalladhina sabaquna bil-imani wa la taj-al fi qulubina ghillan lilladhina amanu rabbana innaka raufur-rahim.',
      meaning: 'Aye hamare Rabb! Humein aur hamare un bhaiyon ko bakhsh de jo iman mein hum se pehle guzar gaye, aur hamare dilon mein iman walon ke liye kina na rakh. Aye hamare Rabb! Beshak Tu nihayat shafeeq, meherban hai.',
      source: 'Surah Al-Hashr 59:10',
    ),
  ];

  @override
  State<DuasPage> createState() => _DuasPageState();
}

class _DuasPageState extends State<DuasPage> {
  final TextEditingController _search = TextEditingController();
  final Set<String> _favourites = <String>{};
  bool _showFavouritesOnly = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadFavourites();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadFavourites() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _favourites
        ..clear()
        ..addAll(prefs.getStringList('dua_favourites') ?? const <String>[]);
      _loading = false;
    });
  }

  Future<void> _toggleFavourite(_DuaItem dua) async {
    setState(() {
      if (!_favourites.add(dua.id)) _favourites.remove(dua.id);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('dua_favourites', _favourites.toList());
  }

  List<_DuaItem> get _visibleDuas {
    final query = _search.text.trim().toLowerCase();
    return DuasPage.duas.where((dua) {
      final matchesFavourite = !_showFavouritesOnly || _favourites.contains(dua.id);
      final searchable = '${dua.title} ${dua.transliteration} ${dua.meaning} ${dua.source}'.toLowerCase();
      return matchesFavourite && (query.isEmpty || searchable.contains(query));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final duas = _visibleDuas;
    return Scaffold(
      backgroundColor: _deep,
      appBar: AppBar(
        title: const Text('Duas & Azkar'),
        backgroundColor: _deep,
        foregroundColor: _cream,
        actions: [
          IconButton(
            tooltip: _showFavouritesOnly ? 'Show all duas' : 'Show favourite duas',
            onPressed: () => setState(() => _showFavouritesOnly = !_showFavouritesOnly),
            icon: Icon(_showFavouritesOnly ? Icons.favorite : Icons.favorite_border, color: _gold),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _gold))
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Text(
                  'Quran se muntakhib duaein',
                  style: TextStyle(color: _gold, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'Arabic matn, Roman transliteration aur asaan mafhoom ke saath. Favourite duas is device par save hoti hain.',
                  style: TextStyle(color: _cream.withOpacity(.7)),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: _cream),
                  decoration: InputDecoration(
                    hintText: 'Dua, meaning ya Surah reference search karein',
                    hintStyle: TextStyle(color: _cream.withOpacity(.48), fontSize: 12),
                    prefixIcon: const Icon(Icons.search, color: _gold),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _search.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close, color: _cream),
                          ),
                    filled: true,
                    fillColor: const Color(0xFF0A403B),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
                if (_showFavouritesOnly)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text('Favourite duas', style: TextStyle(color: _gold.withOpacity(.9), fontWeight: FontWeight.w600)),
                  ),
                if (duas.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 36),
                    child: Center(
                      child: Text(
                        _showFavouritesOnly && _favourites.isEmpty
                            ? 'Abhi koi favourite dua save nahi. Dil ke icon se dua favourite karein.'
                            : 'Koi dua nahi mili. Search lafz tabdeel karein.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _cream.withOpacity(.7), height: 1.5),
                      ),
                    ),
                  ),
                for (final dua in duas) ...[
                  _DuaCard(
                    dua: dua,
                    isFavourite: _favourites.contains(dua.id),
                    onFavourite: () => _toggleFavourite(dua),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  'Note: Roman transliteration sirf madad ke liye hai. Tajweed aur talaffuz seekhne ke liye Arabic matn kisi mustanad qari se parhein.',
                  style: TextStyle(color: _cream.withOpacity(.6), fontSize: 12, height: 1.5),
                ),
              ],
            ),
    );
  }
}

class _DuaItem {
  final String id, title, arabic, transliteration, meaning, source;
  const _DuaItem({
    required this.id,
    required this.title,
    required this.arabic,
    required this.transliteration,
    required this.meaning,
    required this.source,
  });
}

class _DuaCard extends StatelessWidget {
  final _DuaItem dua;
  final bool isFavourite;
  final VoidCallback onFavourite;
  const _DuaCard({required this.dua, required this.isFavourite, required this.onFavourite});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0A403B),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _gold.withOpacity(.22)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(
            children: [
              Expanded(child: Text(dua.title, style: const TextStyle(color: _gold, fontSize: 17, fontWeight: FontWeight.bold))),
              IconButton(
                tooltip: isFavourite ? 'Remove favourite' : 'Save favourite',
                onPressed: onFavourite,
                icon: Icon(isFavourite ? Icons.favorite : Icons.favorite_border, color: _gold, size: 20),
              ),
              IconButton(
                tooltip: 'Copy dua',
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: '${dua.arabic}\n${dua.transliteration}\n${dua.meaning}\n${dua.source}'));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dua copied')));
                  }
                },
                icon: const Icon(Icons.copy_rounded, color: _gold, size: 19),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(dua.arabic, textAlign: TextAlign.right,
                style: const TextStyle(color: _cream, fontSize: 23, height: 1.9)),
          ),
          const SizedBox(height: 10),
          Text(dua.transliteration, style: TextStyle(color: _cream.withOpacity(.78), height: 1.5)),
          const SizedBox(height: 8),
          Text(dua.meaning, style: const TextStyle(color: _cream, height: 1.5)),
          const SizedBox(height: 10),
          Text(dua.source, style: const TextStyle(color: _gold, fontSize: 12)),
        ]),
      );
}
