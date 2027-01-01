// Lightweight read parameter types for the persistent worker adapter.
// The original headless worker gets the same definitions from core.inc.
struct RenderJobParams {
  int page = 1;
  int dpi = 150;
  double scale = 0.0;
  bool has_scale = false;
  bool annotations = false;
  std::string password;
  std::uint64_t crypt_session = 0;
  std::string ciphertext_path;
  std::string crypt_report_json;
  bool persistent_open = false;
  double crop[4] = {0.0, 0.0, 0.0, 0.0};
  bool has_crop = false;
};

struct ReadJobParams {
  std::string kind;
  int page = 0;
  std::string query;
  std::vector<std::string> trusted;
};
