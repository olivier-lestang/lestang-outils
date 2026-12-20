/* The XMP update of the catalog ( lot 525 ): the words the
   readers that prefer the XMP flow display ( Acrobat, the
   browsers ) answer the same honesty as the /Info dictionary of
   the lot 324. The treatment lives in the native core (
   native/pdf_xmp/pdf_xmp.cpp, the rule of Olivier: every
   treatment of the PDF files lives in C++ ), this facade
   resolves pdfx_update_metadata on DynamicLibrary.process() (
   the PDFX_LIB of the CI hands the shared library to the tests
   on the runner ) and falls back on the pure Dart twin when the
   symbol is absent: same walk, same fixtures, the contract test
   proves the two agree.
   The walk stays conservative: a field that exists answers its
   new text, a field that misses walks in behind the description
   that declares its namespace, a namespace nobody declares
   leaves the flow untouched. pdfXmpUpdate answers null when
   nothing walked ( the caller keeps the original flow ) and the
   ISO date of xmpIsoDateOfPdfDate answers null when the PDF date
   of the save does not parse: the honest answers never guess.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

/* the status codes of the core, the mirrors of the enum
   PdfxStatus of pdf_xmp.h */
const int _kOk = 0;
const int _kErrArgs = -1;
const int _kErrCapacity = -2;

/* the fields of the honesty, the mirrors of the enum PdfxFields:
   the caller reads the bitmask to name what walked. */
const int kPdfxModifyDate = 1;
const int kPdfxMetadataDate = 2;
const int kPdfxProducer = 4;

/* Lot 374: in a Dart typedef ( the ...D side ) every native
   integer is declared int, NEVER a fixed C width: the C widths
   only exist in the C signature ( the ...C side ), and
   lookupFunction requires D to be a subtype of C. */

/* int f(const u8*, size_t, const u8*, size_t, const u8*, size_t,
   u8*, size_t, size_t*, int*) */
typedef _UpdateC = ffi.Int32 Function(
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.UintPtr>,
    ffi.Pointer<ffi.Int32>);
typedef _UpdateD = int Function(
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.UintPtr>,
    ffi.Pointer<ffi.Int32>);

_UpdateD? _updateNative;
bool _nativeTried = false;

/* the resolver walks the process image first ( the app links the
   core into its executable ), then the PDFX_LIB of the CI (
   the shared library of the runner, the tests reach the symbol
   there ). Memoized: the symbol table was walked on every call.
   A symbol that does not resolve answers null, the caller keeps
   the twin. */
void _resolveNative() {
  if (_nativeTried) return;
  _nativeTried = true;
  final libs = <ffi.DynamicLibrary>[];
  try {
    libs.add(ffi.DynamicLibrary.process());
  } catch (_) {
    /* the web target and the odd embedder answer no process */
  }
  final envPath = io.Platform.environment['PDFX_LIB'];
  if (envPath != null && envPath.isNotEmpty) {
    try {
      libs.add(ffi.DynamicLibrary.open(envPath));
    } catch (_) {
      /* a stale path answers the twin, never a crash */
    }
  }
  for (final lib in libs) {
    try {
      _updateNative =
          lib.lookupFunction<_UpdateC, _UpdateD>('pdfx_update_metadata');
      return;
    } on ArgumentError {
      /* the next image may carry the export */
    }
  }
}

/* the entities of a value ( & first, the escaped text never walks
   a second pass ) */
String _xmlEscape(String v) => v
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');

/* the offset just after the '>' of the first rdf:Description whose
   opening tag declares the namespace, -1 when none does */
int _descriptionAfter(String s, String nsDecl) {
  var from = 0;
  for (;;) {
    final d = s.indexOf('<rdf:Description', from);
    if (d < 0) return -1;
    final g = s.indexOf('>', d);
    if (g < 0) return -1;
    final ns = s.indexOf(nsDecl, d);
    if (ns >= 0 && ns < g) return g + 1;
    from = g + 1;
  }
}

/* The pure Dart twin of the native walk: the fallback of the
   targets without the symbol and the oracle of the contract
   test. The XMP decodes UTF-8 ( malformed bytes answer the
   replacement rune, the walk never throws ), the fields ride the
   same conservative clauses as the core. Null when nothing
   walked, the updated bytes otherwise. */
Uint8List? pdfXmpUpdateTwin(Uint8List xmp,
    {required String producer, required String modifyDate}) {
  final s = utf8.decode(xmp, allowMalformed: true);
  final date = modifyDate;
  final prod = _xmlEscape(producer);
  final wantDate = date.isNotEmpty;
  final wantProducer = prod.isNotEmpty;
  var fields = 0;
  var out = s;
  /* the fields that exist answer their new text in place */
  if (wantDate) {
    final o = out.indexOf('<xmp:ModifyDate>');
    if (o >= 0) {
      final inner = o + '<xmp:ModifyDate>'.length;
      final e = out.indexOf('</xmp:ModifyDate>', inner);
      if (e >= 0) {
        out = out.replaceRange(inner, e, date);
        fields |= kPdfxModifyDate;
      }
    }
    final om = out.indexOf('<xmp:MetadataDate>');
    if (om >= 0) {
      final inner = om + '<xmp:MetadataDate>'.length;
      final e = out.indexOf('</xmp:MetadataDate>', inner);
      if (e >= 0) {
        out = out.replaceRange(inner, e, date);
        fields |= kPdfxMetadataDate;
      }
    }
  }
  if (wantProducer) {
    final o = out.indexOf('<pdf:Producer>');
    if (o >= 0) {
      final inner = o + '<pdf:Producer>'.length;
      final e = out.indexOf('</pdf:Producer>', inner);
      if (e >= 0) {
        out = out.replaceRange(inner, e, prod);
        fields |= kPdfxProducer;
      }
    }
  }
  /* the fields that miss walk in behind the description that
     declares their namespace; a broken open tag never guesses a
     duplicate element, a namespace nobody declares leaves the
     field alone */
  if (wantDate && (fields & kPdfxModifyDate) == 0 &&
      out.indexOf('<xmp:ModifyDate>') < 0) {
    final at = _descriptionAfter(
        out, 'xmlns:xmp="http://ns.adobe.com/xap/1.0/"');
    if (at >= 0) {
      out = out.replaceRange(
          at, at, '<xmp:ModifyDate>$date</xmp:ModifyDate>');
      fields |= kPdfxModifyDate;
    }
  }
  if (wantDate && (fields & kPdfxMetadataDate) == 0 &&
      out.indexOf('<xmp:MetadataDate>') < 0) {
    final at = _descriptionAfter(
        out, 'xmlns:xmp="http://ns.adobe.com/xap/1.0/"');
    if (at >= 0) {
      out = out.replaceRange(
          at, at, '<xmp:MetadataDate>$date</xmp:MetadataDate>');
      fields |= kPdfxMetadataDate;
    }
  }
  if (wantProducer && (fields & kPdfxProducer) == 0 &&
      out.indexOf('<pdf:Producer>') < 0) {
    final at = _descriptionAfter(
        out, 'xmlns:pdf="http://ns.adobe.com/pdf/1.3/"');
    if (at >= 0) {
      out = out.replaceRange(
          at, at, '<pdf:Producer>$prod</pdf:Producer>');
      fields |= kPdfxProducer;
    }
  }
  if (fields == 0) return null;
  return Uint8List.fromList(utf8.encode(out));
}

/* The one question of the save: the XMP flow walks in, the
   updated flow walks out, null when nothing walked ( the caller
   keeps the original ). The native core answers when its symbol
   resolves, the twin otherwise: the two agree on every input,
   the contract test walks the fixtures on both sides. */
Uint8List? pdfXmpUpdate(Uint8List xmp,
    {required String producer, required String modifyDate}) {
  _resolveNative();
  final f = _updateNative;
  if (f == null) {
    return pdfXmpUpdateTwin(xmp, producer: producer, modifyDate: modifyDate);
  }
  final prodBytes = utf8.encode(producer);
  final dateBytes = utf8.encode(modifyDate);
  ffi.Pointer<ffi.Uint8>? inBuf;
  ffi.Pointer<ffi.Uint8>? prodBuf;
  ffi.Pointer<ffi.Uint8>? dateBuf;
  ffi.Pointer<ffi.Uint8>? outBuf;
  ffi.Pointer<ffi.UintPtr>? lenBuf;
  ffi.Pointer<ffi.Int32>? fieldsBuf;
  try {
    inBuf = malloc<ffi.Uint8>(xmp.isEmpty ? 1 : xmp.length);
    inBuf.asTypedList(xmp.isEmpty ? 1 : xmp.length).setAll(0, xmp);
    prodBuf = malloc<ffi.Uint8>(prodBytes.isEmpty ? 1 : prodBytes.length);
    prodBuf
        .asTypedList(prodBytes.isEmpty ? 1 : prodBytes.length)
        .setAll(0, prodBytes);
    dateBuf = malloc<ffi.Uint8>(dateBytes.isEmpty ? 1 : dateBytes.length);
    dateBuf
        .asTypedList(dateBytes.isEmpty ? 1 : dateBytes.length)
        .setAll(0, dateBytes);
    lenBuf = malloc<ffi.UintPtr>();
    fieldsBuf = malloc<ffi.Int32>();
    lenBuf.value = 0;
    fieldsBuf.value = 0;
    /* the capacity probe: the core answers the needed size, no
       output is written */
    var rc = f(inBuf, xmp.length, prodBuf, prodBytes.length, dateBuf,
        dateBytes.length, ffi.nullptr, 0, lenBuf, fieldsBuf);
    if (rc == _kErrArgs) {
      return pdfXmpUpdateTwin(
          xmp, producer: producer, modifyDate: modifyDate);
    }
    if (rc != _kErrCapacity) {
      return pdfXmpUpdateTwin(
          xmp, producer: producer, modifyDate: modifyDate);
    }
    final need = lenBuf.value;
    if (need > 0) {
      outBuf = malloc<ffi.Uint8>(need);
      rc = f(inBuf, xmp.length, prodBuf, prodBytes.length, dateBuf,
          dateBytes.length, outBuf, need, lenBuf, fieldsBuf);
      if (rc != _kOk) {
        return pdfXmpUpdateTwin(
            xmp, producer: producer, modifyDate: modifyDate);
      }
    }
    /* the XMP is public text, no secret rides these buffers, the
       plain free answers ( the doctrine of the lot 390 stays
       the law of the crypt buffers, not here ) */
    if (fieldsBuf.value == 0) return null;
    if (need == 0) return null;
    return Uint8List.fromList(outBuf.asTypedList(need));
  } finally {
    if (inBuf != null) malloc.free(inBuf);
    if (prodBuf != null) malloc.free(prodBuf);
    if (dateBuf != null) malloc.free(dateBuf);
    if (outBuf != null) malloc.free(outBuf);
    if (lenBuf != null) malloc.free(lenBuf);
    if (fieldsBuf != null) malloc.free(fieldsBuf);
  }
}

/* The ISO 8601 date the XMP fields carry, from the PDF date of
   the save ( the D: form of the annots ). A partial date or a
   wild answer walks null, the caller skips the date fields: the
   honest answer never guesses a moment. */
String? xmpIsoDateOfPdfDate(String pdfDate) {
  final m = RegExp(
          r"^D?(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})(?:([Zz+-])(\d{2})?'?(\d{2})?'?)?$")
      .firstMatch(pdfDate.trim());
  if (m == null) return null;
  final tz = m[7];
  var suffix = 'Z';
  if (tz == '+' || tz == '-') {
    final hh = m[8] ?? '00';
    final mm = m[9] ?? '00';
    suffix = '$tz$hh:$mm';
  }
  return '${m[1]}-${m[2]}-${m[3]}T${m[4]}:${m[5]}:${m[6]}$suffix';
}
