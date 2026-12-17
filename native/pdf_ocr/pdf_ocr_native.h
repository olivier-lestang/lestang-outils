/* Lot 402: the C API of the native OCR core, the contract the
   Dart worker and the smoke both pin. The core walks the whole
   pure pipeline of the lots 335-399 ( the det prep, the det
   post, the band splitter, the rec prep, the argmax, the CTC
   greedy decode and the yml dictionary ) and the ONNX inference
   rides the two callbacks: the core answers deterministic fakes
   in the native smoke, the app injects the onnxruntime sessions.
   SPDX-License-Identifier: MIT. */
#ifndef PDF_OCR_NATIVE_H
#define PDF_OCR_NATIVE_H

/* Lot 421: the exports of the core walk the PDFO_EXPORT of the crypt
   core ( native/pdf_crypt/pdf_crypt_native.h ), and for the same
   reason. extern "C" gives the symbol the C linkage, it never puts it
   in the export table of an EXECUTABLE: the MSVC link keeps it inside
   the image, DynamicLibrary.process() ( a GetProcAddress on the main
   module ) answers null, and the whole recognition dies on the first
   click. The design log of the 15/12 said it in plain words, three
   times on three documents: 'the native OCR core never resolved, the
   runner of the desktop links it', while the export library of the
   built runner carried 81 pdfc_* names and not one pdfo_*. The
   visibility clause is the Linux twin of the macro, honoured through
   the ENABLE_EXPORTS of linux/runner/CMakeLists.txt ( lot 410 ).
   The native job of the CI proves the table now: it links the core
   as a mingw DLL and reads the nine names with objdump. */
#if defined(_WIN32)
#define PDFO_EXPORT extern "C" __declspec(dllexport)
#else
#define PDFO_EXPORT extern "C" __attribute__((visibility("default")))
#endif

/* One detected text box, in the coordinates of the probability
   map, grown by the unclip. */
typedef struct PdfoBox {
  int x;
  int y;
  int w;
  int h;
  double score;
} PdfoBox;

/* One recognized word: the box in the coordinates of the page
   and the bytes of the text inside the text buffer. */
typedef struct PdfoWord {
  int x;
  int y;
  int w;
  int h;
  double score;
  int textOff;
  int textLen;
} PdfoWord;

/* The detection inference: reads the normalized CHW BGR input
   ( 3 * w * h floats ), answers the probability map of the SAME
   w and h, row major. Returns 0 on success. */
typedef int (*PdfoDetFn)(void* ctx, const float* chw, int w, int h,
                        float* out, int outCap, int* outW, int* outH);

/* The recognition inference: reads the normalized CHW BGR frame
   ( 3 * 48 * w floats, the natural width of the printed line, lot
   442 ), answers the logits row major [ steps ][ classes ]. A
   non-zero refuses the frame: a refusal of a frame wider than 320
   drops the whole process on the frames of the lot 402 ( see
   pdfo_set_rec_max_width ). Returns 0 on success. */
typedef int (*PdfoRecFn)(void* ctx, const float* chw, int w, int h,
                        float* out, int outCap, int* steps, int* classes);

/* The raw entries of the character_dict section of a PaddleOCR
   yml config, the trailing space of use_space_char stays out (
   the decode adds it the way loadRecDict walks ). */
PDFO_EXPORT int pdfo_dict_size(const char* yml);
PDFO_EXPORT int pdfo_dict_entry(const char* yml, int i, char* out, int cap);

/* The greedy CTC decode over the dictionary of the yml: the
   repeats collapse, the blank ( class 0 ) drops, the class c
   reads entry c - 1, the trailing space closes the dict, a class
   out of the dictionary drops. */
PDFO_EXPORT int pdfo_ctc_decode(const int* idx, int n, const char* yml,
                               char* out, int cap);

/* The confidence of one step of the recognition head: a row of
   probabilities keeps its max, a row of raw logits reads its
   softmax ( the double softmax of the lot 397 never rides ). */
PDFO_EXPORT double pdfo_step_confidence(const float* row, int classes);

/* lot 443: the confidence of one LINE of the recognition head, the
   rule of rec_postprocess: the mean of the max probability of the
   steps the CTC KEEPS ( the repeats of the greedy path collapse,
   the blank drops ). The mean over EVERY step of the lot 397 read
   0.98 on a line the head had read wrong, because the blanks and
   the repeats carry the highest probabilities of the row. The
   exports pdfo_recognize_rgb fills the score of a word with it. */
PDFO_EXPORT double pdfo_line_confidence(const int* idx, int n,
                                        const float* logits, int classes);

/* The connected components of the binarized map answer their
   boxes: threshold, flood fill over the EIGHT neighbours of the
   pixel ( lot 444, the findContours of the reference ), the mean of
   the map over the rectangle of the component ( box_score_fast ),
   the boxes under box_thresh drop with the small ones, the first
   max_candidates components answer, the survivors grow by the
   unclip distance ON EACH SIDE and land in reading order. */
PDFO_EXPORT int pdfo_boxes_from_map(const float* map, int mw, int mh,
                                   PdfoBox* out, int cap);

/* Splits a crop into the printed lines it carries and then at the
   white gaps between the words of each line: the rows of ink cut
   the lines, the dot of an i or the accent of a capital sits a few
   rows above a band twice its height and never cuts a line in two,
   the column profile of ONE line cuts the words, the gaps wider
   than 18 % of the height of its glyph band cut, the words pack
   into chunks bounded by the width of a frame of the head ( lot
   442: the natural width of the line, so one segment per printed
   line and per cell of a table ). The segments answer their rect
   in the coordinates of the image, the rows of their own line for a
   crop the detector merged over two ( lot 427 ), the full height of
   the crop for a single line. A gap twice the height of the line
   separates two COLUMNS: every cell of a table row answers its own
   frame ( lot 428 ). */
PDFO_EXPORT int pdfo_split_band(const unsigned char* rgb, int w, int h,
                               int cx, int cy, int cw, int ch,
                               PdfoBox* segs, int cap);

/* The detection input: the longer side shrinks under the 1568 of
   the cap, and a page whose SHORTER side stands under the 736 of
   the reference grows up to it, the limit_side_len of the det yml,
   never past the 4000 of its max_side_limit ( lot 445 ). The result
   pads to a multiple of 32, the normalization walks the ImageNet
   statistics in the BGR order, the padded pixels stay black. */
PDFO_EXPORT int pdfo_prep_det(const unsigned char* rgb, int w, int h,
                             float* out, int cap, int* pw, int* ph, double* ratio);

/* The recognition frame: the chunk lands on the height 48 at its
   natural ratio, the frame IS the line ( lot 442 ), its width the
   one resize_norm_img of Paddle builds ( lot 467 ): int( 48 *
   max_wh_ratio ) where max_wh_ratio starts at the 320 / 48 of the
   training, so the width never falls under 320 and a short line
   sits at the LEFT of the frame, the right of it a zero pad, a 0.0
   in the -1..1 scale of the head and never the -1 of the ink,
   under the cap of pdfo_set_rec_max_width. The scale is the one of
   the REC yml ( a RecResizeImg alone, ( v / 255 - 0.5 ) / 0.5 ),
   never the ImageNet statistics of the detector ( lot 423 ). */
PDFO_EXPORT int pdfo_prep_rec(const unsigned char* rgb, int w, int h,
                             int cx, int cy, int cw, int ch,
                             float* out, int cap, int* recW);

/* lot 442: the widest frame the head of this process accepted. The
   default is the cap of the core, 0 restores it; the core drops it
   to 320 by itself for a page whose frame a callback refuses, and
   hands the width of the process back when that page ends ( lot
   446 ), so the app never calls the setter unless it knows its
   model takes less than the cap. */
PDFO_EXPORT void pdfo_set_rec_max_width(int w);
PDFO_EXPORT int pdfo_rec_max_width(void);

/* The whole pipeline: prep, detection, boxes, crops, bands,
   recognition, CTC. The words answer their boxes in the
   coordinates of the page and their bytes inside the text
   buffer. A page taller or wider than the 1568 pixels of the
   detector is cut in tiles that overlap by 96 pixels, each tile
   lands on the model at its own resolution, and every box goes to
   one single owner, the cell of its centre ( lot 424, lot 425 ); two
   partial answers of one printed line become their union ( lot 426 ),
   and a crop that carries two printed lines answers them one after
   the other ( lot 427 ). The crop of a box IS the box, the unclip
   already carries the margin of its polygon ( lot 442 ), and a crop
   the head refuses costs its words, never the page, and never the
   frame of the pages that follow ( lot 446 ). */
PDFO_EXPORT int pdfo_recognize_rgb(const unsigned char* rgb, int w, int h,
                                  const char* yml,
                                  PdfoDetFn det, void* detCtx,
                                  PdfoRecFn rec, void* recCtx,
                                  PdfoWord* words, int wordsCap,
                                  char* textBuf, int textCap,
                                  int* wordsNeeded, int* textNeeded);

/* Every buffer API walks the same contract: a null buffer
   answers the needed count ( the query ), a short cap answers
   -1, a bad argument answers -2, the success answers the count
   it wrote. */
#endif
