/* The QR generator, ported from the second page of the web showcase
   ( the standalone QR mockup ): seven types — link, text, phone,
   email, SMS, WhatsApp, address — squares or dots, colours with the
   WCAG contrast check, an image at the center ( never stored, level
   H while it sits there ), the byte counter of the payload and the
   exports JPEG, PNG and SVG. The engine lives in qr_engine.dart, the
   payloads and the drawing rules travel from the mockup unchanged.
   Lot 260 walks the ORDER of the HTML mockup ( the qr-grid of its
   stylesheet: the settings over two thirds at the left, the preview
   over one third at the right, the format and the download under the
   canvas, the Colors fold of the whole-width button ) while the
   COLOURS stay the ones of the site ( styles.css of the Drive ): the
   fields and the selects wear the glass of the theme ( the fill,
   the border, the radius of 12 of the mockup's .fld-group ), the
   labels sit muted above them, the placeholders keep the grey
   #9ca3af of the site, and the six pairs of the palette follow the
   blue family of PATCH213, the violet pairs of the mockup leave.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io' show File;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import 'package:lestang_outils/core/backup.dart';
import 'package:lestang_outils/core/countries.dart';
import 'package:lestang_outils/shared/glass_card.dart';
import 'package:lestang_outils/core/l10n.dart' show Translator;
import 'package:lestang_outils/core/qr_engine.dart';
import 'package:lestang_outils/core/style.dart';

/* the ISO zone of silence: 4 modules */
const _border = 4;

/* the calling codes of the maquette: iso, then the dial */
const _ccRaw =
    'af 93,al 355,dz 213,ad 376,ao 244,ar 54,am 374,au 61,at 43,az 994,bs 1,'
    'bh 973,bd 880,bb 1,by 375,be 32,bz 501,bj 229,bt 975,bo 591,ba 387,'
    'bw 267,br 55,bn 673,bg 359,bf 226,bi 257,kh 855,cm 237,ca 1,cv 238,'
    'cf 236,td 235,cl 56,cn 86,co 57,cd 243,cg 242,cr 506,ci 225,hr 387,'
    'cu 53,cy 357,cz 420,dk 45,dj 253,dm 1,do 1,ec 593,eg 20,sv 503,gq 240,'
    'er 291,ee 372,sz 268,et 251,fj 679,fi 358,fr 33,ga 241,gm 220,ge 995,'
    'de 49,gh 233,gr 30,gl 299,gd 1,gt 502,gn 224,gw 245,gy 592,ht 509,'
    'hn 504,hu 36,is 354,in 91,id 62,ir 98,iq 964,ie 353,il 972,it 39,jm 1,'
    'jp 81,jo 962,kz 7,ke 254,ki 686,kw 965,kg 996,la 855,lv 371,lb 961,'
    'ls 266,lr 231,ly 218,li 423,lt 370,lu 352,mg 261,mw 265,my 60,mv 960,'
    'ml 223,mt 356,mr 222,mu 230,mx 52,md 373,mc 377,mn 976,me 382,ma 212,'
    'mz 258,mm 95,na 264,nr 674,np 977,nl 31,nz 64,ni 505,ne 227,ng 234,'
    'kp 850,mk 389,no 47,om 968,pk 92,pw 680,ps 970,pa 507,pg 675,py 595,'
    'pe 51,ph 63,pl 48,pt 351,qa 974,ro 40,ru 7,rw 250,ws 685,sm 378,'
    'st 239,sa 966,sn 221,rs 381,sc 248,sl 232,sg 65,sk 421,si 386,sb 677,'
    'so 252,za 27,kr 82,ss 211,es 34,lk 94,sd 249,sr 597,se 46,ch 41,'
    'sy 963,tw 886,tj 992,tz 255,th 66,tg 228,to 676,tt 1,tn 216,tr 90,'
    'tm 993,tv 688,ug 256,ua 380,ae 971,gb 44,us 1,uy 598,uz 998,vu 678,'
    'va 39,ve 58,vn 84,eh 212,ye 967,zm 260,zw 263';
final List<(String, String)> _ccList = [
  for (final p in _ccRaw.split(','))
    (p.split(' ')[0], p.split(' ')[1])
];

/* the grouping of a phone number, the way the chosen country prints
   it: only the preview reads it, the QR keeps the raw international */
const _fmt = <String, List<int>>{
  '33': [1, 2, 2, 2, 2], '1': [3, 3, 4], '44': [4, 6], '49': [3, 4],
  '39': [3, 3, 4], '34': [3, 3, 3], '351': [3, 3, 3], '32': [2, 3, 2, 2],
  '31': [2, 3, 4, 4], '352': [2, 3, 3, 3], '41': [2, 3, 4, 4],
  '91': [5, 5], '55': [2, 5, 4], '81': [3, 4, 4], '82': [2, 4, 4],
  '86': [3, 4, 4], '7': [3, 3, 2, 2], '90': [3, 3, 2, 2],
  '20': [2, 4, 4], '212': [1, 2, 2, 2, 2], '61': [4, 4],
};

/* the grey placeholder hints of the address fields, one public place
   per country that prints its own format */
const _samples = <String, List<String>>{
  'fr': ['7 rue de Rivoli', 'Bât. A, bureau 402', '75001', 'Paris'],
  'be': ['Grand-Place', 'Bureau 12', '1000', 'Bruxelles'],
  'ch': ['Bärenplatz 1', 'Büro 12', '3011', 'Bern'],
  'de': ['Pariser Platz 1', 'Gebäude B, Zimmer 12', '10117', 'Berlin'],
  'gb': ['Tower Bridge', 'Flat 12', 'SE1 2TG', 'London'],
  'us': ['1 Liberty Island', 'Apt 12', '10004', 'New York'],
  'jp': ['4-2-8 Shibakoen', '2F', '105-0011', 'Tokyo'],
};

/* the six colour pairs of the palette: lot 260 walks them over to
   the blue family of the site ( PATCH213, the deep blues and the
   cyans of styles.css ), the violet pairs of the standalone mockup
   leave, every pair keeps the 3:1 contrast of the engine */
const _palette = [
  ('#000000', '#ffffff'),
  ('#2563eb', '#ffffff'),
  ('#1d4ed8', '#ffffff'),
  ('#0e7490', '#ffffff'),
  ('#155e75', '#ffffff'),
  ('#ffffff', '#0b1026'),
];

final _hexOk = RegExp(r'^#[0-9a-fA-F]{6}$');
final _mailOk = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/* the digits of a typed phone number: spaces, dots and dashes leave */
String _num(String s) => s.replaceAll(RegExp(r'[^\d]'), '');

String _dialGroups(String dial, String d) {
  final g = [...(_fmt[dial] ?? const [3, 3, 2, 2])];
  final out = <String>[];
  var s = d;
  while (s.isNotEmpty && g.isNotEmpty) {
    final n = g.removeAt(0);
    out.add(s.substring(0, math.min(n, s.length)));
    s = s.substring(math.min(n, s.length));
  }
  if (s.isNotEmpty) out.add(s);
  return out.join(' ');
}

/* the WCAG luminance of a colour, then the contrast ratio: below 3:1
   the combination is refused, the preview falls back to black and
   white */
double _lum(String hex) {
  final n = int.parse(hex.substring(1), radix: 16);
  double can(int v) {
    final x = v / 255;
    return x <= .03928 ? x / 12.92 : math.pow((x + .055) / 1.055, 2.4).toDouble();
  }

  return .2126 * can(n >> 16 & 255) + .7152 * can(n >> 8 & 255) +
      .0722 * can(n & 255);
}

bool _legible(String fg, String bg) =>
    (math.max(_lum(fg), _lum(bg)) + .05) /
        (math.min(_lum(fg), _lum(bg)) + .05) >=
    3;

/* the detection patterns stay square whatever the shape of the
   modules ( ISO 18004 ) */
bool _inPattern(int r, int c, int t) =>
    (r < 7 && c < 7) || (r < 7 && c >= t - 7) || (r >= t - 7 && c < 7);

/* the drawing of the QR, ported from the canvas of the mockup: the
   background, the modules ( squares merged on the module grid, dots
   with the finders kept square ) and the center image on its
   background box in whole modules */
void _draw(Canvas canvas, double px, QrResult res, Color fg, Color bg,
    bool round, ui.Image? logo) {
  final t = res.size, total = t + 2 * _border, scale = px / total;
  canvas.drawRect(Offset.zero & Size(px, px), Paint()..color = bg);
  final p = Paint()
    ..color = fg
    ..isAntiAlias = false;
  for (var r = 0; r < t; r++) {
    for (var c = 0; c < t; c++) {
      if (res.matrix[r][c] != 1) continue;
      if (round && !_inPattern(r, c, t)) {
        canvas.drawCircle(
            Offset((c + _border + .5) * scale, (r + _border + .5) * scale),
            scale / 2,
            Paint()..color = fg);
      } else {
        canvas.drawRect(
            Rect.fromLTWH((c + _border) * scale, (r + _border) * scale, scale, scale),
            p);
      }
    }
  }
  if (logo != null) {
    /* the box of the center image in whole modules, then the image
       fitted inside with its 8 % margin */
    final bm = (total * .3).round(), b0 = (total - bm) ~/ 2;
    canvas.drawRect(
        Rect.fromLTWH(b0 * scale, b0 * scale, bm * scale, bm * scale),
        Paint()..color = bg);
    final box = bm * scale, margin = (box * .08).roundToDouble();
    final usable = box - 2 * margin;
    final e2 = math.min(usable / logo.width, usable / logo.height);
    final lw = logo.width * e2, lh = logo.height * e2;
    canvas.drawImageRect(
        logo,
        Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()),
        Rect.fromLTWH((px - lw) / 2, (px - lh) / 2, lw, lh),
        Paint()..filterQuality = FilterQuality.medium);
  }
}

/* the SVG of the QR: the squares merge in a single path ( no white
   anti-aliasing seam between the modules at scale ), the dots stay
   circles, the center image embeds as a data URL */
String _svgOf(QrResult res, String fg, String bg, bool round, String? dataUrl,
    ui.Image? logo) {
  final t = res.size, total = t + 2 * _border;
  var s = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $total $total">';
  s += '<rect width="$total" height="$total" fill="$bg"/>';
  var pathData = '';
  for (var r = 0; r < t; r++) {
    for (var c = 0; c < t; c++) {
      if (res.matrix[r][c] != 1) continue;
      if (round && !_inPattern(r, c, t)) {
        s += '<circle cx="${c + _border + .5}" cy="${r + _border + .5}" '
            'r=".5" fill="$fg"/>';
      } else {
        pathData += 'M${c + _border} ${r + _border}h1v1h-1z';
      }
    }
  }
  if (pathData.isNotEmpty) s += '<path d="$pathData" fill="$fg"/>';
  if (logo != null && dataUrl != null) {
    final box = (total * .3).round(), margin = (box * .08).round();
    final bx = (total - box) ~/ 2;
    s += '<rect x="$bx" y="$bx" width="$box" height="$box" fill="$bg"/>';
    final usable = box - 2 * margin;
    final e2 = math.min(usable / logo.width, usable / logo.height);
    final lw = logo.width * e2, lh = logo.height * e2;
    s += '<image href="$dataUrl" x="${((total - lw) / 2).toStringAsFixed(2)}" '
        'y="${((total - lh) / 2).toStringAsFixed(2)}" '
        'width="${lw.toStringAsFixed(2)}" height="${lh.toStringAsFixed(2)}"/>';
  }
  return '$s</svg>';
}

class QrScreen extends StatefulWidget {
  final Translator translator;
  const QrScreen(this.translator, {super.key});

  @override
  State<QrScreen> createState() => _QrScreenState();
}

class _QrScreenState extends State<QrScreen> {
  String _type = 'url';
  bool _round = false;
  String _fg = '#000000', _bg = '#ffffff';
  bool _fold = false;
  String _format = 'png';
  String _cc = '33';
  String _pays = 'fr';
  ui.Image? _logo;
  String? _logoUrl;
  bool _logoGif = false;

  final _c = {
    'url': TextEditingController(),
    'text': TextEditingController(),
    'tel': TextEditingController(),
    'mail': TextEditingController(),
    'objet': TextEditingController(),
    'body': TextEditingController(),
    'sms': TextEditingController(),
    'smsTxt': TextEditingController(),
    'wa': TextEditingController(),
    'waTxt': TextEditingController(),
    'street': TextEditingController(),
    'extra': TextEditingController(),
    'postal': TextEditingController(),
    'city': TextEditingController(),
    'hexFg': TextEditingController(),
    'hexBg': TextEditingController(),
  };

  @override
  void initState() {
    super.initState();
    _c['hexFg']!.text = _fg;
    _c['hexBg']!.text = _bg;
    for (final e in _c.values) {
      e.addListener(() {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    for (final e in _c.values) {
      e.dispose();
    }
    super.dispose();
  }

  /* the payload of the chosen type, ported from contenu(): the url
     gains its scheme, the phone its international form, the mail its
     subject and body, the address the postal format of its country
     and the OpenStreetMap query */
  String get _contenu {
    final dial = _cc;
    String v(String k) => _c[k]!.text;
    String fullPhone(String k) {
      final d = _num(v(k)).replaceFirst(RegExp(r'^00'), '');
      if (d.isEmpty) return '';
      final d2 = d.replaceFirst(RegExp(r'^0+(?=.)'), '');
      return d2.isEmpty ? '' : '$dial$d2';
    }

    switch (_type) {
      case 'url':
        final u = v('url');
        if (u.trim().isEmpty) return '';
        final uu = u.trim();
        return RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*:').hasMatch(uu)
            ? uu
            : 'https://$uu';
      case 'text':
        return v('text');
      case 'tel':
        final n = fullPhone('tel');
        return n.isEmpty ? '' : 'tel:+$n';
      case 'mail':
        final m = v('mail');
        if (m.trim().isEmpty) return '';
        if (!_mailOk.hasMatch(m)) return '';
        final q = <String>[];
        if (v('objet').isNotEmpty) {
          q.add('subject=${Uri.encodeComponent(v('objet'))}');
        }
        if (v('body').isNotEmpty) {
          q.add('body=${Uri.encodeComponent(v('body'))}');
        }
        return q.isEmpty ? 'mailto:$m' : 'mailto:$m?${q.join('&')}';
      case 'sms':
        final n = fullPhone('sms');
        if (n.isEmpty) return '';
        return v('smsTxt').isNotEmpty ? 'SMSTO:+$n:${v('smsTxt')}' : 'SMSTO:+$n';
      case 'wa':
        final n = fullPhone('wa');
        if (n.isEmpty) return '';
        return v('waTxt').isNotEmpty
            ? 'https://wa.me/$n?text=${Uri.encodeComponent(v('waTxt'))}'
            : 'https://wa.me/$n';
      case 'addr':
        final iso = _pays;
        final name = countryName(iso.toUpperCase(), iso.toUpperCase(), widget.translator.language);
        final r = v('street'), extra = v('extra'), postal = v('postal'), city = v('city');
        final postalCity =
            [postal, city].where((x) => x.isNotEmpty).toList().join(' ');
        List<String> lines;
        if (iso == 'fr' || iso == 'be') {
          lines = [r, postalCity];
        } else if (iso == 'ch' || iso == 'de') {
          lines = [r, postalCity, name];
        } else if (iso == 'gb') {
          lines = [r, city, postal.toUpperCase(), name];
        } else if (iso == 'us') {
          lines = [r, city.isEmpty ? postal.toUpperCase() : '$city, ${postal.toUpperCase()}', name];
        } else if (iso == 'jp') {
          lines = [name, postal.isNotEmpty && city.isNotEmpty ? '$postal-$city' : (postal.isNotEmpty ? postal : city), r];
        } else {
          lines = [r, postalCity, name];
        }
        lines = lines.where((x) => x.isNotEmpty).toList();
        /* the complement follows the street, in every format */
        lines = lines.expand((l) => l == r && extra.isNotEmpty ? [l, extra] : [l]).toList();
        return lines.isEmpty
            ? ''
            : 'https://www.openstreetmap.org/search?query='
                '${Uri.encodeComponent(lines.join(', '))}';
    }
    return '';
  }

  /* the preview of the typed phone number, grouped the way the chosen
     country prints it */
  String get _telApercu {
    final k = switch (_type) { 'tel' => 'tel', 'sms' => 'sms', 'wa' => 'wa', _ => '' };
    if (k.isEmpty) return '';
    final d = _num(_c[k]!.text).replaceFirst(RegExp(r'^00'), '');
    if (d.isEmpty) return '';
    final d2 = d.replaceFirst(RegExp(r'^0+(?=.)'), '');
    return '+$_cc ${_dialGroups(_cc, d2)}';
  }

  bool get _mailInvalide =>
      _type == 'mail' && _c['mail']!.text.isNotEmpty && !_mailOk.hasMatch(_c['mail']!.text);

  void _pickLogo() async {
    final file = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'Image', extensions: [
        'png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp', 'svg'
      ])
    ]);
    if (file == null) return;
    final bytes = await File(file.path).readAsBytes();
    /* the file of the image is never kept: the pixels stay in memory
       for the canvas, the SVG export embeds the data URL */
    ui.FrameInfo frame;
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      frame = await codec.getNextFrame();
    } catch (e) {
      return;
    }
    final mime = bytes.length > 3 &&
            bytes[0] == 0x89 &&
            bytes[1] == 0x50
        ? 'image/png'
        : bytes.length > 3 && bytes[0] == 0xFF && bytes[1] == 0xD8
            ? 'image/jpeg'
            : bytes.length > 3 && bytes[0] == 0x47 && bytes[1] == 0x49
                ? 'image/gif'
                : 'image/png';
    setState(() {
      _logo = frame.image;
      _logoUrl = 'data:$mime;base64,${base64Encode(bytes)}';
      _logoGif = mime == 'image/gif';
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    /* lot 260: the qr-grid of the mockup, the settings stretch over
       two thirds at the left, the preview column sits at the right */
    return GlassCard(
        maxWidth: 760,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final e in const [
                    ('url', 'Lien'),
                    ('text', 'Texte'),
                    ('tel', 'Téléphone'),
                    ('mail', 'Email'),
                    ('sms', 'SMS'),
                    ('wa', 'WhatsApp'),
                    ('addr', 'Adresse'),
                  ])
                    ChoiceChip(
                      label: Text(e.$2),
                      selected: _type == e.$1,
                      onSelected: (_) => setState(() => _type = e.$1),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              _fields(context, dark),
              const SizedBox(height: 12),
              /* the shape of the modules, the two segments of the
                 mockup */
              Wrap(spacing: 8, children: [
                ChoiceChip(
                    label: const Text('Carrés'),
                    selected: !_round,
                    onSelected: (_) => setState(() => _round = false)),
                ChoiceChip(
                    label: const Text('Ronds'),
                    selected: _round,
                    onSelected: (_) => setState(() => _round = true)),
              ]),
              if (_round)
                const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                        'Les points ronds sont purement décoratifs : ils '
                        'peuvent empêcher la lecture du QR code. Privilégiez '
                        'les carrés pour un scan fiable.',
                        style: TextStyle(
                            fontSize: kFsLabel,
                            color: Color(0xFFF59E0B)))),
              const SizedBox(height: 8),
              /* lot 260: the Colors fold of the mockup (
                 button.qr-col ), the whole-width button, the chevron
                 at the right */
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () => setState(() => _fold = !_fold),
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      const Text('Couleurs',
                          style: TextStyle(fontSize: kFsBody)),
                      const Spacer(),
                      Icon(
                          _fold ? Icons.expand_less : Icons.expand_more,
                          size: 18),
                    ])),
              ),
              if (_fold) _colors(context, dark),
              const SizedBox(height: 10),
              Wrap(spacing: 8, children: [
                OutlinedButton.icon(
                    onPressed: _pickLogo,
                    icon: const Icon(Icons.add_photo_alternate),
                    label: const Text('Ajouter une image au centre')),
                if (_logo != null)
                  OutlinedButton.icon(
                      onPressed: () => setState(() {
                            _logo?.dispose();
                            _logo = null;
                            _logoUrl = null;
                            _logoGif = false;
                          }),
                      icon: const Icon(Icons.remove_circle_outline),
                      label: const Text("Retirer l'image au centre")),
              ]),
              if (_logo != null)
                const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text("Le fichier de l'image n'est jamais conservé.",
                        style:
                            TextStyle(fontSize: kFsLabel, color: Colors.grey))),
                  ])),
          const SizedBox(width: 16),
          /* lot 260: the preview column of the mockup ( .qr-view ):
             the canvas, the byte counter, the format and the
             download under it, the gif note at the bottom */
          SizedBox(
              width: 260,
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _preview(),
                    const SizedBox(height: 8),
                    _formatRow(context, dark),
                    if (_logoGif)
                      const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text(
                              'Pour un QR code animé, veuillez '
                              'télécharger en SVG',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: kFsLabel,
                                  color: Colors.grey))),
                  ])),
        ]));
  }

  /* lot 260: the field of the mockup ( .fld-group ): the muted label
     sits above the input, the input wears the glass of the site ( the
     fill and the border of the theme, the radius of 12 ), the
     placeholder keeps the grey #9ca3af of the site; width caps the
     hex fields of the fold, mono gives them the monospace of the
     mockup ( .qr-hex ) */
  Widget _field(BuildContext context, bool dark, String key, String label,
      {int lines = 1,
      String? hint,
      double? width,
      bool mono = false,
      ValueChanged<String>? onChanged}) {
    final column = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 4),
            child: Text(label,
                style: TextStyle(
                    fontSize: kFsLabel,
                    color: Theme.of(context).hintColor)),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: glassFill(dark),
              border: Border.all(color: glassBorder(dark)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              controller: _c[key],
              maxLines: lines,
              minLines: lines,
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: const TextStyle(color: Color(0xff9ca3af)),
              ),
              style: mono
                  ? const TextStyle(
                      fontSize: kFsBody,
                      fontFamily: 'Consolas',
                      fontFamilyFallback: ['Cascadia Mono', 'monospace'])
                  : const TextStyle(fontSize: kFsBody),
              onChanged: onChanged,
            ),
          ),
        ]);
    return width == null
        ? column
        : SizedBox(width: width, child: column);
  }

  /* lot 260: the select of the mockup ( select.fld-cc ): the same
     label above, the same glass box, the drawn arrow of the theme */
  Widget _select(BuildContext context, bool dark,
      {required String label, required Widget dropdown}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 4),
              child: Text(label,
                  style: TextStyle(
                      fontSize: kFsLabel,
                      color: Theme.of(context).hintColor)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: glassFill(dark),
                border: Border.all(color: glassBorder(dark)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: dropdown,
            ),
          ]),
    );
  }

  Widget _fields(BuildContext context, bool dark) {
    switch (_type) {
      case 'url':
        return _field(context, dark, 'url', 'URL');
      case 'text':
        return _field(context, dark, 'text', 'Texte à afficher', lines: 4);
      case 'tel':
        return Column(mainAxisSize: MainAxisSize.min, children: [
          _callingCodes(context, dark),
          _field(context, dark, 'tel', 'Numéro de téléphone'),
          if (_telApercu.isNotEmpty)
            Align(
                alignment: Alignment.centerLeft,
                child: Text(_telApercu,
                    style: const TextStyle(
                        fontSize: kFsLabel, color: Colors.grey))),
          const Text('Format international, avec l\'indicatif du pays.',
              style: TextStyle(fontSize: kFsLabel, color: Colors.grey)),
        ]);
      case 'mail':
        return Column(mainAxisSize: MainAxisSize.min, children: [
          _field(context, dark, 'mail', 'Email'),
          if (_mailInvalide)
            const Align(
                alignment: Alignment.centerLeft,
                child: Text('Adresse email invalide.',
                    style: TextStyle(fontSize: kFsLabel, color: Colors.red))),
          _field(context, dark, 'objet', 'Objet'),
          _field(context, dark, 'body', 'Message', lines: 3),
        ]);
      case 'sms':
        return Column(mainAxisSize: MainAxisSize.min, children: [
          _callingCodes(context, dark),
          _field(context, dark, 'sms', 'Numéro de téléphone'),
          if (_telApercu.isNotEmpty)
            Align(
                alignment: Alignment.centerLeft,
                child: Text(_telApercu,
                    style: const TextStyle(
                        fontSize: kFsLabel, color: Colors.grey))),
          _field(context, dark, 'smsTxt', 'Message pré-rempli'),
        ]);
      case 'wa':
        return Column(mainAxisSize: MainAxisSize.min, children: [
          _callingCodes(context, dark),
          _field(context, dark, 'wa', 'Numéro de téléphone'),
          if (_telApercu.isNotEmpty)
            Align(
                alignment: Alignment.centerLeft,
                child: Text(_telApercu,
                    style: const TextStyle(
                        fontSize: kFsLabel, color: Colors.grey))),
          _field(context, dark, 'waTxt', 'Message pré-rempli'),
        ]);
      default:
        final ex = _samples[_pays] ?? const ['', '', '', ''];
        return Column(mainAxisSize: MainAxisSize.min, children: [
          _select(context, dark,
              label: 'Pays',
              dropdown: DropdownButton<String>(
                value: _pays,
                isExpanded: true,
                underline: const SizedBox(),
                style: TextStyle(
                    fontSize: kFsBody,
                    color: Theme.of(context).colorScheme.onSurface),
                items: [
                  for (final (iso, _) in _ccList)
                    DropdownMenuItem(
                        value: iso,
                        child: Text(countryName(iso.toUpperCase(),
                            iso.toUpperCase(),
                            widget.translator.language))),
                ],
                onChanged: (v) => setState(() => _pays = v ?? _pays))),
          _field(context, dark, 'street', 'Numéro et rue', hint: ex[0]),
          _field(context, dark, 'extra', 'Complément (bâtiment, étage…)',
              hint: ex[1]),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                child: _field(context, dark, 'postal', 'Code postal',
                    hint: ex[2])),
            const SizedBox(width: 10),
            Expanded(
                child:
                    _field(context, dark, 'city', 'Ville', hint: ex[3])),
          ]),
          if (_adresseLignes.isNotEmpty)
            /* lot 260: the transcription box of the mockup (
               .apercu-box ) wears the glass of the site, radius 12 */
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: glassFill(dark),
                border: Border.all(color: glassBorder(dark)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Adresse à transcrire dans le QR code',
                        style:
                            TextStyle(fontSize: kFsCaption, color: Colors.grey)),
                    const SizedBox(height: 2),
                    Text(_adresseLignes.join('\n'),
                        style: const TextStyle(fontSize: kFsBody)),
                  ]),
            ),
        ]);
    }
  }

  /* the calling code select, shared by the three phone types: the
     three read the same dial */
  Widget _callingCodes(BuildContext context, bool dark) {
    return _select(context, dark,
        label: 'Indicatif pays',
        dropdown: DropdownButton<String>(
          value: _cc,
          isExpanded: true,
          underline: const SizedBox(),
          style: TextStyle(
              fontSize: kFsBody,
              color: Theme.of(context).colorScheme.onSurface),
          items: [
            for (final (iso, dial) in _ccList)
              DropdownMenuItem(
                  value: dial,
                  child: Text(
                      '${countryName(iso.toUpperCase(), iso.toUpperCase(), widget.translator.language)} (+$dial)')),
          ],
          onChanged: (v) => setState(() => _cc = v ?? _cc),
        ));
  }

  /* the transcription of the address, the lines the QR will carry */
  List<String> get _adresseLignes {
    if (_type != 'addr') return const [];
    final iso = _pays;
    final name = countryName(iso.toUpperCase(), iso.toUpperCase(), widget.translator.language);
    final r = _c['street']!.text,
        extra = _c['extra']!.text,
        postal = _c['postal']!.text,
        city = _c['city']!.text;
    final postalCity = [postal, city].where((x) => x.isNotEmpty).toList().join(' ');
    List<String> lines;
    if (iso == 'fr' || iso == 'be') {
      lines = [r, postalCity];
    } else if (iso == 'ch' || iso == 'de') {
      lines = [r, postalCity, name];
    } else if (iso == 'gb') {
      lines = [r, city, postal.toUpperCase(), name];
    } else if (iso == 'us') {
      lines = [r, city.isEmpty ? postal.toUpperCase() : '$city, ${postal.toUpperCase()}', name];
    } else if (iso == 'jp') {
      lines = [name, postal.isNotEmpty && city.isNotEmpty ? '$postal-$city' : (postal.isNotEmpty ? postal : city), r];
    } else {
      lines = [r, postalCity, name];
    }
    lines = lines.where((x) => x.isNotEmpty).toList();
    return lines
        .expand((l) => l == r && extra.isNotEmpty ? [l, extra] : [l])
        .toList();
  }

  /* the colour fold: two hex fields, the six pairs of the palette and
     the contrast warning; lot 260 walks the fields over to the glass
     box of the site with the monospace of the mockup ( .qr-hex ),
     the warning takes the amber of the site */
  Widget _colors(BuildContext context, bool dark) {
    final ok = _legible(_fg, _bg);
    return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _field(context, dark, 'hexFg', 'Points (HEX)',
                width: 120,
                mono: true,
                onChanged: (v) {
                  if (_hexOk.hasMatch(v)) setState(() => _fg = v);
                }),
            const SizedBox(width: 12),
            _field(context, dark, 'hexBg', 'Fond (HEX)',
                width: 120,
                mono: true,
                onChanged: (v) {
                  if (_hexOk.hasMatch(v)) setState(() => _bg = v);
                }),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (fg, bg) in _palette)
              Tooltip(
                message: '$fg sur $bg',
                child: InkWell(
                onTap: () => setState(() {
                  _fg = fg;
                  _bg = bg;
                  _c['hexFg']!.text = fg;
                  _c['hexBg']!.text = bg;
                }),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _hex(bg),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey),
                  ),
                  child: Center(
                      child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                              color: _hex(fg), shape: BoxShape.circle))),
                ),
              ),
              ),
          ]),
          if (!ok)
            const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                    'Contraste insuffisant : cette combinaison rend le QR '
                    'code difficile à lire — aperçu revenu au noir et blanc.',
                    style: TextStyle(
                        fontSize: kFsLabel, color: Color(0xFFF59E0B)))),
        ]));
  }

  Widget _preview() {
    final txt = _contenu;
    final level = _logo != null ? 'H' : 'L';
    final max = capacity(level, 10);
    /* nothing to encode: the light grey watermark of the showcase,
       never downloadable */
    final res = txt.isEmpty
        ? generate('https://lestang.paris', 'L')
        : generate(txt, level);
    final n = txt.isEmpty ? 0 : utf8.encode(txt).length;
    var fg = _fg, bg = _bg;
    if (txt.isNotEmpty) {
      final ok = _legible(_fg, _bg);
      fg = ok ? _fg : '#000000';
      bg = ok ? _bg : '#ffffff';
    } else {
      fg = '#c8cfdd';
      bg = '#ffffff';
    }
    return Column(children: [
      /* lot 260: the canvas of the mockup ( #qr-canvas ), the radius
         of the site, no frame */
      Container(
        width: 220,
        height: 220,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
        child: Semantics(
            label: 'Aperçu du QR code',
            image: true,
            child: CustomPaint(
          painter: _QrPainter(res, _hex(fg), _hex(bg), _round,
              txt.isEmpty ? null : _logo),
          size: const Size(220, 220),
        ),
        ),
      ),
      const SizedBox(height: 6),
      Text(
          n > max
              ? 'Trop long : $max octets maximum au niveau $level.'
              : '$n / $max octets',
          style: TextStyle(
              fontSize: kFsLabel,
              color: n > max ? Colors.red : Colors.grey)),
    ]);
  }

  /* lot 260: the format select and the download of the mockup sit
     under the canvas, the box wears the glass of the site, the
     button keeps the blue of the theme */
  Widget _formatRow(BuildContext context, bool dark) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
          width: 110,
          child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: glassFill(dark),
                border: Border.all(color: glassBorder(dark)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButton<String>(
                  value: _format,
                  isExpanded: true,
                  underline: const SizedBox(),
                  style: TextStyle(
                      fontSize: kFsBody,
                      color: Theme.of(context).colorScheme.onSurface),
                  items: const [
                    DropdownMenuItem(value: 'jpeg', child: Text('JPEG')),
                    DropdownMenuItem(value: 'png', child: Text('PNG')),
                    DropdownMenuItem(value: 'svg', child: Text('SVG')),
                  ],
                  onChanged: (v) =>
                      setState(() => _format = v ?? _format)))),
      const SizedBox(width: 10),
      FilledButton.icon(
          onPressed: _download,
          icon: const Icon(Icons.download),
          label: const Text('Télécharger')),
    ]);
  }

  Future<void> _download() async {
    final txt = _contenu;
    if (txt.isEmpty) return;
    final withLogo = _logo != null;
    final res = generate(txt, withLogo ? 'H' : 'L');
    if (res == null) return;
    final ok = _legible(_fg, _bg);
    final fg = ok ? _fg : '#000000', bg = ok ? _bg : '#ffffff';
    if (_format == 'svg') {
      final s = _svgOf(res, fg, bg, _round, _logoUrl, _logo);
      await saveBytes('qr-code.svg', utf8.encode(s));
      return;
    }
    /* the raster exports render at 512 px, the honest screen size of
       the web canvas */
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    _draw(canvas, 512, res, _hex(fg), _hex(bg), _round, _logo);
    final picture = recorder.endRecording();
    final image = await picture.toImage(512, 512);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return;
    if (_format == 'png') {
      await saveBytes('qr-code.png', data.buffer.asUint8List());
      return;
    }
    final rgba = await image.toByteData();
    if (rgba == null) return;
    final photo = img.Image.fromBytes(
        width: 512,
        height: 512,
        bytes: rgba.buffer,
        format: img.Format.uint8,
        numChannels: 4);
    await saveBytes('qr-code.jpeg', img.encodeJpg(photo));
  }
}

Color _hex(String s) => Color(int.parse(s.substring(1), radix: 16) | 0xFF000000);

/* the preview painter: the drawing rules of the exports, at the size
   of the preview box */
class _QrPainter extends CustomPainter {
  final QrResult? res;
  final Color fg, bg;
  final bool round;
  final ui.Image? logo;
  const _QrPainter(this.res, this.fg, this.bg, this.round, this.logo);

  @override
  void paint(Canvas canvas, Size size) {
    if (res == null) return;
    _draw(canvas, size.width, res!, fg, bg, round, logo);
  }

  @override
  bool shouldRepaint(_QrPainter old) =>
      old.res != res || old.fg != fg || old.bg != bg || old.round != round ||
      old.logo != logo;
}
