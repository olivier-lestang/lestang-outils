/* The native annotations of PDF files ( lot 236 ), shared by the
   render worker and the editor: the
   objects of the /Annots arrays of the pages, the true annotations
   of ISO 32000. Every reader lists them in its comment panel, they
   edit, they move, they carry an author and a date, they copy from
   one file to another. The model, the appearance streams and the
   small syntax helpers live here, pure and tested; the stamper
   writes them into the file ( stampAnnots in pdf_stamper.dart )
   with the same incremental update as its marks: the original bytes
   never move. The rects are in PDF page coordinates ( y up ), the
   /Rect order [ left bottom right top ].
   Standard(s): ISO 32000 (PDF), the /Annots arrays of pages.
    */

/* This entry point re-exports the annotation modules so the existing
   imports of package:lestang_outils/pdf_format/pdf_annots.dart keep
   working:
   - pdf_annot_model.dart: the subtypes, the annotation model, the
     parsing and the syntax helpers ;
   - pdf_annot_appearance.dart: the object body, the appearance streams
     and the image objects. */
export 'pdf_annot_appearance.dart';
export 'pdf_annot_model.dart';
