import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:url_launcher/url_launcher.dart';

const Color _janazaDeep = Color(0xFF062F2D);
const Color _janazaGold = Color(0xFFD9B66F);
const Color _janazaCream = Color(0xFFF4F0E6);

class JanazaPage extends StatelessWidget {
  const JanazaPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _janazaDeep,
        appBar: AppBar(
          title: const Text('Janaza ka Tariqa'),
          backgroundColor: _janazaDeep,
          foregroundColor: _janazaCream,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            const _InfoCard(
              title: 'Namaz-e-Janaza',
              body: 'Yeh farz-e-kifayah hai. Is mein ruku aur sajda nahi hota; '
                  'char takbeerein hoti hain. Neeche aam Hanafi tareeqa diya gaya hai.',
            ),
            const SizedBox(height: 14),
            const _JanazaVisualGuide(),
            const SizedBox(height: 14),
            const _StepCard(
              number: '1',
              title: 'Pehli takbeer',
              body: 'Imam ke saath “Allahu Akbar” kahen aur haath bandh lein. '
                  'Hanafi tareeqe mein haath pehli takbeer par uthaye jate hain. '
                  'Phir Sana parhein:',
              arabic: 'سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالَىٰ جَدُّكَ وَجَلَّ ثَنَاؤُكَ وَلَا إِلَٰهَ غَيْرُكَ',
              transliteration: 'Subhanaka Allahumma wa bihamdika, wa tabarakasmuka, '
                  'wa ta‘ala jadduka, wa jalla thana’uka, wa la ilaha ghayruk.',
              urdu: 'اے اللہ! تو پاک ہے اور تیری ہی حمد ہے، تیرا نام بابرکت ہے، '
                  'تیری شان بلند ہے، تیری تعریف عظیم ہے، اور تیرے سوا کوئی معبود نہیں۔',
              english: 'Glory be to You, O Allah, and praise is Yours. Blessed is Your name, '
                  'Exalted is Your majesty, and great is Your praise. There is no deity besides You.',
              sourceTitle: 'Hanafi Janazah method — Darul Uloom Deoband',
              sourceUrl: 'https://islamqa.org/hanafi/darulifta-deoband/78879/',
            ),
            const SizedBox(height: 12),
            const _StepCard(
              number: '2',
              title: 'Doosri takbeer',
              body: 'Doosri takbeer kahen. Hanafi tareeqe mein dobara haath nahi '
                  'uthaye jate. Durood-e-Ibrahimi parhein:',
              arabic: 'اللَّهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ وَعَلَىٰ آلِ مُحَمَّدٍ، كَمَا صَلَّيْتَ عَلَىٰ إِبْرَاهِيمَ وَعَلَىٰ آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ. اللَّهُمَّ بَارِكْ عَلَىٰ مُحَمَّدٍ وَعَلَىٰ آلِ مُحَمَّدٍ، كَمَا بَارَكْتَ عَلَىٰ إِبْرَاهِيمَ وَعَلَىٰ آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ.',
              transliteration: 'Allahumma salli ‘ala Muhammadin wa ‘ala ali Muhammad, '
                  'kama sallayta ‘ala Ibrahima wa ‘ala ali Ibrahim, innaka Hamidum Majid. '
                  'Allahumma barik ‘ala Muhammadin wa ‘ala ali Muhammad, '
                  'kama barakta ‘ala Ibrahima wa ‘ala ali Ibrahim, innaka Hamidum Majid.',
              urdu: 'اے اللہ! محمد ﷺ اور آلِ محمد پر رحمت نازل فرما، جس طرح تو نے ابراہیم اور آلِ ابراہیم پر رحمت نازل فرمائی۔ '
                  'بے شک تو تعریف کے لائق، بڑی شان والا ہے۔ اے اللہ! محمد ﷺ اور آلِ محمد پر برکت نازل فرما، '
                  'جس طرح تو نے ابراہیم اور آلِ ابراہیم پر برکت نازل فرمائی۔ بے شک تو تعریف کے لائق، بڑی شان والا ہے۔',
              english: 'O Allah, send blessings upon Muhammad and the family of Muhammad, '
                  'as You sent blessings upon Ibrahim and the family of Ibrahim. You are Praiseworthy, Glorious. '
                  'O Allah, bless Muhammad and the family of Muhammad, as You blessed Ibrahim and the family of Ibrahim. '
                  'You are Praiseworthy, Glorious.',
              sourceTitle: 'Sahih al-Bukhari 6357 — Sunnah.com',
              sourceUrl: 'https://sunnah.com/bukhari:6357',
            ),
            const SizedBox(height: 12),
            const _StepCard(
              number: '3',
              title: 'Teesri takbeer',
              body: 'Teesri takbeer ke baad mayyit aur tamam Musalmanon ke liye yeh dua parhein. '
                  'Yeh riwayat Abu Hurairah (RA) se manqool hai:',
              arabic: 'اللَّهُمَّ اغْفِرْ لِحَيِّنَا وَمَيِّتِنَا وَصَغِيرِنَا وَكَبِيرِنَا وَذَكَرِنَا وَأُنْثَانَا وَشَاهِدِنَا وَغَائِبِنَا، اللَّهُمَّ مَنْ أَحْيَيْتَهُ مِنَّا فَأَحْيِهِ عَلَى الْإِسْلَامِ، وَمَنْ تَوَفَّيْتَهُ مِنَّا فَتَوَفَّهُ عَلَى الْإِسْلَامِ، اللَّهُمَّ لَا تَحْرِمْنَا أَجْرَهُ وَلَا تُضِلَّنَا بَعْدَهُ.',
              transliteration: 'Allahummaghfir li-hayyina wa mayyitina, wa saghirina wa kabirina, '
                  'wa dhakarina wa unthana, wa shahidina wa gha’ibina. '
                  'Allahumma man ahyaytahu minna fa-ahyihi ‘alal-Islam, '
                  'wa man tawaffaytahu minna fatawaffahu ‘alal-Islam. '
                  'Allahumma la tahrimna ajrahu wa la tudillana ba‘dahu.',
              urdu: 'اے اللہ! ہمارے زندوں اور فوت شدگان، چھوٹوں اور بڑوں، مردوں اور عورتوں، '
                  'حاضر اور غائب سب کی مغفرت فرما۔ اے اللہ! ہم میں سے جسے تو زندہ رکھے اسے اسلام پر زندہ رکھ، '
                  'اور جسے وفات دے اسے اسلام پر وفات دے۔ اے اللہ! ہمیں اس کے اجر سے محروم نہ فرما '
                  'اور اس کے بعد ہمیں گمراہ نہ کر۔',
              english: 'O Allah, forgive those of us who are living and those who have died, '
                  'our young and old, our males and females, those present and absent. '
                  'Whomever You keep alive among us, keep alive upon Islam; and whom You cause to die, '
                  'cause to die upon Islam. O Allah, do not deprive us of the reward and do not let us go astray after him.',
              sourceTitle: 'Sunan Abi Dawud 3201 — Sunnah.com',
              sourceUrl: 'https://sunnah.com/abudawud:3201',
              note: 'Hadith ke alfaaz mein riwayat/edition ke mutabiq chhota lafzi farq mil sakta hai. '
                  'Yahan Arabic matn Sunan Abi Dawud 3201 ke mutabiq diya gaya hai.',
            ),
            const SizedBox(height: 12),
            const _StepCard(
              number: '3A',
              title: 'Mayyit ke liye ek aur sahih dua',
              body: 'Sahih Muslim mein Nabi ﷺ se mayyit ke liye yeh lambi dua bhi manqool hai. '
                  'Yeh Arabic wording mard mayyit ke liye hai:',
              arabic: 'اللَّهُمَّ اغْفِرْ لَهُ وَارْحَمْهُ وَعَافِهِ وَاعْفُ عَنْهُ وَأَكْرِمْ نُزُلَهُ وَوَسِّعْ مُدْخَلَهُ وَاغْسِلْهُ بِالْمَاءِ وَالثَّلْجِ وَالْبَرَدِ وَنَقِّهِ مِنَ الْخَطَايَا كَمَا نَقَّيْتَ الثَّوْبَ الْأَبْيَضَ مِنَ الدَّنَسِ وَأَبْدِلْهُ دَارًا خَيْرًا مِنْ دَارِهِ وَأَهْلًا خَيْرًا مِنْ أَهْلِهِ وَزَوْجًا خَيْرًا مِنْ زَوْجِهِ وَأَدْخِلْهُ الْجَنَّةَ وَأَعِذْهُ مِنْ عَذَابِ الْقَبْرِ وَعَذَابِ النَّارِ.',
              transliteration: 'Allahummaghfir lahu warhamhu wa ‘afihi wa‘fu ‘anhu, '
                  'wa akrim nuzulahu wa wassi‘ mudkhalahu, waghsilhu bil-ma’i wath-thalji wal-barad, '
                  'wa naqqihi minal-khataya kama naqqaytath-thawbal-abyada minad-danas, '
                  'wa abdilhu daran khayran min darihi wa ahlan khayran min ahlihi wa zawjan khayran min zawjihi, '
                  'wa adkhilhul-jannata wa a‘idhhu min ‘adhabil-qabri wa ‘adhabin-nar.',
              urdu: 'اے اللہ! اس کی مغفرت فرما، اس پر رحم فرما، اسے عافیت دے اور اس سے درگزر فرما۔ '
                  'اس کی مہمانی عزت والی فرما اور اس کی قبر کشادہ فرما۔ اسے پانی، برف اور اولوں سے دھو دے، '
                  'اور اسے گناہوں سے ایسا پاک کر دے جیسے سفید کپڑا میل سے پاک کیا جاتا ہے۔ '
                  'اسے اس کے گھر سے بہتر گھر، اس کے اہل سے بہتر اہل اور اس کے جوڑے سے بہتر جوڑا عطا فرما، '
                  'اسے جنت میں داخل فرما اور قبر و جہنم کے عذاب سے بچا۔',
              english: 'O Allah, forgive him, have mercy on him, grant him well-being and pardon him. '
                  'Make his reception honourable and make his entry spacious. Wash him with water, snow and hail; '
                  'cleanse him of sins as a white garment is cleansed of dirt. Give him a home, family and spouse '
                  'better than those he had, admit him to Paradise, and protect him from the punishment of the grave and the Fire.',
              sourceTitle: 'Sahih Muslim 963a — Sunnah.com',
              sourceUrl: 'https://sunnah.com/muslim:963a',
              note: 'Aurat mayyit ke liye Arabic dua mein munasib feminine pronouns istemal kiye jate hain. '
                  'Agar pronouns yaad na hon to pehli plural dua parh sakte hain.',
            ),
            const SizedBox(height: 12),
            const _StepCard(
              number: '3B',
              title: 'Agar mayyit bachcha ho — ladka',
              body: 'Nabaligh bachche ke janaze mein Hanafi fiqh ki kutub mein yeh dua bhi bayan hui hai. '
                  'Yeh fiqhi riwayat hai; isay Nabi ﷺ ki taraf direct sahih hadith keh kar mansoob na karein:',
              arabic: 'اللَّهُمَّ اجْعَلْهُ لَنَا فَرَطًا وَاجْعَلْهُ لَنَا أَجْرًا وَذُخْرًا وَاجْعَلْهُ لَنَا شَافِعًا وَمُشَفَّعًا',
              transliteration: 'Allahummaj‘alhu lana faratan, waj‘alhu lana ajran wa dhukhran, '
                  'waj‘alhu lana shafi‘an wa mushaffa‘an.',
              urdu: 'اے اللہ! اسے ہمارے لیے آگے پہنچ کر سامان کرنے والا، اجر اور ذخیرہ بنا، '
                  'اور اسے ہمارے حق میں سفارش کرنے والا بنا جس کی سفارش قبول ہو۔',
              english: 'O Allah, make him a forerunner for us, a reward and a stored treasure, '
                  'and make him an intercessor for us whose intercession is accepted.',
              sourceTitle: 'Hanafi child-Janazah dua and its source discussion',
              sourceUrl: 'https://islamqa.org/hanafi/islamicportal/118111/',
            ),
            const SizedBox(height: 12),
            const _StepCard(
              number: '3C',
              title: 'Agar mayyit bachchi ho — larki',
              body: 'Larki ke liye Arabic mein feminine pronouns istemal karein:',
              arabic: 'اللَّهُمَّ اجْعَلْهَا لَنَا فَرَطًا وَاجْعَلْهَا لَنَا أَجْرًا وَذُخْرًا وَاجْعَلْهَا لَنَا شَافِعَةً وَمُشَفَّعَةً',
              transliteration: 'Allahummaj‘alha lana faratan, waj‘alha lana ajran wa dhukhran, '
                  'waj‘alha lana shafi‘atan wa mushaffa‘atan.',
              urdu: 'اے اللہ! اسے ہمارے لیے آگے پہنچ کر سامان کرنے والی، اجر اور ذخیرہ بنا، '
                  'اور اسے ہمارے حق میں سفارش کرنے والی بنا جس کی سفارش قبول ہو۔',
              english: 'O Allah, make her a forerunner for us, a reward and a stored treasure, '
                  'and make her an intercessor for us whose intercession is accepted.',
              sourceTitle: 'Hanafi child-Janazah dua and its source discussion',
              sourceUrl: 'https://islamqa.org/hanafi/islamicportal/118111/',
              note: 'Hanafi sources mention wording variants. This is the commonly taught feminine form.',
            ),
            const SizedBox(height: 12),
            const _StepCard(
              number: '4',
              title: 'Chauthi takbeer aur salam',
              body: 'Chauthi takbeer kahen. Phir imam ke saath salam pher kar namaz mukammal karein.',
            ),
            const SizedBox(height: 14),
            const _InfoCard(
              title: 'Zaroori baatein',
              body: '• Namaz-e-Janaza mein ruku aur sajda nahi hota.\n'
                  '• Hanafi tareeqe mein haath sirf pehli takbeer par uthaye jate hain.\n'
                  '• Imam aur muqtadi khamoshi aur adab ka khayal rakhein.\n'
                  '• Bachche ke janaze ki dua baligh mayyit se mukhtalif hoti hai; neeche ladke aur larki ke liye Hanafi fiqhi wording alag di gayi hai.\n'
                  '• Mayyit mard ho ya aurat, imam ke kharay hone ki jagah aur kuch tafseelat fiqhi masail hain; '
                  'apni masjid ke imam se seekhein.',
            ),
            const SizedBox(height: 10),
            Text(
              'Taleemi note: Yeh aam Hanafi rehnumai hai. Janaze ke ahkam mein maslakon ke darmiyan '
              'kuch jaiz ikhtilaf ho sakta hai. Amali adaigi ke liye apne ilaqe ke mustanad imam/alim se tasdeeq karein.',
              style: TextStyle(color: _janazaCream.withOpacity(.65), fontSize: 12, height: 1.5),
            ),
          ],
        ),
      );
}

class _InfoCard extends StatelessWidget {
  final String title;
  final String body;
  const _InfoCard({required this.title, required this.body});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.07),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _janazaGold.withOpacity(.3)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: _janazaGold, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(body, style: const TextStyle(color: _janazaCream, height: 1.55)),
        ]),
      );
}

class _StepCard extends StatelessWidget {
  final String number;
  final String title;
  final String body;
  final String? arabic;
  final String? transliteration;
  final String? urdu;
  final String? english;
  final String? sourceTitle;
  final String? sourceUrl;
  final String? note;

  const _StepCard({
    required this.number,
    required this.title,
    required this.body,
    this.arabic,
    this.transliteration,
    this.urdu,
    this.english,
    this.sourceTitle,
    this.sourceUrl,
    this.note,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0A403B),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _janazaGold.withOpacity(.2)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: _janazaGold,
              child: Text(number, style: const TextStyle(color: _janazaDeep, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(title, style: const TextStyle(color: _janazaGold, fontSize: 17, fontWeight: FontWeight.bold))),
          ]),
          const SizedBox(height: 10),
          _JanazaStepMotion(title: title),
          const SizedBox(height: 10),
          Text(body, style: const TextStyle(color: _janazaCream, height: 1.5)),
          if (arabic != null) ...[
            const SizedBox(height: 13),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(arabic!, textAlign: TextAlign.right,
                  style: const TextStyle(color: _janazaCream, fontSize: 20, height: 1.9)),
            ),
            const SizedBox(height: 8),
            _JanazaAudioButton(text: arabic!),
          ],
          if (transliteration != null) ...[
            const SizedBox(height: 10),
            const Text('Roman transliteration', style: TextStyle(color: _janazaGold, fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(height: 4),
            Text(transliteration!, style: const TextStyle(color: _janazaCream, height: 1.5)),
          ],
          if (urdu != null) ...[
            const SizedBox(height: 10),
            const Text('اردو ترجمہ', style: TextStyle(color: _janazaGold, fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(height: 4),
            Text(urdu!, textDirection: TextDirection.rtl,
                style: const TextStyle(color: _janazaCream, height: 1.7)),
          ],
          if (english != null) ...[
            const SizedBox(height: 10),
            const Text('English meaning', style: TextStyle(color: _janazaGold, fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(height: 4),
            Text(english!, style: const TextStyle(color: _janazaCream, height: 1.5)),
          ],
          if (sourceTitle != null && sourceUrl != null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => launchUrl(Uri.parse(sourceUrl!), mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.open_in_new, size: 15),
                label: Text(sourceTitle!),
                style: TextButton.styleFrom(foregroundColor: _janazaGold, padding: EdgeInsets.zero),
              ),
            ),
          ],
          if (note != null) ...[
            const SizedBox(height: 8),
            Text(note!, style: const TextStyle(color: _janazaGold, height: 1.5, fontSize: 12)),
          ],
        ]),
      );
}


class _JanazaStepMotion extends StatefulWidget {
  final String title;
  const _JanazaStepMotion({required this.title});

  @override
  State<_JanazaStepMotion> createState() => _JanazaStepMotionState();
}

class _JanazaStepMotionState extends State<_JanazaStepMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..repeat(reverse: true);

  IconData get _icon {
    final title = widget.title.toLowerCase();
    if (title.contains('pehli')) return Icons.back_hand;
    if (title.contains('doosri')) return Icons.volunteer_activism;
    if (title.contains('teesri') || title.contains('mayyit') || title.contains('bach')) {
      return Icons.front_hand;
    }
    if (title.contains('chauthi')) return Icons.west;
    return Icons.mosque_outlined;
  }

  String get _caption {
    final title = widget.title.toLowerCase();
    if (title.contains('pehli')) return 'Takbeer • haath uthana aur baandhna';
    if (title.contains('doosri')) return 'Durood • haath bandhe rakhein';
    if (title.contains('teesri') || title.contains('mayyit') || title.contains('bach')) {
      return 'Dua • mayyit ke liye dua';
    }
    if (title.contains('chauthi')) return 'Salam • namaz mukammal karein';
    return 'Dua ki taleemi nishani';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
    decoration: BoxDecoration(
      color: _janazaDeep.withOpacity(.55),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _janazaGold.withOpacity(.16)),
    ),
    child: Row(children: [
      AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, -3 * _controller.value),
          child: Transform.scale(
            scale: .94 + (_controller.value * .09),
            child: child,
          ),
        ),
        child: Container(
          width: 52, height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _janazaGold.withOpacity(.12),
            border: Border.all(color: _janazaGold.withOpacity(.5)),
          ),
          child: Icon(_icon, color: _janazaGold, size: 29),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_caption, style: const TextStyle(
            color: _janazaCream, fontWeight: FontWeight.w700, fontSize: 12,
          )),
          const SizedBox(height: 3),
          Text('Animated visual guide • illustrative only',
            style: TextStyle(color: _janazaCream.withOpacity(.55), fontSize: 10)),
        ],
      )),
    ]),
  );
}

class _JanazaAudioButton extends StatefulWidget {
  final String text;
  const _JanazaAudioButton({required this.text});

  @override
  State<_JanazaAudioButton> createState() => _JanazaAudioButtonState();
}

class _JanazaAudioButtonState extends State<_JanazaAudioButton> {
  static final FlutterTts _tts = FlutterTts();
  bool _playing = false;

  Future<void> _toggleAudio() async {
    if (_playing) {
      await _tts.stop();
      if (mounted) setState(() => _playing = false);
      return;
    }
    setState(() => _playing = true);
    try {
      await _tts.stop();
      await _tts.setLanguage('ar-SA');
      await _tts.setSpeechRate(0.42);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
      await _tts.speak(widget.text);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Arabic voice is not available. Please install or enable an Arabic TTS voice in your device settings.')),
        );
      }
    } finally {
      if (mounted) setState(() => _playing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: OutlinedButton.icon(
      onPressed: _toggleAudio,
      icon: Icon(_playing ? Icons.stop_circle_outlined : Icons.volume_up_rounded, size: 18),
      label: Text(_playing ? 'Stop audio' : 'Listen to Arabic'),
      style: OutlinedButton.styleFrom(
        foregroundColor: _janazaGold,
        side: BorderSide(color: _janazaGold.withOpacity(.45)),
        visualDensity: VisualDensity.compact,
      ),
    ),
  );
}


/// A visual, non-figurative summary of the four-takbeer sequence.
/// It deliberately avoids depicting the deceased or prescribing body positions.
class _JanazaVisualGuide extends StatelessWidget {
  const _JanazaVisualGuide();

  static const _stages = <({String number, String title, String detail, IconData icon})>[
    (number: '1', title: 'Pehli takbeer', detail: 'Haath bandh kar Sana', icon: Icons.front_hand_outlined),
    (number: '2', title: 'Doosri takbeer', detail: 'Durood-e-Ibrahimi', icon: Icons.menu_book_rounded),
    (number: '3', title: 'Teesri takbeer', detail: 'Mayyit ke liye dua', icon: Icons.volunteer_activism_outlined),
    (number: '4', title: 'Chauthi takbeer', detail: 'Salam ke saath ikhtitam', icon: Icons.waving_hand_outlined),
  ];

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0A403B),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _janazaGold.withOpacity(.32)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Visual step summary',
                style: TextStyle(color: _janazaGold, fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            Text('Char takbeerein — ruku aur sajda nahi.',
                style: TextStyle(color: _janazaCream.withOpacity(.72), fontSize: 12)),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _stages.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.48,
              ),
              itemBuilder: (context, index) {
                final stage = _stages[index];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _janazaDeep.withOpacity(.72),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _janazaGold.withOpacity(.18)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(children: [
                        CircleAvatar(
                          radius: 13,
                          backgroundColor: _janazaGold,
                          child: Text(stage.number,
                              style: const TextStyle(color: _janazaDeep, fontWeight: FontWeight.bold)),
                        ),
                        const Spacer(),
                        Icon(stage.icon, color: _janazaGold, size: 23),
                      ]),
                      const SizedBox(height: 8),
                      Text(stage.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _janazaCream, fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 3),
                      Text(stage.detail,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: _janazaCream.withOpacity(.68), fontSize: 11, height: 1.25)),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 9),
            Text('Yeh sirf tartib ka visual khulasa hai; amali tareeqa neeche tafseel se diya gaya hai.',
                style: TextStyle(color: _janazaCream.withOpacity(.58), fontSize: 11, height: 1.4)),
          ],
        ),
      );
}
