// Fragment of native/pdf_crypt/pdf_crypt_native.cpp: Montgomery arithmetic and RSA digest-info constants.
//
// Textually included inside the RSA anonymous namespace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.

/* the big integers of the walk, least significant 32-bit limb first */
typedef std::vector<uint32_t> RsaLimbs;

void RsaFromBe(const uint8_t *bytes, size_t n, RsaLimbs *out) {
  out->assign((n + 3) / 4, 0);
  for (size_t i = 0; i < n; ++i) {
    (*out)[i / 4] |= static_cast<uint32_t>(bytes[n - 1 - i])
                     << ((i % 4) * 8);
  }
}

void RsaToBe(const RsaLimbs &a, uint8_t *out, size_t n) {
  for (size_t i = 0; i < n; ++i) {
    out[n - 1 - i] = static_cast<uint8_t>(a[i / 4] >> ((i % 4) * 8));
  }
}

/* n' = -n^-1 mod 2^32, the modulus odd so the inverse exists */
uint32_t RsaMontPrime(uint32_t n0) {
  uint32_t x = 1; /* five Newton steps cover the whole word */
  for (int i = 0; i < 5; ++i) {
    x *= 2 - n0 * x;
  }
  return 0 - x;
}

/* a < n, both walking the same limb count */
bool RsaLess(const RsaLimbs &a, const RsaLimbs &n) {
  for (size_t j = n.size(); j-- > 0;) {
    if (a[j] != n[j]) {
      return a[j] < n[j];
    }
  }
  return false;
}

/* r = a * b * R^-1 mod n, with a and b inside [0, n): the CIOS walk,
   one limb of a at a time, the low word of the reduction folded into
   the carry so nothing wider than 96 bits ever lives */
void RsaMontMul(const RsaLimbs &a, const RsaLimbs &b, const RsaLimbs &n,
                uint32_t nprime, RsaLimbs *r) {
  const size_t s = n.size();
  RsaLimbs t(s + 2, 0);
  for (size_t i = 0; i < s; ++i) {
    uint64_t carry = 0;
    for (size_t j = 0; j < s; ++j) {
      const uint64_t cur = t[j] + (uint64_t)a[i] * b[j] + carry;
      t[j] = static_cast<uint32_t>(cur);
      carry = cur >> 32;
    }
    uint64_t cur = t[s] + carry;
    t[s] = static_cast<uint32_t>(cur);
    carry = cur >> 32;
    t[s + 1] += static_cast<uint32_t>(carry);
    const uint32_t m = t[0] * nprime;
    uint64_t fold = t[0] + (uint64_t)m * n[0];
    carry = fold >> 32;
    for (size_t j = 1; j < s; ++j) {
      const uint64_t walk = t[j] + (uint64_t)m * n[j] + carry;
      t[j - 1] = static_cast<uint32_t>(walk);
      carry = walk >> 32;
    }
    cur = t[s] + carry;
    t[s - 1] = static_cast<uint32_t>(cur);
    carry = cur >> 32;
    t[s] = t[s + 1] + static_cast<uint32_t>(carry);
    t[s + 1] = 0;
  }
  /* the last carry leaves at most one limb past n: compare from the
     top, subtract once when t walks past the modulus */
  bool over = t[s] != 0;
  for (size_t j = s; j-- > 0;) {
    if (t[j] != n[j]) {
      over = over || t[j] > n[j];
      break;
    }
  }
  if (over) {
    uint64_t borrow = 0;
    for (size_t j = 0; j < s; ++j) {
      const uint64_t cur = (uint64_t)t[j] - n[j] - borrow;
      t[j] = static_cast<uint32_t>(cur);
      borrow = (cur >> 32) & 1;
    }
  }
  r->assign(t.begin(), t.begin() + s);
}

/* x = 2x mod n, one step of the plain walk that lifts a value into
   the Montgomery form */
RsaLimbs RsaDoubleMod(const RsaLimbs &x, const RsaLimbs &n) {
  const size_t s = n.size();
  RsaLimbs r(s, 0);
  uint32_t carry = 0;
  for (size_t j = 0; j < s; ++j) {
    const uint64_t cur = (uint64_t)x[j] * 2 + carry;
    r[j] = static_cast<uint32_t>(cur);
    carry = static_cast<uint32_t>(cur >> 32);
  }
  if (carry != 0 || !RsaLess(r, n)) {
    uint64_t borrow = 0;
    for (size_t j = 0; j < s; ++j) {
      const uint64_t cur = (uint64_t)r[j] - n[j] - borrow;
      r[j] = static_cast<uint32_t>(cur);
      borrow = (cur >> 32) & 1;
    }
  }
  return r;
}

/* sig^e mod n on the Montgomery walk: the hat form of the signature
   lifts by 32 * s doublings, the exponent squares below its leading
   bit, and the last fold brings the plain value home */
RsaLimbs RsaModPow(const RsaLimbs &n, const RsaLimbs &e,
                   const RsaLimbs &sig) {
  const size_t s = n.size();
  const uint32_t nprime = RsaMontPrime(n[0]);
  RsaLimbs shat = sig;
  for (size_t k = 0; k < 32 * s; ++k) {
    shat = RsaDoubleMod(shat, n);
  }
  RsaLimbs x = shat;
  int msb = -1;
  for (size_t i = e.size(); i-- > 0;) {
    for (int b = 31; b >= 0; --b) {
      if ((e[i] >> b) & 1) {
        msb = static_cast<int>(i * 32 + b);
        break;
      }
    }
    if (msb >= 0) {
      break;
    }
  }
  for (int bit = msb - 1; bit >= 0; --bit) {
    RsaLimbs sq;
    RsaMontMul(x, x, n, nprime, &sq);
    x = sq;
    if ((e[bit / 32] >> (bit % 32)) & 1) {
      RsaLimbs mul;
      RsaMontMul(x, shat, n, nprime, &mul);
      x = mul;
    }
  }
  RsaLimbs one(s, 0);
  one[0] = 1;
  RsaLimbs out;
  RsaMontMul(x, one, n, nprime, &out);
  return out;
}

/* the DigestInfo prefixes of EMSA-PKCS1-v1_5, 19 bytes each */
const uint8_t kDigestInfo[3][19] = {
    {0x30, 0x31, 0x30, 0x0d, 0x06, 0x09, 0x60, 0x86, 0x48, 0x01,
     0x65, 0x03, 0x04, 0x02, 0x01, 0x05, 0x00, 0x04, 0x20},
    {0x30, 0x41, 0x30, 0x0d, 0x06, 0x09, 0x60, 0x86, 0x48, 0x01,
     0x65, 0x03, 0x04, 0x02, 0x02, 0x05, 0x00, 0x04, 0x30},
    {0x30, 0x51, 0x30, 0x0d, 0x06, 0x09, 0x60, 0x86, 0x48, 0x01,
     0x65, 0x03, 0x04, 0x02, 0x03, 0x05, 0x00, 0x04, 0x40},
};

