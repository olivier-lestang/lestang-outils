/* The domain of the trust panel of a PDF ( lot 187 ): the pure
   parsing of the raw text of a file ( its bytes read as latin1 plus
   its inflated streams ) and the verdict the screen shows. The
   markers of the dangerous entries are searched as text: the
   encryption dictionary, the embedded JavaScript ( reported, never
   executed ), the open action, the signature. No engine, no IO:
   the sandbox worker reads the file and hands the raw text over, the
   test suite feeds strings.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';

/// The level of risk of one document, the panel shows the warnings
/// of the level and up.
enum DocRisk { none, low, high }

/// The information of one PDF as the panel shows it.
class DocInfo {
  const DocInfo({
    this.title = '',
    this.author = '',
    this.subject = '',
    this.keywords = '',
    this.creator = '',
    this.producer = '',
    this.creationDate = '',
    this.modDate = '',
    this.encrypted = false,
    this.javascript = false,
    this.openAction = false,
    this.signature = false,
    this.pageCount = 0,
  });

  final String title;
  final String author;
  final String subject;
  final String keywords;
  final String creator;
  final String producer;
  final String creationDate;
  final String modDate;

  /// The /Encrypt dictionary is present: the content is ciphered.
  final bool encrypted;

  /// Embedded JavaScript is present ( /JS or /JavaScript ): reported
  /// by the panel, never executed by the app.
  final bool javascript;

  /// An open action or an additional action is present
  /// ( /OpenAction, /AA ): it would run on open in a full reader.
  final bool openAction;

  /// A digital signature with its byte range is present.
  final bool signature;

  /// The number of pages, read by the worker through pdfium.
  final int pageCount;

  Map<String, dynamic> toMap() => {
        'title': title,
        'author': author,
        'subject': subject,
        'keywords': keywords,
        'creator': creator,
        'producer': producer,
        'creationDate': creationDate,
        'modDate': modDate,
        'encrypted': encrypted,
        'javascript': javascript,
        'openAction': openAction,
        'signature': signature,
        'pageCount': pageCount,
      };

  static DocInfo? fromMap(Map<String, dynamic> m) {
    String s(String k) => m[k] is String ? m[k] as String : '';
    final pages = m['pageCount'];
    return DocInfo(
      title: s('title'),
      author: s('author'),
      subject: s('subject'),
      keywords: s('keywords'),
      creator: s('creator'),
      producer: s('producer'),
      creationDate: s('creationDate'),
      modDate: s('modDate'),
      encrypted: m['encrypted'] == true,
      javascript: m['javascript'] == true,
      openAction: m['openAction'] == true,
      signature: m['signature'] == true,
      pageCount: pages is int ? pages : 0,
    );
  }
}

/// The l10n keys of the warnings of one document, in the order the
/// panel shows them.
List<String> docWarningKeys(DocInfo i) => [
      if (i.encrypted) 'pdf-doc-avert-chiffre',
      if (i.javascript) 'pdf-doc-avert-js',
      if (i.openAction) 'pdf-doc-avert-action',
      if (i.signature) 'pdf-doc-signature',
    ];

/// The risk of one document: the encryption, the JavaScript and the
/// open actions are high ( they change what the file does ), the
/// signature alone is only a low note ( it certifies, it does not
/// threaten ).
/// lot 206vingtseptier: the HIGH risk keeps the encryption and the
/// JavaScript alone: a bare open action opens a view ( most of the
/// guides of the brands carry one ), it reads LOW with a signature,
/// the status bar stays silent for it ( the panel of the
/// informations keeps its note ).
DocRisk riskOf(DocInfo i) {
  if (i.encrypted || i.javascript) return DocRisk.high;
  if (i.openAction || i.signature) return DocRisk.low;
  return DocRisk.none;
}

/// Scans the raw text of a PDF ( bytes as latin1 plus the inflated
/// streams ): the Info dictionary fields and the markers of the
/// dangerous entries. [pageCount] comes from pdfium in the worker.
DocInfo scanDocInfo(String raw, {int pageCount = 0}) {
  String field(String name) => _infoField(raw, name);
  return DocInfo(
    title: field('Title'),
    author: field('Author'),
    subject: field('Subject'),
    keywords: field('Keywords'),
    creator: field('Creator'),
    producer: field('Producer'),
    creationDate: field('CreationDate'),
    modDate: field('ModDate'),
    encrypted: raw.contains('/Encrypt'),
    javascript:
        raw.contains('/JS') || raw.contains('/JavaScript'),
    openAction: raw.contains('/OpenAction') || raw.contains('/AA'),
    signature:
        raw.contains('/ByteRange') && raw.contains('/Sig'),
    pageCount: pageCount,
  );
}

/// One field of the Info dictionary: a literal string ( balanced
/// parentheses, backslash escapes, octal codes, line continuations )
/// or a hexadecimal string ( UTF-16BE when it starts with FEFF ).
String _infoField(String raw, String name) {
  final m = RegExp('/' + name + r'\s*').firstMatch(raw);
  if (m == null) return '';
  var i = m.end;
  if (i < raw.length && raw.codeUnitAt(i) == 40) {
    /* '(' opens a literal string */
    i++;
    var depth = 1;
    final buf = StringBuffer();
    while (i < raw.length && depth > 0) {
      final c = raw.codeUnitAt(i);
      if (c == 92) {
        /* backslash escape */
        if (i + 1 >= raw.length) break;
        final n = raw.codeUnitAt(i + 1);
        if (n >= 48 && n <= 55) {
          /* octal code, one to three digits */
          var code = n - 48;
          var k = i + 2;
          var digits = 1;
          while (k < raw.length && digits < 3) {
            final d = raw.codeUnitAt(k);
            if (d < 48 || d > 55) break;
            code = code * 8 + (d - 48);
            k++;
            digits++;
          }
          buf.writeCharCode(code & 0xFF);
          i = k;
          continue;
        }
        switch (n) {
          case 110:
            buf.writeCharCode(10);
            break;
          case 114:
            buf.writeCharCode(13);
            break;
          case 116:
            buf.writeCharCode(9);
            break;
          case 98:
            buf.writeCharCode(8);
            break;
          case 102:
            buf.writeCharCode(12);
            break;
          default:
            /* \( \) \\ and the line continuation \<EOL> */
            if (n == 10 || n == 13) {
              i += 2;
              if (i < raw.length &&
                  raw.codeUnitAt(i) == 10 &&
                  n == 13) {
                i++;
              }
              continue;
            }
            buf.writeCharCode(n);
        }
        i += 2;
        continue;
      }
      if (c == 40) {
        depth++;
      } else if (c == 41) {
        depth--;
        if (depth == 0) {
          i++;
          break;
        }
      }
      buf.writeCharCode(c);
      i++;
    }
    return buf.toString();
  }
  if (i < raw.length && raw.codeUnitAt(i) == 60) {
    /* '<' opens a hexadecimal string */
    final e = raw.indexOf('>', i);
    if (e < 0) return '';
    final hex = raw
        .substring(i + 1, e)
        .replaceAll(RegExp(r'\s'), '');
    if (hex.isEmpty) return '';
    if (hex.length % 2 == 1) return '';
    final bytes = <int>[];
    for (var k = 0; k + 1 < hex.length; k += 2) {
      final b = int.tryParse(hex.substring(k, k + 2), radix: 16);
      if (b == null) return '';
      bytes.add(b);
    }
    if (bytes.length >= 2 && bytes[0] == 0xFE && bytes[1] == 0xFF) {
      /* UTF-16BE with its byte order mark */
      final units = <int>[];
      for (var k = 2; k + 1 < bytes.length; k += 2) {
        units.add(bytes[k] * 256 + bytes[k + 1]);
      }
      return String.fromCharCodes(units);
    }
    return latin1.decode(bytes);
  }
  return '';
}
