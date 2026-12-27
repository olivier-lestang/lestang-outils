/* The stamper of PDF files ( lot 172 ), shared by the render worker
   and the editor: the annotations of
   the organiser write INSIDE the file, as a true PDF, visible in
   every reader ( Acrobat, the browsers, the printers ). The
   engine of pdfium reads the pages but never writes them, so the
   stamper speaks the file format itself: it parses the cross
   reference chain ( the classic tables of the old files, the
   compressed streams of the modern ones ), reads the page tree,
   then APPENDS its own objects at the end of the file ( the
   incremental update of the ISO 32000: the original bytes never
   move, a reader that ignores the update still opens the
   original ). Every stamped page grows its /Contents into an
   array ( the original stream first, the stream of the marks
   under it ), its /Resources gains the base font of the texts
   ( LsF, a standard Helvetica no reader needs embedded ) and the
   soft state of the highlight ( LsGs, the multiply blend ). The
   stamper writes plain Dart: no plugin, no widget, the tests
   drive it from byte arrays. The lot 173 adds the fonts of the
   languages of the site: every embedded TrueType subset lands in
   the update as a Type0 font ( the glyphs read by their ids, the
   widths in the /W array, the file of the outlines in the
   FontFile2 stream ), the resources of the pages reference them
   beside the Helvetica.
   The lot 236 adds the native annotations: readAnnots walks the
   /Annots arrays of the pages back into the model of pdf_annots,
   stampAnnots appends the new annotations as objects of the arrays
   ( each with its appearance stream, /AP /N ) through the same
   incremental update, and the removals rewrite the arrays without
   the dropped seats.
   The implementation lives in part files that share this library: the
   parser, writers and realign passes refer to private types across those
   boundaries. This keeps the internals encapsulated, preserves every
   existing import of this entry point and keeps each source file small.
   Standard(s): ISO 32000 (incremental update, xref table).
    */
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart';

import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_fonts.dart';
import 'package:lestang_outils/pdf_format/pdf_names.dart';
import 'package:lestang_outils/pdf_format/pdf_xmp.dart'
    show pdfXmpUpdate, xmpIsoDateOfPdfDate;

import 'package:lestang_outils/render_worker/page_type_repair.dart'
    show repairPageTypeBytes;

part 'pdf_stamper_core.dart';
part 'pdf_stamper_tokenizer.dart';
part 'pdf_stamper_stamp.dart';
part 'pdf_stamper_write.dart';
part 'pdf_stamper_save.dart';
part 'pdf_stamper_realign.dart';
