part of '../pdf_crypt.dart';

/* Module: the bounded recursive-descent parser of PDF dictionaries.
   This shared-library part keeps the private parser encapsulated while
   the entry point retains the public crypt domain API. Source-contract
   tests read the entry point and this part as one logical library. */

/* ---------------------------------------------------------------- *
 *  The small dictionary parser of the skeleton.                   *
 * ---------------------------------------------------------------- */

/// True for a PDF whitespace byte.
bool _isWs(int c) =>
    c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32;

/// The dictionary of the object `n g obj`.
Map<String, dynamic>? _dictOfObject(String s, String n, String g) {
  final header = '$n $g obj';
  var i = s.indexOf(header);
  while (i >= 0) {
    if (i == 0 || !_isDigit(s.codeUnitAt(i - 1))) {
      var j = i + header.length;
      while (j < s.length && _isWs(s.codeUnitAt(j))) {
        j++;
      }
      if (j + 1 < s.length && s.codeUnitAt(j) == 60 && s.codeUnitAt(j + 1) == 60) {
        return _Parser(s, j).parseDict();
      }
      return null;
    }
    i = s.indexOf(header, i + 1);
  }
  return null;
}

/// True for an ASCII digit.
bool _isDigit(int c) => c >= 48 && c <= 57;

/// A bounded recursive descent over the skeleton: dictionaries,
/// arrays, names, numbers, references, literal and hex strings.
class _Parser {
  _Parser(this.s, this.i);

  final String s;
  int i;

  void _ws() {
    while (i < s.length && _isWs(s.codeUnitAt(i))) {
      i++;
    }
  }

  Map<String, dynamic>? parseDict() {
    _ws();
    if (i + 1 >= s.length ||
        s.codeUnitAt(i) != 60 ||
        s.codeUnitAt(i + 1) != 60) {
      return null;
    }
    i += 2;
    final out = <String, dynamic>{};
    var guard = 0;
    while (guard++ < 4096) {
      _ws();
      if (i + 1 >= s.length) return null;
      if (s.codeUnitAt(i) == 62 && s.codeUnitAt(i + 1) == 62) {
        i += 2;
        return out;
      }
      if (s.codeUnitAt(i) != 47) {
        /* not a name: skip one token to stay bounded */
        i++;
        continue;
      }
      i++;
      final nameStart = i;
      while (i < s.length && !_isDelim(s.codeUnitAt(i))) {
        i++;
      }
      final name = s.substring(nameStart, i);
      final value = parseValue();
      if (value != null) out[name] = value;
    }
    return null;
  }

  List<dynamic>? parseArray() {
    _ws();
    if (i >= s.length || s.codeUnitAt(i) != 91) return null;
    i++;
    final out = <dynamic>[];
    var guard = 0;
    while (guard++ < 4096) {
      _ws();
      if (i >= s.length) return null;
      if (s.codeUnitAt(i) == 93) {
        i++;
        return out;
      }
      final v = parseValue();
      if (v != null) out.add(v);
    }
    return null;
  }

  dynamic parseValue() {
    _ws();
    if (i >= s.length) return null;
    final c = s.codeUnitAt(i);
    if (c == 60 && i + 1 < s.length && s.codeUnitAt(i + 1) == 60) {
      return parseDict();
    }
    if (c == 91) return parseArray();
    if (c == 60) return _hexString();
    if (c == 40) return _literalString();
    if (c == 47) {
      i++;
      final start = i;
      while (i < s.length && !_isDelim(s.codeUnitAt(i))) {
        i++;
      }
      return s.substring(start, i);
    }
    if (_isDigit(c) || c == 45 || c == 43) {
      final start = i;
      if (c == 45 || c == 43) i++;
      while (i < s.length && _isDigit(s.codeUnitAt(i))) {
        i++;
      }
      if (i < s.length && s.codeUnitAt(i) == 46) {
        i++;
        while (i < s.length && _isDigit(s.codeUnitAt(i))) {
          i++;
        }
        return double.tryParse(s.substring(start, i));
      }
      final num = int.tryParse(s.substring(start, i));
      /* a reference: `N G R` */
      final save = i;
      _ws();
      final start2 = i;
      if (i < s.length && _isDigit(s.codeUnitAt(i))) {
        while (i < s.length && _isDigit(s.codeUnitAt(i))) {
          i++;
        }
        _ws();
        if (i < s.length && s.codeUnitAt(i) == 82 && i - start2 > 0) {
          i++;
          return [num, int.tryParse(s.substring(start2, i - 1))];
        }
        i = save;
      }
      return num;
    }
    if (s.startsWith('true', i)) {
      i += 4;
      return true;
    }
    if (s.startsWith('false', i)) {
      i += 5;
      return false;
    }
    if (s.startsWith('null', i)) {
      i += 4;
      return null;
    }
    i++;
    return null;
  }

  Uint8List _hexString() {
    i++; /* '<' */
    final buf = StringBuffer();
    while (i < s.length && s.codeUnitAt(i) != 62) {
      final c = s.codeUnitAt(i);
      if (c != 32 && c != 9 && c != 10 && c != 13 && c != 12 && c != 0) {
        buf.writeCharCode(c);
      }
      i++;
    }
    if (i < s.length) i++; /* '>' */
    var h = buf.toString();
    if (h.length.isOdd) h = '${h}0';
    try {
      return Uint8List.fromList(hex.decode(h));
    } catch (_) {
      return Uint8List(0);
    }
  }

  Uint8List _literalString() {
    i++; /* '(' */
    final out = <int>[];
    var depth = 1;
    while (i < s.length && depth > 0) {
      final c = s.codeUnitAt(i);
      if (c == 92) {
        if (i + 1 >= s.length) break;
        final n = s.codeUnitAt(i + 1);
        if (n >= 48 && n <= 55) {
          var code = n - 48;
          var k = i + 2;
          var digits = 1;
          while (k < s.length && digits < 3) {
            final d = s.codeUnitAt(k);
            if (d < 48 || d > 55) break;
            code = code * 8 + (d - 48);
            k++;
            digits++;
          }
          out.add(code & 0xFF);
          i = k;
          continue;
        }
        switch (n) {
          case 110:
            out.add(10);
            break;
          case 114:
            out.add(13);
            break;
          case 116:
            out.add(9);
            break;
          case 98:
            out.add(8);
            break;
          case 102:
            out.add(12);
            break;
          default:
            if (n == 10 || n == 13) {
              i += 2;
              if (i < s.length && s.codeUnitAt(i) == 10 && n == 13) i++;
              continue;
            }
            out.add(n);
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
      out.add(c);
      i++;
    }
    return Uint8List.fromList(out);
  }
}

/// True for a PDF delimiter byte.
bool _isDelim(int c) =>
    _isWs(c) ||
    c == 40 ||
    c == 41 ||
    c == 60 ||
    c == 62 ||
    c == 91 ||
    c == 93 ||
    c == 47 ||
    c == 37;

