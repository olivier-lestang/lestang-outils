/* The minimal DER reader of the signature verifier ( lot 241 ):
   just enough TLV to walk X.509 and PKCS#7, pure and tested.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

/// One DER TLV node: the tag, the content bytes and the whole
/// encoding ( the header included ).
class DerNode {
  final int tag;
  final Uint8List content;
  final Uint8List full;
  const DerNode(this.tag, this.content, this.full);

  bool get constructed => (tag & 0x20) != 0;

  /// The children of a constructed node.
  List<DerNode> get children {
    final out = <DerNode>[];
    var i = 0;
    while (i < content.length) {
      final n = readAt(content, i);
      out.add(n);
      i += n.full.length;
    }
    return out;
  }

  static DerNode readAt(Uint8List b, int at) {
    final tag = b[at];
    var o = at + 1;
    var l = b[o++];
    if (l & 0x80 != 0) {
      final n = l & 0x7f;
      l = 0;
      for (var i = 0; i < n; i++) {
        l = (l << 8) | b[o++];
      }
    }
    final header = o - at;
    return DerNode(tag, b.sublist(o, o + l), b.sublist(at, o + l));
  }

  static List<DerNode> readAll(Uint8List b) {
    final out = <DerNode>[];
    var i = 0;
    while (i < b.length) {
      final n = readAt(b, i);
      out.add(n);
      i += n.full.length;
    }
    return out;
  }

  /// The INTEGER content as a BigInt ( two's complement ).
  BigInt get asInt {
    var v = BigInt.zero;
    for (final byte in content) {
      v = (v << 8) | BigInt.from(byte);
    }
    if (content.isNotEmpty && content[0] & 0x80 != 0) {
      v -= BigInt.one << (8 * content.length);
    }
    return v;
  }

  /// The OID content as a dotted string.
  String get asOid {
    if (content.isEmpty) return '';
    final parts = <int>[content[0] ~/ 40, content[0] % 40];
    var v = 0;
    for (var i = 1; i < content.length; i++) {
      v = (v << 7) | (content[i] & 0x7f);
      if (content[i] & 0x80 == 0) {
        parts.add(v);
        v = 0;
      }
    }
    return parts.join('.');
  }

  String get asUtf8 => utf8.decode(content, allowMalformed: true);
  String get asPrintable => latin1.decode(content, allowMalformed: true);

  /// The BIT STRING content without its first byte ( the unused
  /// bits count, always 0 here ).
  Uint8List get asBitString =>
      content.isEmpty ? Uint8List(0) : content.sublist(1);
}
