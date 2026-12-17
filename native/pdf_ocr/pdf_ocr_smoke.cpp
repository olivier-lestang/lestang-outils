/* Lot 402: the native smoke of the OCR core, the audit Olivier
   asked for: every piece of the pipeline answers a deterministic
   check, the inference rides fakes, the CI compiles and runs
   this file in seconds where the ONNX smoke of the Dart suite
   cost minutes. A failed check prints NOT OK and the job fails.
   SPDX-License-Identifier: MIT. */
#include "pdf_ocr_native.h"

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
  int bx, by, bw, bh;
  int badDims;
};

static int fake_det(void* ctx, const float* chw, int w, int h, float* out,
                    int outCap, int* outW, int* outH) {
  (void)chw;
  FakeDet* c = (FakeDet*)ctx;
  if (outCap < w * h) return 100;
  if (c->badDims) {
    if (outW) *outW = w - 1;
    if (outH) *outH = h;
    return 0;
  }
  if (outW) *outW = w;
  if (outH) *outH = h;
  for (int i = 0; i < w * h; i++) out[i] = 0.0f;
  for (int y = c->by; y < c->by + c->bh && y < h; y++) {
    for (int x = c->bx; x < c->bx + c->bw && x < w; x++) {
      out[y * w + x] = 0.9f;
    }
  }
  return 0;
}

/* the fake head answers 4 steps of 8 classes: H ( twice, the
   collapse ), i, then the blank. lot 442: it refuses a frame wider
   than the maxW of its context, the way a model exported on a fixed
   320 does. */
struct FakeRec {
  int maxW;
};

static int fake_rec(void* ctx, const float* chw, int w, int h, float* out,
                    int outCap, int* steps, int* classes) {
  FakeRec* c = (FakeRec*)ctx;
  (void)chw;
  (void)h;
  if (c && c->maxW > 0 && w > c->maxW) return 4;
  if (outCap < 4 * 8) return 100;
  if (steps) *steps = 4;
  if (classes) *classes = 8;
  static const float rows[4][8] = {
      {0.03f, 0.9f, 0.03f, 0.04f, 0.0f, 0.0f, 0.0f, 0.0f},
      {0.03f, 0.9f, 0.03f, 0.04f, 0.0f, 0.0f, 0.0f, 0.0f},
      {0.05f, 0.05f, 0.8f, 0.1f, 0.0f, 0.0f, 0.0f, 0.0f},
      {0.95f, 0.01f, 0.01f, 0.03f, 0.0f, 0.0f, 0.0f, 0.0f},
  };
  for (int s = 0; s < 4; s++) {
    for (int c = 0; c < 8; c++) out[s * 8 + c] = rows[s][c];
  }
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
  PDFO_CHECK(pdfo_rec_max_width() == 2048);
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
     high */
  std::vector<unsigned char> longLine((size_t)4000 * 24 * 3, 255);
  PDFO_CHECK(pdfo_prep_rec(longLine.data(), 4000, 24, 0, 0, 4000, 24,
                           nullptr, 0, &recW) == 3 * 2048 * 48);
  PDFO_CHECK(recW == 2048);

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

  /* lot 442: a head that refuses the natural width of the line (
     the pinned 320 of the lot 402 ) answers the same page, the
     splitter cutting the line again at the width of its frame, and
     the width of the process comes back when the page ends ( lot
     446 ) */
  PDFO_CHECK(pdfo_rec_max_width() == 2048);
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
  PDFO_CHECK(pdfo_rec_max_width() == 2048);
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
  PDFO_CHECK(pdfo_rec_max_width() == 2048);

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

  if (g_fails == 0) {
    std::puts("pdfocr smoke OK");
    return 0;
  }
  std::printf("pdfocr smoke NOT OK: %d failures\n", g_fails);
  return 1;
}
