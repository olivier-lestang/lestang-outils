/* Shared font definitions of the PDF exports ( lot 173 ): the refusal
   of a broken asset, the Windows ANSI page of the Latin marks, the name
   of a font resource and the embedded subset the stamper writes. These
   types stay independent of the TrueType parser and of the text encoder
   so every part of the export reads the same truth. Standard(s):
   ISO 32000, section 9 ( embedded TrueType fonts ). */
import 'dart:typed_data';

/* the refusal of the fonts: a broken asset throws one clear
   message, the export of the organiser shows it to the user */
class PdfFontException implements Exception {
  final String message;
  const PdfFontException(this.message);
  @override
  String toString() => message;
}

/* one character of the text to its byte of the Windows ANSI page:
   the shared truth of the Helvetica runs and the tests of the
   stream, -1 when the page holds nothing for the character */
int pdfCp1252(int code) {
  if (code >= 0x20 && code <= 0x7e) return code;
  if (code >= 0xa0 && code <= 0xff) return code;
  const latin1 = {
    0x20ac: 0x80, 0x201a: 0x82, 0x0192: 0x83, 0x201e: 0x84,
    0x2026: 0x85, 0x2020: 0x86, 0x2021: 0x87, 0x02c6: 0x88,
    0x2030: 0x89, 0x0160: 0x8a, 0x2039: 0x8b, 0x0152: 0x8c,
    0x017d: 0x8e, 0x2018: 0x91, 0x2019: 0x92, 0x201c: 0x93,
    0x201d: 0x94, 0x2022: 0x95, 0x2013: 0x96, 0x2014: 0x97,
    0x02dc: 0x98, 0x2122: 0x99, 0x0161: 0x9a, 0x203a: 0x9b,
    0x0153: 0x9c, 0x017e: 0x9e, 0x0178: 0x9f,
  };
  return latin1[code] ?? -1;
}

/* the name of the resource of one font: the letters of the key
   stay, the others fold into their hex, the stream and the
   resources of the page always agree on the name */
String pdfFontResourceName(String key) {
  final out = StringBuffer('LsU');
  for (final c in key.runes) {
    if (c >= 0x41 && c <= 0x5a || c >= 0x61 && c <= 0x7a || c >= 0x30 && c <= 0x39) {
      out.writeCharCode(c);
    } else {
      out.write('#${c.toRadixString(16).padLeft(2, '0')}');
    }
  }
  return out.toString();
}

/* The font of one export, ready for the stamper: the subset of
   the TrueType file, the widths of the glyphs the marks drew (
   in the thousandths of the em, the units of the fonts of the
   PDF ), the ascent and the descent of the metrics, the box of
   the outlines. The stamper embeds it once, the pages reference
   it by its name. Lot 313: the ids of the glyphs walk back to
   their code points ( the first character of a glyph wins, the
   ligatures answer their presentation form ), the /ToUnicode of
   the stamper reads the map, the readers search and copy the
   text of the embedded words. */
class PdfFontEmbed {
  final String key;
  final Uint8List ttf;
  final List<int> gids;
  final Map<int, int> width1000;
  final int ascent1000;
  final int descent1000;
  final List<int> bbox1000;
  final Map<int, int> chars;
  const PdfFontEmbed(this.key, this.ttf, this.gids, this.width1000,
      this.ascent1000, this.descent1000, this.bbox1000,
      [this.chars = const {}]);
}
