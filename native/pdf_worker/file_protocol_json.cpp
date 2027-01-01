#include "file_protocol_json.h"

#include <cmath>
#include <limits>
#include <locale>
#include <sstream>
#include <utility>

namespace lestang::pdf_worker::protocol {
namespace {

bool IsValidUtf8(const std::string& text) {
  std::size_t i = 0;
  while (i < text.size()) {
    const unsigned char first = static_cast<unsigned char>(text[i]);
    if (first <= 0x7f) {
      ++i;
      continue;
    }
    std::size_t length = 0;
    std::uint32_t codepoint = 0;
    std::uint32_t minimum = 0;
    if (first >= 0xc2 && first <= 0xdf) {
      length = 2;
      codepoint = first & 0x1f;
      minimum = 0x80;
    } else if (first >= 0xe0 && first <= 0xef) {
      length = 3;
      codepoint = first & 0x0f;
      minimum = 0x800;
    } else if (first >= 0xf0 && first <= 0xf4) {
      length = 4;
      codepoint = first & 0x07;
      minimum = 0x10000;
    } else {
      return false;
    }
    if (i + length > text.size()) return false;
    for (std::size_t j = 1; j < length; ++j) {
      const unsigned char next = static_cast<unsigned char>(text[i + j]);
      if ((next & 0xc0) != 0x80) return false;
      codepoint = (codepoint << 6) | (next & 0x3f);
    }
    if (codepoint < minimum || codepoint > 0x10ffff ||
        (codepoint >= 0xd800 && codepoint <= 0xdfff)) {
      return false;
    }
    i += length;
  }
  return true;
}

void AppendUtf8(std::uint32_t codepoint, std::string* out) {
  if (codepoint <= 0x7f) {
    out->push_back(static_cast<char>(codepoint));
  } else if (codepoint <= 0x7ff) {
    out->push_back(static_cast<char>(0xc0 | (codepoint >> 6)));
    out->push_back(static_cast<char>(0x80 | (codepoint & 0x3f)));
  } else if (codepoint <= 0xffff) {
    out->push_back(static_cast<char>(0xe0 | (codepoint >> 12)));
    out->push_back(static_cast<char>(0x80 | ((codepoint >> 6) & 0x3f)));
    out->push_back(static_cast<char>(0x80 | (codepoint & 0x3f)));
  } else {
    out->push_back(static_cast<char>(0xf0 | (codepoint >> 18)));
    out->push_back(static_cast<char>(0x80 | ((codepoint >> 12) & 0x3f)));
    out->push_back(static_cast<char>(0x80 | ((codepoint >> 6) & 0x3f)));
    out->push_back(static_cast<char>(0x80 | (codepoint & 0x3f)));
  }
}

int HexDigit(char value) {
  if (value >= '0' && value <= '9') return value - '0';
  if (value >= 'a' && value <= 'f') return value - 'a' + 10;
  if (value >= 'A' && value <= 'F') return value - 'A' + 10;
  return -1;
}

class Parser {
 public:
  explicit Parser(const std::string& text) : text_(text) {}

  bool Parse(Value* out) {
    if (!ParseValue(out, 0)) return false;
    SkipWhitespace();
    if (pos_ != text_.size()) return Fail("trailing JSON content");
    return true;
  }

  const std::string& error() const { return error_; }

 private:
  bool Fail(const std::string& message) {
    if (error_.empty()) {
      error_ = message + " at byte " + std::to_string(pos_);
    }
    return false;
  }

  void SkipWhitespace() {
    while (pos_ < text_.size()) {
      const char c = text_[pos_];
      if (c != ' ' && c != '\t' && c != '\r' && c != '\n') break;
      ++pos_;
    }
  }

  bool Consume(char expected) {
    if (pos_ >= text_.size() || text_[pos_] != expected) {
      return Fail(std::string("expected '") + expected + "'");
    }
    ++pos_;
    return true;
  }

  bool ParseValue(Value* out, std::size_t depth) {
    if (depth > kMaxJsonDepth) return Fail("JSON depth exceeds the bound");
    SkipWhitespace();
    if (pos_ >= text_.size()) return Fail("missing JSON value");
    const char c = text_[pos_];
    if (c == '{') return ParseObject(out, depth);
    if (c == '[') return ParseArray(out, depth);
    if (c == '"') {
      out->type = Value::Type::kString;
      return ParseString(&out->string);
    }
    if (c == 't') return ParseLiteral("true", Value::Type::kBool, true, out);
    if (c == 'f') return ParseLiteral("false", Value::Type::kBool, false, out);
    if (c == 'n') return ParseLiteral("null", Value::Type::kNull, false, out);
    if (c == '-' || (c >= '0' && c <= '9')) return ParseNumber(out);
    return Fail("invalid JSON value");
  }

  bool ParseLiteral(const char* literal, Value::Type type, bool boolean,
                    Value* out) {
    const std::string word(literal);
    if (text_.compare(pos_, word.size(), word) != 0) {
      return Fail("invalid JSON literal");
    }
    pos_ += word.size();
    out->type = type;
    out->boolean = boolean;
    return true;
  }

  bool ParseHex4(std::uint32_t* out) {
    if (pos_ + 4 > text_.size()) return Fail("short Unicode escape");
    std::uint32_t value = 0;
    for (int i = 0; i < 4; ++i) {
      const int digit = HexDigit(text_[pos_]);
      if (digit < 0) return Fail("invalid Unicode escape");
      value = (value << 4) | static_cast<std::uint32_t>(digit);
      ++pos_;
    }
    *out = value;
    return true;
  }

  bool ParseString(std::string* out) {
    if (!Consume('"')) return false;
    out->clear();
    while (pos_ < text_.size()) {
      const unsigned char c = static_cast<unsigned char>(text_[pos_++]);
      if (c == '"') return true;
      if (c < 0x20) return Fail("unescaped control byte in JSON string");
      if (c != '\\') {
        out->push_back(static_cast<char>(c));
        continue;
      }
      if (pos_ >= text_.size()) return Fail("short JSON escape");
      const char escaped = text_[pos_++];
      switch (escaped) {
        case '"': out->push_back('"'); break;
        case '\\': out->push_back('\\'); break;
        case '/': out->push_back('/'); break;
        case 'b': out->push_back('\b'); break;
        case 'f': out->push_back('\f'); break;
        case 'n': out->push_back('\n'); break;
        case 'r': out->push_back('\r'); break;
        case 't': out->push_back('\t'); break;
        case 'u': {
          std::uint32_t codepoint = 0;
          if (!ParseHex4(&codepoint)) return false;
          if (codepoint >= 0xd800 && codepoint <= 0xdbff) {
            if (pos_ + 2 > text_.size() || text_[pos_] != '\\' ||
                text_[pos_ + 1] != 'u') {
              return Fail("high surrogate without its low surrogate");
            }
            pos_ += 2;
            std::uint32_t low = 0;
            if (!ParseHex4(&low)) return false;
            if (low < 0xdc00 || low > 0xdfff) {
              return Fail("invalid low surrogate");
            }
            codepoint = 0x10000 + ((codepoint - 0xd800) << 10) +
                        (low - 0xdc00);
          } else if (codepoint >= 0xdc00 && codepoint <= 0xdfff) {
            return Fail("low surrogate without its high surrogate");
          }
          AppendUtf8(codepoint, out);
          break;
        }
        default: return Fail("unknown JSON escape");
      }
      if (out->size() > kMaxRequestBytes) {
        return Fail("JSON string exceeds the bound");
      }
    }
    return Fail("unterminated JSON string");
  }

  bool ParseNumber(Value* out) {
    const std::size_t start = pos_;
    if (text_[pos_] == '-') ++pos_;
    if (pos_ >= text_.size()) return Fail("short JSON number");
    if (text_[pos_] == '0') {
      ++pos_;
      if (pos_ < text_.size() && text_[pos_] >= '0' && text_[pos_] <= '9') {
        return Fail("leading zero in JSON number");
      }
    } else if (text_[pos_] >= '1' && text_[pos_] <= '9') {
      while (pos_ < text_.size() && text_[pos_] >= '0' &&
             text_[pos_] <= '9') {
        ++pos_;
      }
    } else {
      return Fail("invalid JSON number");
    }
    if (pos_ < text_.size() && text_[pos_] == '.') {
      ++pos_;
      const std::size_t digits = pos_;
      while (pos_ < text_.size() && text_[pos_] >= '0' &&
             text_[pos_] <= '9') {
        ++pos_;
      }
      if (digits == pos_) return Fail("empty JSON fraction");
    }
    if (pos_ < text_.size() &&
        (text_[pos_] == 'e' || text_[pos_] == 'E')) {
      ++pos_;
      if (pos_ < text_.size() &&
          (text_[pos_] == '+' || text_[pos_] == '-')) {
        ++pos_;
      }
      const std::size_t digits = pos_;
      while (pos_ < text_.size() && text_[pos_] >= '0' &&
             text_[pos_] <= '9') {
        ++pos_;
      }
      if (digits == pos_) return Fail("empty JSON exponent");
    }
    if (pos_ - start > 128) return Fail("JSON number exceeds the bound");
    const std::string raw = text_.substr(start, pos_ - start);
    std::istringstream stream(raw);
    stream.imbue(std::locale::classic());
    double number = 0.0;
    stream >> number;
    if (!stream || stream.peek() != std::char_traits<char>::eof() ||
        !std::isfinite(number)) {
      return Fail("non-finite or invalid JSON number");
    }
    out->type = Value::Type::kNumber;
    out->number = number;
    out->integer = raw.find_first_of(".eE") == std::string::npos;
    if (out->integer) {
      std::istringstream integer_stream(raw);
      integer_stream.imbue(std::locale::classic());
      std::int64_t integer = 0;
      integer_stream >> integer;
      if (integer_stream &&
          integer_stream.peek() == std::char_traits<char>::eof()) {
        out->integer_value = integer;
      } else {
        out->integer = false;
      }
    }
    return true;
  }

  bool ParseArray(Value* out, std::size_t depth) {
    if (!Consume('[')) return false;
    out->type = Value::Type::kArray;
    out->array.clear();
    SkipWhitespace();
    if (pos_ < text_.size() && text_[pos_] == ']') {
      ++pos_;
      return true;
    }
    while (pos_ < text_.size()) {
      if (out->array.size() >= kMaxJsonElements) {
        return Fail("JSON array exceeds the bound");
      }
      Value element;
      if (!ParseValue(&element, depth + 1)) return false;
      out->array.push_back(std::move(element));
      SkipWhitespace();
      if (pos_ < text_.size() && text_[pos_] == ']') {
        ++pos_;
        return true;
      }
      if (!Consume(',')) return false;
    }
    return Fail("unterminated JSON array");
  }

  bool ParseObject(Value* out, std::size_t depth) {
    if (!Consume('{')) return false;
    out->type = Value::Type::kObject;
    out->object.clear();
    SkipWhitespace();
    if (pos_ < text_.size() && text_[pos_] == '}') {
      ++pos_;
      return true;
    }
    while (pos_ < text_.size()) {
      if (out->object.size() >= kMaxJsonElements) {
        return Fail("JSON object exceeds the bound");
      }
      SkipWhitespace();
      std::string key;
      if (!ParseString(&key)) return false;
      SkipWhitespace();
      if (!Consume(':')) return false;
      Value value;
      if (!ParseValue(&value, depth + 1)) return false;
      if (!out->object.emplace(key, std::move(value)).second) {
        return Fail("duplicate JSON object key");
      }
      SkipWhitespace();
      if (pos_ < text_.size() && text_[pos_] == '}') {
        ++pos_;
        return true;
      }
      if (!Consume(',')) return false;
    }
    return Fail("unterminated JSON object");
  }

  const std::string& text_;
  std::size_t pos_ = 0;
  std::string error_;
};

}  // namespace

Value* Value::Find(const std::string& key) {
  if (type != Type::kObject) return nullptr;
  const auto found = object.find(key);
  return found == object.end() ? nullptr : &found->second;
}

const Value* Value::Find(const std::string& key) const {
  if (type != Type::kObject) return nullptr;
  const auto found = object.find(key);
  return found == object.end() ? nullptr : &found->second;
}

bool ValidUtf8(const std::string& text) { return IsValidUtf8(text); }

bool ParseJson(const std::string& text, Value* out, std::string* error) {
  if (out == nullptr) return false;
  *out = Value{};
  if (error != nullptr) error->clear();
  if (text.size() > kMaxRequestBytes) {
    if (error != nullptr) *error = "JSON request exceeds the byte bound";
    return false;
  }
  if (!IsValidUtf8(text)) {
    if (error != nullptr) *error = "JSON request is not valid UTF-8";
    return false;
  }
  Parser parser(text);
  if (!parser.Parse(out)) {
    if (error != nullptr) *error = parser.error();
    return false;
  }
  return true;
}

bool IntegerValue(const Value* value, int* out) {
  if (value == nullptr || out == nullptr ||
      value->type != Value::Type::kNumber || !value->integer ||
      value->integer_value < std::numeric_limits<int>::min() ||
      value->integer_value > std::numeric_limits<int>::max()) {
    return false;
  }
  *out = static_cast<int>(value->integer_value);
  return true;
}

std::string JsonEscape(const std::string& value) {
  static const char kHex[] = "0123456789abcdef";
  std::string out;
  out.reserve(value.size() + 8);
  for (const unsigned char c : value) {
    switch (c) {
      case '"': out += "\\\""; break;
      case '\\': out += "\\\\"; break;
      case '\b': out += "\\b"; break;
      case '\f': out += "\\f"; break;
      case '\n': out += "\\n"; break;
      case '\r': out += "\\r"; break;
      case '\t': out += "\\t"; break;
      default:
        if (c < 0x20) {
          out += "\\u00";
          out.push_back(kHex[(c >> 4) & 0x0f]);
          out.push_back(kHex[c & 0x0f]);
        } else {
          out.push_back(static_cast<char>(c));
        }
    }
  }
  return out;
}

std::string JsonString(const std::string& value) {
  return "\"" + JsonEscape(value) + "\"";
}

}  // namespace lestang::pdf_worker::protocol
