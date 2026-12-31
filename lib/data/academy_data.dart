import 'package:flutter/material.dart';
import '../theme/sami3a_theme.dart';

// ============================================================
// ALPHABET ARABE (28 LETTRES + EXEMPLES CORANIQUES)
// ============================================================
class ArabicLetter {
  final String letter, name, transliteration, pronunciation, makhraj;
  final String isolated, initial, medial, final_;
  final String quranExample, quranExampleMeaning;
  final bool connects;

  const ArabicLetter({
    required this.letter,
    required this.name,
    required this.transliteration,
    required this.pronunciation,
    required this.makhraj,
    required this.isolated,
    required this.initial,
    required this.medial,
    required this.final_,
    required this.quranExample,
    required this.quranExampleMeaning,
    this.connects = true,
  });
}

const List<ArabicLetter> kLetters = [
  ArabicLetter(letter: 'ا', name: 'Alef', transliteration: 'ā / a', pronunciation: 'Son "a" long ou support de voyelle', makhraj: 'Vide buccal (Jawf)', isolated: 'ا', initial: 'ا', medial: 'ـا', final_: 'ـا', quranExample: 'ٱللَّهُ', quranExampleMeaning: 'Allāh — Dieu', connects: false),
  ArabicLetter(letter: 'ب', name: 'Ba', transliteration: 'b', pronunciation: 'Son "b" comme dans "bateau"', makhraj: 'Lèvres (Shafatayn)', isolated: 'ب', initial: 'بـ', medial: 'ـبـ', final_: 'ـب', quranExample: 'بِسْمِ', quranExampleMeaning: 'Bismi — Au nom de'),
  ArabicLetter(letter: 'ت', name: 'Ta', transliteration: 't', pronunciation: 'Son "t" doux comme dans "table"', makhraj: 'Bout de langue + dents sup.', isolated: 'ت', initial: 'تـ', medial: 'ـتـ', final_: 'ـت', quranExample: 'تَوَّابٌ', quranExampleMeaning: 'Tawwāb — Accueillant au repentir'),
  ArabicLetter(letter: 'ث', name: 'Tha', transliteration: 'th', pronunciation: 'Son "th" anglais de "think" (langue entre les dents)', makhraj: 'Bout de langue + incisives', isolated: 'ث', initial: 'ثـ', medial: 'ـثـ', final_: 'ـث', quranExample: 'ٱلْكَوْثَرَ', quranExampleMeaning: 'Al-Kawthar — L\'Abondance'),
  ArabicLetter(letter: 'ج', name: 'Jim', transliteration: 'j', pronunciation: 'Son "dj" comme dans "djinn"', makhraj: 'Milieu langue + palais', isolated: 'ج', initial: 'جـ', medial: 'ـجـ', final_: 'ـج', quranExample: 'جَنَّةٍ', quranExampleMeaning: 'Jannah — Le Paradis'),
  ArabicLetter(letter: 'ح', name: 'Ha', transliteration: 'ḥ', pronunciation: 'Son "h" soufflé du milieu de la gorge', makhraj: 'Gorge médiane (Wasat al-Halq)', isolated: 'ح', initial: 'حـ', medial: 'ـحـ', final_: 'ـح', quranExample: 'ٱلْحَمْدُ', quranExampleMeaning: 'Al-Hamdu — La Louange'),
  ArabicLetter(letter: 'خ', name: 'Kha', transliteration: 'kh', pronunciation: 'Son "kh" guttural — comme en espagnol "Juan"', makhraj: 'Haut de la gorge (Adna al-Halq)', isolated: 'خ', initial: 'خـ', medial: 'ـخـ', final_: 'ـخ', quranExample: 'خَلَقَ', quranExampleMeaning: 'Khalaqa — Il a créé'),
  ArabicLetter(letter: 'د', name: 'Dal', transliteration: 'd', pronunciation: 'Son "d" comme dans "doux"', makhraj: 'Bout de langue + dents sup.', isolated: 'د', initial: 'د', medial: 'ـد', final_: 'ـد', quranExample: 'ٱلدِّينِ', quranExampleMeaning: 'Ad-Dīn — La Religion / Rétribution', connects: false),
  ArabicLetter(letter: 'ذ', name: 'Dhal', transliteration: 'dh', pronunciation: 'Son "th" anglais voisé de "this"', makhraj: 'Bout de langue + incisives', isolated: 'ذ', initial: 'ذ', medial: 'ـذ', final_: 'ـذ', quranExample: 'ذِكْرٌ', quranExampleMeaning: 'Dhikr — Le Rappel', connects: false),
  ArabicLetter(letter: 'ر', name: 'Ra', transliteration: 'r', pronunciation: 'Son "r" roulé (emphatique ou doux selon voyelle)', makhraj: 'Bord de langue + gencives', isolated: 'ر', initial: 'ر', medial: 'ـر', final_: 'ـر', quranExample: 'رَبِّ', quranExampleMeaning: 'Rabbi — Seigneur', connects: false),
  ArabicLetter(letter: 'ز', name: 'Zay', transliteration: 'z', pronunciation: 'Son "z" vibrant comme dans "zèbre"', makhraj: 'Bout de langue + dents', isolated: 'ز', initial: 'ز', medial: 'ـز', final_: 'ـز', quranExample: 'زَكَوٰةَ', quranExampleMeaning: 'Zakāh — L\'Aumône purificatrice', connects: false),
  ArabicLetter(letter: 'س', name: 'Sin', transliteration: 's', pronunciation: 'Son "s" sifflant comme dans "soleil"', makhraj: 'Bout de langue + dents', isolated: 'س', initial: 'سـ', medial: 'ـسـ', final_: 'ـس', quranExample: 'سَلَٰمٌ', quranExampleMeaning: 'Salām — La Paix'),
  ArabicLetter(letter: 'ش', name: 'Shin', transliteration: 'sh', pronunciation: 'Son "ch" comme dans "chat"', makhraj: 'Milieu langue + palais', isolated: 'ش', initial: 'شـ', medial: 'ـشـ', final_: 'ـش', quranExample: 'شَمْسِ', quranExampleMeaning: 'Shams — Le Soleil'),
  ArabicLetter(letter: 'ص', name: 'Sad', transliteration: 'ṣ', pronunciation: '"s" emphatique (Tafkheem), langue bombée', makhraj: 'Bout de langue + dents', isolated: 'ص', initial: 'صـ', medial: 'ـصـ', final_: 'ـص', quranExample: 'صِرَٰطَ', quranExampleMeaning: 'Sirāt — Le Chemin'),
  ArabicLetter(letter: 'ض', name: 'Dad', transliteration: 'ḍ', pronunciation: '"d" emphatique latéral, unique à la langue arabe', makhraj: 'Bord latéral de la langue + molaires', isolated: 'ض', initial: 'ضـ', medial: 'ـضـ', final_: 'ـض', quranExample: 'ٱلْأَرْضِ', quranExampleMeaning: 'Al-Ard — La Terre'),
  ArabicLetter(letter: 'ط', name: 'Ta emphatique', transliteration: 'ṭ', pronunciation: '"t" emphatique profond, bouche résonnante', makhraj: 'Bout de langue + dents sup.', isolated: 'ط', initial: 'طـ', medial: 'ـطـ', final_: 'ـط', quranExample: 'طَيِّبًا', quranExampleMeaning: 'Tayyiban — Bon et pur'),
  ArabicLetter(letter: 'ظ', name: 'Dha emphatique', transliteration: 'ẓ', pronunciation: '"dh" emphatique (langue entre les dents + résonance)', makhraj: 'Bout de langue + incisives', isolated: 'ظ', initial: 'ظـ', medial: 'ـظـ', final_: 'ـظ', quranExample: 'عَظِيمٍ', quranExampleMeaning: 'Azīm — Immense'),
  ArabicLetter(letter: 'ع', name: 'Ain', transliteration: 'ʿ', pronunciation: 'Contraction pharyngale voisée du milieu de la gorge', makhraj: 'Gorge médiane', isolated: 'ع', initial: 'عـ', medial: 'ـعـ', final_: 'ـع', quranExample: 'عِلْمًا', quranExampleMeaning: 'Ilman — La Science'),
  ArabicLetter(letter: 'غ', name: 'Ghain', transliteration: 'gh', pronunciation: 'Son "gh" — proche d\'un "r" gras parisien', makhraj: 'Haut de la gorge', isolated: 'غ', initial: 'غـ', medial: 'ـغـ', final_: 'ـغ', quranExample: 'غَفُورٌ', quranExampleMeaning: 'Ghafūr — Le Pardonneur'),
  ArabicLetter(letter: 'ف', name: 'Fa', transliteration: 'f', pronunciation: 'Son "f" comme dans "feu"', makhraj: 'Lèvre inf. + dents sup.', isolated: 'ف', initial: 'فـ', medial: 'ـفـ', final_: 'ـف', quranExample: 'فَلَقِ', quranExampleMeaning: 'Falaq — L\'Aube naissante'),
  ArabicLetter(letter: 'ق', name: 'Qaf', transliteration: 'q', pronunciation: '"k" emphatique profond du fond du palais', makhraj: 'Fond de la langue + palais mou', isolated: 'ق', initial: 'قـ', medial: 'ـقـ', final_: 'ـق', quranExample: 'قُرْءَانٌ', quranExampleMeaning: 'Qur\'ān — Le Coran'),
  ArabicLetter(letter: 'ك', name: 'Kaf', transliteration: 'k', pronunciation: 'Son "k" clair comme dans "kilo"', makhraj: 'Fond de la langue + palais', isolated: 'ك', initial: 'كـ', medial: 'ـكـ', final_: 'ـك', quranExample: 'كِتَٰبُ', quranExampleMeaning: 'Kitāb — Le Livre'),
  ArabicLetter(letter: 'ل', name: 'Lam', transliteration: 'l', pronunciation: 'Son "l" comme dans "lune"', makhraj: 'Bord de langue + gencives sup.', isolated: 'ل', initial: 'لـ', medial: 'ـلـ', final_: 'ـل', quranExample: 'لَيْلِ', quranExampleMeaning: 'Layl — La Nuit'),
  ArabicLetter(letter: 'م', name: 'Meem', transliteration: 'm', pronunciation: 'Son "m" comme dans "maison"', makhraj: 'Lèvres (Shafatayn)', isolated: 'م', initial: 'مـ', medial: 'ـمـ', final_: 'ـم', quranExample: 'مَلِكِ', quranExampleMeaning: 'Malik — Le Souverain'),
  ArabicLetter(letter: 'ن', name: 'Nun', transliteration: 'n', pronunciation: 'Son "n" comme dans "nuit"', makhraj: 'Bout de langue + gencives', isolated: 'ن', initial: 'نـ', medial: 'ـنـ', final_: 'ـن', quranExample: 'نُورٌ', quranExampleMeaning: 'Nūr — La Lumière'),
  ArabicLetter(letter: 'ه', name: 'Ha (doux)', transliteration: 'h', pronunciation: 'Son "h" aspiré très doux du bas de la gorge', makhraj: 'Fond de la gorge (Aqsa al-Halq)', isolated: 'ه', initial: 'هـ', medial: 'ـهـ', final_: 'ـه', quranExample: 'هُدًى', quranExampleMeaning: 'Hudan — Une Guidée'),
  ArabicLetter(letter: 'و', name: 'Waw', transliteration: 'w / ū', pronunciation: 'Son "w" ou voyelle longue "ou"', makhraj: 'Lèvres arrondies', isolated: 'و', initial: 'و', medial: 'ـو', final_: 'ـو', quranExample: 'وَحْىٌ', quranExampleMeaning: 'Wahy — La Révélation', connects: false),
  ArabicLetter(letter: 'ي', name: 'Ya', transliteration: 'y / ī', pronunciation: 'Son "y" ou voyelle longue "i"', makhraj: 'Milieu langue + palais', isolated: 'ي', initial: 'يـ', medial: 'ـيـ', final_: 'ـي', quranExample: 'يَوْمِ', quranExampleMeaning: 'Yawm — Le Jour'),
];

// ============================================================
// HARAKATS (VOYELLES & DIACRITIQUES)
// ============================================================
class Harakat {
  final String sign, name, soundHint, onLetter, description, example, exampleMeaning;
  const Harakat({
    required this.sign,
    required this.name,
    required this.soundHint,
    required this.onLetter,
    required this.description,
    required this.example,
    required this.exampleMeaning,
  });
}

const List<Harakat> kHarakats = [
  Harakat(sign: 'َ', name: 'Fatha', soundHint: 'a', onLetter: 'بَ', description: 'Voyelle courte "a"\nSe prononce comme "a" dans "patte". Placée AU-DESSUS de la lettre.', example: 'كَتَبَ', exampleMeaning: 'kataba — il a écrit'),
  Harakat(sign: 'ِ', name: 'Kasra', soundHint: 'i', onLetter: 'بِ', description: 'Voyelle courte "i"\nSe prononce comme "i" dans "lit". Placée EN-DESSOUS de la lettre.', example: 'بِسْمِ', exampleMeaning: 'bismi — au nom de'),
  Harakat(sign: 'ُ', name: 'Damma', soundHint: 'ou', onLetter: 'بُ', description: 'Voyelle courte "u"\nSe prononce comme "ou" dans "loup". Placée AU-DESSUS de la lettre.', example: 'كُتُبٌ', exampleMeaning: 'kutubun — des livres'),
  Harakat(sign: 'ْ', name: 'Sukun', soundHint: '(pause)', onLetter: 'بْ', description: 'Absence de voyelle (consonne fermée)\nLa lettre est prononcée sans voyelle après elle.', example: 'قُلْ', exampleMeaning: 'qul — dis'),
  Harakat(sign: 'ّ', name: 'Shadda', soundHint: '×2', onLetter: 'بّ', description: 'Doublement de la consonne\nLa lettre est appuyée et prononcée deux fois.', example: 'ٱللَّهُ', exampleMeaning: 'Allāhu — Dieu'),
  Harakat(sign: 'ً', name: 'Tanwin Fath', soundHint: 'an', onLetter: 'بً', description: 'Nunation fatha\nAjoute le son "an" à la fin du mot indéfini.', example: 'كِتَٰبًا', exampleMeaning: 'kitāban — un livre'),
  Harakat(sign: 'ٍ', name: 'Tanwin Kasr', soundHint: 'in', onLetter: 'بٍ', description: 'Nunation kasra\nAjoute le son "in" à la fin du mot indéfini.', example: 'بِبَيْتٍ', exampleMeaning: 'bi baytin — dans une maison'),
  Harakat(sign: 'ٌ', name: 'Tanwin Damm', soundHint: 'oun', onLetter: 'بٌ', description: 'Nunation damma\nAjoute le son "oun" à la fin du mot indéfini.', example: 'بَيْتٌ', exampleMeaning: 'baytun — une maison'),
];

// ============================================================
// RÈGLES DE TAJWID ESSENTIELLES (CODE COULEUR MUSHAF)
// ============================================================
class TajwidRule {
  final String id, title, arabicTitle, lettersSummary, rule, timing, tip;
  final String exampleBefore, exampleHighlight, exampleAfter, exampleReading, surahRef;
  final Color color;

  const TajwidRule({
    required this.id,
    required this.title,
    required this.arabicTitle,
    required this.lettersSummary,
    required this.rule,
    required this.timing,
    required this.tip,
    required this.exampleBefore,
    required this.exampleHighlight,
    required this.exampleAfter,
    required this.exampleReading,
    required this.surahRef,
    required this.color,
  });

  String get fullExample => '$exampleBefore$exampleHighlight$exampleAfter';
}

const List<TajwidRule> kTajwidRules = [
  TajwidRule(
    id: 'ghunna',
    title: 'La Ghunna (Nasalisation)',
    arabicTitle: 'الغُنَّة',
    lettersSummary: 'نّ · مّ',
    rule: 'Lorsque le Nun (نّ) ou le Meem (مّ) porte une Shadda, on maintient un son nasal clair et vibrant sortant par le nez (Al-Khayshum).',
    timing: '2 temps (Harakat)',
    tip: 'Pincez légèrement le nez pour vérifier : le son doit s\'arrêter si la Ghunna est bien nasalisée.',
    exampleBefore: 'إِ',
    exampleHighlight: 'نَّ',
    exampleAfter: 'آ أَعْطَيْنَٰكَ ٱلْكَوْثَرَ',
    exampleReading: 'In-nā a\'taynāka al-kawthar',
    surahRef: 'Al-Kawthar 108:1',
    color: Color(0xFF00D68F),
  ),
  TajwidRule(
    id: 'qalqalah',
    title: 'La Qalqalah (Rebond sonore)',
    arabicTitle: 'القَلْقَلَة',
    lettersSummary: 'ق · ط · ب · ج · د (قُطْبُ جَدّ)',
    rule: 'Quand l\'une des 5 lettres « قُطْبُ جَدّ » porte un Sukun (ou lors d\'un arrêt en fin de verset), on produit un léger rebond élastique sans ajouter de voyelle.',
    timing: 'Rebond bref et net',
    tip: 'Moyen mnémotechnique : « Qoutbou Jadd » (قُطْبُ جَدّ). Plus fort lors d\'un arrêt en fin de verset !',
    exampleBefore: 'قُلْ هُوَ ٱللَّهُ أَحَ',
    exampleHighlight: 'دٌ',
    exampleAfter: '',
    exampleReading: 'Qul huwa Allāhu aha(d)',
    surahRef: 'Al-Ikhlas 112:1',
    color: Color(0xFF1CA3FF),
  ),
  TajwidRule(
    id: 'idgham',
    title: 'L\'Idgham (Fusion)',
    arabicTitle: 'الإِدْغَام',
    lettersSummary: 'ي · ر · م · ل · و · ن (يَرْمَلُون)',
    rule: 'Un Nun sakin (نْ) ou Tanwin suivi d\'une lettre de « يَرْمَلُون » fusionne dans la lettre suivante. Avec Ghunna pour (ي ن م و), sans Ghunna pour (ل ر).',
    timing: '2 temps si avec Ghunna',
    tip: 'Moyen mnémotechnique : « Yanmou » (يَنْمُو) = fusion avec son nasal.',
    exampleBefore: 'مِ',
    exampleHighlight: 'ن رَّ',
    exampleAfter: 'بِّهِمْ',
    exampleReading: 'Mir-rabbihim (sans prononcer le N)',
    surahRef: 'Al-Baqara 2:5',
    color: Color(0xFFBB86FC),
  ),
  TajwidRule(
    id: 'ikhfa',
    title: 'L\'Ikhfa (Dissimulation)',
    arabicTitle: 'الإِخْفَاء',
    lettersSummary: '15 lettres (ت ث ج د ذ ز س ش ص ض ط ظ ف ق ك)',
    rule: 'Le Nun sakin (نْ) ou Tanwin se prononce de façon intermédiaire entre clair et fusionné, accompagné d\'une Ghunna de 2 temps en préparant la bouche à la lettre suivante.',
    timing: '2 temps (Harakat)',
    tip: 'La langue ne touche PAS le palais comme pour un N dur : laissez l\'air passer par le nez.',
    exampleBefore: 'مِ',
    exampleHighlight: 'ن شَ',
    exampleAfter: 'رِّ مَا خَلَقَ',
    exampleReading: 'Min(ng) sharri mā khalaq',
    surahRef: 'Al-Falaq 113:2',
    color: Color(0xFFFF8A65),
  ),
  TajwidRule(
    id: 'iqlab',
    title: 'L\'Iqlab (Transformation)',
    arabicTitle: 'الإِقْلَاب',
    lettersSummary: 'ب (uniquement le Ba)',
    rule: 'Lorsqu\'un Nun sakin (نْ) ou Tanwin est suivi de la lettre Ba (ب), il se transforme en un Meem (م) léger avec Ghunna de 2 temps. Dans le Mushaf, un petit « م » est dessiné au-dessus.',
    timing: '2 temps (Harakat)',
    tip: 'Repérez le petit « م » au-dessus du Nun dans le Mushaf : il vous signale l\'Iqlab !',
    exampleBefore: 'مِ',
    exampleHighlight: 'نۢ بَ',
    exampleAfter: 'عْدِ',
    exampleReading: 'Mim-ba\'di',
    surahRef: 'Al-Baqara 2:27',
    color: Color(0xFF00E0FF),
  ),
  TajwidRule(
    id: 'izhar',
    title: 'L\'Izhar (Prononciation claire)',
    arabicTitle: 'الإِظْهَار',
    lettersSummary: 'ء · ه · ع · ح · غ · خ (6 lettres de la gorge)',
    rule: 'Si un Nun sakin (نْ) ou Tanwin précède une des 6 lettres de la gorge, on le prononce clairement et nettement, SANS nasalisation prolongée.',
    timing: 'Clair, sans allongement',
    tip: 'Les 6 lettres de la gorge (Al-Halq) déclenchent toujours une prononciation nette du Nun.',
    exampleBefore: 'أَ',
    exampleHighlight: 'نْعَ',
    exampleAfter: 'مْتَ عَلَيْهِمْ',
    exampleReading: 'An-\'amta \'alayhim',
    surahRef: 'Al-Fatiha 1:7',
    color: Color(0xFFF5C451),
  ),
  TajwidRule(
    id: 'madd',
    title: 'Le Madd (Prolongation)',
    arabicTitle: 'المَدّ',
    lettersSummary: 'ا · و · ي (+ signe ~)',
    rule: 'Le Madd naturel (Tabi\'i) dure 2 temps. Lorsqu\'une vague (~) apparaît au-dessus d\'une voyelle longue (suivie d\'une Hamza ou d\'une Shadda), on prolonge de 4 à 6 temps.',
    timing: '2 temps (naturel) · 4–6 temps (prolongé)',
    tip: 'Comptez un temps comme l\'ouverture calme d\'un doigt. La vague (~) = allongement marqué !',
    exampleBefore: 'وَلَا ٱل',
    exampleHighlight: 'ضَّآلِّ',
    exampleAfter: 'ينَ',
    exampleReading: 'Wa la ad-dāāāllīn (6 temps)',
    surahRef: 'Al-Fatiha 1:7',
    color: Color(0xFFFF5A6E),
  ),
];

// ============================================================
// VOCABULAIRE CORANIQUE FRÉQUENT (FLASHCARDS & QUIZ)
// ============================================================
class QuranVocabWord {
  final String arabic, transliteration, french, category;
  final int occurrences;

  const QuranVocabWord({
    required this.arabic,
    required this.transliteration,
    required this.french,
    required this.category,
    required this.occurrences,
  });
}

const List<QuranVocabWord> kQuranVocab = [
  QuranVocabWord(arabic: 'ٱللَّهُ', transliteration: 'Allāh', french: 'Dieu (Le Créateur Unique)', category: 'Noms & Attributs', occurrences: 2699),
  QuranVocabWord(arabic: 'رَبّ', transliteration: 'Rabb', french: 'Seigneur, Éducateur, Maître', category: 'Noms & Attributs', occurrences: 975),
  QuranVocabWord(arabic: 'رَحْمَة', transliteration: 'Rahmah', french: 'Miséricorde, Grâce', category: 'Noms & Attributs', occurrences: 114),
  QuranVocabWord(arabic: 'عِلْم', transliteration: 'Ilm', french: 'Science, Savoir', category: 'Foi & Sagesse', occurrences: 105),
  QuranVocabWord(arabic: 'هُدًى', transliteration: 'Hudan', french: 'Guidée, Direction droite', category: 'Foi & Sagesse', occurrences: 85),
  QuranVocabWord(arabic: 'نُور', transliteration: 'Nūr', french: 'Lumière', category: 'Foi & Sagesse', occurrences: 43),
  QuranVocabWord(arabic: 'تَقْوَى', transliteration: 'Taqwā', french: 'Piété, Crainte révérencielle', category: 'Foi & Sagesse', occurrences: 258),
  QuranVocabWord(arabic: 'صَبْر', transliteration: 'Sabr', french: 'Patience, Endurance', category: 'Vertus', occurrences: 103),
  QuranVocabWord(arabic: 'شُكْر', transliteration: 'Shukr', french: 'Gratitude, Reconnaissance', category: 'Vertus', occurrences: 75),
  QuranVocabWord(arabic: 'تَوْبَة', transliteration: 'Tawbah', french: 'Repentir, Retour vers Dieu', category: 'Vertus', occurrences: 87),
  QuranVocabWord(arabic: 'سَلَام', transliteration: 'Salām', french: 'Paix, Salut', category: 'Vertus', occurrences: 42),
  QuranVocabWord(arabic: 'كِتَاب', transliteration: 'Kitāb', french: 'Livre, Écriture révélée', category: 'Révélation', occurrences: 260),
  QuranVocabWord(arabic: 'آيَة', transliteration: 'Āyah', french: 'Verset, Signe, Miracle', category: 'Révélation', occurrences: 382),
  QuranVocabWord(arabic: 'صَلَاة', transliteration: 'Salāh', french: 'Prière rituelle', category: 'Adoration', occurrences: 83),
  QuranVocabWord(arabic: 'ذِكْر', transliteration: 'Dhikr', french: 'Rappel, Évocation', category: 'Adoration', occurrences: 292),
  QuranVocabWord(arabic: 'دُعَاء', transliteration: 'Du\'ā', french: 'Invocation, Prière', category: 'Adoration', occurrences: 212),
  QuranVocabWord(arabic: 'سَمَاء', transliteration: 'Samā\'', french: 'Ciel', category: 'Création', occurrences: 310),
  QuranVocabWord(arabic: 'أَرْض', transliteration: 'Ard', french: 'Terre', category: 'Création', occurrences: 461),
  QuranVocabWord(arabic: 'قَلْب', transliteration: 'Qalb', french: 'Cœur', category: 'Humain', occurrences: 132),
  QuranVocabWord(arabic: 'نَفْس', transliteration: 'Nafs', french: 'Âme, Soi', category: 'Humain', occurrences: 295),
  QuranVocabWord(arabic: 'يَوْم', transliteration: 'Yawm', french: 'Jour', category: 'Temps', occurrences: 405),
  QuranVocabWord(arabic: 'جَنَّة', transliteration: 'Jannah', french: 'Paradis, Jardin', category: 'Au-delà', occurrences: 147),
  QuranVocabWord(arabic: 'حَقّ', transliteration: 'Haqq', french: 'Vérité, Droit, Réalité', category: 'Foi & Sagesse', occurrences: 287),
  QuranVocabWord(arabic: 'صِرَاط', transliteration: 'Sirāt', french: 'Chemin, Voie droite', category: 'Foi & Sagesse', occurrences: 45),
];

// ============================================================
// LIAISONS (WASLA) & MAKHRAJ
// ============================================================
class WaslaLesson {
  final String title, rule, example, explanation, tip;
  const WaslaLesson({
    required this.title,
    required this.rule,
    required this.example,
    required this.explanation,
    required this.tip,
  });
}

const List<WaslaLesson> kWasla = [
  WaslaLesson(title: "Direction de l'écriture", rule: "L'arabe s'écrit et se lit DE DROITE À GAUCHE. Les lettres se lient entre elles pour former des mots.", example: 'بِسْمِ ٱللَّهِ', explanation: 'On lit : bismi-llāh — de droite à gauche', tip: '💡 Commence toujours par le côté droit'),
  WaslaLesson(title: 'Les 6 lettres non-liantes', rule: 'Ces 6 lettres ne se lient JAMAIS à la lettre qui les suit : Alef (ا), Dal (د), Dhal (ذ), Ra (ر), Zay (ز), Waw (و).', example: 'وَلَد · زَيْد', explanation: 'Elles créent une pause visuelle au sein du mot.', tip: '💡 "Adore Zora" → أ د ذ ر ز و'),
  WaslaLesson(title: 'La Hamza de liaison (ٱ)', rule: "Lorsqu'un mot commence par une Hamza de liaison (ٱ) et que le mot précédent se termine par une voyelle, la Hamza disparaît à l'oral.", example: 'بِسْمِ ٱللَّهِ ← bismillāh', explanation: "Le 'mi' se lie directement au 'llā'", tip: '💡 Se prononce en un seul souffle'),
  WaslaLesson(title: 'Lam solaire (شمسي) ☀️', rule: "Quand l'article 'ال' précède une lettre solaire, le Lam disparaît et la lettre suivante est doublée (Shadda).", example: 'ٱلشَّمْس ← ash-shams', explanation: 'Le L de ال s\'efface au profit du Shin doublé.', tip: '💡 14 lettres solaires (ت ث د ذ ر ز س ش ص ض ط ظ ل ن)'),
  WaslaLesson(title: 'Lam lunaire (قمري) 🌙', rule: "Quand l'article 'ال' précède une lettre lunaire, le Lam porte un Sukun et se prononce clairement.", example: 'ٱلْقَمَر ← al-qamar', explanation: 'Le L de ال est articulé distinctement.', tip: '💡 14 lettres lunaires'),
];

class MakhrajGroup {
  final String zone, description;
  final Color color;
  final List<String> letters;
  const MakhrajGroup({
    required this.zone,
    required this.description,
    required this.color,
    required this.letters,
  });
}

const List<MakhrajGroup> kMakhrajGroups = [
  MakhrajGroup(zone: 'Vide buccal — الجوف', description: "Sons des voyelles longues (Alif, Waw, Ya). L'air circule librement dans la bouche.", color: Sami3aColors.gold, letters: ['ا', 'و', 'ي']),
  MakhrajGroup(zone: 'Gorge — الحلق', description: 'Sons produits à trois niveaux de la gorge (bas, milieu, haut).', color: Sami3aColors.coral, letters: ['ء', 'ه', 'ع', 'ح', 'غ', 'خ']),
  MakhrajGroup(zone: 'Langue — اللسان', description: 'La majorité des lettres arabes (fond, milieu, bords et pointe de la langue).', color: Sami3aColors.shazamBlueBright, letters: ['ق', 'ك', 'ج', 'ش', 'ي', 'ض', 'ل', 'ن', 'ر', 'ط', 'د', 'ت', 'ص', 'ز', 'س', 'ظ', 'ذ', 'ث']),
  MakhrajGroup(zone: 'Lèvres — الشفتان', description: 'Sons produits avec les lèvres ensemble ou lèvre inférieure + dents supérieures.', color: Sami3aColors.emerald, letters: ['ب', 'م', 'و', 'ف']),
  MakhrajGroup(zone: 'Cavité nasale — الخيشوم', description: 'Résonance nasale (Ghunna) utilisée pour le Nun et le Meem.', color: Colors.purpleAccent, letters: ['نّ', 'مّ']),
];
