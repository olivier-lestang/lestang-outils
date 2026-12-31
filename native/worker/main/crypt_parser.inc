// Fragment of native/worker/main.cpp: the bounded crypt dictionary parser and document-info readers.
//
// Textually included inside the anonymous namespace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.
/* The bounded dictionary parser of the /Encrypt walk ( the _Parser of
   pdf_crypt.dart ): dictionaries, arrays, names, numbers, references,
   literal and hex strings, with the 4096 guards. The maps keep their
   insertion order, the values answer the kinds the domain reads. */
struct DocinfoValue {
  enum Kind { kNull, kInt, kDouble, kName, kBool, kBytes, kArray, kDict };
  Kind kind = kNull;
  long long i = 0;
  double d = 0.0;
  bool b = false;
  std::string name;
  std::vector<unsigned char> bytes;
  std::vector<DocinfoValue> array;
  std::vector<std::pair<std::string, DocinfoValue>> dict;
};

void SetDictValue(std::vector<std::pair<std::string, DocinfoValue>>* dict,
                  const std::string& key, const DocinfoValue& value) {
  for (auto& pair : *dict) {
    if (pair.first == key) {
      pair.second = value;
      return;
    }
  }
  dict->push_back(std::make_pair(key, value));
}

const DocinfoValue* FindDictValue(
    const std::vector<std::pair<std::string, DocinfoValue>>& dict,
    const std::string& key) {
  for (const auto& pair : dict) {
    if (pair.first == key) return &pair.second;
  }
  return nullptr;
}

class DocinfoParser {
 public:
  DocinfoParser(const std::string& s, size_t at) : s_(s), i_(at) {}

  bool ParseDict(std::vector<std::pair<std::string, DocinfoValue>>* out) {
    SkipWs();
    if (i_ + 1 >= s_.size() || At(s_, i_) != 60 || At(s_, i_ + 1) != 60) {
      return false;
    }
    i_ += 2;
    int guard = 0;
    while (guard++ < 4096) {
      SkipWs();
      if (i_ + 1 >= s_.size()) return false;
      if (At(s_, i_) == 62 && At(s_, i_ + 1) == 62) {
        i_ += 2;
        return true;
      }
      if (At(s_, i_) != 47) {
        ++i_;
        continue;
      }
      ++i_;
      const size_t name_start = i_;
      while (i_ < s_.size() && !PdfIsDelim(At(s_, i_))) ++i_;
      const std::string name = s_.substr(name_start, i_ - name_start);
      const DocinfoValue value = ParseValue();
      if (value.kind != DocinfoValue::kNull) SetDictValue(out, name, value);
    }
    return false;
  }

  bool ParseArray(std::vector<DocinfoValue>* out) {
    SkipWs();
    if (i_ >= s_.size() || At(s_, i_) != 91) return false;
    ++i_;
    int guard = 0;
    while (guard++ < 4096) {
      SkipWs();
      if (i_ >= s_.size()) return false;
      if (At(s_, i_) == 93) {
        ++i_;
        return true;
      }
      const DocinfoValue v = ParseValue();
      if (v.kind != DocinfoValue::kNull) out->push_back(v);
    }
    return false;
  }

  DocinfoValue ParseValue() {
    SkipWs();
    if (i_ >= s_.size()) return DocinfoValue();
    const unsigned char c = At(s_, i_);
    if (c == 60 && i_ + 1 < s_.size() && At(s_, i_ + 1) == 60) {
      DocinfoValue v;
      v.kind = DocinfoValue::kDict;
      if (!ParseDict(&v.dict)) return DocinfoValue();
      return v;
    }
    if (c == 91) {
      DocinfoValue v;
      v.kind = DocinfoValue::kArray;
      if (!ParseArray(&v.array)) return DocinfoValue();
      return v;
    }
    if (c == 60) {
      DocinfoValue v;
      v.kind = DocinfoValue::kBytes;
      ParseHexString(&v.bytes);
      return v;
    }
    if (c == 40) {
      DocinfoValue v;
      v.kind = DocinfoValue::kBytes;
      AppendLiteralStringBytes(s_, i_, &v.bytes);
      return v;
    }
    if (c == 47) {
      ++i_;
      const size_t start = i_;
      while (i_ < s_.size() && !PdfIsDelim(At(s_, i_))) ++i_;
      DocinfoValue v;
      v.kind = DocinfoValue::kName;
      v.name = s_.substr(start, i_ - start);
      return v;
    }
    if (PdfIsDigit(c) || c == 45 || c == 43) {
      const size_t start = i_;
      if (c == 45 || c == 43) ++i_;
      while (i_ < s_.size() && PdfIsDigit(At(s_, i_))) ++i_;
      if (i_ < s_.size() && At(s_, i_) == 46) {
        ++i_;
        while (i_ < s_.size() && PdfIsDigit(At(s_, i_))) ++i_;
        DocinfoValue v;
        double d = 0.0;
        if (!PdfTryParseDouble(s_.substr(start, i_ - start), &d)) {
          return DocinfoValue();
        }
        v.kind = DocinfoValue::kDouble;
        v.d = d;
        return v;
      }
      DocinfoValue num;
      long long parsed = 0;
      if (PdfTryParseInt64(s_.substr(start, i_ - start), &parsed)) {
        num.kind = DocinfoValue::kInt;
        num.i = parsed;
      }
      const size_t save = i_;
      SkipWs();
      const size_t start2 = i_;
      if (i_ < s_.size() && PdfIsDigit(At(s_, i_))) {
        while (i_ < s_.size() && PdfIsDigit(At(s_, i_))) ++i_;
        SkipWs();
        if (i_ < s_.size() && At(s_, i_) == 82 && i_ - start2 > 0) {
          ++i_;
          DocinfoValue v;
          v.kind = DocinfoValue::kArray;
          v.array.push_back(num);
          DocinfoValue gen;
          long long gen_value = 0;
          if (PdfTryParseInt64(s_.substr(start2, i_ - 1 - start2),
                               &gen_value)) {
            gen.kind = DocinfoValue::kInt;
            gen.i = gen_value;
          }
          v.array.push_back(gen);
          return v;
        }
        i_ = save;
      }
      return num;
    }
    if (s_.compare(i_, 4, "true") == 0) {
      i_ += 4;
      DocinfoValue v;
      v.kind = DocinfoValue::kBool;
      v.b = true;
      return v;
    }
    if (s_.compare(i_, 5, "false") == 0) {
      i_ += 5;
      DocinfoValue v;
      v.kind = DocinfoValue::kBool;
      v.b = false;
      return v;
    }
    if (s_.compare(i_, 4, "null") == 0) {
      i_ += 4;
      return DocinfoValue();
    }
    ++i_;
    return DocinfoValue();
  }

 private:
  void SkipWs() {
    while (i_ < s_.size() && PdfIsSpace(At(s_, i_))) ++i_;
  }

  void ParseHexString(std::vector<unsigned char>* out) {
    ++i_;  // '<'
    std::string h;
    while (i_ < s_.size() && At(s_, i_) != 62) {
      const unsigned char c = At(s_, i_);
      if (c != 32 && c != 9 && c != 10 && c != 13 && c != 12 && c != 0) {
        h.push_back(s_[i_]);
      }
      ++i_;
    }
    if (i_ < s_.size()) ++i_;  // '>'
    if (h.size() % 2 == 1) h.push_back('0');
    for (size_t k = 0; k + 1 < h.size(); k += 2) {
      const int hi = PdfHexDigit(static_cast<unsigned char>(h[k]));
      const int lo = PdfHexDigit(static_cast<unsigned char>(h[k + 1]));
      if (hi < 0 || lo < 0) {
        out->clear();
        return;
      }
      out->push_back(static_cast<unsigned char>(hi * 16 + lo));
    }
  }

  const std::string& s_;
  size_t i_;
};

// The dictionary of the object `n g obj` ( the _dictOfObject of the
// domain ): the digit guard before the header, the first guarded
// occurrence answers alone.
bool DictOfObject(const std::string& s, const std::string& n,
                  const std::string& g,
                  std::vector<std::pair<std::string, DocinfoValue>>* out) {
  const std::string header = n + " " + g + " obj";
  size_t i = s.find(header);
  while (i != std::string::npos) {
    if (i == 0 || !PdfIsDigit(At(s, i - 1))) {
      size_t j = i + header.size();
      while (j < s.size() && PdfIsSpace(At(s, j))) ++j;
      if (j + 1 < s.size() && At(s, j) == 60 && At(s, j + 1) == 60) {
        DocinfoParser parser(s, j);
        return parser.ParseDict(out);
      }
      return false;
    }
    i = s.find(header, i + 1);
  }
  return false;
}

/* The parsed /Encrypt dictionary ( the EncryptInfo of the domain ): the
   codes of the scheme ride the C ABI of the core, the entries keep
   their raw bytes, /P keeps the 64-bit value the parser read. */
struct EncryptScanInfo {
  std::string filter = "Standard";
  long long v = 0;
  long long r = 2;
  long long p = 0;
  int length_bytes = 32;
  bool encrypt_metadata = true;
  std::string cfm;
  std::string stm_f = "Identity";
  std::string str_f = "Identity";
  std::vector<unsigned char> u;
  std::vector<unsigned char> o;
  std::vector<unsigned char> ue;
  std::vector<unsigned char> oe;
  std::vector<unsigned char> perms;
  std::vector<unsigned char> id0;
  int scheme = 7;
  bool dict_resolved = true;
};

int ClampLengthBytes(long long v, long long length_bytes) {
  if (v >= 5) return 32;
  if (length_bytes < 5) return 5;
  if (length_bytes > 16) return 16;
  return static_cast<int>(length_bytes);
}

// The code of the C ABI ( the CryptScheme of the domain, lot 494 ).
int SchemeCodeOf(const std::string& filter, long long v, long long r,
                 const std::string& cfm) {
  std::string f = filter;
  std::string c = cfm;
  for (char& ch : f) {
    if (ch >= 'a' && ch <= 'z') ch = static_cast<char>(ch - 32);
  }
  for (char& ch : c) {
    if (ch >= 'a' && ch <= 'z') ch = static_cast<char>(ch - 32);
  }
  if (f.find("PPK") != std::string::npos ||
      f.find("PUBSEC") != std::string::npos) {
    return 6;
  }
  if (v == 1) return 1;
  if (v == 2) return 2;
  if (v == 4) {
    if (c == "AESV2") return 3;
    if (c == "V2") return 2;
    return 7;
  }
  if (v == 5) return r <= 5 ? 4 : 5;
  if (v == 6) {
    if (c == "AESV4") return r >= 7 ? 8 : 7;
    return 7;
  }
  return 7;
}

const char* SchemeNameOf(int code) {
  switch (code) {
    case 0: return "none";
    case 1: return "rc4_40";
    case 2: return "rc4_128";
    case 3: return "aes128";
    case 4: return "aes256R5";
    case 5: return "aes256R6";
    case 6: return "pubSec";
    case 8: return "aesGcm";
    default: return "unknown";
  }
}

const char* CryptLabelKeyOf(int code) {
  switch (code) {
    case 0: return "pdf-crypt-none";
    case 1: return "pdf-crypt-rc4-40";
    case 2: return "pdf-crypt-rc4-128";
    case 3: return "pdf-crypt-aes-128";
    case 4: return "pdf-crypt-aes-256-r5";
    case 5: return "pdf-crypt-aes-256-r6";
    case 6: return "pdf-crypt-pubsec";
    case 8: return "pdf-crypt-aes-gcm";
    default: return "pdf-crypt-unknown";
  }
}

// One parsed dictionary map into an EncryptScanInfo ( the
// _encryptInfoOf of the domain ).
bool EncryptInfoOfDict(
    const std::vector<std::pair<std::string, DocinfoValue>>& dict,
    const std::vector<unsigned char>& id0, EncryptScanInfo* out) {
  EncryptScanInfo e;
  const auto as_int = [&](const std::string& key, long long def) {
    const DocinfoValue* v = FindDictValue(dict, key);
    if (v != nullptr && v->kind == DocinfoValue::kInt) return v->i;
    if (v != nullptr && v->kind == DocinfoValue::kName) {
      long long parsed = 0;
      if (PdfTryParseInt64(v->name, &parsed)) return parsed;
    }
    return def;
  };
  const auto as_name = [&](const std::string& key,
                           const std::string& def) {
    const DocinfoValue* v = FindDictValue(dict, key);
    return v != nullptr && v->kind == DocinfoValue::kName ? v->name : def;
  };
  const auto as_bytes = [&](const std::string& key) {
    const DocinfoValue* v = FindDictValue(dict, key);
    return v != nullptr && v->kind == DocinfoValue::kBytes ? v->bytes
                                                           : std::vector<unsigned char>();
  };
  e.v = as_int("V", 0);
  e.r = as_int("R", 2);
  e.filter = as_name("Filter", "Standard");
  long long cf_length = 0;
  const DocinfoValue* cf = FindDictValue(dict, "CF");
  if (cf != nullptr && cf->kind == DocinfoValue::kDict) {
    for (const auto& entry : cf->dict) {
      if (entry.second.kind != DocinfoValue::kDict) continue;
      const DocinfoValue* c = FindDictValue(entry.second.dict, "CFM");
      if (c != nullptr && c->kind == DocinfoValue::kName) e.cfm = c->name;
      const DocinfoValue* l = FindDictValue(entry.second.dict, "Length");
      if (l != nullptr && l->kind == DocinfoValue::kInt && l->i > 0) {
        cf_length = l->i;
      }
      break;
    }
  }
  if (e.cfm.empty()) e.cfm = as_name("CFM", "");
  const long long length_bits = as_int("Length", e.v <= 2 ? 40 : 128);
  e.length_bytes = ClampLengthBytes(
      e.v, cf_length > 0 ? cf_length : (e.v >= 5 ? 32 : length_bits / 8));
  e.p = as_int("P", -1);
  const DocinfoValue* meta = FindDictValue(dict, "EncryptMetadata");
  e.encrypt_metadata =
      meta != nullptr && meta->kind == DocinfoValue::kBool ? meta->b : true;
  e.stm_f = as_name("StmF", "Identity");
  e.str_f = as_name("StrF", "Identity");
  e.u = as_bytes("U");
  e.o = as_bytes("O");
  e.ue = as_bytes("UE");
  e.oe = as_bytes("OE");
  e.perms = as_bytes("Perms");
  e.id0 = id0;
  e.scheme = SchemeCodeOf(e.filter, e.v, e.r, e.cfm);
  *out = e;
  return true;
}

/* The /Encrypt dictionary of the skeleton ( the parseEncrypt of the
   domain ): inline in the trailer or behind a reference, the first
   readable dictionary answers, an unresolved reference proves the
   encryption alone. */
bool ParseEncryptOf(const std::string& skeleton,
                     const std::vector<unsigned char>& id0_in,
                     EncryptScanInfo* out) {
  std::vector<unsigned char> id0 = id0_in;
  if (id0.empty()) id0 = Id0Of(skeleton);
  bool unresolved_ref = false;
  size_t scan = 0;
  for (;;) {
    const size_t hit = skeleton.find("/Encrypt", scan);
    if (hit == std::string::npos) break;
    if (hit + 8 < skeleton.size()) {
      const unsigned char next = At(skeleton, hit + 8);
      if ((next >= 65 && next <= 90) || (next >= 97 && next <= 122)) {
        scan = hit + 1;
        continue;
      }
    }
    size_t i = hit + 8;
    while (i < skeleton.size() && PdfIsSpace(At(skeleton, i))) ++i;
    if (i >= skeleton.size()) {
      scan = hit + 8;
      continue;
    }
    std::vector<std::pair<std::string, DocinfoValue>> dict;
    bool have_dict = false;
    if (At(skeleton, i) == 60 && i + 1 < skeleton.size() &&
        At(skeleton, i + 1) == 60) {
      DocinfoParser parser(skeleton, i);
      have_dict = parser.ParseDict(&dict);
    } else {
      const size_t ns = i;
      size_t q = i;
      while (q < skeleton.size() && PdfIsDigit(At(skeleton, q))) ++q;
      if (q == ns) {
        scan = hit + 8;
        continue;
      }
      size_t w = q;
      while (w < skeleton.size() && PdfIsRegexSpace(At(skeleton, w))) ++w;
      if (w == q) {
        scan = hit + 8;
        continue;
      }
      const size_t gs = w;
      while (w < skeleton.size() && PdfIsDigit(At(skeleton, w))) ++w;
      if (w == gs) {
        scan = hit + 8;
        continue;
      }
      size_t r = w;
      while (r < skeleton.size() && PdfIsRegexSpace(At(skeleton, r))) ++r;
      if (r == w || r >= skeleton.size() || At(skeleton, r) != 82) {
        scan = hit + 8;
        continue;
      }
      have_dict = DictOfObject(skeleton, skeleton.substr(ns, q - ns),
                               skeleton.substr(gs, w - gs), &dict);
      if (!have_dict) unresolved_ref = true;
    }
    if (!have_dict) {
      scan = hit + 8;
      continue;
    }
    if (EncryptInfoOfDict(dict, id0, out)) return true;
    scan = hit + 8;
  }
  if (unresolved_ref) {
    EncryptScanInfo e;
    e.filter = "Standard";
    e.v = 0;
    e.r = 2;
    e.p = -1;
    e.length_bytes = 5;
    e.cfm = "";
    e.id0 = id0;
    e.scheme = 7;
    e.dict_resolved = false;
    *out = e;
    return true;
  }
  return false;
}

/* The empty password check of the report ( the checkPasswordOf of the
   domain ): the padded 32 bytes of the old revisions, the empty bytes
   of R5+, through the proven core. */
bool CryptCheckEmptyPassword(const EncryptScanInfo& e, int* user_ok,
                             int* owner_ok, uint8_t* file_key,
                             size_t* file_key_len) {
  static const unsigned char kPdfPad[32] = {
      0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41, 0x64, 0x00, 0x4E,
      0x56, 0xFF, 0xFA, 0x01, 0x08, 0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68,
      0x3E, 0x80, 0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A};
  static const unsigned char kZero = 0;
  unsigned char pw[32];
  const unsigned char* pw_ptr = &kZero;
  size_t pw_len = 0;
  if (e.r < 5) {
    std::memcpy(pw, kPdfPad, sizeof pw);
    pw_ptr = pw;
    pw_len = sizeof pw;
  }
  const unsigned char* u_ptr = e.u.empty() ? &kZero : e.u.data();
  const unsigned char* o_ptr = e.o.empty() ? &kZero : e.o.data();
  const unsigned char* ue_ptr = e.ue.empty() ? &kZero : e.ue.data();
  const unsigned char* oe_ptr = e.oe.empty() ? &kZero : e.oe.data();
  const unsigned char* id_ptr = e.id0.empty() ? &kZero : e.id0.data();
  *user_ok = 0;
  *owner_ok = 0;
  *file_key_len = 0;
  const int rc = pdfc_check_password(
      e.scheme, static_cast<int>(e.r), e.length_bytes,
      static_cast<int32_t>(e.p), e.encrypt_metadata ? 1 : 0, u_ptr,
      e.u.size(), o_ptr, e.o.size(), ue_ptr, e.ue.size(), oe_ptr,
      e.oe.size(), id_ptr, e.id0.size(), pw_ptr, pw_len, user_ok, owner_ok,
      file_key, file_key_len, 32);
  return rc == 0;
}

/* Lot 611: the SUPPLIED password check of the report of an open ( the
   passwordBytesFor of the domain ): R2-R4 answer the 32 padded bytes
   of the password, R5/R6 its raw bytes truncated to 127, the same one
   encoding the empty check and the Dart twin read, so the two can
   never hash a different password. The password never rides the
   answer, only its verdict. */
bool CryptCheckPasswordOf(const EncryptScanInfo& e,
                          const std::string& password, int* user_ok,
                          int* owner_ok, uint8_t* file_key,
                          size_t* file_key_len, int* core_rc = nullptr) {
  static const unsigned char kPdfPad[32] = {
      0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41, 0x64, 0x00, 0x4E,
      0x56, 0xFF, 0xFA, 0x01, 0x08, 0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68,
      0x3E, 0x80, 0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A};
  static const unsigned char kZero = 0;
  unsigned char pw[128];
  size_t pw_len = 0;
  if (e.r < 5) {
    std::memcpy(pw, kPdfPad, sizeof kPdfPad);
    const size_t len =
        password.size() < 32 ? password.size() : 32;
    std::memcpy(pw, password.data(), len);
    pw_len = sizeof kPdfPad;
  } else {
    pw_len = password.size() < 127 ? password.size() : 127;
    std::memcpy(pw, password.data(), pw_len);
  }
  const unsigned char* u_ptr = e.u.empty() ? &kZero : e.u.data();
  const unsigned char* o_ptr = e.o.empty() ? &kZero : e.o.data();
  const unsigned char* ue_ptr = e.ue.empty() ? &kZero : e.ue.data();
  const unsigned char* oe_ptr = e.oe.empty() ? &kZero : e.oe.data();
  const unsigned char* id_ptr = e.id0.empty() ? &kZero : e.id0.data();
  *user_ok = 0;
  *owner_ok = 0;
  *file_key_len = 0;
  const int rc = pdfc_check_password(
      e.scheme, static_cast<int>(e.r), e.length_bytes,
      static_cast<int32_t>(e.p), e.encrypt_metadata ? 1 : 0, u_ptr,
      e.u.size(), o_ptr, e.o.size(), ue_ptr, e.ue.size(), oe_ptr,
      e.oe.size(), id_ptr, e.id0.size(), pw, pw_len, user_ok, owner_ok,
      file_key, file_key_len, 32);
  if (core_rc != nullptr) *core_rc = rc;
  return rc == 0;
}

/* The crypt report of the domain ( the cryptReport of pdf_crypt.dart,
   password empty, the same single check ): the exact key order rides
   the answer, the pool shard and the native channel answer the same
   map. */
void CryptReportJson(const EncryptScanInfo& e, std::string* out,
                     const std::string* password = nullptr) {
  out->clear();
  *out += "{\"scheme\":\"";
  *out += SchemeNameOf(e.scheme);
  *out += "\",\"labelKey\":\"";
  *out += CryptLabelKeyOf(e.scheme);
  *out += "\",\"v\":";
  *out += std::to_string(e.v);
  *out += ",\"r\":";
  *out += std::to_string(e.r);
  *out += ",\"p\":";
  *out += std::to_string(e.p);
  *out += ",\"lengthBits\":";
  *out += std::to_string(static_cast<long long>(e.length_bytes) * 8);
  *out += ",\"encryptMetadata\":";
  *out += e.encrypt_metadata ? "true" : "false";
  *out += ",\"cfm\":\"";
  *out += JsonEscapeText(e.cfm);
  *out += "\",\"filter\":\"";
  *out += JsonEscapeText(e.filter);
  *out += "\",\"certificateLocked\":";
  *out += e.filter != "Standard" ? "true" : "false";
  if (!e.dict_resolved) {
    *out += ",\"dictResolved\":false,\"userEmpty\":false,"
            "\"userValid\":false,\"ownerValid\":false,"
            "\"permsGranted\":[],\"permsDenied\":[]";
    return;
  }
  int user_ok = 0;
  int owner_ok = 0;
  uint8_t file_key[32];
  size_t file_key_len = 0;
  /* Lot 611: the report of an open walks the SUPPLIED password ( the
     cryptReport of the domain ): the user and the owner entries
     validate against it, the empty password keeps its own check so
     the free mode of the panel stays honest, and a report without a
     password pays the empty check alone, exactly the one the trust
     scan answered before. */
  bool checked = false;
  bool user_empty = false;
  if (password != nullptr && !password->empty()) {
    checked = CryptCheckPasswordOf(e, *password, &user_ok, &owner_ok,
                                   file_key, &file_key_len);
    int empty_user_ok = 0;
    int empty_owner_ok = 0;
    uint8_t empty_file_key[32];
    size_t empty_file_key_len = 0;
    CryptCheckEmptyPassword(e, &empty_user_ok, &empty_owner_ok,
                           empty_file_key, &empty_file_key_len);
    user_empty = empty_user_ok != 0;
  } else {
    checked = CryptCheckEmptyPassword(e, &user_ok, &owner_ok, file_key,
                                      &file_key_len);
    user_empty = user_ok != 0;
  }
  const bool user_valid = user_empty || user_ok != 0;
  const bool owner_valid = owner_ok != 0;
  *out += ",\"userEmpty\":";
  *out += user_empty ? "true" : "false";
  *out += ",\"userValid\":";
  *out += user_valid ? "true" : "false";
  *out += ",\"ownerValid\":";
  *out += owner_valid ? "true" : "false";
  long long eff_p = e.p;
  if (checked && file_key_len == 32 && e.perms.size() >= 16) {
    int32_t perms_p = 0;
    int perms_meta = 0;
    if (pdfc_decrypt_perms(file_key, 32, e.perms.data(), e.perms.size(),
                           &perms_p, &perms_meta) == 0) {
      eff_p = perms_p;
      *out += ",\"permsEffective\":";
      *out += std::to_string(static_cast<long long>(perms_p));
      *out += ",\"permsMetadata\":";
      *out += perms_meta != 0 ? "true" : "false";
    }
  }
  static const int kPermissionBits[8] = {3, 4, 5, 6, 9, 10, 11, 12};
  static const char* const kPermissionKeys[8] = {
      "pdf-crypt-p-print",   "pdf-crypt-p-modify", "pdf-crypt-p-copy",
      "pdf-crypt-p-annot",   "pdf-crypt-p-fill",   "pdf-crypt-p-extract",
      "pdf-crypt-p-assemble", "pdf-crypt-p-hqprint"};
  *out += ",\"permsGranted\":[";
  bool first = true;
  for (int k = 0; k < 8; ++k) {
    if ((eff_p & (1ll << (kPermissionBits[k] - 1))) != 0) {
      if (!first) *out += ",";
      first = false;
      *out += "\"";
      *out += kPermissionKeys[k];
      *out += "\"";
    }
  }
  *out += "],\"permsDenied\":[";
  first = true;
  for (int k = 0; k < 8; ++k) {
    if ((eff_p & (1ll << (kPermissionBits[k] - 1))) == 0) {
      if (!first) *out += ",";
      first = false;
      *out += "\"";
      *out += kPermissionKeys[k];
      *out += "\"";
    }
  }
  *out += "]";
}

// The crypt report of one skeleton, 'signed' rides last ( the
// cryptReportOf of the domain ).
void CryptReportOfJson(const std::string& skeleton,
                       const EncryptScanInfo& e, std::string* out,
                       const std::string* password = nullptr) {
  CryptReportJson(e, out, password);
  *out += ",\"signed\":";
  *out += skeleton.find("/ByteRange") != std::string::npos ? "true" : "false";
  *out += "}";
}

/* The docinfo body ( the scanDocInfo of the domain ): the Info fields,
   the markers of the dangerous entries, the crypt report, the exact
   key order of the pool answer. */
std::string DocInfoJsonBody(const std::string& raw, int page_count,
                            const std::string* stored_report = nullptr,
                            const std::string* report_password = nullptr) {
  const std::string title = InfoFieldText(raw, "Title");
  const std::string author = InfoFieldText(raw, "Author");
  const std::string subject = InfoFieldText(raw, "Subject");
  const std::string keywords = InfoFieldText(raw, "Keywords");
  const std::string creator = InfoFieldText(raw, "Creator");
  const std::string producer = InfoFieldText(raw, "Producer");
  const std::string creation_date = InfoFieldText(raw, "CreationDate");
  const std::string mod_date = InfoFieldText(raw, "ModDate");
  const bool navigation = OpenActionsAreDestinations(raw);
  const bool encrypted = raw.find("/Encrypt") != std::string::npos;
  const bool javascript =
      raw.find("/JS") != std::string::npos ||
      raw.find("/JavaScript") != std::string::npos;
  const bool open_action =
      (raw.find("/OpenAction") != std::string::npos && !navigation) ||
      raw.find("/AA") != std::string::npos;
  const bool signature =
      raw.find("/ByteRange") != std::string::npos &&
      raw.find("/Sig") != std::string::npos;
  EncryptScanInfo crypt_scan;
  const bool has_crypt = ParseEncryptOf(raw, std::vector<unsigned char>(),
                                        &crypt_scan);
  std::string body;
  body += "{\"title\":\"";
  body += JsonEscapeText(title);
  body += "\",\"author\":\"";
  body += JsonEscapeText(author);
  body += "\",\"subject\":\"";
  body += JsonEscapeText(subject);
  body += "\",\"keywords\":\"";
  body += JsonEscapeText(keywords);
  body += "\",\"creator\":\"";
  body += JsonEscapeText(creator);
  body += "\",\"producer\":\"";
  body += JsonEscapeText(producer);
  body += "\",\"creationDate\":\"";
  body += JsonEscapeText(creation_date);
  body += "\",\"modDate\":\"";
  body += JsonEscapeText(mod_date);
  body += "\",\"encrypted\":";
  body += encrypted ? "true" : "false";
  body += ",\"javascript\":";
  body += javascript ? "true" : "false";
  body += ",\"openAction\":";
  body += open_action ? "true" : "false";
  body += ",\"openActionNavigation\":";
  body += navigation ? "true" : "false";
  body += ",\"signature\":";
  body += signature ? "true" : "false";
  body += ",\"pageCount\":";
  body += std::to_string(page_count);
  body += ",\"crypt\":";
  if (stored_report != nullptr) {
    body += stored_report->empty() ? "null" : *stored_report;
  } else if (has_crypt) {
    CryptReportOfJson(raw, crypt_scan, &body, report_password);
  } else {
    body += "null";
  }
  body += "}";
  return body;
}

/* The scan window of the trust panel ( the scanWindow of the domain,
   lot 250 ): the whole file while it stays under head plus tail, else
   its head plus its tail ( the trailer rides in the tail, the /Encrypt
   detection of the giant files stays honest ). */
bool ReadTrustScanWindow(const std::string& path, std::string* window) {
  std::ifstream input(path, std::ios::binary);
  if (!input) return false;
  input.seekg(0, std::ios::end);
  const std::streamoff size = input.tellg();
  if (size < 0) return false;
  window->clear();
  if (static_cast<unsigned long long>(size) <=
      static_cast<unsigned long long>(kScanHeadBytes) +
          static_cast<unsigned long long>(kScanTailBytes)) {
    window->resize(static_cast<size_t>(size));
    input.seekg(0, std::ios::beg);
    if (size > 0) {
      input.read(&(*window)[0], size);
    }
    return input.good() || size == 0;
  }
  window->resize(kScanHeadBytes + kScanTailBytes);
  input.seekg(0, std::ios::beg);
  input.read(&(*window)[0], kScanHeadBytes);
  if (!input.good()) return false;
  input.seekg(size - static_cast<std::streamoff>(kScanTailBytes),
              std::ios::beg);
  input.read(&(*window)[kScanHeadBytes], kScanTailBytes);
  return input.good();
}

