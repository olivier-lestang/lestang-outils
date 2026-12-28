// Fragment of native/worker/main.cpp: portable image-route parameter parsing.
//
// Textually included inside the anonymous namespace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.
// Lot 606: the image parameters of the native image route. The image
// role names its target format ( jpeg or png ) and, optionally, the
// encode quality of 1 to 100 ( the import default of the cahier des
// charges is 90 ) and the maxSide ceiling of the shrink ( 0 keeps the
// native size, the core never upscales ). The same strictness rides
// here as the render parser: a compact JSON object, a duplicate key, a
// decimal, a wrong type or an unknown name is a refusal. The parser is
// portable: the standalone self-test of every platform pins its
// accepted and refused shapes.
struct ImageJobParams {
  int target_format = 1;  // ImgcFormat: 1 jpeg, 2 png
  int quality = 90;
  int max_side = 0;
};

bool ParseImageJobParams(const std::string& text, ImageJobParams* params) {
  if (params == nullptr) return false;
  ImageJobParams parsed;
  size_t i = 0;
  const auto skip_spaces = [&]() {
    while (i < text.size() && (text[i] == ' ' || text[i] == '\t' ||
                               text[i] == '\n' || text[i] == '\r')) {
      ++i;
    }
  };
  skip_spaces();
  if (i >= text.size() || text[i] != '{') return false;
  ++i;
  skip_spaces();
  bool have_format = false;
  bool have_quality = false;
  bool have_max_side = false;
  if (i < text.size() && text[i] == '}') {
    ++i;
  } else {
    for (;;) {
      skip_spaces();
      if (i >= text.size() || text[i] != '"') return false;
      ++i;
      const size_t key_start = i;
      while (i < text.size() && text[i] != '"') {
        // Escapes are not part of the accepted key alphabet.
        if (text[i] == '\\') return false;
        ++i;
      }
      if (i >= text.size()) return false;
      const std::string key = text.substr(key_start, i - key_start);
      ++i;
      skip_spaces();
      if (i >= text.size() || text[i] != ':') return false;
      ++i;
      skip_spaces();
      if (key == "format") {
        // Lot 606: the two first-party targets of the tool ride the
        // format key, a strict string without an escape, any other
        // spelling is a refusal.
        if (have_format || i >= text.size() || text[i] != '"') return false;
        ++i;
        const size_t value_start = i;
        while (i < text.size() && text[i] != '"') {
          if (text[i] == '\\') return false;
          ++i;
        }
        if (i >= text.size()) return false;
        const std::string format =
            text.substr(value_start, i - value_start);
        ++i;
        if (format == "jpeg") {
          parsed.target_format = 1;
        } else if (format == "png") {
          parsed.target_format = 2;
        } else {
          return false;
        }
        have_format = true;
      } else if (key == "quality" || key == "maxSide") {
        const size_t digits_start = i;
        if (i < text.size() && text[i] == '-') ++i;
        const size_t number_end = i;
        while (i < text.size() && text[i] >= '0' && text[i] <= '9') ++i;
        if (i == number_end || i - digits_start > 6) return false;
        const long value =
            std::strtol(text.substr(digits_start, i - digits_start).c_str(),
                        nullptr, 10);
        if (key == "quality") {
          if (have_quality || value < 1 || value > 100) return false;
          parsed.quality = static_cast<int>(value);
          have_quality = true;
        } else {
          if (have_max_side || value < 0 || value > 10000) return false;
          parsed.max_side = static_cast<int>(value);
          have_max_side = true;
        }
      } else {
        return false;
      }
      skip_spaces();
      if (i >= text.size()) return false;
      if (text[i] == ',') {
        ++i;
        continue;
      }
      if (text[i] == '}') {
        ++i;
        break;
      }
      return false;
    }
  }
  skip_spaces();
  if (i != text.size()) return false;
  *params = parsed;
  return true;
}


