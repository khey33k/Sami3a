import 'package:flutter/material.dart';

class DhikrItem {
  final String arabic;
  final String phonetic;
  final String french;
  final String source;
  final int repeatCount;
  final String? virtue;

  const DhikrItem({
    required this.arabic,
    required this.phonetic,
    required this.french,
    required this.source,
    this.repeatCount = 1,
    this.virtue,
  });
}

class AdhkarCategory {
  final String id;
  final String title;
  final String shortTitle;
  final String arabicTitle;
  final IconData icon;
  final Color accent;
  final List<DhikrItem> items;

  const AdhkarCategory({
    required this.id,
    required this.title,
    required this.shortTitle,
    required this.arabicTitle,
    required this.icon,
    required this.accent,
    required this.items,
  });
}

/// Complete authentic Hisn al-Muslim / Mawaqit-inspired Adhkar collection (18 categories).
const List<AdhkarCategory> kAdhkarCategories = [
  AdhkarCategory(
    id: 'wake_up',
    title: 'Des invocations à réciter lorsqu\'on se réveille',
    shortTitle: 'Au réveil',
    arabicTitle: 'أذكار الاستيقاظ',
    icon: Icons.wb_twilight_rounded,
    accent: Color(0xFFFFB74D),
    items: [
      DhikrItem(
        arabic: 'الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ',
        phonetic: 'Al-hamdu lillâhi l-ladhî ahyânâ ba\'da mâ amâtanâ wa ilayhi n-nushûr.',
        french: 'Louange à Allah qui nous a rendu la vie après nous avoir fait mourir, et c\'est vers Lui que se fera la résurrection.',
        source: 'Al-Bukhari',
      ),
      DhikrItem(
        arabic: 'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ، رَبِّ اغْفِرْ لِي',
        phonetic: 'Lâ ilâha illa-llâhu wahdahu lâ sharîka lah, lahu-l-mulku wa lahu-l-hamdu wa huwa \'alâ kulli shay\'in qadîr. Subhâna-llâh, wal-hamdu lillâh, wa lâ ilâha illa-llâh, wa-llâhu akbar, wa lâ hawla wa lâ quwwata illâ billâhi-l-\'Aliyyi-l-\'Azîm. Rabbi-ghfir lî.',
        french: 'Nulle divinité ne mérite l\'adoration sauf Allah, Seul, sans associé. À Lui la royauté et la louange, et Il est Omnipotent. Gloire à Allah, louange à Allah, nulle divinité sauf Allah, Allah est le Plus Grand, il n\'y a de force ni de puissance qu\'en Allah le Très-Haut, l\'Immense. Seigneur, pardonne-moi.',
        source: 'Al-Bukhari',
        virtue: 'Celui qui la prononce en s\'éveillant la nuit puis invoque est exaucé.',
      ),
      DhikrItem(
        arabic: 'الْحَمْدُ لِلَّهِ الَّذِي عَافَانِي فِي جَسَدِي، وَرَدَّ عَلَيَّ رُوحِي، وَأَذِنَ لِي بِذِكْرِهِ',
        phonetic: 'Al-hamdu lillâhi l-ladhî \'âfânî fî jasadî, wa radda \'alayya rûhî, wa adhina lî bi-dhikrih.',
        french: 'Louange à Allah qui a préservé mon corps, m\'a rendu mon âme et m\'a permis de L\'évoquer.',
        source: 'At-Tirmidhi',
      ),
    ],
  ),
  AdhkarCategory(
    id: 'morning',
    title: 'Des invocations à réciter le matin',
    shortTitle: 'Matin',
    arabicTitle: 'أذكار الصباح',
    icon: Icons.wb_sunny_rounded,
    accent: Color(0xFFF2C97D),
    items: [
      DhikrItem(
        arabic: 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَن ذَا الَّذِي يَشْفَعُ عِندَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ',
        phonetic: 'Allâhu lâ ilâha illâ huwal-Hayyul-Qayyûm, lâ ta\'khudhuhu sinatun wa lâ nawm…',
        french: 'Ayat al-Kursi — Allah ! Point de divinité à part Lui, le Vivant, Celui qui subsiste par Lui-même…',
        source: 'Sourate Al-Baqara (2:255)',
        virtue: 'Protège jusqu\'au soir contre les démons.',
      ),
      DhikrItem(
        arabic: 'قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ',
        phonetic: 'Qul huwa-llâhu ahad · Allâhu-s-samad · Lam yalid wa lam yûlad · Wa lam yakun lahu kufuwan ahad.',
        french: 'Sourate Al-Ikhlas (+ Al-Falaq & An-Nas, 3 fois chacune).',
        source: 'Abu Dawud & At-Tirmidhi',
        repeatCount: 3,
        virtue: 'Suffit contre tout mal matin et soir.',
      ),
      DhikrItem(
        arabic: 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
        phonetic: 'Asbahnâ wa asbaha-l-mulku lillâh, wal-hamdu lillâh, lâ ilâha illa-llâhu wahdahu lâ sharîka lah, lahu-l-mulku wa lahu-l-hamdu wa huwa \'alâ kulli shay\'in qadîr.',
        french: 'Nous voici au matin et la royauté appartient à Allah. Louange à Allah. Point de divinité sauf Allah, Seul sans associé, à Lui la royauté et la louange, Il est Omnipotent.',
        source: 'Muslim',
      ),
      DhikrItem(
        arabic: 'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ',
        phonetic: 'Allâhumma Anta Rabbî lâ ilâha illâ Anta, khalaqtanî wa anâ \'abduk, wa anâ \'alâ \'ahdika wa wa\'dika mâ stata\'t, a\'ûdhu bika min sharri mâ sana\'t, abû\'u laka bi-ni\'matika \'alayya wa abû\'u bi-dhanbî faghfir lî fa-innahu lâ yaghfiru-dh-dhunûba illâ Ant.',
        french: 'Sayyid al-Istighfar — Ô Allah, Tu es mon Seigneur, nulle divinité sauf Toi. Tu m\'as créé et je suis Ton serviteur… Pardonne-moi car nul autre que Toi ne pardonne les péchés.',
        source: 'Al-Bukhari',
        virtue: 'La maîtresse des demandes de pardon.',
      ),
      DhikrItem(
        arabic: 'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ',
        phonetic: 'Bismi-llâhi l-ladhî lâ yadurru ma\'a-smihi shay\'un fî-l-ardi wa lâ fî-s-samâ\'i wa huwa-s-Samî\'u-l-\'Alîm.',
        french: 'Au nom d\'Allah, Celui dont le Nom préserve de tout mal sur terre et dans le ciel, et Il est l\'Audient, l\'Omniscient.',
        source: 'Abu Dawud & At-Tirmidhi',
        repeatCount: 3,
      ),
      DhikrItem(
        arabic: 'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا',
        phonetic: 'Radîtu billâhi rabban, wa bil-islâmi dînan, wa bi-Muhammadin (salla-llâhu \'alayhi wa sallam) nabiyyâ.',
        french: 'J\'agrée Allah comme Seigneur, l\'Islam comme religion et Muhammad ﷺ comme Prophète.',
        source: 'Ahmad & Abu Dawud',
        repeatCount: 3,
      ),
      DhikrItem(
        arabic: 'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ أَصْلِحْ لِي شَأْنِي كُلَّهُ وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ',
        phonetic: 'Yâ Hayyu yâ Qayyûm, bi-rahmatika astaghîth, aslih lî sha\'nî kullahu wa lâ takilnî ilâ nafsî tarfata \'ayn.',
        french: 'Ô Vivant, ô Subsistant par Toi-même ! J\'implore secours par Ta miséricorde : améliore toutes mes affaires et ne m\'abandonne pas à moi-même ne serait-ce que le temps d\'un clin d\'œil.',
        source: 'Al-Hakim',
      ),
      DhikrItem(
        arabic: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
        phonetic: 'Subhâna-llâhi wa bi-hamdih.',
        french: 'Gloire et pureté à Allah ainsi que Sa louange.',
        source: 'Muslim',
        repeatCount: 100,
        virtue: 'Ses péchés sont effacés fussent-ils comme l\'écume de la mer.',
      ),
    ],
  ),
  AdhkarCategory(
    id: 'evening',
    title: 'Des invocations à réciter le soir',
    shortTitle: 'Soir',
    arabicTitle: 'أذكار المساء',
    icon: Icons.nights_stay_rounded,
    accent: Color(0xFF7C8CFF),
    items: [
      DhikrItem(
        arabic: 'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
        phonetic: 'Amsaynâ wa amsâ-l-mulku lillâh, wal-hamdu lillâh, lâ ilâha illa-llâhu wahdahu lâ sharîka lah, lahu-l-mulku wa lahu-l-hamdu wa huwa \'alâ kulli shay\'in qadîr.',
        french: 'Nous voici au soir et la royauté appartient à Allah. Louange à Allah. Point de divinité sauf Allah, Seul sans associé, à Lui la royauté et la louange, Il est Omnipotent.',
        source: 'Muslim',
      ),
      DhikrItem(
        arabic: 'اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ وَإِلَيْكَ الْمَصِيرُ',
        phonetic: 'Allâhumma bika amsaynâ, wa bika asbahnâ, wa bika nahyâ, wa bika namûtu wa ilayka-l-masîr.',
        french: 'Ô Allah, c\'est par Toi que nous sommes au soir et par Toi que nous sommes au matin ; par Toi nous vivons, par Toi nous mourons et vers Toi est le retour.',
        source: 'At-Tirmidhi',
      ),
      DhikrItem(
        arabic: 'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ',
        phonetic: 'A\'ûdhu bi-kalimâti-llâhi-t-tâmmâti min sharri mâ khalaq.',
        french: 'Je cherche refuge auprès des paroles parfaites d\'Allah contre le mal de ce qu\'Il a créé.',
        source: 'Muslim',
        repeatCount: 3,
      ),
      DhikrItem(
        arabic: 'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ',
        phonetic: 'Bismi-llâhi l-ladhî lâ yadurru ma\'a-smihi shay\'un fî-l-ardi wa lâ fî-s-samâ\'i wa huwa-s-Samî\'u-l-\'Alîm.',
        french: 'Au nom d\'Allah, Celui dont le Nom préserve de tout mal sur terre et dans le ciel, et Il est l\'Audient, l\'Omniscient.',
        source: 'Abu Dawud & At-Tirmidhi',
        repeatCount: 3,
      ),
      DhikrItem(
        arabic: 'حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ',
        phonetic: 'Hasbiya-llâhu lâ ilâha illâ huwa, \'alayhi tawakkaltu wa huwa Rabbu-l-\'Arshi-l-\'Azîm.',
        french: 'Allah me suffit ! Point de divinité sauf Lui. En Lui je place ma confiance et Il est le Seigneur du Trône immense.',
        source: 'Abu Dawud',
        repeatCount: 7,
      ),
    ],
  ),
  AdhkarCategory(
    id: 'sleep',
    title: 'Des invocations à réciter avant de dormir',
    shortTitle: 'Avant de dormir',
    arabicTitle: 'أذكار النوم',
    icon: Icons.bedtime_rounded,
    accent: Color(0xFF9C7BFF),
    items: [
      DhikrItem(
        arabic: 'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا',
        phonetic: 'Bismika-llâhumma amûtu wa ahyâ.',
        french: 'C\'est en Ton nom, ô Allah, que je meurs et que je vis.',
        source: 'Al-Bukhari',
      ),
      DhikrItem(
        arabic: 'اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ',
        phonetic: 'Allâhumma qinî \'adhâbaka yawma tab\'athu \'ibâdak.',
        french: 'Ô Allah, préserve-moi de Ton châtiment le jour où Tu ressusciteras Tes serviteurs.',
        source: 'Abu Dawud & At-Tirmidhi',
        repeatCount: 3,
      ),
      DhikrItem(
        arabic: 'سُبْحَانَ اللَّهِ (33) · الْحَمْدُ لِلَّهِ (33) · اللَّهُ أَكْبَرُ (34)',
        phonetic: 'Subhâna-llâh (×33) · Al-hamdu lillâh (×33) · Allâhu Akbar (×34).',
        french: 'Gloire à Allah (33 fois), Louange à Allah (33 fois), Allah est le Plus Grand (34 fois).',
        source: 'Al-Bukhari & Muslim',
        repeatCount: 33,
      ),
      DhikrItem(
        arabic: 'اللَّهُمَّ أَسْلَمْتُ نَفْسِي إِلَيْكَ، وَفَوَّضْتُ أَمْرِي إِلَيْكَ، وَوَجَّهْتُ وَجْهِي إِلَيْكَ، وَأَلْجَأْتُ ظَهْرِي إِلَيْكَ، رَغْبَةً وَرَهْبَةً إِلَيْكَ، لَا مَلْجَأَ وَلَا مَنْجَا مِنْكَ إِلَّا إِلَيْكَ',
        phonetic: 'Allâhumma aslamtu nafsî ilayk, wa fawwadtu amrî ilayk, wa wajjahtu wajhî ilayk, wa alja\'tu zahrî ilayk, raghbatan wa rahbatan ilayk, lâ malja\'a wa lâ manjâ minka illâ ilayk.',
        french: 'Ô Allah, je Te soumets mon âme, je Te confie mon sort, je tourne mon visage vers Toi et m\'appuie sur Toi par désir et crainte de Toi. Il n\'y a de refuge ni de salut contre Toi qu\'en Toi.',
        source: 'Al-Bukhari & Muslim',
      ),
    ],
  ),
  AdhkarCategory(
    id: 'after_prayer',
    title: 'Des invocations à réciter après le salaam (salut final)',
    shortTitle: 'Après la prière',
    arabicTitle: 'أذكار بعد الصلاة',
    icon: Icons.mosque_rounded,
    accent: Color(0xFF00D68F),
    items: [
      DhikrItem(
        arabic: 'أَسْتَغْفِرُ اللَّهَ (ثَلَاثًا) · اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
        phonetic: 'Astaghfiru-llâh (×3) · Allâhumma Anta-s-Salâmu wa minka-s-salâm, tabârakta yâ dha-l-jalâli wal-ikrâm.',
        french: 'Je demande pardon à Allah (3 fois). Ô Allah, Tu es la Paix et la paix vient de Toi. Béni sois-Tu, ô Détenteur de la Majesté et de la Générosité.',
        source: 'Muslim',
        repeatCount: 3,
      ),
      DhikrItem(
        arabic: 'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، اللَّهُمَّ لَا مَانِعَ لِمَا أَعْطَيْتَ، وَلَا مُعْطِيَ لِمَا مَنَعْتَ، وَلَا يَنْفَعُ ذَا الْجَدِّ مِنْكَ الْجَدُّ',
        phonetic: 'Lâ ilâha illa-llâhu wahdahu lâ sharîka lah, lahu-l-mulku wa lahu-l-hamdu wa huwa \'alâ kulli shay\'in qadîr. Allâhumma lâ mâni\'a limâ a\'tayta wa lâ mu\'tiya limâ mana\'t…',
        french: 'Nulle divinité sauf Allah, Seul sans associé… Ô Allah, nul ne peut empêcher ce que Tu donnes et nul ne peut donner ce que Tu refuses.',
        source: 'Al-Bukhari & Muslim',
      ),
      DhikrItem(
        arabic: 'سُبْحَانَ اللَّهِ',
        phonetic: 'Subhâna-llâh',
        french: 'Gloire et pureté à Allah.',
        source: 'Muslim',
        repeatCount: 33,
      ),
      DhikrItem(
        arabic: 'الْحَمْدُ لِلَّهِ',
        phonetic: 'Al-hamdu lillâh',
        french: 'Louange à Allah.',
        source: 'Muslim',
        repeatCount: 33,
      ),
      DhikrItem(
        arabic: 'اللَّهُ أَكْبَرُ',
        phonetic: 'Allâhu Akbar',
        french: 'Allah est le Plus Grand.',
        source: 'Muslim',
        repeatCount: 33,
      ),
      DhikrItem(
        arabic: 'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ',
        phonetic: 'Allâhumma a\'innî \'alâ dhikrika wa shukrika wa husni \'ibâdatik.',
        french: 'Ô Allah, aide-moi à T\'évoquer, à Te remercier et à T\'adorer de la meilleure manière.',
        source: 'Abu Dawud & An-Nasa\'i',
      ),
    ],
  ),
  AdhkarCategory(
    id: 'leave_home',
    title: 'Quand on sort de la maison',
    shortTitle: 'Sortir de chez soi',
    arabicTitle: 'دعاء الخروج من المنزل',
    icon: Icons.meeting_room_rounded,
    accent: Color(0xFF00D4FF),
    items: [
      DhikrItem(
        arabic: 'بِسْمِ اللَّهِ، تَوَكَّلْتُ عَلَى اللَّهِ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
        phonetic: 'Bismi-llâh, tawakkaltu \'ala-llâh, wa lâ hawla wa lâ quwwata illâ billâh.',
        french: 'Au nom d\'Allah, je place ma confiance en Allah ; il n\'y a de force ni de puissance qu\'en Allah.',
        source: 'Abu Dawud & At-Tirmidhi',
        virtue: 'On lui dit : « Tu es guidé, protégé et préservé » et Satan s\'écarte de lui.',
      ),
      DhikrItem(
        arabic: 'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ أَنْ أَضِلَّ أَوْ أُضَلَّ، أَوْ أَزِلَّ أَوْ أُزَلَّ، أَوْ أَظْلِمَ أَوْ أُظْلَمَ، أَوْ أَجْهَلَ أَوْ يُجْهَلَ عَلَيَّ',
        phonetic: 'Allâhumma innî a\'ûdhu bika an adilla aw udall, aw azilla aw uzall, aw azlima aw uzlam, aw ajhala aw yujhala \'alayy.',
        french: 'Ô Allah, je cherche refuge auprès de Toi contre le fait d\'égarer ou d\'être égaré, de fauter ou d\'être poussé à la faute, d\'être injuste ou de subir l\'injustice.',
        source: 'Abu Dawud & An-Nasa\'i',
      ),
    ],
  ),
  AdhkarCategory(
    id: 'enter_home',
    title: 'Quand on entre à la maison',
    shortTitle: 'Entrer chez soi',
    arabicTitle: 'دعاء الدخول إلى المنزل',
    icon: Icons.home_rounded,
    accent: Color(0xFF42A5F5),
    items: [
      DhikrItem(
        arabic: 'بِسْمِ اللَّهِ وَلَجْنَا، وَبِسْمِ اللَّهِ خَرَجْنَا، وَعَلَى اللَّهِ رَبِّنَا تَوَكَّلْنَا',
        phonetic: 'Bismi-llâhi walajnâ, wa bismi-llâhi kharajnâ, wa \'ala-llâhi rabbinâ tawakkalnâ.',
        french: 'Au nom d\'Allah nous entrons, au nom d\'Allah nous sortons, et en Allah notre Seigneur nous plaçons notre confiance. (Puis saluer sa famille).',
        source: 'Abu Dawud',
      ),
    ],
  ),
  AdhkarCategory(
    id: 'mosque_enter',
    title: 'En entrant à la mosquée',
    shortTitle: 'Entrer mosquée',
    arabicTitle: 'دعاء دخول المسجد',
    icon: Icons.domain_rounded,
    accent: Color(0xFF26A69A),
    items: [
      DhikrItem(
        arabic: 'أَعُوذُ بِاللَّهِ الْعَظِيمِ، وَبِوَجْهِهِ الْكَرِيمِ، وَسُلْطَانِهِ الْقَدِيمِ، مِنَ الشَّيْطَانِ الرَّجِيمِ · بِسْمِ اللَّهِ وَالصَّلَاةُ وَالسَّلَامُ عَلَى رَسُولِ اللَّهِ، اللَّهُمَّ افْتَحْ لِي أَبْوَابَ رَحْمَتِكَ',
        phonetic: 'Bismi-llâh, was-salâtu was-salâmu \'alâ Rasûli-llâh. Allâhumma-ftah lî abwâba rahmatik.',
        french: 'Au nom d\'Allah, prière et salut sur le Messager d\'Allah. Ô Allah, ouvre-moi les portes de Ta miséricorde.',
        source: 'Muslim & Abu Dawud',
      ),
    ],
  ),
  AdhkarCategory(
    id: 'mosque_leave',
    title: 'En sortant de la mosquée',
    shortTitle: 'Sortir mosquée',
    arabicTitle: 'دعاء الخروج من المسجد',
    icon: Icons.directions_walk_rounded,
    accent: Color(0xFF29B6F6),
    items: [
      DhikrItem(
        arabic: 'بِسْمِ اللَّهِ وَالصَّلَاةُ وَالسَّلَامُ عَلَى رَسُولِ اللَّهِ، اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنْ فَضْلِكَ، اللَّهُمَّ اعْصِمْنِي مِنَ الشَّيْطَانِ الرَّجِيمِ',
        phonetic: 'Bismi-llâh, was-salâtu was-salâmu \'alâ Rasûli-llâh. Allâhumma innî as\'aluka min fadlik.',
        french: 'Au nom d\'Allah, prière et salut sur le Messager d\'Allah. Ô Allah, je Te demande de Ta grâce et protège-moi de Satan le banni.',
        source: 'Muslim & Ibn Majah',
      ),
    ],
  ),
  AdhkarCategory(
    id: 'dressing',
    title: 'L\'invocation à réciter quand on s\'habille',
    shortTitle: 'S\'habiller',
    arabicTitle: 'دعاء لبس الثوب',
    icon: Icons.checkroom_rounded,
    accent: Color(0xFFAB47BC),
    items: [
      DhikrItem(
        arabic: 'الْحَمْدُ لِلَّهِ الَّذِي كَسَانِي هَذَا الثَّوْبَ وَرَزَقَنِيهِ مِنْ غَيْرِ حَوْلٍ مِنِّي وَلَا قُوَّةٍ',
        phonetic: 'Al-hamdu lillâhi l-ladhî kasânî hâdha-th-thawba wa razaqanîhi min ghayri hawlin minnî wa lâ quwwah.',
        french: 'Louange à Allah qui m\'a vêtu de cet habit et me l\'a accordé sans aucune force ni puissance de ma part.',
        source: 'Abu Dawud & At-Tirmidhi',
      ),
    ],
  ),
  AdhkarCategory(
    id: 'food',
    title: 'Avant et après le repas',
    shortTitle: 'Repas',
    arabicTitle: 'أذكار الطعام',
    icon: Icons.restaurant_rounded,
    accent: Color(0xFFFFA726),
    items: [
      DhikrItem(
        arabic: 'بِسْمِ اللَّهِ (وإن نسي: بِسْمِ اللَّهِ فِي أَوَّلِهِ وَآخِرِهِ)',
        phonetic: 'Bismi-llâh (en cas d\'oubli : Bismi-llâhi fî awwalihi wa âkhirih).',
        french: 'Au nom d\'Allah (et si on oublie au début : Au nom d\'Allah à son début et à sa fin).',
        source: 'Abu Dawud & At-Tirmidhi',
      ),
      DhikrItem(
        arabic: 'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنِي هَذَا وَرَزَقَنِيهِ مِنْ غَيْرِ حَوْلٍ مِنِّي وَلَا قُوَّةٍ',
        phonetic: 'Al-hamdu lillâhi l-ladhî at\'amanî hâdhâ wa razaqanîhi min ghayri hawlin minnî wa lâ quwwah.',
        french: 'Louange à Allah qui m\'a nourri de ceci et me l\'a accordé sans force ni puissance de ma part.',
        source: 'At-Tirmidhi',
      ),
    ],
  ),
  AdhkarCategory(
    id: 'travel',
    title: 'Invocation du voyage & en voiture',
    shortTitle: 'Voyage',
    arabicTitle: 'دعاء السفر',
    icon: Icons.flight_takeoff_rounded,
    accent: Color(0xFF0088FF),
    items: [
      DhikrItem(
        arabic: 'اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ · سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ وَإِنَّا إِلَى رَبِّنَا لَمُنْقَلِبُونَ · اللَّهُمَّ إِنَّا نَسْأَلُكَ فِي سَفَرِنَا هَذَا الْبِرَّ وَالتَّقْوَى',
        phonetic: 'Allâhu Akbar (×3). Subhâna-lladhî sakhkhara lanâ hâdhâ wa mâ kunnâ lahu muqrinîn wa innâ ilâ rabbinâ la-munqalibûn. Allâhumma innâ nas\'aluka fî safarinâ hâdha-l-birra wat-taqwâ.',
        french: 'Allah est le Plus Grand (×3). Gloire à Celui qui a mis ceci à notre service alors que nous n\'étions pas capables de le dominer, et c\'est vers notre Seigneur que nous retournerons. Ô Allah, nous Te demandons dans ce voyage la piété et la crainte révérencielle.',
        source: 'Muslim',
      ),
    ],
  ),
  AdhkarCategory(
    id: 'anxiety',
    title: 'En cas de souci, anxiété ou tristesse',
    shortTitle: 'Sérénité',
    arabicTitle: 'دعاء الهم والحزن',
    icon: Icons.favorite_rounded,
    accent: Color(0xFFFF5C77),
    items: [
      DhikrItem(
        arabic: 'لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ',
        phonetic: 'Lâ ilâha illâ Anta subhânaka innî kuntu mina-z-zâlimîn.',
        french: 'Invocation du Prophète Younous — Nulle divinité sauf Toi ! Pureté à Toi ! J\'ai vraiment été parmi les injustes.',
        source: 'Sourate Al-Anbiya (21:87) · At-Tirmidhi',
        repeatCount: 3,
      ),
      DhikrItem(
        arabic: 'اللَّهُمَّ إِنِّي عَبْدُكَ، ابْنُ عَبْدِكَ، ابْنُ أَمَتِكَ، نَاصِيَتِي بِيَدِكَ، مَاضٍ فِيَّ حُكْمُكَ، عَدْلٌ فِيَّ قَضَاؤُكَ، أَسْأَلُكَ بِكُلِّ اسْمٍ هُوَ لَكَ… أَنْ تَجْعَلَ الْقُرْآنَ رَبِيعَ قَلْبِي، وَنُورَ صَدْرِي، وَجَلَاءَ حُزْنِي، وَذَهَابَ هَمِّي',
        phonetic: 'Allâhumma innî \'abduka… an taj\'ala-l-Qur\'âna rabî\'a qalbî, wa nûra sadrî, wa jalâ\'a huznî, wa dhahâba hammî.',
        french: 'Ô Allah, je suis Ton serviteur… Fais du Coran le printemps de mon cœur, la lumière de ma poitrine, ce qui dissipe ma tristesse et éloigne mon souci.',
        source: 'Ahmad',
      ),
    ],
  ),
  AdhkarCategory(
    id: 'istikhara',
    title: 'Invocation de la consultation (Istikhara)',
    shortTitle: 'Istikhara',
    arabicTitle: 'دعاء الاستخارة',
    icon: Icons.explore_rounded,
    accent: Color(0xFF00C896),
    items: [
      DhikrItem(
        arabic: 'اللَّهُمَّ إِنِّي أَسْتَخِيرُكَ بِعِلْمِكَ، وَأَسْتَقْدِرُكَ بِقُدْرَتِكَ، وَأَسْأَلُكَ مِنْ فَضْلِكَ الْعَظِيمِ، فَإِنَّكَ تَقْدِرُ وَلَا أَقْدِرُ، وَتَعْلَمُ وَلَا أَعْلَمُ، وَأَنْتَ عَلَّامُ الْغُيُوبِ',
        phonetic: 'Allâhumma innî astakhîruka bi-\'ilmik, wa astaqdiruka bi-qudratik, wa as\'aluka min fadlika-l-\'azîm, fa-innaka taqdiru wa lâ aqdir, wa ta\'lamu wa lâ a\'lam, wa Anta \'allâmu-l-ghuyûb.',
        french: 'Ô Allah, je Te consulte par Ta science, je Te demande force par Ta puissance et je sollicite Ton immense grâce ; car Tu es capable et je ne le suis pas, Tu sais et je ne sais pas, et Tu es le Grand Connaisseur de l\'invisible.',
        source: 'Al-Bukhari',
      ),
    ],
  ),
  AdhkarCategory(
    id: 'protection',
    title: 'Protection, Rouqiya & apaisement',
    shortTitle: 'Protection',
    arabicTitle: 'الرقية والتحصين',
    icon: Icons.shield_rounded,
    accent: Color(0xFF5E6BFF),
    items: [
      DhikrItem(
        arabic: 'أُعِيذُكُمَا بِكَلِمَاتِ اللَّهِ التَّامَّةِ مِنْ كُلِّ شَيْطَانٍ وَهَامَّةٍ، وَمِنْ كُلِّ عَيْنٍ لَامَّةٍ',
        phonetic: 'U\'îdhukumâ bi-kalimâti-llâhi-t-tâmmati min kulli shaytânin wa hâmmah, wa min kulli \'aynin lâmmah.',
        french: 'Je vous place sous la protection des paroles parfaites d\'Allah contre tout démon, toute bête venimeuse et tout mauvais œil.',
        source: 'Al-Bukhari',
        repeatCount: 3,
      ),
      DhikrItem(
        arabic: 'أَذْهِبِ الْبَأْسَ رَبَّ النَّاسِ، اشْفِ أَنْتَ الشَّافِي، لَا شِفَاءَ إِلَّا شِفَاؤُكَ، شِفَاءً لَا يُغَادِرُ سَقَمًا',
        phonetic: 'Adhhibi-l-ba\'sa Rabba-n-nâs, ishfi Anta-sh-Shâfî, lâ shifâ\'a illâ shifâ\'uk, shifâ\'an lâ yughâdiru saqamâ.',
        french: 'Éloigne le mal, Seigneur des hommes ! Guéris, car c\'est Toi le Guérisseur ; point de guérison si ce n\'est Ta guérison, une guérison qui ne laisse aucune maladie.',
        source: 'Al-Bukhari & Muslim',
        repeatCount: 3,
      ),
    ],
  ),
  AdhkarCategory(
    id: 'rain',
    title: 'Lorsqu\'il pleut',
    shortTitle: 'Pluie',
    arabicTitle: 'دعاء نزول المطر',
    icon: Icons.water_drop_rounded,
    accent: Color(0xFF38BDF8),
    items: [
      DhikrItem(
        arabic: 'اللَّهُمَّ صَيِّبًا نَافِعًا',
        phonetic: 'Allâhumma sayyiban nâfi\'â.',
        french: 'Ô Allah, fais-en une pluie bénéfique !',
        source: 'Al-Bukhari',
      ),
      DhikrItem(
        arabic: 'مُطِرْنَا بِفَضْلِ اللَّهِ وَرَحْمَتِهِ',
        phonetic: 'Mutirnâ bi-fadli-llâhi wa rahmatih.',
        french: 'Nous avons reçu la pluie par la grâce et la miséricorde d\'Allah.',
        source: 'Al-Bukhari & Muslim',
      ),
    ],
  ),
  AdhkarCategory(
    id: 'adhan',
    title: 'Pendant et après l\'appel à la prière (Adhan)',
    shortTitle: 'Adhan',
    arabicTitle: 'أذكار الأذان',
    icon: Icons.campaign_rounded,
    accent: Color(0xFFEAB308),
    items: [
      DhikrItem(
        arabic: 'اللَّهُمَّ رَبَّ هَذِهِ الدَّعْوَةِ التَّامَّةِ، وَالصَّلَاةِ الْقَائِمَةِ، آتِ مُحَمَّدًا الْوَسِيلَةَ وَالْفَضِيلَةَ، وَابْعَثْهُ مَقَامًا مَحْمُودًا الَّذِي وَعَدْتَهُ',
        phonetic: 'Allâhumma Rabba hâdhihi-d-da\'wati-t-tâmmah, was-salâti-l-qâ\'imah, âti Muhammadan-il-wasîlata wal-fadîlah, wab\'ath-hu maqâman mahmûdan-illadhî wa\'adtah.',
        french: 'Ô Allah, Seigneur de cet appel parfait et de la prière qui va s\'accomplir, accorde à Muhammad ﷺ l\'intercession et l\'excellence, et ressuscite-le au rang louable que Tu lui as promis.',
        source: 'Al-Bukhari',
        virtue: 'Celui qui la récite après l\'Adhan mérite l\'intercession du Prophète ﷺ.',
      ),
    ],
  ),
  AdhkarCategory(
    id: 'salawat',
    title: 'Prière sur le Prophète ﷺ & Vendredi',
    shortTitle: 'Salawat',
    arabicTitle: 'الصلاة على النبي ﷺ',
    icon: Icons.auto_awesome_rounded,
    accent: Color(0xFFF5C96B),
    items: [
      DhikrItem(
        arabic: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ، كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ إِنَّكَ حَمِيدٌ مَجِيدٌ',
        phonetic: 'Allâhumma salli \'alâ Muhammadin wa \'alâ âli Muhammad, kamâ sallayta \'alâ Ibrâhîma wa \'alâ âli Ibrâhîm, innaka Hamîdun Majîd.',
        french: 'Ô Allah, prie sur Muhammad et sur la famille de Muhammad, comme Tu as prié sur Ibrahim et sur la famille d\'Ibrahim ; Tu es certes Digne de louange et de gloire.',
        source: 'Al-Bukhari & Muslim',
        repeatCount: 10,
      ),
    ],
  ),
];
