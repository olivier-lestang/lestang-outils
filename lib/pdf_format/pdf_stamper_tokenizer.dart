part of 'pdf_stamper.dart';

/* Module: The lexical tokenizer for PDF names, numbers, strings and collections.
   This part shares the stamper library so its private implementation
   types remain encapsulated. */

/* the tokenizer of the file format: it walks the bytes, reads the
   names, the numbers, the strings, the dictionaries and the
   arrays, and answers the keywords of the structure */
class _Tokenizer {
  final Uint8List b;
  int at;
  _Tokenizer(this.b, this.at);

  bool get _blank =>
      at < b.length &&
      (b[at] == 0x20 || b[at] == 0x09 || b[at] == 0x0a ||
          b[at] == 0x0d || b[at] == 0x0c || b[at] == 0x00);

  void skipBlanks() {
    while (at < b.length) {
      if (_blank) {
        at++;
      } else if (b[at] == 0x25 /* % */) {
        while (at < b.length && b[at] != 0x0a && b[at] != 0x0d) {
          at++;
        }
      } else {
        break;
      }
    }
  }

  /* the entries of the classic tables end with an end of line, the
     two byte terminator never enters the numbers */
  void skipBlanksAndEndOfLine() {
    skipBlanks();
    if (at < b.length && (b[at] == 0x0d || b[at] == 0x0a)) {
      at++;
      if (at < b.length && b[at] == 0x0a && b[at - 1] == 0x0d) at++;
    }
  }

  void skipEndOfLine() {
    if (at < b.length && b[at] == 0x0d) at++;
    if (at < b.length && b[at] == 0x0a) at++;
  }

  /* one keyword: the letters match in place, the reader moves past
     them, a mismatch never moves ( the caller decides ) */
  bool keywordIs(String word) {
    skipBlanks();
    for (var i = 0; i < word.length; i++) {
      if (at + i >= b.length || b[at + i] != word.codeUnitAt(i)) {
        return false;
      }
    }
    at += word.length;
    return true;
  }

  int readByte() {
    skipBlanks();
    if (at >= b.length) return -1;
    return b[at++];
  }

  int readInt() {
    skipBlanks();
    var sign = 1;
    if (at < b.length && (b[at] == 0x2b || b[at] == 0x2d)) {
      if (b[at] == 0x2d) sign = -1;
      at++;
    }
    var n = 0;
    var digits = 0;
    while (at < b.length && b[at] >= 0x30 && b[at] <= 0x39) {
      n = n * 10 + (b[at] - 0x30);
      at++;
      digits++;
    }
    return digits > 0 ? sign * n : -1;
  }

  /* one value of the file: the dictionaries, the arrays, the
     names, the strings, the numbers and the references ( the
     "num gen R" triple reads as one reference ) */
  dynamic parseValue() {
    skipBlanks();
    if (at >= b.length) return null;
    final c = b[at];
    if (c == 0x3c /* < */) {
      if (at + 1 < b.length && b[at + 1] == 0x3c) return _readDict();
      return _readHexString();
    }
    if (c == 0x5b /* [ */) return _readArray();
    /* lot 303: a name a dictionary VALUE wears answers its own
       type, so the writer returns it to its slash and never to a
       literal string; the KEYS stay plain Strings ( a key is a
       name by grammar ) */
    if (c == 0x2f /* / */) return PdfStampName(_readName());
    if (c == 0x28 /* ( */) return _readString();
    if (c == 0x74 /* t */ &&
        String.fromCharCodes(b, at, at + 4) == 'true') {
      at += 4;
      return true;
    }
    if (c == 0x66 /* f */ &&
        String.fromCharCodes(b, at, at + 5) == 'false') {
      at += 5;
      return false;
    }
    if (c == 0x6e /* n */ &&
        String.fromCharCodes(b, at, at + 4) == 'null') {
      at += 4;
      return null;
    }
    /* the numbers read alone or as the first two words of a
       reference: the peek of the "R" keyword decides */
    final save = at;
    final first = _readNumber();
    if (first is int) {
      final peekGen = at;
      final gen = _readNumber();
      if (gen is int) {
        skipBlanks();
        if (at < b.length && b[at] == 0x52 /* R */) {
          at++;
          return PdfStampRef(first, gen);
        }
      }
      at = peekGen;
    }
    at = save;
    return _readNumber();
  }

  dynamic _readNumber() {
    skipBlanks();
    final start = at;
    while (at < b.length &&
        ((b[at] >= 0x30 && b[at] <= 0x39) ||
            b[at] == 0x2b || b[at] == 0x2d || b[at] == 0x2e)) {
      at++;
    }
    if (at == start) return -1;
    final s = String.fromCharCodes(b, start, at);
    if (s.contains('.')) return double.parse(s);
    return int.parse(s);
  }

  String _readName() {
    at++; /* the slash */
    final out = StringBuffer();
    while (at < b.length) {
      final c = b[at];
      if (c == 0x23 /* # */) {
        final hex = String.fromCharCodes(b, at + 1, at + 3);
        out.writeCharCode(int.parse(hex, radix: 16));
        at += 3;
      } else if (_blank || c == 0x2f || c == 0x3c || c == 0x3e ||
          c == 0x5b || c == 0x5d || c == 0x28 || c == 0x29) {
        break;
      } else {
        out.writeCharCode(c);
        at++;
      }
    }
    return out.toString();
  }

  String _readString() {
    at++; /* the opening parenthesis */
    final out = StringBuffer();
    var depth = 1;
    while (at < b.length) {
      final c = b[at];
      if (c == 0x5c /* \ */) {
        at++;
        if (at >= b.length) break;
        final e = b[at];
        if (e == 0x6e) {
          out.write('\n');
        } else if (e == 0x72) {
          out.write('\r');
        } else if (e == 0x74) {
          out.write('\t');
        } else if (e == 0x62) {
          out.writeCharCode(8);
        } else if (e == 0x66) {
          out.writeCharCode(12);
        } else if (e >= 0x30 && e <= 0x37) {
          /* the octal escape reads up to three digits */
          var o = 0;
          var digits = 0;
          while (at < b.length &&
              b[at] >= 0x30 &&
              b[at] <= 0x37 &&
              digits < 3) {
            o = o * 8 + (b[at] - 0x30);
            at++;
            digits++;
          }
          out.writeCharCode(o);
          continue;
        } else if (e == 0x0d || e == 0x0a) {
          /* the line continuation drops the end of line */
          at++;
          if (at < b.length && (b[at] == 0x0d || b[at] == 0x0a) &&
              b[at] != b[at - 1]) {
            at++;
          }
          continue;
        } else {
          out.writeCharCode(e);
        }
        at++;
      } else if (c == 0x28 /* ( */) {
        depth++;
        out.writeCharCode(c);
        at++;
      } else if (c == 0x29 /* ) */) {
        depth--;
        if (depth == 0) {
          at++;
          break;
        }
        out.writeCharCode(c);
        at++;
      } else {
        out.writeCharCode(c);
        at++;
      }
    }
    return out.toString();
  }

  String _readHexString() {
    at++; /* the opening bracket */
    final hex = StringBuffer();
    while (at < b.length && b[at] != 0x3e /* > */) {
      if ((b[at] >= 0x30 && b[at] <= 0x39) ||
          (b[at] >= 0x61 && b[at] <= 0x66) ||
          (b[at] >= 0x41 && b[at] <= 0x46)) {
        hex.writeCharCode(b[at]);
      }
      at++;
    }
    if (at < b.length) at++;
    final s = hex.toString();
    if (s.length.isOdd) return '0$s';
    return String.fromCharCodes([
      for (var i = 0; i + 1 < s.length; i += 2)
        int.parse(s.substring(i, i + 2), radix: 16)
    ]);
  }

  Map<String, dynamic> _readDict() {
    at += 2; /* the two opening brackets */
    final map = <String, dynamic>{};
    while (true) {
      skipBlanks();
      if (at + 1 < b.length && b[at] == 0x3e && b[at + 1] == 0x3e) {
        at += 2;
        return map;
      }
      if (at >= b.length) return map;
      if (b[at] != 0x2f /* / */) {
        /* the dictionaries hold names as keys, anything else breaks
           the read: the value parser stays honest */
        at++;
        continue;
      }
      final key = _readName();
      final before = at;
      map[key] = parseValue();
      if (at == before) at++;
    }
  }

  List<dynamic> _readArray() {
    at++; /* the opening bracket */
    final list = <dynamic>[];
    while (true) {
      skipBlanks();
      if (at < b.length && b[at] == 0x5d /* ] */) {
        at++;
        return list;
      }
      if (at >= b.length) return list;
      final before = at;
      list.add(parseValue());
      /* a stray byte never stalls the reader: the unknown moves
         on, the next token answers */
      if (at == before) at++;
    }
  }
}
