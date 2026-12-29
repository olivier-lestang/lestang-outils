/* Lot 402: the C API of the native OCR core, the contract the
   Dart worker and the smoke both pin. The core walks the whole
   pure pipeline of the lots 335-399 ( the det prep, the det
   post, the band splitter, the rec prep, the argmax, the CTC
   greedy decode and the yml dictionary ) and the ONNX inference
   rides the two callbacks: the core answers deterministic fakes
   in the native smoke, the app injects the onnxruntime sessions.
    */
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

/* Optional per-page performance snapshot. Durations are microseconds from a
   monotonic clock; counters describe work, never recognised text. status is
   0 for a completed page and -1 for a refused or failed page. */
typedef struct PdfoPageTiming {
  long long totalUs;
  long long dictionaryUs;
  long long detectionPreprocessUs;
  long long detectionInferenceUs;
  long long detectionPostprocessUs;
  long long recognitionPreprocessUs;
  long long recognitionInferenceUs;
  long long recognitionDecodeUs;
  long long outputUs;
  int detectionTiles;
  int detectionBoxes;
  int recognitionFrames;
  int recognitionFallbacks;
  int words;
  int status;
} PdfoPageTiming;

/* The detection inference: reads the normalized CHW BGR input
   ( 3 * w * h floats ), answers the probability map of the SAME
   w and h, row major. Lot 481: the callback lends the pointer and
   the length of the tensor the runtime owns; they stay valid until
   the next inference or the end of the page. Returns 0 on success. */
typedef int (*PdfoDetFn)(void* ctx, const float* chw, int w, int h,
                        const float** out, int* outLength,
                        int* outW, int* outH);

/* Lot 483: diagnostic metadata of ONE recognition attempt. The
   optional Dart trace may hash the input and log these fields; they
   never change preprocessing, inference or decoding. fallback is 1
   once the page cap has dropped to 320. */
typedef struct PdfoRecTrace {
  int x;
  int y;
  int w;
  int h;
  int attempt;
  int fallback;
} PdfoRecTrace;

/* The recognition inference: reads the normalized CHW BGR frame
   ( 3 * 48 * w floats, the natural width of the printed line, lot
   442 ), answers the logits row major [ steps ][ classes ] through
   a borrowed pointer, its length and the real shape. No steps or
   classes cap exists ( lot 481 ). Returns 0 on success. Code 4 is
   the EXPLICIT width refusal and may take the 320 fallback of the lot
   402 ( see pdfo_set_rec_max_width ). Lot 482: every other negative
   code crosses the page unchanged, except -1, reserved for short
   output buffers, which answers -6. Any other positive code or a
   malformed successful output answers -6 and never takes that
   fallback. Lot 483: trace describes the current crop and attempt
   for diagnostics only. */
typedef int (*PdfoRecFn)(void* ctx, const float* chw, int w, int h,
                        const float** out, int* outLength,
                        int* steps, int* classes,
                        const PdfoRecTrace* trace);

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
   to 320 by itself only when a callback explicitly refuses the width
   with code 4, and hands the width of the process back when that page
   ends ( lot 446 ), so the app never calls the setter unless it knows its
   model takes less than the cap.
   Lot 480: the cap of the core is 16384 columns ( 340 times the
   height of 48 ), which reads a line of the whole width of the
   widest raster of the application ( 4000 pixels, the max_side_limit
   of the lot 479 ) whole down to a glyph of twelve pixels, and the
   setter clamps to it. Lot 481: the output tensor belongs to the
   runtime and the core borrows its pointer and its real shape, so
   neither the steps nor the classes have a cap any more. Lot 482:
   every other callback error returns unchanged, except the reserved
   -1, which answers -6 like a malformed successful output; neither
   takes the 320 fallback. */
PDFO_EXPORT void pdfo_set_rec_max_width(int w);
PDFO_EXPORT int pdfo_rec_max_width(void);

/* lot 476: the cap of ONE inference of the detector. The reference of
   PaddleOCR never tiles, it hands the page whole and bounds only the
   longer side with the max_side_limit of its det yml ( 4000, the value
   the pinned PP-OCRv6 small ships ), so the probe of the lot 476 walks
   the caps on the same page and counts the words each reads. 0
   restores the default, a value under it clamps up to it, a value over
   the 4000 clamps down: the app never calls the setter, the probe
   alone.
   lot 478: the cap is an AREA, the square of its side. The memory of
   the runtime walks the area of its input and nothing else ( a 2496 by
   2496 input, 6.23 megapixels, was refused where the 2.46 of the 1568
   went through ), so 1568 means "one inference of at most 2.46
   megapixels", and the shape it is given is a band of the full width
   of the page, never a square: a printed line is wider than it is
   tall. A cap of 4000 is the area of the reference ( its
   max_side_limit squared ) and hands an A4 at 300 dpi to the model
   whole, exactly the input PaddleOCR asks for. */
PDFO_EXPORT void pdfo_set_det_cap(int cap);
PDFO_EXPORT int pdfo_det_cap(void);

/* The whole pipeline: prep, detection, boxes, crops, bands,
   recognition, CTC. The words answer their boxes in the
   coordinates of the page and their bytes inside the text
   buffer. A page whose area passes the cap of one inference is cut
   in BANDS of its full width, seamed by 96 pixels ( lot 478 ), each
   band lands on the model at the resolution of the page, and every
   box goes to
   one single owner, the cell of its centre ( lot 424, lot 425 ); two
   partial answers of one printed line become their union ( lot 426 ),
   the copy the cell refuses rejoins its line instead of leaving the
   page with the half the owner tile cut away ( lot 477 ),
   and a crop that carries two printed lines answers them one after
   the other ( lot 427 ). The crop of a box IS the box, the unclip
   already carries the margin of its polygon ( lot 442 ), and a crop
   whose head refuses the width costs its words, never the page, and
   never the frame of the pages that follow ( lot 446 ).
   Lot 482: any other callback error fails the page instead of being
   hidden by the fallback, so a partial text never answers success. */
PDFO_EXPORT int pdfo_recognize_rgb(const unsigned char* rgb, int w, int h,
                                  const char* yml,
                                  PdfoDetFn det, void* detCtx,
                                  PdfoRecFn rec, void* recCtx,
                                  PdfoWord* words, int wordsCap,
                                  char* textBuf, int textCap,
                                  int* wordsNeeded, int* textNeeded);

/* Lot 497: capacity-checked variants of the buffer and tensor exports.
   Element capacities count int, float or PdfoBox items; rgbCap and the
   YAML capacities count BYTES, and a YAML capacity includes its NUL.
   The _ex entry refuses a negative dimension, an overflowing product,
   a short input capacity or a string without NUL inside its capacity
   with -2 ( 0.0 for confidence ) BEFORE calling the legacy algorithm.
   Output capacities keep their legacy meaning. The old exports remain
   published for ABI compatibility, but new callers must use _ex: an old
   signature cannot prove how many elements a pointer actually owns.
   These checks cannot make a malicious native callback trustworthy. */
PDFO_EXPORT int pdfo_dict_size_ex(const char* yml, int ymlCap);
PDFO_EXPORT int pdfo_dict_entry_ex(const char* yml, int ymlCap, int i,
                                   char* out, int cap);
PDFO_EXPORT int pdfo_ctc_decode_ex(const int* idx, int n, int idxCap,
                                   const char* yml, int ymlCap,
                                   char* out, int cap);
PDFO_EXPORT double pdfo_step_confidence_ex(const float* row, int classes,
                                           int rowCap);
PDFO_EXPORT double pdfo_line_confidence_ex(const int* idx, int n, int idxCap,
                                           const float* logits, int classes,
                                           int logitsCap);
PDFO_EXPORT int pdfo_boxes_from_map_ex(const float* map, int mw, int mh,
                                       int mapCap, PdfoBox* out, int cap);
PDFO_EXPORT int pdfo_split_band_ex(const unsigned char* rgb, int w, int h,
                                   int rgbCap, int cx, int cy, int cw, int ch,
                                   PdfoBox* segs, int cap);
PDFO_EXPORT int pdfo_prep_det_ex(const unsigned char* rgb, int w, int h,
                                 int rgbCap, float* out, int cap,
                                 int* pw, int* ph, double* ratio);
PDFO_EXPORT int pdfo_prep_rec_ex(const unsigned char* rgb, int w, int h,
                                 int rgbCap, int cx, int cy, int cw, int ch,
                                 float* out, int cap, int* recW);
PDFO_EXPORT int pdfo_recognize_rgb_ex(const unsigned char* rgb, int w, int h,
                                      int rgbCap, const char* yml, int ymlCap,
                                      PdfoDetFn det, void* detCtx,
                                      PdfoRecFn rec, void* recCtx,
                                      PdfoWord* words, int wordsCap,
                                      char* textBuf, int textCap,
                                      int* wordsNeeded, int* textNeeded);

/* Optional interactive-page timing. The setter is thread-local, the getter
   copies the last snapshot and answers 1, 0 when no page was measured, or
   -2 for a null output. No text or path crosses this API. */
PDFO_EXPORT void pdfo_set_page_timing_enabled(int enabled);
PDFO_EXPORT int pdfo_last_page_timing(PdfoPageTiming* out);

/* lot 492: the reason of the last refusal of the calling thread,
   read after a negative answer. Never freed, never null. */
PDFO_EXPORT const char* pdfo_last_error(void);

/* Every buffer API walks the same contract: a null buffer
   answers the needed count ( the query ), a short cap answers
   -1, a bad argument answers -2, the success answers the count
   it wrote. Lot 492: -7 reports an internal exception of the core,
   the reason stays in pdfo_last_error, and no exception crosses
   the C boundary any more. */
/* Plans the detected boxes plus the complementary rectangles that cover
   the rest of the page. The input and output rectangles use page pixels. */
PDFO_EXPORT int pdfo_plan_coverage_ex(int w, int h, const PdfoBox* boxes,
                                      int boxesCap, int boxCount,
                                      PdfoBox* out, int outCap);

/* Returns 1 when the physical page area is strictly below 90 % of an
   A5 page, 0 otherwise. Invalid dimensions safely answer 0. The rule is
   orientation independent and is deliberately separate from raster pixels. */
PDFO_EXPORT int pdfo_small_page_single_band(double widthPt, double heightPt);

/* Sets the physical size of the page currently decoded by the OCR worker.
   Zero clears it. The values are thread-local and never logged. */
PDFO_EXPORT void pdfo_set_page_geometry(double widthPt, double heightPt);

/* Sets the PP-Layout text zones used as the recognition coverage input.
   The array uses page pixels and stays owned by the caller. In layout
   mode, each box score carries the merge priority assigned by the worker:
   paragraph titles and text are high, page numbers are zero. Zero zones
   clears the override. The recognition guard clears the copy after the
   page, including every error path. Returns 0 on success and -2 on a
   invalid array or a count above the layout module maximum. */
PDFO_EXPORT int pdfo_set_layout_boxes(const PdfoBox* boxes, int count);

#endif
