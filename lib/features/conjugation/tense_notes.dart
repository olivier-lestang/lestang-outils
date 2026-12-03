/* The notes of the tenses of the conjugation table: the title of a
   tense carries a tooltip that tells the context of use of the
   tense, in the language of the conjugation, with an example of the
   literature of the public domain when a safe one exists ( the
   fairy-tale openings are folklore, the quotes name their author ).
   The note of a tense the map does not know is empty : the title
   then shows no tooltip at all.
   SPDX-License-Identifier: MIT. */

/* the notes, keyed by language then "mood|tense" ; the keys follow
   the names the engines give to the moods and their tenses */
const _notes = <String, Map<String, String>>{
  'fr': {
    'Infinitif|présent': 'Le nom du verbe, tel qu\'au dictionnaire.',
    'Infinitif|passé': 'L\'action achevée à l\'infinitif : '
        '« après avoir chanté ».',
    'Indicatif|présent': 'Ce qui est vrai au moment de parler, ou '
        'toujours. « Je pense, donc je suis. » (Descartes, 1637)',
    'Indicatif|imparfait': 'Durée ou habitude du passé, le décor '
        'd\'un récit. « Il était une fois... » (contes de Perrault)',
    'Indicatif|passé simple': 'L\'action achevée du récit écrit. '
        '« ...elle rencontra le compère loup. » (Perrault)',
    'Indicatif|futur simple': 'Ce qui viendra. '
        '« Demain, dès l\'aube... je partirai. » (Hugo, 1847)',
    'Indicatif|passé composé': 'Passé achevé lié au présent : '
        'c\'est le passé de la langue parlée.',
    'Indicatif|plus-que-parfait': 'Un passé avant un autre passé : '
        '« il avait déjà mangé quand je suis arrivé ».',
    'Indicatif|passé antérieur': 'Passé immédiatement antérieur, '
        'après « quand » ou « à peine », dans le récit au passé '
        'simple.',
    'Indicatif|futur antérieur': 'Une action achevée avant une '
        'autre à venir : « quand tu auras fini... ».',
    'Conditionnel|présent': 'Hypothèse, souhait, politesse : '
        '« j\'aimerais... ».',
    'Conditionnel|passé': 'Le regret ou l\'irréel du passé : '
        '« il aurait suffi de... ».',
    'Subjonctif|présent': 'Volonté, doute, émotion : '
        '« il faut qu\'il vienne ».',
    'Subjonctif|imparfait': 'Le subjonctif du récit littéraire, '
        'très soutenu. « Qu\'il mourût ! » (Corneille, Horace, '
        '1640)',
    'Subjonctif|passé': 'Le subjonctif d\'une action achevée : '
        '« je doute qu\'il soit venu ».',
    'Subjonctif|plus-que-parfait': 'Le subjonctif d\'un passé '
        'avant le passé du récit, littéraire et très soutenu.',
    'Impératif|présent': 'Ordre, conseil, prière. '
        '« Va, je ne te hais point. » (Corneille, Le Cid, 1637)',
    'Impératif|passé': 'L\'impératif d\'une action achevée : '
        '« ayez fini avant midi ».',
    'Participe|présent': 'La forme en -ant, adjectif ou '
        'complément : « la grenouille voulant s\'agrandir ».',
    'Participe|passé': 'La forme des temps composés, la seule qui '
        's\'accorde. « La cigale, ayant chanté tout l\'été, se '
        'trouva fort dépourvue. » (La Fontaine)',
  },
  'es': {
    'Infinitivo|presente': 'El nombre del verbo, el del diccionario.',
    'Infinitivo|compuesto': 'La acción acabada en infinitivo : '
        '« haber amado ».',
    'Indicativo|presente': 'Lo que ocurre ahora o siempre. '
        '« Yo sé quién soy. » (Cervantes, Don Quijote)',
    'Indicativo|pretérito imperfecto': 'Costumbre o fondo del '
        'pasado. « ...no ha mucho tiempo que vivía un hidalgo. » '
        '(Cervantes, Don Quijote)',
    'Indicativo|pretérito perfecto simple': 'La acción acabada del '
        'relato. « ...vino a perder el juicio. » (Cervantes, '
        'Don Quijote)',
    'Indicativo|futuro simple': 'Lo que vendrá.',
    'Indicativo|pretérito perfecto compuesto': 'El pasado ligado al '
        'presente : « hoy he comido ».',
    'Indicativo|pretérito pluscuamperfecto': 'Un pasado antes de '
        'otro pasado.',
    'Indicativo|pretérito anterior': 'Casi desaparecido, solo la '
        'lengua escrita : « apenas hubo llegado... ».',
    'Indicativo|futuro compuesto': 'Lo acabado antes de otro hecho '
        'futuro.',
    'Condicional|simple': 'Hipótesis o cortesía : '
        '« compraría... ».',
    'Condicional|compuesto': 'Lo irreal del pasado : '
        '« habría venido... ».',
    'Subjuntivo|presente': 'Deseo, duda, emoción : '
        '« quizá venga ».',
    'Subjuntivo|pretérito imperfecto': 'El subjuntivo de la '
        'hipótesis : « si pudiera... ».',
    'Subjuntivo|futuro (arcaico)': 'Forma literaria y jurídica '
        '( « hubiere » ) : hoy apenas vive en los textos.',
    'Subjuntivo|pretérito perfecto': 'El subjuntivo de una acción '
        'acabada : « que haya venido ».',
    'Subjuntivo|pretérito pluscuamperfecto': '« Hubiera comido » : '
        'lo irreal del pasado.',
    'Imperativo|presente': 'Orden o ruego : « ven », « venga ».',
    'Participio|pasado': 'La forma invariable de los tiempos '
        'compuestos : amado, comido.',
    'Participio|presente': 'El gerundio : la forma en -ndo, la '
        'acción en su curso.',
  },
  'it': {
    'Infinito|presente': 'Il nome del verbo, quello del dizionario.',
    'Infinito|passato': 'Azione compiuta : « avere parlato ».',
    'Indicativo|presente': 'Ciò che accade ora o sempre. '
        '« Quel ramo del lago di Como, che volge a mezzogiorno » '
        '(Manzoni, I promessi sposi)',
    'Indicativo|imperfetto': 'Durata, abitudine, sfondo del '
        'racconto. « ...ché la diritta via era smarrita. » '
        '(Dante, Inferno)',
    'Indicativo|passato remoto': 'L\'azione compiuta del racconto '
        'scritto. « mi ritrovai per una selva oscura » '
        '(Dante, Inferno)',
    'Indicativo|futuro semplice': 'Ciò che verrà. '
        '« tu proverai sì come sa di sale lo pane altrui » '
        '(Dante, Paradiso)',
    'Indicativo|passato prossimo': 'Il passato della lingua '
        'parlata, legato al presente.',
    'Indicativo|trapassato': 'Un passato prima di un altro '
        'passato : « aveva già mangiato ».',
    'Indicativo|futuro anteriore': 'Ciò che sarà compiuto prima di '
        'un altro futuro.',
    'Condizionale|presente': 'Ipotesi o cortesia : '
        '« verrei... ».',
    'Condizionale|passato': 'Il non avvenuto, il rimpianto : '
        '« sarei venuto ».',
    'Congiuntivo|presente': 'Desiderio, dubbio, emozione : '
        '« credo che venga ».',
    'Congiuntivo|imperfetto': 'Il congiuntivo dell\'ipotesi : '
        '« se potessi... ».',
    'Congiuntivo|passato': 'Il congiuntivo di un\'azione compiuta : '
        '« che sia venuto ».',
    'Congiuntivo|trapassato': '« Se fossi venuto... » : '
        'l\'irreale del passato.',
    'Imperativo|presente': 'Ordine, preghiera, consiglio.',
    'Participio|passato': 'La forma dei tempi composti : parlato, '
        'creduto, venuto.',
  },
  'de': {
    'Infinitiv|Präsens': 'Nennform des Verbs, die Form des '
        'Wörterbuchs.',
    'Infinitiv|Perfekt': 'Abgeschlossenheit im Infinitiv : '
        '« geholfen haben ».',
    'Indikativ|Präsens': 'Was jetzt gilt oder immer gilt. '
        '« Ich weiß nicht, was soll es bedeuten. » (Heine, 1827)',
    'Indikativ|Präteritum': 'Das Erzähltempus der geschriebenen '
        'Sprache. « Es war einmal... » (Grimm)',
    'Indikativ|Perfekt': 'Das Perfekt der gesprochenen Sprache.',
    'Indikativ|Plusquamperfekt': 'Die Vorvergangenheit.',
    'Indikativ|Futur I': 'Was kommen wird.',
    'Indikativ|Futur II': 'Was bis zu einem künftigen Zeitpunkt '
        'abgeschlossen sein wird.',
    'Konjunktiv II|Präsens': 'Höflichkeit und irreale Wünsche ; '
        'die Sprache spricht heute die Umschreibung '
        '« würde + Infinitiv ».',
    'Konjunktiv II|Vergangenheit': 'Das Nichtgeschehene der '
        'Vergangenheit : « ich hätte... ».',
    'Imperativ|Präsens': 'Aufforderung : « komm », '
        '« kommen wir ».',
    'Partizip|Partizip II': 'Die Form der zusammengesetzten '
        'Zeiten : gemacht, gegangen.',
  },
  'pt': {
    'Infinitivo|impessoal': 'A forma do dicionário.',
    'Infinitivo|composto': 'Ação terminada : « ter falado ».',
    'Indicativo|presente': 'O que acontece agora ou sempre.',
    'Indicativo|pretérito imperfeito': 'O fundo do passado, o '
        'costume. « Era uma vez... » (conto popular)',
    'Indicativo|pretérito perfeito simples': 'A ação acabada do '
        'relato. « Passaram ainda além da Taprobana » (Camões, '
        'Os Lusíadas)',
    'Indicativo|futuro simples': 'O que virá.',
    'Indicativo|pretérito mais-que-perfeito': 'Um passado antes '
        'de outro passado.',
    'Indicativo|pretérito perfeito composto': 'O que dura até o '
        'presente : « tenho falado ».',
    'Indicativo|futuro anterior': 'O que estará acabado antes de '
        'outro futuro.',
    'Condicional|presente': 'Hipótese ou polidez : '
        '« falaria ».',
    'Condicional|passado': 'O irreal do passado : '
        '« teria vindo ».',
    'Conjuntivo|presente': 'Desejo, dúvida : « que ele fale ».',
    'Conjuntivo|pretérito imperfeito': 'A hipótese : '
        '« se pudesse... ».',
    'Conjuntivo|pretérito perfeito composto': 'O conjuntivo do que '
        'dura : « que ele tenha falado ».',
    'Conjuntivo|pretérito mais-que-perfeito composto': 'O irreal '
        'do passado no conjuntivo : « que tivesse vindo ».',
    'Imperativo|presente': 'Ordem, pedido.',
    'Particípio|passado': 'A forma dos tempos compostos. '
        '« por mares nunca de antes navegados » (Camões, '
        'Os Lusíadas)',
  },
  'pl': {
    'Tryb oznajmujący|czas teraźniejszy': 'To, co dzieje się '
        'teraz lub zawsze. « Litwo! Ojczyzno moja! ty jesteś jak '
        'zdrowie » (Mickiewicz, Pan Tadeusz)',
    'Tryb oznajmujący|czas przeszły': 'Czynność przeszła ; forma '
        'zależy od rodzaju : on pracował, ona pracowała, oni '
        'pracowali.',
    'Tryb oznajmujący|czas przyszły': 'Przyszłość złożona '
        '( będę pracować, będę pracował ) ; czasownik dokonany ma '
        'formę prostą ( zrobię ).',
    'Tryb przypuszczający|czas przeszły': 'Gdybanie : '
        '« zrobiłbym, gdybym mógł ».',
    'Tryb rozkazujący|czas teraźniejszy': 'Rozkaz, prośba : '
        '« pracuj », « pracujmy », « pracujcie ».',
    /* the irregular tables of być and iść label their imperative
       'présent', the regular verbs keep the Polish name above */
    'Tryb rozkazujący|présent': 'Rozkaz, prośba : « bądź » ( być ), '
        '« idź » ( iść ) ; temat nieregularny.',
  },
  'cs': {
    'Oznamovací způsob|přítomný': 'Děj probíhající nyní nebo '
        'obecně.',
    'Oznamovací způsob|budoucí': 'Budoucnost : « budu dělat » ; '
        'sloveso dokonavé má tvar prostý ( « udělám » ).',
    'Oznamovací způsob|minulý': 'Minulost : příčestí s pomocným '
        '« být ». « Bylo, nebylo... » (pohádka)',
    'Podmiňovací způsob|přítomný': '« Dělal bych » : přání, '
        'podmínka, zdvořilost.',
    'Rozkazovací způsob|přítomný': 'Rozkaz : « dělej », '
        '« dělejme », « dělejte ».',
    /* the irregular table of být labels its imperative 'présent',
       the regular verbs keep the Czech name above */
    'Rozkazovací způsob|présent': 'Rozkaz : « buď », « buďme », '
        '« buďte » ( být ).',
  },
  'ro': {
    'Infinitiv|prezent': 'Forma din dicționar.',
    'Infinitiv|perfect': 'Acțiune încheiată : « a fi vorbit ».',
    'Indicativ|prezent': 'Ce se întâmplă acum sau întotdeauna.',
    'Indicativ|imperfect': 'Acțiune durativă în trecut, fundalul '
        'povestirii.',
    'Indicativ|perfect simplu': 'Trecutul narațiunii scrise, mai '
        'ales în Muntenia.',
    'Indicativ|mai mult ca perfect': 'Un trecut înaintea altui '
        'trecut.',
    'Indicativ|perfect compus': 'Trecutul limbii vorbite. '
        '« A fost odată ca niciodată... » (poveste)',
    'Indicativ|viitor simplu': 'Ce va veni : « voi merge ».',
    'Condițional prezent|—': 'Ipoteză, politețe : « aș merge ».',
    'Conjunctiv|prezent': 'Voință, îndoială : « să vină ».',
    'Imperativ|prezent': 'Ordin, rugăminte.',
    'Participiu|trecut': 'Forma timpurilor compuse : « vorbit ».',
    'Gerunziu|prezent': '« Vorbind » : modul adverbial al acțiunii '
        'în desfășurare.',
  },
};

/* the note of one tense of one language, empty when the map knows
   none : the title shows no tooltip */
String tenseNote(String language, String mood, String tense) =>
    _notes[language]?['$mood|$tense'] ?? '';
