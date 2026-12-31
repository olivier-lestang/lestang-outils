/* Strict bounded JSON for the confined native file protocol.
   SPDX-License-Identifier: MIT. */
#ifndef LESTANG_NATIVE_PDF_WORKER_FILE_PROTOCOL_JSON_H
#define LESTANG_NATIVE_PDF_WORKER_FILE_PROTOCOL_JSON_H

#include <cstddef>
#include <cstdint>
#include <map>
#include <string>
#include <vector>

namespace lestang::pdf_worker::protocol {

constexpr std::size_t kMaxRequestBytes = 1024u * 1024u;
constexpr std::size_t kMaxJsonDepth = 32u;
constexpr std::size_t kMaxJsonElements = 4096u;

struct Value {
  enum class Type { kNull, kBool, kNumber, kString, kArray, kObject };

  Type type = Type::kNull;
  bool boolean = false;
  double number = 0.0;
  bool integer = false;
  std::int64_t integer_value = 0;
  std::string string;
  std::vector<Value> array;
  std::map<std::string, Value> object;

  Value* Find(const std::string& key);
  const Value* Find(const std::string& key) const;
};

bool ValidUtf8(const std::string& text);

// Parses exactly one UTF-8 JSON value. Duplicate object keys, invalid Unicode,
// non-finite numbers, excessive depth and trailing content are refusals.
bool ParseJson(const std::string& text, Value* out, std::string* error);

// Returns an integer only when the JSON token had integer syntax and fits the
// requested C++ int. A rounded double never silently becomes an identifier.
bool IntegerValue(const Value* value, int* out);

std::string JsonEscape(const std::string& value);
std::string JsonString(const std::string& value);

}  // namespace lestang::pdf_worker::protocol

#endif  // LESTANG_NATIVE_PDF_WORKER_FILE_PROTOCOL_JSON_H
