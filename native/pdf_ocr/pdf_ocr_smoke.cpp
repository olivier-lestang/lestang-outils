/* Lot 402: the native smoke of the OCR core, the audit Olivier
   asked for: every piece of the pipeline answers a deterministic
   check, the inference rides fakes, the CI compiles and runs
   this file in seconds where the ONNX smoke of the Dart suite
   cost minutes. A failed check prints NOT OK and the job fails.
    */
#include "pdf_ocr_native.h"
#include "pdf_ocr_native/page_format.h"

#include <climits>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <vector>

static int g_fails = 0;

#define PDFO_CHECK(cond) \
  do {\
    if (!(cond)) {\
      std::printf("NOT OK %d: %s\n", __LINE__, #cond);\
      g_fails++;\
    }\
  } while (0)

static void pdfo_check_near(int line, double got, double want,
                            const char* what) {
  if (std::fabs(got - want) > 1e-3) {
    std::printf("NOT OK %d: %s %f != %f\n", line, what, got, want);
    g_fails++;
  }
}

/* ---- the fakes of the inference ---- */

struct FakeDet {
  int bx = 0, by = 0, bw = 0, bh = 0;
  /* lot 478: an optional vertical step places the fake box of each
     call on the ink of its band. Zero keeps the older single box. */
  int dyPerCall = 0;
  int badDims = 0;
  /* lot 478: how many bands the page asked of the detector, and the
     shape of the last one it handed over */
  int calls = 0;
  int lastW = 0;
  int lastH = 0;
  /* lot 481: the fake owns the tensor it lends to the core */
  std::vector<float> out;
};

static int fake_det(void* ctx, const float* chw, int w, int h,
                    const float** out, int* outLength,
                    int* outW, int* outH) {
  (void)chw;
  FakeDet* c = (FakeDet*)ctx;
  c->calls++;
  c->lastW = w;
  c->lastH = h;
  if (c->badDims) {
    if (outW) *outW = w - 1;
    if (outH) *outH = h;
    return 0;
  }
  if (outW) *outW = w;
  if (outH) *outH = h;
  const int boxY = c->by + (c->calls - 1) * c->dyPerCall;
  c->out.assign((size_t)w * h, 0.0f);
  for (int y = boxY; y < boxY + c->bh && y < h; y++) {
    for (int x = c->bx; x < c->bx + c->bw && x < w; x++) {
      c->out[(size_t)y * w + x] = 0.9f;
    }
  }
  if (out) *out = c->out.data();
  if (outLength) *outLength = (int)c->out.size();
  return 0;
}

/* the fake head answers 4 steps of 8 classes: H ( twice, the
   collapse ), i, then the blank. lot 442: it refuses a frame wider
   than the maxW of its context, the way a model exported on a fixed
   320 does. lot 481: it owns the output it lends, so a head of forty
   classes needs no buffer sized by the dictionary and no retry. */
struct FakeRec {
  int maxW = 0;
  int classes = 8;
  int calls = 0;
  /* lot 482: a runtime error and a malformed successful output are
     not width refusals, the smoke proves that neither falls back */
  int error = 0;
  int badOutput = 0;
  /* lot 483: the first two attempts carry the crop metadata */
  int traceCalls = 0;
  PdfoRecTrace firstTrace = {};
  PdfoRecTrace secondTrace = {};
  std::vector<float> out;
};

static int fake_rec(void* ctx, const float* chw, int w, int h,
                    const float** out, int* outLength,
                    int* steps, int* classes,
                    const PdfoRecTrace* trace) {
  static FakeRec fallback;
  FakeRec* c = (FakeRec*)ctx;
  if (c == nullptr) c = &fallback;
  (void)chw;
  (void)h;
  c->calls++;
  if (trace != nullptr) {
    if (c->traceCalls == 0) c->firstTrace = *trace;
    if (c->traceCalls == 1) c->secondTrace = *trace;
    c->traceCalls++;
  }
  if (c->error != 0) return c->error;
  const int n = c->classes > 0 ? c->classes : 8;
  if (c && c->maxW > 0 && w > c->maxW) return 4;
  if (steps) *steps = 4;
  if (classes) *classes = n;
  static const float rows[4][8] = {
      {0.03f, 0.9f, 0.03f, 0.04f, 0.0f, 0.0f, 0.0f, 0.0f},
      {0.03f, 0.9f, 0.03f, 0.04f, 0.0f, 0.0f, 0.0f, 0.0f},
      {0.05f, 0.05f, 0.8f, 0.1f, 0.0f, 0.0f, 0.0f, 0.0f},
      {0.95f, 0.01f, 0.01f, 0.03f, 0.0f, 0.0f, 0.0f, 0.0f},
  };
  c->out.resize((size_t)4 * n);
  for (int s = 0; s < 4; s++) {
    for (int k = 0; k < n; k++) {
      c->out[s * n + k] = k < 8 ? rows[s][k] : 0.0f;
    }
  }
  if (out) *out = c->out.data();
  if (outLength) *outLength = (int)c->out.size();
  if (outLength && c->badOutput) *outLength = (int)c->out.size() - 1;
  return 0;
}

/* ---- the helpers of the images ---- */

static void fill_white(std::vector<unsigned char>& rgb, int w, int h) {
  rgb.assign((size_t)w * h * 3, 255);
}

static void fill_rect(std::vector<unsigned char>& rgb, int w, int x0,
                      int y0, int rw, int rh) {
  for (int y = y0; y < y0 + rh; y++) {
    for (int x = x0; x < x0 + rw; x++) {
      unsigned char* p = &rgb[((size_t)y * w + x) * 3];
      p[0] = 0;
      p[1] = 0;
      p[2] = 0;
    }
  }
}

int main() {
  /* the dictionary of the yml: the quotes of the digits strip,
     the doubled quote of the entry folds */
  static const char* kYmlDigits = R"(PostProcess:
  character_dict:
  - '0'
  - '1'
  - A
  - 'it''s'
)";
  PDFO_CHECK(pdfo_dict_size(kYmlDigits) == 4);
  char entry[32];
  PDFO_CHECK(pdfo_dict_entry(kYmlDigits, 0, entry, (int)sizeof(entry)) == 1);
  PDFO_CHECK(std::strcmp(entry, "0") == 0);
  PDFO_CHECK(pdfo_dict_entry(kYmlDigits, 3, entry, (int)sizeof(entry)) == 4);
  PDFO_CHECK(std::strcmp(entry, "it's") == 0);
  PDFO_CHECK(pdfo_dict_entry(kYmlDigits, 1, nullptr, 0) == 1);
  PDFO_CHECK(pdfo_dict_entry(kYmlDigits, 9, entry, (int)sizeof(entry)) == -2);
  PDFO_CHECK(pdfo_dict_size("") == 0);

  /* the greedy CTC: the repeats collapse, the blank drops, the
     trailing space closes the dict, a class out of range drops */
  static const char* kYmlHi = R"(PostProcess:
  character_dict:
  - H
  - i
)";
  const int idx[7] = {1, 1, 0, 2, 3, 99, 0};
  char text[64];
  PDFO_CHECK(pdfo_ctc_decode(idx, 7, kYmlHi, text, (int)sizeof(text)) == 3);
  PDFO_CHECK(std::strcmp(text, "Hi ") == 0);
  PDFO_CHECK(pdfo_ctc_decode(idx, 7, kYmlHi, nullptr, 0) == 3);
  PDFO_CHECK(pdfo_ctc_decode(idx, 7, kYmlHi, text, 3) == -1);

  /* the confidence of a step: a row of probabilities keeps its
     max, a row of raw logits reads its softmax */
  const float probs[3] = {0.9f, 0.05f, 0.05f};
  pdfo_check_near(__LINE__, pdfo_step_confidence(probs, 3), 0.9,
                  "probability row");
  const float logitsRow[3] = {2.0f, 1.0f, 0.0f};
  pdfo_check_near(__LINE__, pdfo_step_confidence(logitsRow, 3),
                  1.0 / (1.0 + std::exp(-1.0) + std::exp(-2.0)),
                  "logit row");

  /* lot 443: the confidence of a line reads the characters the
     CTC keeps, the repeat and the blank out */
  const float line[4][3] = {
      {0.9f, 0.05f, 0.05f},
      {0.9f, 0.05f, 0.05f},
      {0.2f, 0.7f, 0.1f},
      {0.1f, 0.1f, 0.8f},
  };
  const int kept[4] = {1, 1, 2, 0};
  pdfo_check_near(__LINE__, pdfo_line_confidence(kept, 4, &line[0][0], 3),
                  0.8, "line confidence");
  const int blanks[2] = {0, 0};
  pdfo_check_near(__LINE__, pdfo_line_confidence(blanks, 2, &line[0][0], 3),
                  0.0, "no kept step");
  pdfo_check_near(__LINE__, pdfo_line_confidence(kept, 0, &line[0][0], 3),
                  0.0, "no step");

  /* the boxes of a probability map: the component answers its
     unclipped box, two components answer the reading order */
  std::vector<float> map((size_t)32 * 32, 0.0f);
  for (int y = 10; y < 14; y++) {
    for (int x = 5; x < 15; x++) map[(size_t)y * 32 + x] = 0.9f;
  }
  for (int y = 20; y < 24; y++) {
    for (int x = 5; x < 15; x++) map[(size_t)y * 32 + x] = 0.9f;
  }
  PDFO_CHECK(pdfo_boxes_from_map(map.data(), 32, 32, nullptr, 0) == 2);
  PdfoBox boxes[4];
  PDFO_CHECK(pdfo_boxes_from_map(map.data(), 32, 32, boxes, 4) == 2);
  /* lot 444: the unclip distance d on EACH side, ( 5, 10, 10, 4 )
     grows to ( 3, 8, 14, 8 ) */
  PDFO_CHECK(boxes[0].x == 3 && boxes[0].y == 8 && boxes[0].w == 14 &&
             boxes[0].h == 8);
  pdfo_check_near(__LINE__, boxes[0].score, 0.9, "component score");
  PDFO_CHECK(boxes[1].y == 18);

  /* lot 444: the EIGHT neighbours join two blocks that touch on a
     corner, four answered two boxes */
  std::vector<float> diag((size_t)32 * 32, 0.0f);
  for (int y = 10; y < 18; y++) {
    for (int x = 5; x < 15; x++) diag[(size_t)y * 32 + x] = 1.0f;
  }
  for (int y = 18; y < 26; y++) {
    for (int x = 15; x < 25; x++) diag[(size_t)y * 32 + x] = 1.0f;
  }
  PDFO_CHECK(pdfo_boxes_from_map(diag.data(), 32, 32, nullptr, 0) == 1);
  PDFO_CHECK(pdfo_boxes_from_map(diag.data(), 32, 32, boxes, 4) == 1);
  /* the score reads the RECTANGLE of the component: 160 pixels of
     ink in 320, the mean over the pixels would read 1.0 */
  pdfo_check_near(__LINE__, boxes[0].score, 0.5, "rectangle score");

  /* lot 444: max_candidates stops the walk on the 3000th component */
  std::vector<float> speckle((size_t)400 * 400, 0.0f);
  for (int cy = 0; cy + 3 < 400; cy += 7) {
    for (int cx = 0; cx + 3 < 400; cx += 7) {
      for (int y = cy; y < cy + 3; y++) {
        for (int x = cx; x < cx + 3; x++) speckle[(size_t)y * 400 + x] = 1.0f;
      }
    }
  }
  PDFO_CHECK(pdfo_boxes_from_map(speckle.data(), 400, 400, nullptr, 0) ==
             3000);
  PDFO_CHECK(pdfo_boxes_from_map(map.data(), 32, 32, boxes, 1) == -1);

  /* the band splitter: the near words of a line answer ONE chunk,
     the frame of the head taking the natural width of the line (
     lot 442 ), a head fallen back on the 320 of the lot 402 splits
     them again, a white crop answers none */
  std::vector<unsigned char> img;
  fill_white(img, 100, 20);
  fill_rect(img, 100, 5, 5, 16, 11);
  fill_rect(img, 100, 40, 5, 21, 11);
  PdfoBox segs[8];
  PDFO_CHECK(pdfo_split_band(img.data(), 100, 20, 0, 0, 100, 20, nullptr,
                            0) == 1);
  PDFO_CHECK(pdfo_split_band(img.data(), 100, 20, 0, 0, 100, 20, segs,
                            8) == 1);
  PDFO_CHECK(segs[0].x == 5 && segs[0].w == 56 && segs[0].h == 20 &&
             segs[0].y == 0);
  fill_rect(img, 100, 70, 5, 26, 11);
  PDFO_CHECK(pdfo_split_band(img.data(), 100, 20, 0, 0, 100, 20, segs,
                            8) == 1);
  PDFO_CHECK(segs[0].x == 5 && segs[0].w == 91);
  pdfo_set_rec_max_width(320);
  PDFO_CHECK(pdfo_split_band(img.data(), 100, 20, 0, 0, 100, 20, segs,
                            8) == 2);
  PDFO_CHECK(segs[0].x == 5 && segs[0].w == 56);
  PDFO_CHECK(segs[1].x == 70 && segs[1].w == 26);
  pdfo_set_rec_max_width(0);
  PDFO_CHECK(pdfo_rec_max_width() == 16384);
  std::vector<unsigned char> blankImg;
  fill_white(blankImg, 100, 20);
  PDFO_CHECK(pdfo_split_band(blankImg.data(), 100, 20, 0, 0, 100, 20, segs,
                            8) == 0);

  /* lot 427: a crop the detector merged over two printed lines
     answers one chunk per line, the rows of the shared gap landing
     in the middle */
  std::vector<unsigned char> twoLines;
  fill_white(twoLines, 100, 40);
  fill_rect(twoLines, 100, 5, 5, 11, 6);
  fill_rect(twoLines, 100, 5, 25, 11, 6);
  PDFO_CHECK(pdfo_split_band(twoLines.data(), 100, 40, 0, 0, 100, 40,
                             nullptr, 0) == 2);
  PDFO_CHECK(pdfo_split_band(twoLines.data(), 100, 40, 0, 0, 100, 40, segs,
                             8) == 2);
  PDFO_CHECK(segs[0].y == 0 && segs[0].h == 18);
  PDFO_CHECK(segs[1].y == 18 && segs[1].h == 22);
  PDFO_CHECK(segs[0].x == 5 && segs[0].w == 11 && segs[1].x == 5 &&
             segs[1].w == 11);

  /* lot 428: a gap twice the height of the line separates two
     columns, every cell of a row answers its own frame */
  std::vector<unsigned char> row;
  fill_white(row, 200, 20);
  fill_rect(row, 200, 5, 5, 20, 10);
  fill_rect(row, 200, 95, 5, 20, 10);
  PDFO_CHECK(pdfo_split_band(row.data(), 200, 20, 0, 0, 200, 20, nullptr,
                             0) == 2);
  PDFO_CHECK(pdfo_split_band(row.data(), 200, 20, 0, 0, 200, 20, segs,
                             8) == 2);
  PDFO_CHECK(segs[0].x == 5 && segs[0].w == 20 && segs[0].y == 0 &&
             segs[0].h == 20);
  PDFO_CHECK(segs[1].x == 95 && segs[1].w == 20);


  /* the recognition frame: the crop lands at its natural ratio and
     the frame IS the line ( lot 442 ), never a column of black
     padding, the normalization walks the BGR order of the -1..1
     scale of the rec yml ( lot 423: the RecResizeImg of the head,
     NOT the ImageNet statistics of the detector ) */
  std::vector<unsigned char> half((size_t)96 * 24 * 3, 255);
  fill_rect(half, 96, 0, 0, 48, 24);
  int recW = 0;
  const int frameNeed =
      pdfo_prep_rec(half.data(), 96, 24, 0, 0, 96, 24, nullptr, 0, &recW);
  /* lot 467: the ratio of this crop asks for 192 columns, but the
     max_wh_ratio of resize_norm_img never starts under 320 / 48 */
  PDFO_CHECK(recW == 320);
  PDFO_CHECK(frameNeed == 3 * 320 * 48);
  std::vector<float> frame((size_t)frameNeed);
  PDFO_CHECK(pdfo_prep_rec(half.data(), 96, 24, 0, 0, 96, 24,
                           frame.data(), frameNeed, &recW) == frameNeed);
  const size_t plane = (size_t)320 * 48;
  pdfo_check_near(__LINE__, frame[0], -1.0, "black blue channel");
  pdfo_check_near(__LINE__, frame[plane], -1.0, "black green channel");
  pdfo_check_near(__LINE__, frame[2 * plane], -1.0,
                  "black red channel");
  pdfo_check_near(__LINE__, frame[191], 1.0, "white blue channel");
  pdfo_check_near(__LINE__, frame[plane + 191], 1.0,
                  "white green channel");
  pdfo_check_near(__LINE__, frame[2 * plane + 191], 1.0,
                  "white red channel");
  /* lot 467: the pad of the frame is the zero of np.zeros, never
     the -1 of the ink, so the head reads a blank after the line */
  pdfo_check_near(__LINE__, frame[192], 0.0, "pad blue channel");
  pdfo_check_near(__LINE__, frame[plane + 319], 0.0,
                  "pad green channel");
  pdfo_check_near(__LINE__, frame[2 * plane + 319], 0.0,
                  "pad red channel");
  /* lot 442: the cap of the frame, a line twenty times wider than
     high. Lot 480: the 4000 pixels of the widest raster of the
     application are read WHOLE, the frame of the natural aspect asks
     8000 columns where the 2048 of the lot 442 cut the line in two */
  std::vector<unsigned char> longLine((size_t)4000 * 24 * 3, 255);
  PDFO_CHECK(pdfo_prep_rec(longLine.data(), 4000, 24, 0, 0, 4000, 24,
                           nullptr, 0, &recW) == 3 * 8000 * 48);
  PDFO_CHECK(recW == 8000);
  /* lot 480: the cap of the process, its setter and the segment of
     the splitter follow the same 16384, and the setter clamps to it:
     a rule of 4000 pixels one pixel high, a crop no text ever makes,
     is the only thing the cap still bounds */
  pdfo_set_rec_max_width(20000);
  PDFO_CHECK(pdfo_rec_max_width() == 16384);
  pdfo_set_rec_max_width(0);
  PDFO_CHECK(pdfo_rec_max_width() == 16384);
  /* lot 480: a printed line of 4000 pixels answers ONE segment where
     the 2048 of the lot 442 cut it in six ( the chunk of a line is
     the frame cap times the height of the line over 48, 682 pixels
     for a strip 16 pixels high ) */
  std::vector<unsigned char> longStrip((size_t)4000 * 24 * 3, 255);
  fill_rect(longStrip, 4000, 0, 4, 4000, 16);
  PDFO_CHECK(pdfo_split_band(longStrip.data(), 4000, 24, 0, 0, 4000, 24,
                             nullptr, 0) == 1);
  PDFO_CHECK(pdfo_split_band(longStrip.data(), 4000, 24, 0, 0, 4000, 24,
                             segs, 8) == 1);
  PDFO_CHECK(segs[0].x == 0 && segs[0].w == 4000 && segs[0].y == 0 &&
             segs[0].h == 24);

  /* the detection input: the shorter side of a small page grows to
     the 736 of the reference ( lot 445 ), the result pads to the
     multiple of 32, the padded pixels stay black */
  std::vector<unsigned char> page((size_t)100 * 40 * 3, 255);
  int pW = 0, pH = 0;
  double ratio = 0.0;
  PDFO_CHECK(pdfo_prep_det(page.data(), 100, 40, nullptr, 0, &pW, &pH,
                           &ratio) == 3 * 1856 * 736);
  std::vector<float> detIn((size_t)3 * 1856 * 736);
  PDFO_CHECK(pdfo_prep_det(page.data(), 100, 40, detIn.data(),
                           (int)detIn.size(), &pW, &pH,
                           &ratio) == (int)detIn.size());
  PDFO_CHECK(pW == 1856 && pH == 736);
  pdfo_check_near(__LINE__, ratio, 18.4, "detection ratio");
  pdfo_check_near(__LINE__, detIn[0], (1.0 - 0.485) / 0.229,
                  "white blue channel");
  const size_t detPlane = (size_t)1856 * 736;
  pdfo_check_near(__LINE__, detIn[(size_t)10 * 1856 + 1845],
                  (0.0 - 0.485) / 0.229, "padded blue channel");
  pdfo_check_near(__LINE__, detIn[detPlane], (1.0 - 0.456) / 0.224,
                  "white green channel");

  /* the whole pipeline over the fakes: one box answers one word,
     the box lands where the page printed it. lot 445: the page
     keeps its pixels ( its shorter side passes the 736 of the
     reference ), so the box of the fake names the box of the page */
  std::vector<unsigned char> doc((size_t)1200 * 800 * 3, 255);
  fill_rect(doc, 1200, 50, 20, 81, 21);
  FakeDet det;
  det.bx = 50;
  det.by = 20;
  det.bw = 81;
  det.bh = 21;
  det.badDims = 0;
  PdfoWord words[8];
  char wordText[256];
  int wordsNeeded = 0, textNeeded = 0;
  PDFO_CHECK(pdfo_recognize_rgb(doc.data(), 1200, 800, kYmlHi, fake_det, &det,
                                fake_rec, nullptr, nullptr, 0, nullptr, 0,
                                &wordsNeeded, &textNeeded) == -1);
  PDFO_CHECK(wordsNeeded == 1 && textNeeded == 2);
  const int got = pdfo_recognize_rgb(doc.data(), 1200, 800, kYmlHi, fake_det,
                                     &det, fake_rec, nullptr, words, 8,
                                     wordText, (int)sizeof(wordText),
                                     &wordsNeeded, &textNeeded);
  PDFO_CHECK(got == 1);
  if (got == 1) {
    PDFO_CHECK(words[0].textLen == 2 && words[0].textOff == 0);
    PDFO_CHECK(wordText[0] == 'H' && wordText[1] == 'i');
    /* lot 443: the score of the line keeps the max of the steps
       the CTC kept ( 0.9 and 0.8 ), never the blank at 0.95 */
    pdfo_check_near(__LINE__, words[0].score, 0.85, "word score");
    /* lot 444: the unclip distance on each side, the crop IS the
       box ( 38, 8, 105, 45 ) and the line sits 21 pixels inside */
    PDFO_CHECK(words[0].x == 50 && words[0].y == 8);
    PDFO_CHECK(words[0].w == 81 && words[0].h == 45);
  }

  /* lot 481: a head of forty classes lends its own output although
     the yml names four entries. The core reads the real shape in ONE
     call, without a dictionary sized buffer, a classes cap or a
     retry that would drop the page to the 320 of the lot 402. */
  std::vector<unsigned char> digitDoc((size_t)1000 * 800 * 3, 255);
  fill_rect(digitDoc, 1000, 40, 20, 81, 21);
  FakeDet digitDet;
  digitDet.bx = 40;
  digitDet.by = 20;
  digitDet.bw = 81;
  digitDet.bh = 21;
  digitDet.badDims = 0;
  FakeRec forty;
  forty.maxW = 0;
  forty.classes = 40;
  wordsNeeded = 0;
  textNeeded = 0;
  const int digitGot = pdfo_recognize_rgb(
      digitDoc.data(), 1000, 800, kYmlDigits, fake_det, &digitDet,
      fake_rec, &forty, words, 8, wordText, (int)sizeof(wordText),
      &wordsNeeded, &textNeeded);
  PDFO_CHECK(digitGot == 1);
  PDFO_CHECK(forty.calls == 1);
  PDFO_CHECK(forty.traceCalls == 1);
  PDFO_CHECK(forty.firstTrace.attempt == 0);
  PDFO_CHECK(forty.firstTrace.fallback == 0);
  if (digitGot == 1) {
    PDFO_CHECK(words[0].textLen == 2 && words[0].textOff == 0);
    PDFO_CHECK(wordText[0] == '0' && wordText[1] == '1');
    pdfo_check_near(__LINE__, words[0].score, 0.85, "digit score");
    PDFO_CHECK(forty.firstTrace.x == words[0].x);
    PDFO_CHECK(forty.firstTrace.y == words[0].y);
    PDFO_CHECK(forty.firstTrace.w == words[0].w);
    PDFO_CHECK(forty.firstTrace.h == words[0].h);
  }

  /* lot 442: a head that refuses the natural width of the line (
     the pinned 320 of the lot 402 ) answers the same page, the
     splitter cutting the line again at the width of its frame, and
     the width of the process comes back when the page ends ( lot
     446 ) */
  PDFO_CHECK(pdfo_rec_max_width() == 16384);
  std::vector<unsigned char> wideDoc((size_t)1568 * 800 * 3, 255);
  fill_rect(wideDoc, 1568, 20, 10, 1520, 20);
  FakeDet wideDet;
  wideDet.bx = 20;
  wideDet.by = 10;
  wideDet.bw = 1520;
  wideDet.bh = 20;
  wideDet.badDims = 0;
  FakeRec narrow;
  narrow.maxW = 320;
  wordsNeeded = 0;
  textNeeded = 0;
  const int wideGot = pdfo_recognize_rgb(
      wideDoc.data(), 1568, 800, kYmlHi, fake_det, &wideDet, fake_rec,
      &narrow, words, 8, wordText, (int)sizeof(wordText), &wordsNeeded,
      &textNeeded);
  PDFO_CHECK(wideGot == 1);
  PDFO_CHECK(pdfo_rec_max_width() == 16384);
  PDFO_CHECK(narrow.traceCalls >= 2);
  PDFO_CHECK(narrow.firstTrace.attempt == 0);
  PDFO_CHECK(narrow.firstTrace.fallback == 0);
  PDFO_CHECK(narrow.secondTrace.attempt == 1);
  PDFO_CHECK(narrow.secondTrace.fallback == 1);
  if (wideGot == 1) {
    PDFO_CHECK(words[0].w == 1520);
    PDFO_CHECK(wordText[0] == 'H' && wordText[1] == 'i');
  }
  /* lot 446: the frame of the process comes back to its cap when
     the page ends, whatever the page asked for */
  int recapW = 0;
  PDFO_CHECK(pdfo_prep_rec(doc.data(), 1200, 800, 50, 20, 81, 21, nullptr, 0,
                           &recapW) == 3 * 320 * 48);
  PDFO_CHECK(recapW == 320);
  pdfo_set_rec_max_width(0);
  PDFO_CHECK(pdfo_rec_max_width() == 16384);

  /* a head that refuses EVERY frame costs its words, never the page
     ( the lot 403 died on -4 ) */
  FakeRec dead;
  dead.maxW = 1;
  PDFO_CHECK(pdfo_recognize_rgb(
                 wideDoc.data(), 1568, 800, kYmlHi, fake_det, &wideDet,
                 fake_rec, &dead, words, 8, wordText,
                 (int)sizeof(wordText), &wordsNeeded, &textNeeded) == 0);
  PDFO_CHECK(wordsNeeded == 0 && textNeeded == 0);
  pdfo_set_rec_max_width(0);

  /* lot 482: a runtime error is NOT a width refusal. It crosses the
     API after ONE call, the page does not answer a partial success,
     and the cap of the following page stays at its natural width */
  FakeRec broken;
  broken.error = -3;
  const int brokenGot = pdfo_recognize_rgb(
      wideDoc.data(), 1568, 800, kYmlHi, fake_det, &wideDet, fake_rec,
      &broken, words, 8, wordText, (int)sizeof(wordText), &wordsNeeded,
      &textNeeded);
  PDFO_CHECK(brokenGot == -3);
  PDFO_CHECK(broken.calls == 1);
  PDFO_CHECK(broken.traceCalls == 1);
  PDFO_CHECK(pdfo_rec_max_width() == 16384);
  PDFO_CHECK(wordsNeeded == 0 && textNeeded == 0);

  /* -1 is reserved for short output buffers in the Dart caller. A
     callback that answers it is malformed and must not cause a retry. */
  FakeRec reserved;
  reserved.error = -1;
  const int reservedGot = pdfo_recognize_rgb(
      wideDoc.data(), 1568, 800, kYmlHi, fake_det, &wideDet, fake_rec,
      &reserved, words, 8, wordText, (int)sizeof(wordText), &wordsNeeded,
      &textNeeded);
  PDFO_CHECK(reservedGot == -6);
  PDFO_CHECK(reserved.calls == 1);
  PDFO_CHECK(pdfo_rec_max_width() == 16384);
  PDFO_CHECK(wordsNeeded == 0 && textNeeded == 0);

  /* a malformed successful output has its own error, never the 320 */
  FakeRec malformed;
  malformed.badOutput = 1;
  const int malformedGot = pdfo_recognize_rgb(
      wideDoc.data(), 1568, 800, kYmlHi, fake_det, &wideDet, fake_rec,
      &malformed, words, 8, wordText, (int)sizeof(wordText), &wordsNeeded,
      &textNeeded);
  PDFO_CHECK(malformedGot == -6);
  PDFO_CHECK(malformed.calls == 1);
  PDFO_CHECK(pdfo_rec_max_width() == 16384);
  PDFO_CHECK(wordsNeeded == 0 && textNeeded == 0);
  pdfo_set_rec_max_width(0);

  /* lot 478: the detector reads the page in BANDS of its full width.
     A 2480 by 3503 page ( an A4 at 300 dpi ) at the default cap of
     1568 pixels of side answers four bands of 2480 by 960 pixels,
     where the lot 424 cut it in six square tiles: the area of one
     inference is the square of the cap in both shapes, 2.46 and 2.38
     megapixels, but a band carries a printed line of 1713 pixels
     whole. Every band lands on the model at the resolution of the
     page: 2496 by 960 pixels of input ( the 16 columns of padding
     the multiple of 32 asks ) and a ratio of 1.0 */
  std::vector<unsigned char> a4((size_t)2480 * 3503 * 3, 255);
  /* the ink of the four bands: the fake answers its box in the
     coordinates of the band it is handed. The 180 pixel step places
     the four boxes at page y 20, 1048, 2075 and 3103, each in the
     cell of its band and outside the 96 pixel seams. The splitter
     finds a crop to read in each. */
  fill_rect(a4, 2480, 50, 20, 81, 21);
  fill_rect(a4, 2480, 50, 1048, 81, 21);
  fill_rect(a4, 2480, 50, 2075, 81, 21);
  fill_rect(a4, 2480, 50, 3103, 81, 21);
  FakeDet bandDet;
  bandDet.bx = 50;
  bandDet.by = 20;
  bandDet.bw = 81;
  bandDet.bh = 21;
  bandDet.dyPerCall = 180;
  wordsNeeded = 0;
  textNeeded = 0;
  PDFO_CHECK(pdfo_recognize_rgb(a4.data(), 2480, 3503, kYmlHi, fake_det,
                                &bandDet, fake_rec, nullptr, words, 8,
                                wordText, (int)sizeof(wordText),
                                &wordsNeeded, &textNeeded) == 4);
  PDFO_CHECK(bandDet.calls == 4);
  PDFO_CHECK(bandDet.lastW == 2496 && bandDet.lastH == 960);

  /* lot 478: the cap of 4000 pixels of side IS the area of the
     reference, its max_side_limit squared, and a page under it
     reaches the model whole, the way PaddleOCR hands it over. The
     shorter page below answers one band at that cap where it
     answered two at the default */
  std::vector<unsigned char> square((size_t)2000 * 2000 * 3, 255);
  /* the default cap computes two bands starting at 0 and 784. The
     460 pixel step places the second box at page y 1264, in the cell
     of the second band and below the seam ending at 1216. At cap
     4000, only the first ink line remains for the whole page. */
  fill_rect(square, 2000, 50, 20, 81, 21);
  fill_rect(square, 2000, 50, 1264, 81, 21);
  FakeDet squareDet;
  squareDet.bx = 50;
  squareDet.by = 20;
  squareDet.bw = 81;
  squareDet.bh = 21;
  squareDet.dyPerCall = 460;
  wordsNeeded = 0;
  textNeeded = 0;
  PDFO_CHECK(pdfo_recognize_rgb(square.data(), 2000, 2000, kYmlHi, fake_det,
                                &squareDet, fake_rec, nullptr, words, 8,
                                wordText, (int)sizeof(wordText),
                                &wordsNeeded, &textNeeded) == 2);
  PDFO_CHECK(squareDet.calls == 2);
  PDFO_CHECK(squareDet.lastW == 2016 && squareDet.lastH == 1216);
  pdfo_set_det_cap(4000);
  fill_white(square, 2000, 2000);
  fill_rect(square, 2000, 50, 20, 81, 21);
  squareDet.calls = 0;
  PDFO_CHECK(pdfo_recognize_rgb(square.data(), 2000, 2000, kYmlHi, fake_det,
                                &squareDet, fake_rec, nullptr, words, 8,
                                wordText, (int)sizeof(wordText),
                                &wordsNeeded, &textNeeded) == 1);
  PDFO_CHECK(squareDet.calls == 1);
  PDFO_CHECK(squareDet.lastW == 2016 && squareDet.lastH == 2016);
  pdfo_set_det_cap(0);

  /* the refusals: the bad arguments and the broken contracts of
     the callbacks answer their codes */
  PDFO_CHECK(pdfo_recognize_rgb(nullptr, 200, 60, kYmlHi, fake_det, &det,
                                fake_rec, nullptr, words, 8, wordText,
                                (int)sizeof(wordText), &wordsNeeded,
                                &textNeeded) == -2);
  PDFO_CHECK(pdfo_recognize_rgb(doc.data(), 1200, 800, "", fake_det, &det,
                                fake_rec, nullptr, words, 8, wordText,
                                (int)sizeof(wordText), &wordsNeeded,
                                &textNeeded) == -5);
  det.badDims = 1;
  PDFO_CHECK(pdfo_recognize_rgb(doc.data(), 1200, 800, kYmlHi, fake_det, &det,
                                fake_rec, nullptr, words, 8, wordText,
                                (int)sizeof(wordText), &wordsNeeded,
                                &textNeeded) == -3);
  det.badDims = 0;

  /* lot 476: the cap of the detector, the one lever the probe of the
     page measures. The default keeps the 1568 of the tiles, the ceiling
     is the 4000 of the max_side_limit of the det yml, a cap under the
     default clamps up and one over the ceiling clamps down: a page
     never asks the detector for a resolution the models were not
     measured on, nor for one the reference itself refuses. */
  PDFO_CHECK(pdfo_det_cap() == 1568);
  pdfo_set_det_cap(4000);
  PDFO_CHECK(pdfo_det_cap() == 4000);
  pdfo_set_det_cap(0);
  PDFO_CHECK(pdfo_det_cap() == 1568);
  pdfo_set_det_cap(100);
  PDFO_CHECK(pdfo_det_cap() == 1568);
  pdfo_set_det_cap(99999);
  PDFO_CHECK(pdfo_det_cap() == 4000);
  pdfo_set_det_cap(0);
  PDFO_CHECK(pdfo_det_cap() == 1568);

  /* Lot 497: dynamic parity and refusal proofs for the checked boundary.
     Every input is synthetic. The same smoke runs without sanitizers for
     byte parity and with ASan/UBSan for the memory and UB checks. */
  const int ymlCap = (int)std::strlen(kYmlHi) + 1;
  PDFO_CHECK(pdfo_dict_size_ex(kYmlHi, ymlCap) == pdfo_dict_size(kYmlHi));
  char checkedEntry[32];
  PDFO_CHECK(pdfo_dict_entry_ex(kYmlHi, ymlCap, 1, checkedEntry,
                                (int)sizeof(checkedEntry)) == 1);
  PDFO_CHECK(std::strcmp(checkedEntry, "i") == 0);
  const char unterminated[4] = {'P', 'o', 's', 't'};
  PDFO_CHECK(pdfo_dict_size_ex(unterminated, 4) == -2);
  PDFO_CHECK(pdfo_dict_size_ex(kYmlHi, 2) == -2);

  char checkedText[64];
  PDFO_CHECK(pdfo_ctc_decode_ex(idx, 7, 7, kYmlHi, ymlCap, checkedText,
                                (int)sizeof(checkedText)) == 3);
  PDFO_CHECK(std::strcmp(checkedText, "Hi ") == 0);
  PDFO_CHECK(pdfo_ctc_decode_ex(idx, 7, 6, kYmlHi, ymlCap, checkedText,
                                (int)sizeof(checkedText)) == -2);
  pdfo_check_near(__LINE__, pdfo_step_confidence_ex(probs, 3, 3),
                  pdfo_step_confidence(probs, 3), "checked step parity");
  PDFO_CHECK(pdfo_step_confidence_ex(probs, 3, 2) == 0.0);
  pdfo_check_near(__LINE__,
                  pdfo_line_confidence_ex(kept, 4, 4, &line[0][0], 3, 12),
                  pdfo_line_confidence(kept, 4, &line[0][0], 3),
                  "checked line parity");
  PDFO_CHECK(pdfo_line_confidence_ex(kept, 4, 4, &line[0][0], 3, 11) == 0.0);

  PDFO_CHECK(pdfo_boxes_from_map_ex(map.data(), 32, 32, 32 * 32,
                                    nullptr, 0) ==
             pdfo_boxes_from_map(map.data(), 32, 32, nullptr, 0));
  PDFO_CHECK(pdfo_boxes_from_map_ex(map.data(), 32, 32, 32 * 32 - 1,
                                    nullptr, 0) == -2);
  PDFO_CHECK(pdfo_boxes_from_map_ex(map.data(), INT_MAX, INT_MAX, INT_MAX,
                                    nullptr, 0) == -2);

  PdfoBox checkedSegs[8];
  const int legacySegs = pdfo_split_band(img.data(), 100, 20, 0, 0, 100, 20,
                                         segs, 8);
  const int checkedSegCount = pdfo_split_band_ex(
      img.data(), 100, 20, (int)img.size(), 0, 0, 100, 20, checkedSegs, 8);
  PDFO_CHECK(checkedSegCount == legacySegs);
  for (int i = 0; i < checkedSegCount && i < 8; i++) {
    PDFO_CHECK(checkedSegs[i].x == segs[i].x && checkedSegs[i].y == segs[i].y &&
               checkedSegs[i].w == segs[i].w && checkedSegs[i].h == segs[i].h);
  }
  PDFO_CHECK(pdfo_split_band_ex(img.data(), 100, 20, (int)img.size() - 1,
                                0, 0, 100, 20, checkedSegs, 8) == -2);

  int checkedPW = 0, checkedPH = 0;
  double checkedRatio = 0.0;
  const int legacyDetNeed = pdfo_prep_det(page.data(), 100, 40, nullptr, 0,
                                          &pW, &pH, &ratio);
  const int checkedDetNeed = pdfo_prep_det_ex(
      page.data(), 100, 40, (int)page.size(), nullptr, 0,
      &checkedPW, &checkedPH, &checkedRatio);
  PDFO_CHECK(checkedDetNeed == legacyDetNeed && checkedPW == pW &&
             checkedPH == pH && checkedRatio == ratio);
  PDFO_CHECK(pdfo_prep_det_ex(page.data(), 100, 40, (int)page.size() - 1,
                              nullptr, 0, &checkedPW, &checkedPH,
                              &checkedRatio) == -2);

  int checkedRecW = 0;
  const int checkedFrameNeed = pdfo_prep_rec_ex(
      half.data(), 96, 24, (int)half.size(), 0, 0, 96, 24,
      nullptr, 0, &checkedRecW);
  PDFO_CHECK(checkedFrameNeed == frameNeed && checkedRecW == 320);
  std::vector<float> checkedFrame((size_t)checkedFrameNeed);
  PDFO_CHECK(pdfo_prep_rec_ex(half.data(), 96, 24, (int)half.size(),
                              0, 0, 96, 24, checkedFrame.data(),
                              checkedFrameNeed, &checkedRecW) == frameNeed);
  PDFO_CHECK(std::memcmp(checkedFrame.data(), frame.data(),
                         (size_t)frameNeed * sizeof(float)) == 0);
  /* A query with an extreme ratio must clamp in double and return before
     reading pixels. The dummy byte is therefore sufficient: no image of
     this declared size is allocated or accessed. */
  const int extremeW = INT_MAX / 3;
  const unsigned char dummyPixel[3] = {0, 0, 0};
  PDFO_CHECK(pdfo_prep_rec_ex(dummyPixel, extremeW, 1, INT_MAX,
                              0, 0, extremeW, 1, nullptr, 0,
                              &checkedRecW) == 3 * 16384 * 48);
  PDFO_CHECK(checkedRecW == 16384);

  FakeDet legacyDet;
  legacyDet.bx = 50; legacyDet.by = 20; legacyDet.bw = 81; legacyDet.bh = 21;
  FakeDet checkedDet = legacyDet;
  PdfoWord legacyWords[8];
  PdfoWord checkedWords[8];
  char legacyText[256];
  char checkedPageText[256];
  int legacyWordsNeeded = 0, legacyTextNeeded = 0;
  int checkedWordsNeeded = 0, checkedTextNeeded = 0;
  const int legacyCount = pdfo_recognize_rgb(
      doc.data(), 1200, 800, kYmlHi, fake_det, &legacyDet, fake_rec, nullptr,
      legacyWords, 8, legacyText, (int)sizeof(legacyText),
      &legacyWordsNeeded, &legacyTextNeeded);
  const int checkedCount = pdfo_recognize_rgb_ex(
      doc.data(), 1200, 800, (int)doc.size(), kYmlHi, ymlCap,
      fake_det, &checkedDet, fake_rec, nullptr,
      checkedWords, 8, checkedPageText, (int)sizeof(checkedPageText),
      &checkedWordsNeeded, &checkedTextNeeded);
  PDFO_CHECK(checkedCount == legacyCount && checkedCount == 1);
  PDFO_CHECK(checkedWordsNeeded == legacyWordsNeeded &&
             checkedTextNeeded == legacyTextNeeded);
  if (checkedCount == 1 && legacyCount == 1) {
    PDFO_CHECK(checkedWords[0].x == legacyWords[0].x &&
               checkedWords[0].y == legacyWords[0].y &&
               checkedWords[0].w == legacyWords[0].w &&
               checkedWords[0].h == legacyWords[0].h &&
               checkedWords[0].textOff == legacyWords[0].textOff &&
               checkedWords[0].textLen == legacyWords[0].textLen);
    PDFO_CHECK(std::memcmp(checkedPageText, legacyText,
                           (size_t)legacyTextNeeded) == 0);
    pdfo_check_near(__LINE__, checkedWords[0].score, legacyWords[0].score,
                    "checked recognition score");
  }
  const int callsBeforeRefusal = checkedDet.calls;
  PDFO_CHECK(pdfo_recognize_rgb_ex(
      doc.data(), 1200, 800, (int)doc.size() - 1, kYmlHi, ymlCap,
      fake_det, &checkedDet, fake_rec, nullptr, checkedWords, 8,
      checkedPageText, (int)sizeof(checkedPageText),
      &checkedWordsNeeded, &checkedTextNeeded) == -2);
  PDFO_CHECK(checkedDet.calls == callsBeforeRefusal);
  PDFO_CHECK(pdfo_recognize_rgb_ex(
      doc.data(), 1200, 800, (int)doc.size(), unterminated, 4,
      fake_det, &checkedDet, fake_rec, nullptr, checkedWords, 8,
      checkedPageText, (int)sizeof(checkedPageText),
      &checkedWordsNeeded, &checkedTextNeeded) == -2);
  PDFO_CHECK(checkedDet.calls == callsBeforeRefusal);

  const double a5WidthPt = 148.0 * 72.0 / 25.4;
  const double a5HeightPt = 210.0 * 72.0 / 25.4;
  PDFO_CHECK(pdfo_small_page_single_band(a5WidthPt, a5HeightPt) == 0);
  PDFO_CHECK(pdfo_small_page_single_band(a5WidthPt * 0.89, a5HeightPt) == 1);
  PDFO_CHECK(pdfo_small_page_single_band(a5WidthPt * 0.91, a5HeightPt) == 0);
  PDFO_CHECK(pdfo_small_page_single_band(a5HeightPt, a5WidthPt * 0.89) == 1);
  PDFO_CHECK(pdfo_small_page_single_band(595.28, 841.89) == 0);
  PDFO_CHECK(pdfo_small_page_single_band(0.0, a5HeightPt) == 0);
  PDFO_CHECK(pdfo_small_page_single_band(-1.0, a5HeightPt) == 0);

  {
    const int pageW = 100;
    const int pageH = 80;
    PdfoBox detected = {10, 10, 20, 20, 0.9};
    const int needed = pdfo_plan_coverage_ex(
        pageW, pageH, &detected, 1, 1, NULL, 0);
    PDFO_CHECK(needed > 1);
    if (needed > 0 && needed <= 1024) {
      std::vector<PdfoBox> plan((size_t)needed);
      PDFO_CHECK(pdfo_plan_coverage_ex(pageW, pageH, &detected, 1, 1,
                                       plan.data(), needed) == needed);
      long long area = 0;
      for (int i = 0; i < needed; ++i) {
        area += (long long)plan[(size_t)i].w * plan[(size_t)i].h;
      }
      PDFO_CHECK(area == (long long)pageW * pageH);
    }
    pdfo_set_page_geometry(148.0 * 72.0 / 25.4 * 0.8,
                           210.0 * 72.0 / 25.4 * 0.8);
    PDFO_CHECK(pdfo_plan_coverage_ex(pageW, pageH, &detected, 1, 1,
                                     NULL, 0) == 1);
    pdfo_set_page_geometry(0.0, 0.0);
    PDFO_CHECK(pdfo_plan_coverage_ex(pageW, pageH, NULL, 0, 1,
                                     NULL, 0) == -2);
  }

  /* lot 622: the A4 family window uses normalized physical sides.
     US Letter minus ten percent is the lower bound and US Legal plus
     ten percent is the upper bound, in either page orientation. */
  {
    const double ptPerMm = pdfo_page_format::kPointsPerMm;
    const double a4W = 210.0 * ptPerMm;
    const double a4H = 297.0 * ptPerMm;
    const double letterW = 215.9 * ptPerMm;
    const double letterH = 279.4 * ptPerMm;
    const double legalW = 215.9 * ptPerMm;
    const double legalH = 355.6 * ptPerMm;
    PDFO_CHECK(pdfo_page_format::matchesA4Window(a4W, a4H));
    PDFO_CHECK(pdfo_page_format::matchesA4Window(a4H, a4W));
    PDFO_CHECK(pdfo_page_format::matchesA4Window(
        letterW * 0.90, letterH * 0.90));
    PDFO_CHECK(pdfo_page_format::matchesA4Window(
        legalW * 1.10, legalH * 1.10));
    PDFO_CHECK(!pdfo_page_format::matchesA4Window(
        letterW * 0.89, letterH * 0.90));
    PDFO_CHECK(!pdfo_page_format::matchesA4Window(
        legalW * 1.11, legalH * 1.11));
    PDFO_CHECK(!pdfo_page_format::matchesA4Window(0.0, a4H));
  }

  /* lot 622: the physical planner covers the raster exactly once.
     Pairwise overlap plus the area sum is a compact exact-partition
     check for these small deterministic plans. */
  {
    const double ptPerMm = 72.0 / 25.4;
    const double a4W = 210.0 * ptPerMm;
    const double a4H = 297.0 * ptPerMm;
    const double a5W = 148.0 * ptPerMm;
    const double a5H = 210.0 * ptPerMm;
    const int pageW = 1800;
    const int pageH = 1800;
    PdfoBox detected[2] = {
      {100, 100, 400, 200, 0.9},
      {1300, 100, 400, 200, 0.8}
    };
    pdfo_set_page_geometry(a4W, a4H);
    const int needed = pdfo_plan_coverage_ex(
        pageW, pageH, detected, 2, 2, NULL, 0);
    PDFO_CHECK(needed == 4);
    if (needed > 0 && needed <= 1024) {
      std::vector<PdfoBox> plan((size_t)needed);
      PDFO_CHECK(pdfo_plan_coverage_ex(pageW, pageH, detected, 2, 2,
                                       plan.data(), needed) == needed);
      long long area = 0;
      bool valid = true;
      for (int i = 0; i < needed; ++i) {
        const PdfoBox& b = plan[(size_t)i];
        if (b.x < 0 || b.y < 0 || b.w <= 0 || b.h <= 0 ||
            b.x + b.w > pageW || b.y + b.h > pageH) valid = false;
        area += (long long)b.w * b.h;
      }
      for (int i = 0; i < needed; ++i) {
        for (int j = i + 1; j < needed; ++j) {
          const PdfoBox& a = plan[(size_t)i];
          const PdfoBox& b = plan[(size_t)j];
          if (a.x < b.x + b.w && b.x < a.x + a.w &&
              a.y < b.y + b.h && b.y < a.y + a.h) valid = false;
        }
      }
      PDFO_CHECK(valid);
      PDFO_CHECK(area == (long long)pageW * pageH);
      /* Two persistent columns are read top-to-bottom on the left
         first, then top-to-bottom on the right. */
      PDFO_CHECK(plan[0].x == 0 && plan[1].x == 0);
      PDFO_CHECK(plan[2].x == 900 && plan[3].x == 900);
      PDFO_CHECK(plan[0].y < plan[1].y);
      PDFO_CHECK(plan[2].y < plan[3].y);
      for (int d = 0; d < 2; ++d) {
        bool intact = false;
        for (int i = 0; i < needed; ++i) {
          const PdfoBox& b = plan[(size_t)i];
          if (b.x <= detected[d].x && b.y <= detected[d].y &&
              b.x + b.w >= detected[d].x + detected[d].w &&
              b.y + b.h >= detected[d].y + detected[d].h) intact = true;
        }
        PDFO_CHECK(intact);
      }
    }
    const int smallW = 100;
    const int smallH = 80;
    PdfoBox smallBox = {10, 10, 20, 20, 0.9};
    pdfo_set_page_geometry(a5W * 0.89, a5H);
    const int smallNeeded = pdfo_plan_coverage_ex(
        smallW, smallH, &smallBox, 1, 1, NULL, 0);
    PDFO_CHECK(smallNeeded == 1);
    if (smallNeeded == 1) {
      PdfoBox whole;
      PDFO_CHECK(pdfo_plan_coverage_ex(smallW, smallH, &smallBox, 1, 1,
                                       &whole, 1) == 1);
      PDFO_CHECK(whole.x == 0 && whole.y == 0 &&
                 whole.w == smallW && whole.h == smallH);
    }
    pdfo_set_page_geometry(0.0, 0.0);
  }

  /* lot 623: PP-Layout zones drive the logical coverage plan. The
     planner splits only through free vertical space and merges down to
     the physical format ceiling, while the union stays exact. */
  {
    const double ptPerMm = 72.0 / 25.4;
    const double a4W = 210.0 * ptPerMm;
    const double a4H = 297.0 * ptPerMm;
    const int pageW = 100;
    const int pageH = 1200;
    pdfo_set_page_geometry(a4W, a4H);

    PdfoBox oneZone = {0, 100, pageW, 100, 0.9};
    PDFO_CHECK(pdfo_set_layout_boxes(&oneZone, 1) == 0);
    int needed = pdfo_plan_coverage_ex(pageW, pageH, &oneZone, 1, 1,
                                       NULL, 0);
    PDFO_CHECK(needed == 3);
    if (needed == 3) {
      PdfoBox plan[3];
      PDFO_CHECK(pdfo_plan_coverage_ex(pageW, pageH, &oneZone, 1, 1,
                                       plan, 3) == 3);
      long long area = 0;
      bool intact = false;
      for (int i = 0; i < 3; ++i) {
        area += (long long)plan[i].w * plan[i].h;
        if (plan[i].y <= oneZone.y &&
            plan[i].y + plan[i].h >= oneZone.y + oneZone.h) {
          intact = true;
        }
      }
      PDFO_CHECK(area == (long long)pageW * pageH);
      PDFO_CHECK(intact);
    }

    PdfoBox manyZones[12];
    for (int i = 0; i < 12; ++i) {
      manyZones[i].x = 0;
      manyZones[i].y = 10 + i * 90;
      manyZones[i].w = pageW;
      manyZones[i].h = 20;
      manyZones[i].score = 0.9;
    }
    PDFO_CHECK(pdfo_set_layout_boxes(manyZones, 12) == 0);
    needed = pdfo_plan_coverage_ex(pageW, pageH, manyZones, 12, 12,
                                   NULL, 0);
    PDFO_CHECK(needed == 10);
    if (needed == 10) {
      std::vector<PdfoBox> plan((size_t)needed);
      PDFO_CHECK(pdfo_plan_coverage_ex(pageW, pageH, manyZones, 12, 12,
                                       plan.data(), needed) == needed);
      long long area = 0;
      for (int i = 0; i < needed; ++i) {
        area += (long long)plan[(size_t)i].w * plan[(size_t)i].h;
      }
      PDFO_CHECK(area == (long long)pageW * pageH);
    }

    PdfoBox wholePage = {0, 0, 1200, 800, 0.9};
    PDFO_CHECK(pdfo_set_layout_boxes(&wholePage, 1) == 0);
    FakeDet layoutDet;
    PdfoWord layoutWords[8];
    char layoutText[256];
    int layoutWordsNeeded = 0;
    int layoutTextNeeded = 0;
    PDFO_CHECK(pdfo_recognize_rgb(
                   doc.data(), 1200, 800, kYmlHi, fake_det, &layoutDet,
                   fake_rec, nullptr, layoutWords, 8, layoutText,
                   (int)sizeof(layoutText), &layoutWordsNeeded,
                   &layoutTextNeeded) >= 0);
    PDFO_CHECK(layoutDet.calls == 0);
    PDFO_CHECK(pdfo_set_layout_boxes(NULL, 0) == 0);
    PDFO_CHECK(pdfo_set_layout_boxes(NULL, 1) == -2);
    pdfo_set_page_geometry(0.0, 0.0);
  }

  /* lot 624: layout merge priority keeps a paragraph title with its text.
     The page-number-only band has priority zero and must not win the merge. */
  {
    const double ptPerMm = 72.0 / 25.4;
    const int pageW = 100;
    const int pageH = 1200;
    pdfo_set_page_geometry(210.0 * ptPerMm, 297.0 * ptPerMm);
    PdfoBox zones[3] = {
        {0, 100, pageW, 20, 5.0},
        {0, 200, pageW, 20, 4.0},
        {0, 1100, pageW, 10, 0.0},
    };
    PDFO_CHECK(pdfo_set_layout_boxes(zones, 3) == 0);
    PdfoBox plan[3];
    PDFO_CHECK(pdfo_plan_coverage_ex(pageW, pageH, zones, 3, 3, plan, 3) == 3);
    /* lot 626: the band boundaries carry the two pixel ink margin, so
       they sit at 222 and 1112 instead of 220 and 1110: each band owns
       the whole padded ink interval of the zones it carries. */
    PDFO_CHECK(plan[0].y == 0 && plan[0].h == 222);
    PDFO_CHECK(plan[1].y == 222 && plan[1].h == 890);
    PDFO_CHECK(plan[2].y == 1112 && plan[2].h == 88);
    long long area = 0;
    for (int i = 0; i < 3; ++i) area += (long long)plan[i].w * plan[i].h;
    PDFO_CHECK(area == (long long)pageW * pageH);
    PDFO_CHECK(pdfo_set_layout_boxes(NULL, 0) == 0);
    pdfo_set_page_geometry(0.0, 0.0);
  }

  /* lot 623: the three-band minimum belongs to the A4 window only.
     An A3 page with one logical zone keeps one band. */
  {
    const double ptPerMm = 72.0 / 25.4;
    const int pageW = 100;
    const int pageH = 1200;
    PdfoBox zone = {0, 100, pageW, 100, 0.9};
    pdfo_set_page_geometry(297.0 * ptPerMm, 420.0 * ptPerMm);
    PDFO_CHECK(pdfo_set_layout_boxes(&zone, 1) == 0);
    PDFO_CHECK(pdfo_plan_coverage_ex(pageW, pageH, &zone, 1, 1,
                                     NULL, 0) == 1);
    PDFO_CHECK(pdfo_set_layout_boxes(NULL, 0) == 0);
    pdfo_set_page_geometry(0.0, 0.0);
  }

  /* lot 626: a band keeps a white margin around the detected ink. The
     planner pads the vertical ink interval of every box by two pixels
     (kInkMarginPx), so the crop that owns a line contains the whole
     padded interval instead of stopping on the ink row. The original
     boxes stay intact and the page partition remains exact. */
  {
    const double ptPerMm = 72.0 / 25.4;
    const int pageW = 100;
    const int pageH = 1200;
    pdfo_set_page_geometry(210.0 * ptPerMm, 297.0 * ptPerMm);
    PdfoBox zones[2] = {
        {0, 100, pageW, 20, 0.9},
        {0, 300, pageW, 20, 0.9},
    };
    PDFO_CHECK(pdfo_set_layout_boxes(zones, 2) == 0);
    PdfoBox plan[3];
    PDFO_CHECK(pdfo_plan_coverage_ex(pageW, pageH, zones, 2, 2, plan, 3) == 3);
    PDFO_CHECK(plan[0].y == 0 && plan[0].h == 122);
    PDFO_CHECK(plan[1].y == 122 && plan[1].h == 200);
    PDFO_CHECK(plan[2].y == 322 && plan[2].h == 878);
    long long area = 0;
    for (int i = 0; i < 3; ++i) area += (long long)plan[i].w * plan[i].h;
    PDFO_CHECK(area == (long long)pageW * pageH);
    bool paddedKept = true;
    for (int z = 0; z < 2; ++z) {
      const int padTop = zones[z].y > 2 ? zones[z].y - 2 : 0;
      const int inkBottom = zones[z].y + zones[z].h;
      const int padBottom = inkBottom + 2 < pageH ? inkBottom + 2 : pageH;
      bool kept = false;
      for (int i = 0; i < 3; ++i) {
        if (plan[i].y <= padTop && plan[i].y + plan[i].h >= padBottom) {
          kept = true;
        }
      }
      if (!kept) paddedKept = false;
    }
    PDFO_CHECK(paddedKept);
    PDFO_CHECK(pdfo_set_layout_boxes(NULL, 0) == 0);
    pdfo_set_page_geometry(0.0, 0.0);
  }

  /* lot 626: the memory guard never cuts a detected line in two. A page
     taller than the model side limit used to be split at the raster
     midpoint, right through the box of the middle of the page. The
     subdivision now cuts in the largest blank gap instead, and the box
     stays entirely inside one recognition crop. */
  {
    const double ptPerMm = 72.0 / 25.4;
    const int pageW = 100;
    const int pageH = 5000;
    pdfo_set_page_geometry(210.0 * ptPerMm, 297.0 * ptPerMm);
    PdfoBox middle = {0, 2400, pageW, 200, 0.9};
    PdfoBox plan[2];
    PDFO_CHECK(pdfo_plan_coverage_ex(pageW, pageH, &middle, 1, 1, plan, 2) == 2);
    PDFO_CHECK(plan[0].y == 0 && plan[0].h == 1200);
    PDFO_CHECK(plan[1].y == 1200 && plan[1].h == 3800);
    long long area = 0;
    bool intact = false;
    for (int i = 0; i < 2; ++i) {
      area += (long long)plan[i].w * plan[i].h;
      if (plan[i].y <= middle.y &&
          plan[i].y + plan[i].h >= middle.y + middle.h) {
        intact = true;
      }
    }
    PDFO_CHECK(area == (long long)pageW * pageH);
    PDFO_CHECK(intact);
    pdfo_set_page_geometry(0.0, 0.0);
  }

  /* lot 626: the subdivision cut lands in the middle of the LARGEST
     blank gap, with at least the two pixel ink margin on each side,
     where the raster midpoint would land somewhere else entirely. */
  {
    const double ptPerMm = 72.0 / 25.4;
    const int pageW = 100;
    const int pageH = 5000;
    pdfo_set_page_geometry(210.0 * ptPerMm, 297.0 * ptPerMm);
    PdfoBox boxes[2] = {
        {0, 100, pageW, 200, 0.9},
        {0, 4000, pageW, 200, 0.9},
    };
    PdfoBox plan[2];
    PDFO_CHECK(pdfo_plan_coverage_ex(pageW, pageH, boxes, 2, 2, plan, 2) == 2);
    PDFO_CHECK(plan[0].y == 0 && plan[0].h == 2150);
    PDFO_CHECK(plan[1].y == 2150 && plan[1].h == 2850);
    /* the cut keeps the ink margin of both neighbouring lines */
    PDFO_CHECK(plan[0].h - 300 >= 2 && 4000 - plan[0].h >= 2);
    long long area = 0;
    bool intact = true;
    for (int i = 0; i < 2; ++i) area += (long long)plan[i].w * plan[i].h;
    PDFO_CHECK(area == (long long)pageW * pageH);
    for (int z = 0; z < 2; ++z) {
      bool kept = false;
      for (int i = 0; i < 2; ++i) {
        if (plan[i].y <= boxes[z].y &&
            plan[i].y + plan[i].h >= boxes[z].y + boxes[z].h) {
          kept = true;
        }
      }
      if (!kept) intact = false;
    }
    PDFO_CHECK(intact);
    pdfo_set_page_geometry(0.0, 0.0);
  }

  /* lot 626: when no blank gap exists at all, as with a single box
     taller than the model side limit, the planner keeps its historical
     midpoint fallback so the page plan still completes instead of
     dropping the page. */
  {
    const double ptPerMm = 72.0 / 25.4;
    const int pageW = 100;
    const int pageH = 5000;
    pdfo_set_page_geometry(210.0 * ptPerMm, 297.0 * ptPerMm);
    PdfoBox whole = {0, 0, pageW, pageH, 0.9};
    PdfoBox plan[2];
    PDFO_CHECK(pdfo_plan_coverage_ex(pageW, pageH, &whole, 1, 1, plan, 2) == 2);
    long long area = 0;
    for (int i = 0; i < 2; ++i) area += (long long)plan[i].w * plan[i].h;
    PDFO_CHECK(area == (long long)pageW * pageH);
    pdfo_set_page_geometry(0.0, 0.0);
  }

  if (g_fails == 0) {
    std::puts("pdfocr smoke OK");
    return 0;
  }
  std::printf("pdfocr smoke NOT OK: %d failures\n", g_fails);
  return 1;
}
