/* Lot 432: the inflate of the crypt core, confronted to zlib itself.

   The reader decodes every /FlateDecode stream of a document it did not
   write, and a crafted stream is where the walk of zlib turns into an
   overrun, a hang, or a clear whose length has nothing to do with the
   stream. The smoke of the lots before read a handful of streams written
   by hand, all of them VALID: nothing said what the core does with the
   rest of the space.

   This fuzz deflates the same payloads with every level and every
   strategy of zlib, in both formats ( the raw deflate of a producer that
   skips the zlib header, and the zlib header itself ), and checks that
   the core answers the exact bytes. It then cuts a valid stream at every
   step: a cut stream is either REFUSED or answers a PREFIX of the clear,
   never a clear of the wrong length, and never past the cap the caller
   gave. The whole run sits under ASAN and UBSAN in the native job.

   The hook pdfc_test_inflate only exists in a build that defines
   PDFC_TEST_HOOKS, and the export table of a release build carries none
   of it. */

#include <cstddef>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <vector>

#include <zlib.h>

extern "C" int pdfc_test_inflate(const uint8_t *in, size_t n,
                                 uint8_t **outBuf, size_t *outLen,
                                 size_t cap);
extern "C" void pdfc_free_secure(void *p, size_t n);

namespace {

int gFailures = 0;

void check(bool ok, const char *what, long a = -1, long b = -1) {
  if (ok) return;
  gFailures++;
  std::printf("  NOT OK: %s ( %ld, %ld )\n", what, a, b);
}

/* a deterministic generator: no clock, no /dev/urandom, the same bytes
   on every machine and every run */
uint32_t gState = 0x9e3779b9u;

uint32_t nextRandom() {
  gState = gState * 1664525u + 1013904223u;
  return gState >> 8;
}

/* what a content stream really holds, and the two ends of the space:
   nothing compresses ( noise ) or everything does ( zeros ) */
std::vector<uint8_t> payloadOf(size_t n, int kind) {
  static const char kText[] = "BT /F1 12 Tf 72 720 Td (Hello) Tj ET ";
  const size_t textLen = sizeof kText - 1;
  std::vector<uint8_t> v;
  v.reserve(n);
  for (size_t i = 0; i < n; i++) {
    uint8_t b = 0;
    switch (kind) {
      case 0:
        b = static_cast<uint8_t>(kText[i % textLen]);
        break;
      case 1:
        b = static_cast<uint8_t>(nextRandom());
        break;
      case 2:
        b = 0;
        break;
      case 3:
        b = static_cast<uint8_t>(i % 7);
        break;
      default:
        b = (i % 64 < 32) ? 0 : static_cast<uint8_t>(nextRandom());
        break;
    }
    v.push_back(b);
  }
  return v;
}

/* zlib deflates [data] the way a producer could have: the level and the
   strategy of the caller, the raw deflate ( -15 ) or the zlib header
   ( 15 ). *ok says whether zlib itself accepted the combination. */
std::vector<uint8_t> deflateOf(const std::vector<uint8_t> &data, int level,
                               int strategy, int windowBits, bool *ok) {
  std::vector<uint8_t> out(data.size() + 1024);
  z_stream z;
  std::memset(&z, 0, sizeof z);
  *ok = false;
  if (deflateInit2(&z, level, Z_DEFLATED, windowBits, 8, strategy) != Z_OK) {
    return out;
  }
  uint8_t hold = 0;
  z.next_in = data.empty() ? &hold : const_cast<Bytef *>(data.data());
  z.avail_in = static_cast<uInt>(data.size());
  z.next_out = out.data();
  z.avail_out = static_cast<uInt>(out.size());
  const int rc = deflate(&z, Z_FINISH);
  const size_t produced = out.size() - z.avail_out;
  deflateEnd(&z);
  if (rc != Z_STREAM_END) return out;
  out.resize(produced);
  *ok = true;
  return out;
}

/* one prefix of a valid stream: refused, or a prefix of the clear */
void cutAt(const std::vector<uint8_t> &packed,
           const std::vector<uint8_t> &plain, size_t cut) {
  uint8_t *buf = nullptr;
  size_t len = 0;
  const int rc = pdfc_test_inflate(packed.data(), cut, &buf, &len,
                                   plain.size() + 4096);
  if (rc != 0) {
    check(rc == 1, "a cut stream is refused, not crashed", (long)cut, rc);
    return;
  }
  check(len <= plain.size(),
        "a cut stream never answers more than the clear", (long)cut,
        (long)len);
  if (len != 0) {
    check(std::memcmp(buf, plain.data(), len) == 0,
          "a cut stream answers a prefix of the clear", (long)cut,
          (long)len);
  }
  pdfc_free_secure(buf, len);
}

/* one payload through one configuration of zlib */
void oneVector(const std::vector<uint8_t> &plain, int level, int strategy,
               int windowBits, bool truncate) {
  bool ok = false;
  const std::vector<uint8_t> packed =
      deflateOf(plain, level, strategy, windowBits, &ok);
  if (!ok) {
    check(false, "zlib refused the configuration", level, windowBits);
    return;
  }
  uint8_t *buf = nullptr;
  size_t len = 0;
  int rc = pdfc_test_inflate(packed.data(), packed.size(), &buf, &len,
                             plain.size() + 4096);
  check(rc == 0 && len == plain.size() &&
            (len == 0 || std::memcmp(buf, plain.data(), len) == 0),
        "a valid stream decodes to the payload", (long)plain.size(),
        (long)len);
  if (rc == 0) pdfc_free_secure(buf, len);
  /* the cap is the second promise of the pass: a stream that inflates
     past it is REFUSED, never truncated */
  if (plain.size() > 8) {
    uint8_t *small = nullptr;
    size_t smallLen = 0;
    rc = pdfc_test_inflate(packed.data(), packed.size(), &small, &smallLen,
                           plain.size() / 2);
    check(rc == 1, "a stream past the cap is refused", (long)plain.size(),
          rc);
    if (rc == 0) pdfc_free_secure(small, smallLen);
  }
  if (!truncate) return;
  const size_t step = packed.size() > 96 ? packed.size() / 48 : 1;
  for (size_t cut = 0; cut <= packed.size(); cut += step) {
    cutAt(packed, plain, cut);
  }
  /* the last bytes hold the checksum and the final block: a cut there is
     the one a broken download produces, and the walk must not answer a
     clear it never finished */
  const size_t tail = packed.size() > 6 ? packed.size() - 6 : 0;
  for (size_t cut = tail; cut <= packed.size(); cut++) {
    cutAt(packed, plain, cut);
  }
}

}  // namespace

int main() {
  static const int levels[] = {Z_NO_COMPRESSION, Z_BEST_SPEED,
                               Z_DEFAULT_COMPRESSION, Z_BEST_COMPRESSION};
  static const int strategies[] = {Z_DEFAULT_STRATEGY, Z_FILTERED,
                                   Z_HUFFMAN_ONLY, Z_RLE};
  static const int windows[] = {-15, 15};
  static const size_t sizes[] = {1, 2, 3, 64, 255, 4096, 20000};
  const size_t levelCount = sizeof levels / sizeof levels[0];
  const size_t strategyCount = sizeof strategies / sizeof strategies[0];
  const size_t windowCount = sizeof windows / sizeof windows[0];
  const size_t sizeCount = sizeof sizes / sizeof sizes[0];
  std::printf("pdfc_inflate_fuzz: the inflate of the core against zlib\n");
  unsigned long vectors = 0;
  for (size_t si = 0; si < sizeCount; si++) {
    for (int kind = 0; kind <= 4; kind++) {
      const std::vector<uint8_t> plain = payloadOf(sizes[si], kind);
      for (size_t li = 0; li < levelCount; li++) {
        for (size_t ti = 0; ti < strategyCount; ti++) {
          for (size_t wi = 0; wi < windowCount; wi++) {
            /* the cuts walk the whole stream: one configuration per
               payload keeps the run short and the coverage honest */
            const bool truncate = li == 2 && ti == 0 && windows[wi] == -15;
            oneVector(plain, levels[li], strategies[ti], windows[wi],
                      truncate);
            vectors++;
          }
        }
      }
    }
  }
  if (gFailures != 0) {
    std::printf("pdfc_inflate_fuzz: %d failure(s) on %lu vector(s)\n",
                gFailures, vectors);
    return 1;
  }
  std::printf("pdfc_inflate_fuzz: %lu vector(s), the core and zlib agree\n",
              vectors);
  return 0;
}

