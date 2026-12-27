/* The Unicode fonts of PDF files ( lot 173 ), shared by the render
   worker and the editor: the annotations
   of the languages of the site leave the single byte page of the
   Windows ANSI. A text holds one script or several: the pure
   Latin marks keep their Helvetica of the lot 172 ( a base font
   the readers hold, the accents travel in the single bytes, the
   screen never changed a pixel ), every mark that carries a
   character outside that page moves entirely into the fonts of
   the app ( no change of font in the middle of a word: the whole
   mark reads in the embedded fonts, the Latin included ). The
   file parses the TrueType fonts of the assets ( the tables of the
   outlines, the map of the characters, the metrics ), then writes
   a subset at the export: the glyphs the marks use, the outlines
   of the composites included, the ids of the glyphs untouched (
   the sparse subset: the numbers of the glyphs stay the ones of
   the original font, the page of the file keeps the widths of
   every glyph it draws ). The Arabic shapes through the
   presentation forms of Unicode ( the joining types of the
   standard, the ligatures of the lam-alef ), the Hebrew reads
   right to left, the Devanagari and the Bengali reorder the vowel
   signs that write before their consonant, the Thai and the
   Burmese pass as they are. The bidi walks the runs of the
   scripts: the right to left lines read their runs in the visual
   order, the numbers and the Latin inside them keep their own
   order. Lot 314: the license of every font reads in its
   OS/2 table, a font that forbids the embedding never rides
   a file. Lot 315: the CJK the assets never dressed paints
   through the referenced face of the reader ( the model of
   Foxit: the name, the Unicode CMap, no byte of the font ).
   Standard(s): ISO 32000, section 9 (embedded TrueType fonts).
    */

/* This entry point re-exports the font modules so the existing imports
   of package:lestang_outils/pdf_format/pdf_fonts.dart keep working:
   - pdf_font_base.dart: the shared types ( refusal, ANSI page, resource
     name, embedded subset );
   - pdf_ttf_font.dart: the TrueType parser and the sparse subset;
   - pdf_text_encoder.dart: the text encoder, the bidi walk and the
     Arabic shaping tables. */
export 'pdf_font_base.dart';
export 'pdf_text_encoder.dart';
export 'pdf_ttf_font.dart';
