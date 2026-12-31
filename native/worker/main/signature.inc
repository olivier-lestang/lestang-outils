// Fragment of native/worker/main.cpp: hex decoding and the native signature verification core.
//
// Textually included inside the anonymous namespace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.
/* the bytes of a lowercase hex string, the vectors of the self-test */
[[maybe_unused]] std::vector<uint8_t> BytesOfHex(const char *hex) {
  std::vector<uint8_t> out;
  const size_t n = std::strlen(hex);
  out.reserve(n / 2);
  for (size_t i = 0; i + 1 < n; i += 2) {
    uint8_t value = 0;
    for (size_t j = 0; j < 2; ++j) {
      const char c = hex[i + j];
      const uint8_t nibble = c <= '9' ? (uint8_t)(c - '0')
                                      : (uint8_t)((c | 32) - 'a' + 10);
      value = (uint8_t)(value << 4) | nibble;
    }
    out.push_back(value);
  }
  return out;
}

/* Lot 604: the native signature core, the walk of the /Sig dictionary
   the Dart verifier ran until this lot. Everything here is portable:
   the DER reader bounds-checks every length before it walks, the X.509
   and CMS walks refuse what they cannot read instead of throwing, and
   the public operation of the key rides pdfc_rsa_verify. The route
   ( the signatures kind, the trusted params, the channel probe )
   stays a matter of the lot 605; the core self-tests on every platform
   with the fixed parity vectors of tools/ci/sig_vector_gen.py, the
   same bytes the Dart twin pins. Fail closed: a length that lies, a
   node that rides past its end, a time the walk cannot read, all
   answer a refusal, never a crash. */
struct DerNode {
  uint8_t tag;
  const uint8_t *content;
  size_t content_len;
  const uint8_t *full;
  size_t full_len;
};

/* the bounds-checked DER reader: the tag rides one byte, the length
   walks at most eight of its own, and a length past the end of the
   buffer answers false before anything reads it */
bool DerReadAt(const uint8_t *b, size_t size, size_t at, DerNode *out) {
  if (at >= size) return false;
  const uint8_t tag = b[at];
  size_t o = at + 1;
  if (o >= size) return false;
  uint8_t l = b[o];
  o += 1;
  size_t len = l;
  if (l & 0x80) {
    const size_t count = l & 0x7f;
    if (count == 0 || count > 8) return false;
    if (count > size - o) return false;
    len = 0;
    for (size_t i = 0; i < count; ++i) {
      len = (len << 8) | b[o + i];
    }
    o += count;
    if (len > size - o) return false;
  }
  out->tag = tag;
  out->content = b + o;
  out->content_len = len;
  out->full = b + at;
  out->full_len = (o + len) - at;
  return true;
}

/* the children of a node, in order; a malformed child answers false */
bool DerKids(const DerNode &n, std::vector<DerNode> *out) {
  out->clear();
  size_t i = 0;
  while (i < n.content_len) {
    DerNode c;
    if (!DerReadAt(n.content, n.content_len, i, &c)) return false;
    out->push_back(c);
    i += c.full_len;
  }
  return true;
}

/* the top-level nodes of a buffer */
bool DerAll(const uint8_t *b, size_t size, std::vector<DerNode> *out) {
  out->clear();
  size_t i = 0;
  while (i < size) {
    DerNode n;
    if (!DerReadAt(b, size, i, &n)) return false;
    out->push_back(n);
    i += n.full_len;
  }
  return true;
}

/* the dotted text of an OID node */
std::string DerOidText(const DerNode &n) {
  if (n.content_len == 0) return std::string();
  std::vector<int> parts;
  parts.push_back(n.content[0] / 40);
  parts.push_back(n.content[0] % 40);
  uint64_t v = 0;
  for (size_t i = 1; i < n.content_len; ++i) {
    v = (v << 7) | (n.content[i] & 0x7f);
    if ((n.content[i] & 0x80) == 0) {
      parts.push_back(static_cast<int>(v));
      v = 0;
    }
  }
  std::string out;
  for (size_t i = 0; i < parts.size(); ++i) {
    if (i != 0) out += ".";
    char buf[24];
    std::snprintf(buf, sizeof buf, "%d", parts[i]);
    out += buf;
  }
  return out;
}

/* the bytes of a positive INTEGER, its zero padding stripped; a
   negative integer answers false, the walk refuses to compare what it
   cannot name */
bool DerIntBytes(const DerNode &n, std::vector<uint8_t> *out) {
  out->clear();
  if (n.content_len == 0) {
    out->push_back(0);
    return true;
  }
  if ((n.content[0] & 0x80) != 0) return false;
  size_t i = 0;
  while (i + 1 < n.content_len && n.content[i] == 0) ++i;
  out->assign(n.content + i, n.content + n.content_len);
  return true;
}

/* a tag change without a re-walk: the signed attributes verify under
   the SET tag the CMS walk re-tagged them with */
bool DerRetag(uint8_t tag, const uint8_t *content, size_t len,
              std::vector<uint8_t> *out) {
  out->clear();
  out->push_back(tag);
  if (len < 128) {
    out->push_back(static_cast<uint8_t>(len));
  } else {
    size_t v = len;
    uint8_t bytes[8];
    size_t count = 0;
    while (v > 0) {
      bytes[count++] = static_cast<uint8_t>(v & 0xff);
      v >>= 8;
    }
    out->push_back(static_cast<uint8_t>(0x80 | count));
    while (count > 0) out->push_back(bytes[--count]);
  }
  out->insert(out->end(), content, content + len);
  return true;
}

/* UTF-8 with every invalid sequence replaced by U+FFFD, the honesty
   of the Dart decoder kept */
std::string Utf8OrFffd(const uint8_t *b, size_t n) {
  static const char kFffd[] = "\xef\xbf\xbd";
  std::string out;
  size_t i = 0;
  while (i < n) {
    const uint8_t c = b[i];
    if (c < 0x80) {
      out.push_back(static_cast<char>(c));
      i += 1;
      continue;
    }
    size_t want = 0;
    uint32_t cp = 0;
    if ((c & 0xe0) == 0xc0) { want = 2; cp = c & 0x1f; }
    else if ((c & 0xf0) == 0xe0) { want = 3; cp = c & 0x0f; }
    else if ((c & 0xf8) == 0xf0) { want = 4; cp = c & 0x07; }
    if (want == 0 || i + want > n) {
      out += kFffd;
      i += 1;
      continue;
    }
    bool ok = true;
    for (size_t j = 1; j < want; ++j) {
      if ((b[i + j] & 0xc0) != 0x80) { ok = false; break; }
      cp = (cp << 6) | (b[i + j] & 0x3f);
    }
    if (!ok || (want == 2 && cp < 0x80) || (want == 3 && cp < 0x800) ||
        (want == 4 && cp < 0x10000) || cp > 0x10ffff ||
        (cp >= 0xd800 && cp <= 0xdfff)) {
      out += kFffd;
      i += 1;
      continue;
    }
    for (size_t j = 0; j < want; ++j) {
      out.push_back(static_cast<char>(b[i + j]));
    }
    i += want;
  }
  return out;
}

/* the text of an X.509 name: the labels of the walk, every other OID
   walks as its dotted text, the value UTF-8 when it says so and
   latin-1 otherwise */
std::string X509NameText(const DerNode &n) {
  static const struct { const char *oid; const char *label; } kLabels[] = {
      {"2.5.4.3", "CN"},   {"2.5.4.6", "C"},    {"2.5.4.7", "L"},
      {"2.5.4.8", "ST"},   {"2.5.4.10", "O"},   {"2.5.4.11", "OU"},
      {"1.2.840.113549.1.9.1", "email"},
  };
  std::vector<DerNode> sets;
  if (!DerKids(n, &sets)) return std::string();
  std::string out;
  for (size_t si = 0; si < sets.size(); ++si) {
    std::vector<DerNode> atvs;
    if (!DerKids(sets[si], &atvs)) continue;
    for (size_t ai = 0; ai < atvs.size(); ++ai) {
      std::vector<DerNode> cs;
      if (!DerKids(atvs[ai], &cs) || cs.size() < 2) continue;
      const std::string oid = DerOidText(cs[0]);
      const char *label = NULL;
      for (size_t k = 0; k < sizeof kLabels / sizeof kLabels[0]; ++k) {
        if (oid == kLabels[k].oid) { label = kLabels[k].label; break; }
      }
      if (!out.empty()) out += ", ";
      out += label != NULL ? label : oid;
      out += "=";
      if (cs[1].tag == 0x0c) {
        out += Utf8OrFffd(cs[1].content, cs[1].content_len);
      } else {
        for (size_t i = 0; i < cs[1].content_len; ++i) {
          const uint8_t c = cs[1].content[i];
          if (c < 0x80) {
            out.push_back(static_cast<char>(c));
          } else {
            out.push_back(static_cast<char>(0xc0 | (c >> 6)));
            out.push_back(static_cast<char>(0x80 | (c & 0x3f)));
          }
        }
      }
    }
  }
  return out;
}

/* the days of a civil date, the unsigned walk of the calendar */
int64_t DaysOfCivil(int y, int m, int d) {
  if (m <= 2) y -= 1;
  const int64_t era = (y >= 0 ? y : y - 399) / 400;
  const int64_t yoe = y - era * 400;
  const int64_t doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1;
  const int64_t doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
  return era * 146097 + doe - 719468;
}

/* the ISO text of an epoch: 1970-01-01T00:00:00.000Z */
std::string IsoOfEpoch(int64_t t) {
  int64_t days = t / 86400;
  int64_t rem = t % 86400;
  if (rem < 0) { rem += 86400; days -= 1; }
  int64_t z = days + 719468;
  const int64_t era = (z >= 0 ? z : z - 146096) / 146097;
  const int64_t doe = z - era * 146097;
  const int64_t yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
  const int64_t yy = yoe + era * 400;
  const int64_t doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
  const int64_t mp = (5 * doy + 2) / 153;
  const int64_t dd = doy - (153 * mp + 2) / 5 + 1;
  const int64_t mm = mp + (mp < 10 ? 3 : -9);
  const int64_t year = yy + (mm <= 2);
  char buf[64];
  std::snprintf(buf, sizeof buf, "%04lld-%02lld-%02lldT%02lld:%02lld:%02lld.000Z",
                static_cast<long long>(year), static_cast<long long>(mm),
                static_cast<long long>(dd), static_cast<long long>(rem / 3600),
                static_cast<long long>((rem % 3600) / 60),
                static_cast<long long>(rem % 60));
  return std::string(buf);
}

/* an X.509 time: UTCTime walks yy >= 50 into 19xx else 20xx,
   GeneralizedTime walks its four digits; a time the walk cannot read
   answers the epoch, the refusal the route reports */
bool X509TimeOf(const DerNode &n, int64_t *epoch, std::string *iso) {
  const uint8_t *s = n.content;
  const size_t len = n.content_len;
  int y = 0, mo = 1, d = 1, h = 0, mi = 0, sec = 0;
  if (n.tag == 0x18) {
    if (len < 14) goto refuse;
    y = (s[0] - '0') * 1000 + (s[1] - '0') * 100 + (s[2] - '0') * 10 + (s[3] - '0');
    mo = (s[4] - '0') * 10 + (s[5] - '0');
    d = (s[6] - '0') * 10 + (s[7] - '0');
    h = (s[8] - '0') * 10 + (s[9] - '0');
    mi = (s[10] - '0') * 10 + (s[11] - '0');
    sec = (s[12] - '0') * 10 + (s[13] - '0');
  } else if (n.tag == 0x17) {
    if (len < 12) goto refuse;
    const int yy = (s[0] - '0') * 10 + (s[1] - '0');
    y = yy >= 50 ? yy + 1900 : yy + 2000;
    mo = (s[2] - '0') * 10 + (s[3] - '0');
    d = (s[4] - '0') * 10 + (s[5] - '0');
    h = (s[6] - '0') * 10 + (s[7] - '0');
    mi = (s[8] - '0') * 10 + (s[9] - '0');
    sec = (s[10] - '0') * 10 + (s[11] - '0');
  } else {
    goto refuse;
  }
  if (mo < 1 || mo > 12 || d < 1 || d > 31 || h < 0 || h > 23 || mi < 0 ||
      mi > 59 || sec < 0 || sec > 60) {
    goto refuse;
  }
  *epoch = DaysOfCivil(y, mo, d) * 86400 + h * 3600 + mi * 60 + sec;
  *iso = IsoOfEpoch(*epoch);
  return true;
refuse:
  *epoch = 0;
  *iso = "1970-01-01T00:00:00.000Z";
  return false;
}

/* the certificate of the walk: what the chain needs, nothing more */
struct X509Cert {
  const uint8_t *der;
  size_t der_len;
  const uint8_t *tbs;
  size_t tbs_len;
  std::vector<uint8_t> serial;
  std::string sig_alg;
  std::string issuer;
  std::string subject;
  int64_t not_before;
  int64_t not_after;
  std::string not_before_iso;
  std::string not_after_iso;
  DerNode spki;
  const uint8_t *sig;
  size_t sig_len;
};

bool X509Parse(const uint8_t *der, size_t der_len, X509Cert *out) {
  std::vector<DerNode> top;
  if (!DerAll(der, der_len, &top) || top.size() != 1 || top[0].tag != 0x30) {
    return false;
  }
  std::vector<DerNode> cs;
  if (!DerKids(top[0], &cs) || cs.size() != 3) return false;
  std::vector<DerNode> tbs;
  if (!DerKids(cs[0], &tbs)) return false;
  size_t i = 0;
  if (!tbs.empty() && tbs[0].tag == 0xa0) i = 1;
  if (tbs.size() < i + 6) return false;
  std::vector<DerNode> val;
  if (!DerKids(tbs[i + 3], &val) || val.size() < 2) return false;
  if (!DerIntBytes(tbs[i], &out->serial)) return false;
  std::vector<DerNode> alg;
  if (!DerKids(cs[1], &alg) || alg.empty()) return false;
  out->sig_alg = DerOidText(alg[0]);
  out->issuer = X509NameText(tbs[i + 2]);
  out->subject = X509NameText(tbs[i + 4]);
  if (!X509TimeOf(val[0], &out->not_before, &out->not_before_iso)) return false;
  if (!X509TimeOf(val[1], &out->not_after, &out->not_after_iso)) return false;
  out->spki = tbs[i + 5];
  if (cs[2].tag != 0x03 || cs[2].content_len < 1) return false;
  out->sig = cs[2].content + 1;
  out->sig_len = cs[2].content_len - 1;
  out->der = der;
  out->der_len = der_len;
  out->tbs = cs[0].full;
  out->tbs_len = cs[0].full_len;
  return true;
}

/* the RSA public key of a SubjectPublicKeyInfo: the modulus and the
   exponent as big-endian bytes, their padding stripped */
bool RsaKeyOf(const DerNode &spki, std::vector<uint8_t> *n,
              std::vector<uint8_t> *e) {
  n->clear();
  e->clear();
  std::vector<DerNode> s;
  if (!DerAll(spki.full, spki.full_len, &s) || s.size() != 1) return false;
  std::vector<DerNode> cs;
  if (!DerKids(s[0], &cs) || cs.size() < 2 || cs[1].tag != 0x03 ||
      cs[1].content_len < 1) {
    return false;
  }
  const uint8_t *bits = cs[1].content + 1;
  const size_t bits_len = cs[1].content_len - 1;
  std::vector<DerNode> k;
  if (!DerAll(bits, bits_len, &k) || k.size() != 1) return false;
  std::vector<DerNode> ks;
  if (!DerKids(k[0], &ks) || ks.size() < 2) return false;
  if (!DerIntBytes(ks[0], n) || !DerIntBytes(ks[1], e)) return false;
  if (n->size() > 1024) return false;
  return true;
}

/* the signer of a CMS: the serial it signs under, the digest it names,
   the attributes it signed, the signature it left */
struct CmsSigner {
  DerNode sid_issuer;
  std::vector<uint8_t> serial;
  std::string digest_oid;
  bool has_attrs;
  DerNode attrs;
  bool has_md;
  uint8_t md[64];
  size_t md_len;
  std::string sig_alg;
  std::vector<uint8_t> sig;
  bool has_when;
  int64_t when_epoch;
  std::string when_iso;
};

struct CmsBundle {
  std::vector<X509Cert> certs;
  std::vector<CmsSigner> signers;
};

/* the CMS walk: one SignedData under its [0] wrapper, the certificates
   of its bundle, the signers of its last SET. Everything the walk
   cannot read answers false: the Dart exception of a malformed node
   walks here as a refusal */
bool CmsParse(const uint8_t *cms, size_t cms_len, CmsBundle *out) {
  out->certs.clear();
  out->signers.clear();
  std::vector<DerNode> top;
  if (!DerAll(cms, cms_len, &top) || top.size() != 1 || top[0].tag != 0x30) {
    return false;
  }
  std::vector<DerNode> ci;
  if (!DerKids(top[0], &ci) || ci.size() < 2) return false;
  if (DerOidText(ci[0]) != "1.2.840.113549.1.7.2") return false;
  std::vector<DerNode> wrap;
  if (!DerKids(ci[1], &wrap) || wrap.size() != 1) return false;
  std::vector<DerNode> sd;
  if (!DerKids(wrap[0], &sd)) return false;
  const DerNode *si_node = NULL;
  for (size_t i = 0; i < sd.size(); ++i) {
    if (sd[i].tag == 0xa0) {
      size_t at = 0;
      while (at < sd[i].content_len) {
        DerNode c;
        if (!DerReadAt(sd[i].content, sd[i].content_len, at, &c)) {
          return false;
        }
        X509Cert cert;
        if (!X509Parse(c.full, c.full_len, &cert)) return false;
        out->certs.push_back(cert);
        at += c.full_len;
      }
    } else if (sd[i].tag == 0x31) {
      si_node = &sd[i];
    }
  }
  if (si_node == NULL) return false;
  std::vector<DerNode> sis;
  if (!DerKids(*si_node, &sis)) return false;
  for (size_t si = 0; si < sis.size(); ++si) {
    std::vector<DerNode> cs;
    if (!DerKids(sis[si], &cs) || cs.size() < 5) return false;
    std::vector<DerNode> sid;
    if (!DerKids(cs[1], &sid) || sid.size() < 2) return false;
    CmsSigner s;
    s.sid_issuer = sid[0];
    if (!DerIntBytes(sid[1], &s.serial)) return false;
    std::vector<DerNode> dig;
    s.digest_oid = std::string();
    if (DerKids(cs[2], &dig) && !dig.empty()) {
      s.digest_oid = DerOidText(dig[0]);
    }
    s.has_attrs = false;
    s.has_md = false;
    s.md_len = 0;
    s.sig_alg = "1.2.840.113549.1.1.1";
    s.has_when = false;
    s.when_epoch = 0;
    s.when_iso = std::string();
    for (size_t k = 3; k < cs.size(); ++k) {
      if (cs[k].tag == 0xa0) {
        s.has_attrs = true;
        s.attrs = cs[k];
        std::vector<DerNode> attrs;
        if (!DerKids(cs[k], &attrs)) return false;
        for (size_t a = 0; a < attrs.size(); ++a) {
          std::vector<DerNode> ac;
          if (!DerKids(attrs[a], &ac) || ac.size() < 2) continue;
          const std::string oid = DerOidText(ac[0]);
          std::vector<DerNode> vs;
          if (!DerKids(ac[1], &vs) || vs.empty()) continue;
          if (oid == "1.2.840.113549.1.9.4") {
            if (vs[0].content_len <= sizeof s.md) {
              std::memcpy(s.md, vs[0].content, vs[0].content_len);
              s.md_len = vs[0].content_len;
              s.has_md = true;
            }
          } else if (oid == "1.2.840.113549.1.9.5") {
            X509TimeOf(vs[0], &s.when_epoch, &s.when_iso);
            s.has_when = true;
          }
        }
      } else if (cs[k].tag == 0x30) {
        std::vector<DerNode> alg;
        if (DerKids(cs[k], &alg) && !alg.empty()) {
          s.sig_alg = DerOidText(alg[0]);
        }
      } else if (cs[k].tag == 0x04) {
        s.sig.assign(cs[k].content, cs[k].content + cs[k].content_len);
      }
    }
    out->signers.push_back(s);
  }
  return !out->signers.empty();
}

/* the digest of the walk: sha256 unless the OID names another */
void DigestOfOid(const std::string &oid, const uint8_t *data, size_t len,
                 uint8_t out[64]) {
  if (oid == "2.16.840.1.101.3.4.2.2") {
    pdfc_sha384(data, len, out);
  } else if (oid == "2.16.840.1.101.3.4.2.3") {
    pdfc_sha512(data, len, out);
  } else {
    pdfc_sha256(data, len, out);
  }
}

/* the digest the RSA signature names: sha384 or sha512 when the
   algorithm says so, sha256 otherwise */
int DigestCodeOfRsa(const std::string &alg) {
  if (alg == "1.2.840.113549.1.1.12") return 1;
  if (alg == "1.2.840.113549.1.1.13") return 2;
  return 0;
}

const char *kDigestOidOfCode[3] = {
    "2.16.840.1.101.3.4.2.1",
    "2.16.840.1.101.3.4.2.2",
    "2.16.840.1.101.3.4.2.3",
};

/* the lowercase hex of bytes */
std::string HexOf(const uint8_t *b, size_t n) {
  static const char *d = "0123456789abcdef";
  std::string out;
  out.reserve(n * 2);
  for (size_t i = 0; i < n; ++i) {
    out.push_back(d[b[i] >> 4]);
    out.push_back(d[b[i] & 15]);
  }
  return out;
}

/* the RSA door of the core: -1 walks as a refusal, the caller bug the
   comment names, never as a verification */
bool RsaVerifyOf(const std::vector<uint8_t> &n, const std::vector<uint8_t> &e,
                 const std::vector<uint8_t> &sig, int digest_code,
                 const uint8_t *digest, size_t digest_len) {
  return pdfc_rsa_verify(n.empty() ? NULL : &n[0], n.size(),
                         e.empty() ? NULL : &e[0], e.size(),
                         sig.empty() ? NULL : &sig[0], sig.size(), digest_code,
                         digest, digest_len) == 1;
}

/* the verdict of one /Sig dictionary: what the Dart verifier reported
   and the native route of the lot 605 will carry to the panel */
struct SignatureVerdict {
  bool valid;
  std::string reason;
  std::string signer;
  std::string issuer;
  std::string not_before_iso;
  std::string not_after_iso;
  std::string signed_at_iso;
  std::string fingerprint;
  bool trusted;
};

SignatureVerdict SignatureVerifyOf(const uint8_t *pdf, size_t pdf_len,
                                   const std::vector<int64_t> &byte_range,
                                   const uint8_t *cms, size_t cms_len,
                                   const std::vector<std::string> &trusted,
                                   int64_t now_epoch) {
  SignatureVerdict v;
  v.valid = false;
  v.trusted = false;
  if (byte_range.size() != 4) {
    v.reason = "bad-sig-dict";
    return v;
  }
  const int64_t br0 = byte_range[0], br1 = byte_range[1];
  const int64_t br2 = byte_range[2], br3 = byte_range[3];
  if (br0 < 0 || br1 < 0 || br2 < 0 || br3 < 0 ||
      br0 > static_cast<int64_t>(pdf_len) || br1 > static_cast<int64_t>(pdf_len) - br0 ||
      br2 > static_cast<int64_t>(pdf_len) || br3 > static_cast<int64_t>(pdf_len) - br2) {
    v.reason = "error";
    return v;
  }
  CmsBundle bundle;
  if (!CmsParse(cms, cms_len, &bundle)) {
    v.reason = "bad-cms";
    return v;
  }
  const CmsSigner &s = bundle.signers[0];
  /* the certificate the signer names: its serial and its issuer walk
     together, the first certificate answers when none matches */
  const X509Cert *cert = NULL;
  const std::string sid_issuer = X509NameText(s.sid_issuer);
  for (size_t i = 0; i < bundle.certs.size(); ++i) {
    if (bundle.certs[i].serial == s.serial &&
        bundle.certs[i].subject == sid_issuer) {
      cert = &bundle.certs[i];
      break;
    }
  }
  if (cert == NULL && !bundle.certs.empty()) cert = &bundle.certs[0];
  if (cert == NULL) {
    v.reason = "no-cert";
    return v;
  }
  /* the covered content: the two segments of the ByteRange, digested
     in one walk */
  std::vector<uint8_t> content;
  content.resize(static_cast<size_t>(br1) + static_cast<size_t>(br3));
  if (br1 > 0) std::memcpy(&content[0], pdf + br0, static_cast<size_t>(br1));
  if (br3 > 0) {
    std::memcpy(&content[static_cast<size_t>(br1)], pdf + br2,
                static_cast<size_t>(br3));
  }
  uint8_t content_digest[64];
  DigestOfOid(s.digest_oid, content.empty() ? NULL : &content[0],
              content.size(), content_digest);
  std::vector<uint8_t> n, e;
  if (!RsaKeyOf(cert->spki, &n, &e)) {
    v.reason = "no-rsa-key";
    return v;
  }
  const int doid = DigestCodeOfRsa(s.sig_alg);
  bool sig_ok = false;
  bool md_ok = true;
  if (s.has_attrs) {
    std::vector<uint8_t> attrs_der;
    DerRetag(0x31, s.attrs.content, s.attrs.content_len, &attrs_der);
    uint8_t attrs_digest[64];
    DigestOfOid(kDigestOidOfCode[doid], attrs_der.empty() ? NULL : &attrs_der[0],
                attrs_der.size(), attrs_digest);
    sig_ok = RsaVerifyOf(n, e, s.sig, doid, attrs_digest,
                         doid == 0 ? 32 : doid == 1 ? 48 : 64);
    if (s.has_md) {
      const size_t want = doid == 0 ? 32 : doid == 1 ? 48 : 64;
      md_ok = s.md_len == want &&
              std::memcmp(s.md, content_digest, want) == 0;
    }
  } else {
    sig_ok = RsaVerifyOf(n, e, s.sig, doid, content_digest,
                         doid == 0 ? 32 : doid == 1 ? 48 : 64);
  }
  /* the chain: every certificate answers the key of the certificate
     that issued it, itself when no issuer walks in the bundle */
  bool chain_ok = true;
  for (size_t i = 0; i < bundle.certs.size(); ++i) {
    const X509Cert &c = bundle.certs[i];
    const X509Cert *issuer = &c;
    for (size_t j = 0; j < bundle.certs.size(); ++j) {
      if (bundle.certs[j].subject == c.issuer) {
        issuer = &bundle.certs[j];
        break;
      }
    }
    std::vector<uint8_t> in, ie;
    if (!RsaKeyOf(issuer->spki, &in, &ie)) {
      chain_ok = false;
      break;
    }
    const int cdoid = DigestCodeOfRsa(c.sig_alg);
    uint8_t tbs_digest[64];
    DigestOfOid(kDigestOidOfCode[cdoid], c.tbs, c.tbs_len, tbs_digest);
    std::vector<uint8_t> csig(c.sig, c.sig + c.sig_len);
    if (!RsaVerifyOf(in, ie, csig, cdoid, tbs_digest,
                     cdoid == 0 ? 32 : cdoid == 1 ? 48 : 64)) {
      chain_ok = false;
      break;
    }
  }
  const bool dates_ok = now_epoch >= cert->not_before &&
                        now_epoch <= cert->not_after;
  uint8_t fp[32];
  pdfc_sha256(cert->der, cert->der_len, fp);
  v.fingerprint = HexOf(fp, sizeof fp);
  for (size_t i = 0; i < trusted.size(); ++i) {
    if (trusted[i] == v.fingerprint) v.trusted = true;
  }
  v.signer = cert->subject;
  v.issuer = cert->issuer;
  v.not_before_iso = cert->not_before_iso;
  v.not_after_iso = cert->not_after_iso;
  v.signed_at_iso = s.has_when ? s.when_iso : std::string();
  v.reason = !sig_ok  ? "signature"
             : !md_ok ? "digest"
             : !chain_ok ? "chain"
             : !dates_ok ? "expired"
                         : "ok";
  v.valid = sig_ok && md_ok && chain_ok && dates_ok;
  return v;
}

/* Lot 605: the whole file inside a cap, the raw walk of the signature
   read needs every byte the ByteRange covers ( the digest walks the
   two segments at their exact offsets ). A file over the cap answers
   the honest refusal of the caller, never a windowed guess. */
bool ReadWholeFile(const std::string& path, size_t cap, std::string* out) {
  std::ifstream input(path, std::ios::binary);
  if (!input) return false;
  input.seekg(0, std::ios::end);
  const std::streamoff size = input.tellg();
  if (size < 0) return false;
  if (static_cast<unsigned long long>(size) >
      static_cast<unsigned long long>(cap)) {
    return false;
  }
  out->clear();
  out->resize(static_cast<size_t>(size));
  input.seekg(0, std::ios::beg);
  if (size > 0) {
    input.read(&(*out)[0], size);
  }
  return input.good() || size == 0;
}

/* Lot 605: the raw signature dictionaries of the file, the honest
   C++ twin of the raw walk of the Dart pool ( readSignaturesRaw of
   pdf_stamper.dart, lot 241 ). The walk reads the structural text
   alone: the skeleton of lot 603 kills the content of every stream,
   so a ByteRange that lives inside an image, a font or a page
   content never answers, and the object streams ride inflated. A
   dictionary names a signature when it carries a /ByteRange of
   exactly four non-negative integers and a /Contents string ( the
   hex form <...> or the literal form ( ... ) ) after it, inside the
   same object: the shape every producer writes. Anything else stays
   invisible, exactly the shapes the Dart walk skipped ( a range of
   another length, a Contents that is not a string ). Fail closed:
   the budgets ( at most 16 dictionaries, 64 KiB of decoded Contents
   each ) answer the over-budget answer, the caller refuses the
   whole read instead of guessing a truncated list. */
const size_t kMaxSigDicts = 16;
const size_t kSigContentsCap = 64u * 1024u;
const size_t kSigContentsSearch = 4u * 1024u;
const size_t kSigScanBytes = 64u * 1024u * 1024u;

struct RawSigDict {
  std::vector<int64_t> byte_range;
  std::vector<uint8_t> cms;
  int32_t object_number = -1;
  int32_t generation = -1;
  bool has_object_id = false;
};

enum class RawSigWalk { kOk, kOverBudget };

/* decodes the hex digits of a /Contents string ( the whitespace the
   producers fold inside a long hex dies, an odd tail gains its zero
   the grammar of the spec writes ), false when the cap answers */
bool SigHexBytes(const std::string& hex, std::vector<uint8_t>* out) {
  std::string clean;
  clean.reserve(hex.size());
  for (size_t i = 0; i < hex.size(); ++i) {
    const char c = hex[i];
    if (PdfIsRegexSpace(c)) continue;
    if (PdfHexDigit(c) < 0) return false;
    clean.push_back(c);
    if (clean.size() > 2 * kSigContentsCap) return false;
  }
  if (clean.size() % 2 == 1) clean.push_back('0');
  out->clear();
  out->reserve(clean.size() / 2);
  for (size_t i = 0; i + 1 < clean.size(); i += 2) {
    out->push_back(static_cast<uint8_t>((PdfHexDigit(clean[i]) << 4) |
                                        PdfHexDigit(clean[i + 1])));
  }
  return true;
}

/* decodes a literal /Contents string with the escape grammar of the
   PDF names ( the balanced parens, the backslash pairs and the octal
   digits ), false when the cap answers */
bool SigLiteralBytes(const std::string& text, size_t at,
                     std::vector<uint8_t>* out) {
  out->clear();
  size_t i = at;
  int depth = 0;
  while (i < text.size()) {
    const char c = text[i];
    if (out->size() >= kSigContentsCap) return false;
    if (c == '\\') {
      ++i;
      if (i >= text.size()) return false;
      const char e = text[i];
      if (e == 'n') { out->push_back('\n'); }
      else if (e == 'r') { out->push_back('\r'); }
      else if (e == 't') { out->push_back('\t'); }
      else if (e == 'b') { out->push_back('\b'); }
      else if (e == 'f') { out->push_back('\f'); }
      else if (e >= '0' && e <= '7') {
        int v = e - '0';
        ++i;
        for (int k = 0; k < 2 && i < text.size() && text[i] >= '0' &&
                         text[i] <= '7'; ++k) {
          v = v * 8 + (text[i] - '0');
          ++i;
        }
        out->push_back(static_cast<uint8_t>(v));
        continue;
      } else {
        out->push_back(static_cast<uint8_t>(e));
      }
      ++i;
      continue;
    }
    if (c == '(') {
      ++depth;
      if (depth > 1) out->push_back(static_cast<uint8_t>(c));
      ++i;
      continue;
    }
    if (c == ')') {
      --depth;
      if (depth == 0) return true;
      out->push_back(static_cast<uint8_t>(c));
      ++i;
      continue;
    }
    out->push_back(static_cast<uint8_t>(c));
    ++i;
  }
  return false;
}

bool CaptureSignatureObjectId(const std::string& skeleton, size_t hit,
                              RawSigDict* dict) {
  if (dict == nullptr) return false;
  const size_t object_at = skeleton.rfind("obj", hit);
  if (object_at == std::string::npos || hit - object_at > 4096 ||
      (object_at > 0 && skeleton[object_at - 1] == 'd')) {
    return false;
  }
  const size_t header_end = object_at + 3;
  if (header_end >= skeleton.size() ||
      !PdfIsRegexSpace(At(skeleton, header_end))) {
    return false;
  }
  // An inflated object stream has no indirect-object header of its own. Never
  // borrow the outer /ObjStm number for a contained signature: that would
  // derive the wrong object key. The persistent encrypted read refuses this
  // unresolved shape explicitly instead of verifying with a guessed identity.
  const size_t stream_at = skeleton.find("stream", header_end);
  const size_t previous_end = skeleton.rfind("endobj", hit);
  if ((stream_at != std::string::npos && stream_at < hit) ||
      (previous_end != std::string::npos && previous_end > object_at)) {
    return false;
  }
  size_t cursor = object_at;
  const auto skip_space_back = [&]() {
    while (cursor > 0 && PdfIsRegexSpace(At(skeleton, cursor - 1))) --cursor;
  };
  const auto digits_back = [&](size_t* start) {
    const size_t end = cursor;
    while (cursor > 0 && PdfIsDigit(At(skeleton, cursor - 1))) --cursor;
    *start = cursor;
    return cursor < end;
  };
  skip_space_back();
  const size_t generation_end = cursor;
  size_t generation_start = 0;
  if (!digits_back(&generation_start)) return false;
  const std::string generation =
      skeleton.substr(generation_start, generation_end - generation_start);
  const size_t generation_space = cursor;
  skip_space_back();
  if (cursor == generation_space) return false;
  const size_t number_end = cursor;
  size_t number_start = 0;
  if (!digits_back(&number_start) ||
      (number_start > 0 &&
       !PdfIsRegexSpace(At(skeleton, number_start - 1)))) {
    return false;
  }
  const std::string number =
      skeleton.substr(number_start, number_end - number_start);
  long long parsed_number = 0;
  long long parsed_generation = 0;
  if (!PdfTryParseInt64(number, &parsed_number) ||
      !PdfTryParseInt64(generation, &parsed_generation) ||
      parsed_number < 0 || parsed_generation < 0 ||
      parsed_number > std::numeric_limits<int32_t>::max() ||
      parsed_generation > std::numeric_limits<int32_t>::max()) {
    return false;
  }
  dict->object_number = static_cast<int32_t>(parsed_number);
  dict->generation = static_cast<int32_t>(parsed_generation);
  dict->has_object_id = true;
  return true;
}

class SignatureClearBuffer {
 public:
  ~SignatureClearBuffer() {
    if (data_ == nullptr) return;
    volatile uint8_t* bytes = data_;
    for (size_t i = 0; i < size_; ++i) bytes[i] = 0;
    pdfc_free(data_);
  }

  uint8_t** data() { return &data_; }
  size_t* size() { return &size_; }
  const uint8_t* bytes() const { return data_; }
  size_t size_value() const { return size_; }

 private:
  uint8_t* data_ = nullptr;
  size_t size_ = 0;
};

[[maybe_unused]] bool NormalizeDecryptedSignatureCms(RawSigDict* dict) {
  if (dict == nullptr || dict->cms.empty()) return false;
  DerNode top{};
  if (!DerReadAt(dict->cms.data(), dict->cms.size(), 0, &top) ||
      top.tag != 0x30 || top.full_len == 0 ||
      top.full_len > dict->cms.size()) {
    return false;
  }
  // A signature Contents string may reserve more bytes than its CMS DER and
  // pad the unused tail with zeroes. Encryption covers that whole string, so
  // the clear tail is padding too. Keep exactly the first DER value and refuse
  // any non-zero trailing byte instead of asking the CMS walk to guess.
  for (size_t i = top.full_len; i < dict->cms.size(); ++i) {
    if (dict->cms[i] != 0) return false;
  }
  dict->cms.resize(top.full_len);
  return true;
}

[[maybe_unused]] bool DecryptSignatureContent(uint64_t session,
                                               RawSigDict* dict) {
  if (session == 0 || dict == nullptr || !dict->has_object_id) return false;
  SignatureClearBuffer clear;
  int fallback_used = 0;
  const int status = pdfc_session_decrypt_stream(
      session, dict->object_number, dict->generation,
      dict->cms.empty() ? nullptr : dict->cms.data(), dict->cms.size(),
      clear.data(), clear.size(), &fallback_used);
  if (status != 0 || clear.bytes() == nullptr) return false;
  std::vector<uint8_t> decrypted(clear.bytes(),
                                 clear.bytes() + clear.size_value());
  dict->cms = std::move(decrypted);
  return NormalizeDecryptedSignatureCms(dict);
}

RawSigWalk ReadRawSignatures(const std::string& raw,
                             std::vector<RawSigDict>* out) {
  out->clear();
  const std::string skeleton = PdfSkeletonOf(raw);
  size_t pos = 0;
  for (;;) {
    const size_t hit = skeleton.find("/ByteRange", pos);
    if (hit == std::string::npos) break;
    pos = hit + 10;
    size_t i = hit + 10;
    while (i < skeleton.size() && PdfIsRegexSpace(At(skeleton, i))) ++i;
    if (i >= skeleton.size() || At(skeleton, i) != '[') continue;
    ++i;
    std::vector<int64_t> range;
    bool range_ok = true;
    while (range.size() < 4) {
      while (i < skeleton.size() && PdfIsRegexSpace(At(skeleton, i))) ++i;
      const size_t digits_start = i;
      while (i < skeleton.size() && At(skeleton, i) >= '0' &&
             At(skeleton, i) <= '9') {
        ++i;
      }
      if (i == digits_start || i - digits_start > 10) {
        range_ok = false;
        break;
      }
      range.push_back(std::strtoll(
          skeleton.substr(digits_start, i - digits_start).c_str(), nullptr,
          10));
    }
    if (range_ok) {
      while (i < skeleton.size() && PdfIsRegexSpace(At(skeleton, i))) ++i;
      if (i >= skeleton.size() || At(skeleton, i) != ']') {
        range_ok = false;
      } else {
        ++i;
      }
    }
    if (!range_ok || range.size() != 4) continue;
    /* the /Contents of the same dictionary: the search stops at the
       end of the object or at the honest bound, a Contents that
       names no string keeps the dictionary invisible exactly like
       the Dart walk. */
    const size_t endobj = skeleton.find("endobj", i);
    const size_t limit = std::min(
        endobj == std::string::npos ? skeleton.size() : endobj,
        i + kSigContentsSearch);
    const size_t contents_at = skeleton.find("/Contents", i);
    if (contents_at == std::string::npos || contents_at >= limit) continue;
    size_t k = contents_at + 9;
    while (k < skeleton.size() && PdfIsRegexSpace(At(skeleton, k))) ++k;
    if (k >= skeleton.size()) continue;
    const char open = At(skeleton, k);
    RawSigDict dict;
    dict.byte_range = range;
    if (open == '<') {
      ++k;
      const size_t hex_start = k;
      while (k < skeleton.size() && At(skeleton, k) != '>' &&
             k - hex_start < 2 * kSigContentsCap + 16) {
        ++k;
      }
      if (k >= skeleton.size() || At(skeleton, k) != '>') {
        if (k - hex_start >= 2 * kSigContentsCap + 16) {
          return RawSigWalk::kOverBudget;
        }
        continue;
      }
      if (!SigHexBytes(skeleton.substr(hex_start, k - hex_start),
                       &dict.cms)) {
        return RawSigWalk::kOverBudget;
      }
    } else if (open == '(') {
      ++k;
      if (!SigLiteralBytes(skeleton, k, &dict.cms)) {
        return RawSigWalk::kOverBudget;
      }
    } else {
      continue;
    }
    CaptureSignatureObjectId(skeleton, hit, &dict);
    if (out->size() >= kMaxSigDicts) return RawSigWalk::kOverBudget;
    out->push_back(std::move(dict));
  }
  return RawSigWalk::kOk;
}

