/* The tests of the page type repair ( lot 255 ): the /Type a
   foreign producer writes as a literal string becomes the name
   again, the loose objects ride a same-length patch, the ones
   inside the object streams ride an appended incremental update,
   and a bare string that draws the bytes keeps its drawing. The
   marker walks ANYWHERE its dictionary wears it ( the lot 303
   widened the walk: the save of the lot 302 wrote it in the
   middle, other keys follow, the /ProcSet array rides the same
   patch ). Pure Dart on the VM, the zlib stays in memory.
    */
import 'dart:convert';
import 'dart:io' show ZLibEncoder;
import 'dart:typed_data' show Uint8List;
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/render_worker/page_type_repair.dart'
    show repairPageTypeStrings;

void main() {
  group('repairPageTypeStrings', () {
    test('a file without the marker answers null', () {
      final bytes = Uint8List.fromList(latin1.encode(
          '1 0 obj\n<< /Type /Catalog >>\nendobj\n'));
      expect(repairPageTypeStrings(bytes), isNull);
    });

    test('a loose page type rides the same-length patch', () {
      const text = '9 0 obj\n'
          '<< /Parent 6 0 R /MediaBox [0 0 200 300] /Type (Page) >>\n'
          'endobj\n';
      final bytes = Uint8List.fromList(latin1.encode(text));
      final out = repairPageTypeStrings(bytes);
      expect(out, isNotNull);
      final raw = latin1.decode(out!);
      expect(raw.contains('/Type /Page '), isTrue);
      expect(raw.contains('(Page)'), isFalse);
      /* (Page) and /Page with the padding share their bytes, no
         offset of the file ever moves */
      expect(out.length, bytes.length);
    });

    test('a bare string that draws the marker keeps its drawing',
        () {
      /* the grammar of the literal strings escapes the parens a
         string draws ( an unescaped paren closes the string ):
         the needle never matches a legal drawing */
      const text = '5 0 obj\n'
          '<< /Length 46 >>\nstream\n'
          'BT (/Type \\(Page\\) inside a Tj) Tj ET\nendstream\nendobj\n';
      final bytes = Uint8List.fromList(latin1.encode(text));
      expect(repairPageTypeStrings(bytes), isNull);
    });

    test('a page type among the keys rides the patch ( lot 303 )',
        () {
      /* the save of the lot 302 wrote /Type (Page) in the middle
         of the dictionary it rewrote, other keys follow, and the
         /ProcSet array in strings: both ride the same-length
         patch */
      const text = '1 0 obj\n'
          '<< /Parent 6 0 R /MediaBox [0 0 841.89 595.276] '
          '/Type (Page) /PieceInfo << /InDesign << /Count 22 >> >> '
          '/ProcSet [ (PDF) (Text) (ImageC) ] >>\n'
          'endobj\n';
      final bytes = Uint8List.fromList(latin1.encode(text));
      final out = repairPageTypeStrings(bytes);
      expect(out, isNotNull);
      final raw = latin1.decode(out!);
      /* the same-length patch trades (Page) for /Page + one space,
         the separator space of the file follows: two spaces */
      expect(raw.contains('/Type /Page  /PieceInfo'), isTrue);
      expect(raw.contains('(Page)'), isFalse);
      expect(raw.contains('/ProcSet [ /PDF'), isTrue);
      expect(raw.contains('/ImageC'), isTrue);
      expect(raw.contains('(PDF)'), isFalse);
      expect(raw.contains('(Text)'), isFalse);
      expect(raw.contains('(ImageC)'), isFalse);
      /* (Page) and /Page with the padding share their bytes, (
         PDF ) and /PDF the same: no offset of the file moves */
      expect(out.length, bytes.length);
    });

    test('a true string beside the markers keeps its bytes', () {
      /* the strings of a /Title, a /LastModified never ride the
         patch: only the name positions change */
      const text = '1 0 obj\n'
          '<< /Type /Page /T (Page) '
          '/LastModified (D:20260101000000Z) '
          '/ProcSet [ (PDF) ] >>\nendobj\n';
      final bytes = Uint8List.fromList(latin1.encode(text));
      final out = repairPageTypeStrings(bytes);
      expect(out, isNotNull);
      final raw = latin1.decode(out!);
      expect(raw.contains('/T (Page)'), isTrue);
      expect(raw.contains('(D:20260101000000Z)'), isTrue);
      expect(raw.contains('/ProcSet [ /PDF'), isTrue);
      expect(out.length, bytes.length);
    });

    test('a healthy ProcSet array answers null', () {
      const text = '1 0 obj\n'
          '<< /Type /Page /ProcSet [ /PDF /Text ] >>\nendobj\n';
      final bytes = Uint8List.fromList(latin1.encode(text));
      expect(repairPageTypeStrings(bytes), isNull);
    });

    test('a page type inside an object stream rides the update',
        () {
      final inflated = latin1.encode(
          '9 0 << /Parent 6 0 R /Type (Page) >>');
      final comp = ZLibEncoder().convert(inflated);
      const header = '%PDF-1.7\n';
      const off3 = header.length;
      final obj3 = '3 0 obj\n'
          '<< /Type /ObjStm /Length ${comp.length} /N 1 /First 4 '
          '/Filter /FlateDecode >>\nstream\n';
      /* the offset of the xref keyword the file declares: header +
         the object + the stream + the 18 bytes that close them */
      final before = header.length + obj3.length + comp.length + 18;
      final file = '$header'
          '$obj3'
          '${latin1.decode(comp)}'
          '\nendstream\nendobj\n'
          'xref\n3 1\n${off3.toString().padLeft(10, '0')} 00000 n \n'
          'trailer\n<< /Size 10 /Root 2 0 R >>\n'
          'startxref\n$before\n%%EOF';
      final bytes = Uint8List.fromList(latin1.encode(file));
      final out = repairPageTypeStrings(bytes);
      expect(out, isNotNull);
      expect(out!.length, greaterThan(bytes.length));
      final raw = latin1.decode(out);
      /* the tail chains on the xref the original file declared */
      final prevM = RegExp(r'/Prev (\d+)').firstMatch(raw)!;
      expect(int.parse(prevM.group(1)!), before);
      final sxM = RegExp(r'startxref\n(\d+)\n%%EOF')
          .allMatches(raw)
          .last;
      expect(raw.indexOf('xref', bytes.length),
          int.parse(sxM.group(1)!));
      /* the broken page answers loose, repaired, at the end of
         the file, the stream itself never changes a byte */
      final tail = raw.substring(bytes.length);
      final objAt = tail.indexOf('9 0 obj\n');
      expect(objAt, greaterThanOrEqualTo(0));
      expect(tail.substring(objAt),
          contains('<< /Parent 6 0 R /Type /Page'));
      expect(tail.contains('(Page)'), isFalse);
      final xrefM =
          RegExp(r'xref\n9 1\n(\d{10}) 00000 n').firstMatch(tail)!;
      expect(bytes.length + objAt, int.parse(xrefM.group(1)!));
    });

    test('Dart RegExp whitespace repairs a ProcSet array', () {
      const text = '1 0 obj\n'
          '<< /Type (Page) /ProcSet\u00a0[(PDF)] >>\n'
          'endobj\n';
      final bytes = Uint8List.fromList(latin1.encode(text));
      final out = repairPageTypeStrings(bytes);
      expect(out, isNotNull);
      expect(latin1.decode(out!),
          contains('/ProcSet\u00a0[/PDF ]'));
      expect(out.length, bytes.length);
    });

    test('an unrecognized ProcSet string keeps the Dart result shape', () {
      const text = '1 0 obj\n'
          '<< /Type /Page /ProcSet [ (Unknown) ] >>\n'
          'endobj\n';
      final bytes = Uint8List.fromList(latin1.encode(text));
      final out = repairPageTypeStrings(bytes);
      expect(out, isNotNull);
      expect(out, orderedEquals(bytes));
    });

    test('object headers and trimRight keep Dart Unicode semantics', () {
      final inflated = latin1.encode(
          '9\u00a00 << /ProcSet [ (Unknown) ] >>\u0085\u00a0');
      final comp = ZLibEncoder().convert(inflated);
      const header = '%PDF-1.7\n';
      final obj3 = '3 0 obj\n'
          '<< /Type /ObjStm /Length ${comp.length} /N 1 /First 4 '
          '/Filter /FlateDecode >>\nstream\n';
      final before = header.length + obj3.length + comp.length + 18;
      final file = '$header'
          '$obj3'
          '${latin1.decode(comp)}'
          '\nendstream\nendobj\n'
          'xref\n3 1\n${header.length.toString().padLeft(10, '0')} '
          '00000 n \n'
          'trailer\n<< /Size 10 /Root 2 0 R >>\n'
          'startxref\n$before\n%%EOF';
      final bytes = Uint8List.fromList(latin1.encode(file));
      final out = repairPageTypeStrings(bytes);
      expect(out, isNotNull);
      final tail = latin1.decode(out!).substring(bytes.length);
      expect(
          tail,
          contains(
              '9 0 obj\n<< /ProcSet [ (Unknown) ] >>\nendobj\n'));
      expect(tail, isNot(contains('\u0085')));
      expect(tail, isNot(contains('\u00a0')));
      expect(tail, contains('xref\n9 1\n'));
    });

    test('a healthy object stream answers null', () {
      final inflated = latin1
          .encode('9 0 << /Parent 6 0 R /Type /Page >>');
      final comp = ZLibEncoder().convert(inflated);
      final file = '%PDF-1.7\n'
          '3 0 obj\n'
          '<< /Type /ObjStm /Length ${comp.length} /N 1 /First 4 '
          '/Filter /FlateDecode >>\nstream\n'
          '${latin1.decode(comp)}'
          '\nendstream\nendobj\n';
      final bytes = Uint8List.fromList(latin1.encode(file));
      expect(repairPageTypeStrings(bytes), isNull);
    });
  });
}
