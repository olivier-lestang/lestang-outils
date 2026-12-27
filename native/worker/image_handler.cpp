/* Image handler implementation for image conversion.
   SPDX-License-Identifier: MIT. */
#include "image_handler.h"

#include <cstring>
#include <string>
#include <vector>

#if defined(__APPLE__)
#include "../image_convert/image_convert.h"
#endif

#include "../common/worker_measurement.h"

namespace lestang {
namespace worker {

int ConvertImageFile(const std::string& input_path,
                     const std::string& output_path,
                     const ImageJobParams& image_params,
                     JobResult* outcome) {
  std::string raw;
  if (!ReadWholeFile(input_path, kImageScanBytes, &raw)) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "image_failed",
                           "the input image cannot be read inside the "
                           "64 MiB bound"};
    }
    return 4;
  }
  ImgcProbeResult probe{};
  const int probe_rc = imgc_probe(
      reinterpret_cast<const unsigned char*>(raw.data()),
      static_cast<int>(raw.size()), &probe);
  if (probe_rc == IMGC_ERR_UNSUPPORTED) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "image_unsupported",
                           "the HEIC family rides the HEVC royalty, the "
                           "core never decodes it"};
    }
    return 4;
  }
  if (probe_rc != IMGC_OK) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "image_failed",
                           "the input is not a probeable image"};
    }
    return 4;
  }
  ImgcConvertParams convert{};
  convert.targetFormat = image_params.target_format;
  convert.quality = image_params.quality;
  convert.maxSide = image_params.max_side;
  convert.keepIcc = 1;
  int encoded_len = 0;
  const int plan_rc = imgc_convert(
      reinterpret_cast<const unsigned char*>(raw.data()),
      static_cast<int>(raw.size()), &convert, nullptr, 0, &encoded_len);
  if (plan_rc < 0 || encoded_len <= 0) {
    const char* detail = imgc_last_error();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           plan_rc == IMGC_ERR_NO_CODEC
                               ? "image_no_codec"
                               : "image_failed",
                           std::string("the image core refused the job: ") +
                               (detail == nullptr ? "" : detail)};
    }
    return 4;
  }
  std::vector<unsigned char> encoded(static_cast<size_t>(encoded_len));
  const int convert_rc = imgc_convert(
      reinterpret_cast<const unsigned char*>(raw.data()),
      static_cast<int>(raw.size()), &convert, encoded.data(),
      static_cast<int>(encoded.size()), &encoded_len);
  if (convert_rc != IMGC_OK) {
    const char* detail = imgc_last_error();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "image_failed",
                           std::string("the image core refused the encode: ") +
                               (detail == nullptr ? "" : detail)};
    }
    return 4;
  }
  std::ofstream output(output_path, std::ios::binary);
  output.write(reinterpret_cast<const char*>(encoded.data()),
               static_cast<std::streamsize>(encoded.size()));
  if (!output.good()) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "image_failed",
                           "the converted image cannot be written"};
    }
    return 4;
  }
  if (outcome != nullptr) {
    char message_line[160];
    const int message_written = std::snprintf(
        message_line, sizeof(message_line),
        "converted the image to %s, %dx%d pixels, %d bytes",
        image_params.target_format == 2 ? "png" : "jpeg", probe.width,
        probe.height, encoded_len);
    *outcome = JobResult{0, "",
                         std::string(message_line,
                                     static_cast<size_t>(message_written))};
  }
  return 0;
}

JobResult RunImageJobCallback(const JobRequest& request) {
  ImageJobParams image_params;
  // Empty params keep the jpeg defaults of the import ask; only a
  // present string that the strict parser refuses answers
  // invalid_params.
  if (!request.role_params.empty() &&
      !ParseImageJobParams(request.role_params, &image_params)) {
    return JobResult{lestang::worker::kExitInvalidRequest, "invalid_params",
                     "the role params are not an accepted image request"};
  }
  JobResult outcome;
  const int image_exit = ConvertImageFile(
      request.input_path, request.output_path, image_params, &outcome);
  if (image_exit != 0 && outcome.error_code.empty()) {
    return JobResult{lestang::worker::kExitJobCallbackFailed, "image_failed",
                     "the image handler refused the job"};
  }
  return outcome;
}

// The image role handler registers beside the render and the read
// handlers during static initialization; the other platforms keep the
// role refused.
[[maybe_unused]] const bool g_image_handler_registered =
    lestang::worker::RegisterJobCallbackHandler(
        lestang::sandbox::WorkerRole::kImage, RunImageJobCallback);
#endif

}  // namespace

int main(int argc, char** argv) {
#if defined(__APPLE__)
  if (argc == 2 && std::string(argv[1]) == "--xpc-self-test") {
    return RunXPCSelfTest();
  }
  if (argc == 2 && std::string(argv[1]) == "--xpc-process-probe") {
    return RunXPCProcessProbe();
  }
  if (argc == 2 && std::string(argv[1]) == "--xpc-network-probe") {
    return RunXPCNetworkProbe();
  }
  if (argc == 2 && std::string(argv[1]) == "--xpc-network-external-probe") {
    return RunXPCExternalNetworkProbe();
  }
  if (argc >= 2 && std::string(argv[1]) == "--apply-limits") {
    return RunXPCApplyLimits(argc, argv);
  }
  if (argc >= 4 && std::string(argv[1]) == "--xpc-resource-probe") {
    return RunXPCResourceProbe(argc, argv);
  }
  if (argc >= 8 && std::string(argv[1]) == "--xpc-pdf-render") {
    return RunXPCPdfRender(argc, argv);
  }
#endif
#if !defined(__APPLE__)
  // Fail closed on the other platforms: the pinned pdfium of the macOS
  // documents service has no sibling here yet, so the render command line
  // refuses instead of falling back to any in-process implementation.
  if (argc >= 2 && std::string(argv[1]) == "--xpc-pdf-render") {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_pdf_render\",\"ok\":false,"
                 "\"error\":\"pdfium_backend_unavailable\"}\n");
    return 2;
  }
#endif

  if (argc == 2 && std::string(argv[1]) == "--self-test") {
    const uint8_t input[] = { 'a', 'b', 'c' };
    const uint8_t expected[16] = {
        0x90, 0x01, 0x50, 0x98, 0x3c, 0xd2, 0x4f, 0xb0,
        0xd6, 0x96, 0x3f, 0x7d, 0x28, 0xe1, 0x7f, 0x72};
    uint8_t digest[16]{};
    const int rc = pdfc_md5(input, sizeof(input), digest);
    const bool md5_ok = rc == 0 &&
                        std::memcmp(digest, expected, sizeof(expected)) == 0;

    std::int64_t parsed = -1;
    const bool cli_zero = ParseNonNegative("0", &parsed) && parsed == 0;
    const bool cli_positive =
        ParseNonNegative("1048576", &parsed) && parsed == 1048576;
    const bool cli_negative_refused = !ParseNonNegative("-1", &parsed);
    const bool cli_trailing_refused = !ParseNonNegative("12x", &parsed);
    const bool cli_empty_refused = !ParseNonNegative("", &parsed);
    const bool cli_overflow_refused =
        !ParseNonNegative("999999999999999999999999", &parsed);
    const bool cli_ok = cli_zero && cli_positive && cli_negative_refused &&
                        cli_trailing_refused && cli_empty_refused &&
                        cli_overflow_refused;

    JobRequest self_test_request;
    self_test_request.job_id = "self-test";
    self_test_request.role = lestang::sandbox::WorkerRole::kNetwork;
    self_test_request.input_path = "/tmp/lestang-self-test-input";
    self_test_request.output_path = "/tmp/lestang-self-test-output";
    self_test_request.limits.memory_mib = 1024;
    self_test_request.limits.cpu_seconds = 1;
    self_test_request.limits.max_input_bytes = 0;
    self_test_request.limits.max_processes = 1;
    self_test_request.limits.wall_clock_seconds = 1;
    self_test_request.limits.max_output_bytes = 1024;
    self_test_request.total_ram_mib = 8192;
    std::string validation_error;
    const bool valid_limits = lestang::worker::ValidateJobRequest(
        self_test_request, &validation_error);
    self_test_request.limits.cpu_seconds = -1;
    const bool negative_cpu_refused = !lestang::worker::ValidateJobRequest(
        self_test_request, &validation_error);
    self_test_request.limits.cpu_seconds = 1;
    self_test_request.limits.wall_clock_seconds = -1;
    const bool negative_wall_clock_refused =
        !lestang::worker::ValidateJobRequest(self_test_request,
                                             &validation_error);
    self_test_request.limits.wall_clock_seconds = 1;
    self_test_request.limits.max_output_bytes = -1;
    const bool negative_output_refused = !lestang::worker::ValidateJobRequest(
        self_test_request, &validation_error);
    self_test_request.limits.max_output_bytes = 1024;

    JobRequest invalid_limits = self_test_request;
    invalid_limits.limits.max_input_bytes = -1;
    const bool negative_input_refused = !lestang::worker::ValidateJobRequest(
        invalid_limits, &validation_error);
    invalid_limits = self_test_request;
    invalid_limits.limits.max_processes = -1;
    const bool negative_process_refused = !lestang::worker::ValidateJobRequest(
        invalid_limits, &validation_error);
    invalid_limits = self_test_request;
    invalid_limits.limits.memory_mib = 63;
    const bool low_memory_refused = !lestang::worker::ValidateJobRequest(
        invalid_limits, &validation_error);
    invalid_limits = self_test_request;
    invalid_limits.limits.memory_mib = 65537;
    const bool high_memory_refused = !lestang::worker::ValidateJobRequest(
        invalid_limits, &validation_error);
    invalid_limits = self_test_request;
    invalid_limits.total_ram_mib = -1;
    const bool negative_ram_refused = !lestang::worker::ValidateJobRequest(
        invalid_limits, &validation_error);

    const bool limits_ok = valid_limits && negative_cpu_refused &&
                           negative_wall_clock_refused &&
                           negative_output_refused && negative_input_refused &&
                           negative_process_refused && low_memory_refused &&
                           high_memory_refused && negative_ram_refused;

    JobRequest network_request = self_test_request;
    network_request.job_id = "self-test-network";
    network_request.role = lestang::sandbox::WorkerRole::kNetwork;
    network_request.input_path = "lestang_worker_self_test_input.bin";
    network_request.output_path = "lestang_worker_self_test_output.bin";
    network_request.limits.max_input_bytes = 3;
    network_request.limits.max_output_bytes = 64;
    {
      std::ofstream input_file(network_request.input_path, std::ios::binary);
      input_file.write("abc", 3);
      input_file.close();
    }
    const JobResult network_result =
        lestang::worker::RunJobCallback(network_request);
    std::string network_digest;
    {
      std::ifstream output(network_request.output_path, std::ios::binary);
      char buffer[64]{};
      output.read(buffer, static_cast<std::streamsize>(sizeof(buffer)));
      if (output.gcount() == static_cast<std::streamsize>(sizeof(buffer))) {
        network_digest.assign(buffer, sizeof(buffer));
      }
    }
    std::remove(network_request.input_path.c_str());
    std::remove(network_request.output_path.c_str());
    const bool network_ok =
        lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kNetwork) &&
        network_result.exit_code == 0 &&
        network_digest ==
            "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad";

#if defined(__APPLE__)
    // Lot 596: the render handler is the one activated role handler of the
    // macOS backend. The standalone self-test binary carries no embedded
    // pdfium, so the activated handler answers its honest library refusal
    // instead of rendering; OCR stays absent, the image
    // handler of lot 606 walks its own pin below.
    const bool render_handler_registered =
        lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kRender);
    self_test_request.role = lestang::sandbox::WorkerRole::kRender;
    const JobResult render_refusal =
        lestang::worker::RunJobCallback(self_test_request);
    const bool render_fail_closed =
        render_refusal.exit_code ==
            lestang::worker::kExitJobCallbackFailed &&
        render_refusal.error_code == "pdfium_unavailable";
    const bool hostile_handlers_absent =
        !lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kOcr);
    self_test_request.role = lestang::sandbox::WorkerRole::kOcr;
    const JobResult callback_refusal =
        lestang::worker::RunJobCallback(self_test_request);
    const bool callback_fail_closed =
        callback_refusal.exit_code ==
            lestang::worker::kExitJobCallbackFailed &&
        callback_refusal.error_code == "role_handler_unavailable";
    // Lot 600: the read handler is the second activated role handler
    // of the macOS backend. The standalone self-test binary carries no
    // embedded pdfium, so the handler answers the same honest library
    // refusal as the render handler, through its own kind params.
    const bool read_handler_registered =
        lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kRead);
    self_test_request.role = lestang::sandbox::WorkerRole::kRead;
    self_test_request.role_params = "{\"kind\":\"outline\"}";
    const JobResult read_refusal =
        lestang::worker::RunJobCallback(self_test_request);
    const bool read_fail_closed =
        read_refusal.exit_code ==
            lestang::worker::kExitJobCallbackFailed &&
        read_refusal.error_code == "pdfium_unavailable";
    self_test_request.role_params = "";
    // Lot 606: the image handler is the third activated role handler of
    // the macOS backend. The standalone self-test binary links the
    // vendored image core, but the handler still refuses honestly
    // here: the self-test job names no readable input image, so the
    // read of the input answers the honest image refusal.
    const bool image_handler_registered =
        lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kImage);
    JobRequest image_self_test_request = self_test_request;
    image_self_test_request.role = lestang::sandbox::WorkerRole::kImage;
    image_self_test_request.role_params = "{\"format\":\"jpeg\"}";
    image_self_test_request.input_path =
        "/tmp/lestang-self-test-image-absent";
    const JobResult image_refusal =
        lestang::worker::RunJobCallback(image_self_test_request);
    const bool image_fail_closed =
        image_refusal.exit_code ==
            lestang::worker::kExitJobCallbackFailed &&
        image_refusal.error_code == "image_failed";
    const bool callbacks_ok = render_handler_registered &&
                              render_fail_closed &&
                              hostile_handlers_absent && callback_fail_closed &&
                              read_handler_registered && read_fail_closed &&
                              image_handler_registered && image_fail_closed;
    // Lot 606: the vendored image core rides the standalone binary of
    // the macOS self-test with the stb subset of the helper build: the
    // synthetic pixels walk the encode, the probe and the convert of
    // the real core, and a WebP header answers the honest no_codec
    // refusal of the capability macros, so the parity with the smoke
    // of the image_convert module stays pinned.
    ImgcConvertParams encode_params{};
    encode_params.targetFormat = 2;  // png
    encode_params.quality = 90;
    int png_len = 0;
    std::vector<unsigned char> rgb(static_cast<size_t>(16 * 12 * 3), 0);
    for (int y = 0; y < 12; ++y) {
      for (int x = 0; x < 16; ++x) {
        const size_t at = (static_cast<size_t>(y) * 16 + x) * 3;
        rgb[at] = static_cast<unsigned char>(x * 16);
        rgb[at + 1] = static_cast<unsigned char>(y * 21);
        rgb[at + 2] = 0x80;
      }
    }
    int encode_rc = imgc_encode_rgb(rgb.data(), 16, 12, 16 * 3,
                                   &encode_params, nullptr, 0, &png_len);
    if (encode_rc > 0) png_len = encode_rc;
    std::vector<unsigned char> png_bytes;
    if (png_len > 0) {
      png_bytes.resize(static_cast<size_t>(png_len));
      encode_rc = imgc_encode_rgb(rgb.data(), 16, 12, 16 * 3,
                                  &encode_params, png_bytes.data(),
                                  static_cast<int>(png_bytes.size()),
                                  &png_len);
    }
    ImgcProbeResult png_probe{};
    const bool png_probe_ok =
        encode_rc == IMGC_OK && !png_bytes.empty() &&
        imgc_probe(png_bytes.data(), static_cast<int>(png_bytes.size()),
                   &png_probe) == IMGC_OK &&
        png_probe.format == 2 && png_probe.width == 16 &&
        png_probe.height == 12;
    ImgcConvertParams jpeg_params{};
    jpeg_params.targetFormat = 1;  // jpeg
    jpeg_params.quality = 90;
    int jpeg_len = 0;
    int jpeg_rc = imgc_convert(png_bytes.data(),
                               static_cast<int>(png_bytes.size()),
                               &jpeg_params, nullptr, 0, &jpeg_len);
    if (jpeg_rc > 0) jpeg_len = jpeg_rc;
    std::vector<unsigned char> jpeg_bytes;
    if (jpeg_len > 0) {
      jpeg_bytes.resize(static_cast<size_t>(jpeg_len));
      jpeg_rc = imgc_convert(png_bytes.data(),
                             static_cast<int>(png_bytes.size()),
                             &jpeg_params, jpeg_bytes.data(),
                             static_cast<int>(jpeg_bytes.size()),
                             &jpeg_len);
    }
    const bool jpeg_convert_ok =
        jpeg_rc == IMGC_OK && jpeg_bytes.size() >= 3 &&
        jpeg_bytes[0] == 0xFF && jpeg_bytes[1] == 0xD8 &&
        jpeg_bytes[2] == 0xFF;
    const unsigned char webp_header[] = {
        'R', 'I', 'F', 'F', 0, 0, 0, 0, 'W', 'E', 'B', 'P',
        'V', 'P', '8', ' '};
    int webp_len = 0;
    const bool webp_no_codec_ok =
        imgc_convert(webp_header,
                     static_cast<int>(sizeof(webp_header)), &jpeg_params,
                     nullptr, 0, &webp_len) == IMGC_ERR_NO_CODEC;
    const bool image_scan_ok =
        png_probe_ok && jpeg_convert_ok && webp_no_codec_ok;
#else
    const bool hostile_handlers_absent =
        !lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kRender) &&
        !lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kOcr) &&
        !lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kImage) &&
        !lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kRead);
    self_test_request.role = lestang::sandbox::WorkerRole::kRender;
    const JobResult callback_refusal =
        lestang::worker::RunJobCallback(self_test_request);
    const bool callback_fail_closed =
        callback_refusal.exit_code ==
            lestang::worker::kExitJobCallbackFailed &&
        callback_refusal.error_code == "role_handler_unavailable";
    const bool callbacks_ok = hostile_handlers_absent && callback_fail_closed;
    const bool image_scan_ok = true;
#endif
    // Lot 597: the strict role params parser answers its accepted and
    // refused shapes on every platform; the empty defaults keep the lot
    // 596 render behavior and the channel route validates the same
    // ranges before the job is scheduled. Lot 598: the annotations flag
    // rides the same parser and its shapes walk the same self-test.
    RenderJobParams accepted_params;
    const bool params_defaults_ok =
        ParseRenderJobParams("{}", &accepted_params) &&
        accepted_params.page == 1 && accepted_params.dpi == 150;
    const bool params_full_ok =
        ParseRenderJobParams("{\"page\":3,\"dpi\":200}", &accepted_params) &&
        accepted_params.page == 3 && accepted_params.dpi == 200;
    const bool params_order_ok =
        ParseRenderJobParams("{\"dpi\":72,\"page\":2}", &accepted_params) &&
        accepted_params.page == 2 && accepted_params.dpi == 72;
    const bool params_refused =
        !ParseRenderJobParams("{\"page\":0}", &accepted_params) &&
        !ParseRenderJobParams("{\"dpi\":9}", &accepted_params) &&
        !ParseRenderJobParams("{\"page\":1,\"dpi\":150,\"extra\":1}",
                              &accepted_params) &&
        !ParseRenderJobParams("not json", &accepted_params) &&
        !ParseRenderJobParams("{\"page\":1.5}", &accepted_params);
    // Lot 598: the annotations flag rides the same strict parser: the two
    // literals are accepted in any order beside the numbers, a duplicate,
    // a number or any other spelling is a refusal.
    const bool params_annot_true_ok =
        ParseRenderJobParams("{\"page\":2,\"annotations\":true}",
                             &accepted_params) &&
        accepted_params.page == 2 && accepted_params.annotations;
    const bool params_annot_false_ok =
        ParseRenderJobParams("{\"annotations\":false}", &accepted_params) &&
        !accepted_params.annotations;
    const bool params_annot_refused =
        !ParseRenderJobParams("{\"annotations\":yes}", &accepted_params) &&
        !ParseRenderJobParams("{\"annotations\":1}", &accepted_params) &&
        !ParseRenderJobParams(
            "{\"annotations\":true,\"annotations\":false}", &accepted_params);
    // Lot 599: the opening secret never rides the role params JSON, the
    // strict parser keeps refusing a password key.
    const bool params_password_refused =
        !ParseRenderJobParams("{\"password\":\"secret\"}", &accepted_params);
    // Lot 609: the crop of the visible area rides the same strict parser
    // ( ADR 0017 ): four display-point numbers, the decimals the scalar
    // keys still refuse ride the crop alone, a duplicate, a negative, an
    // oversized number, a fifth number or a missing bracket is a refusal.
    const bool params_crop_ok =
        ParseRenderJobParams(
            "{\"page\":2,\"crop\":[10.5,20.25,300.0,144.75]}",
            &accepted_params) &&
        accepted_params.page == 2 && accepted_params.has_crop &&
        accepted_params.crop[0] == 10.5 &&
        accepted_params.crop[1] == 20.25 &&
        accepted_params.crop[2] == 300.0 &&
        accepted_params.crop[3] == 144.75;
    const bool params_crop_plain_ok =
        ParseRenderJobParams("{\"crop\":[0,0,595,842]}", &accepted_params) &&
        accepted_params.has_crop && accepted_params.crop[0] == 0 &&
        accepted_params.crop[2] == 595;
    const bool params_crop_refused =
        !ParseRenderJobParams("{\"crop\":[10.5,20,300]}", &accepted_params) &&
        !ParseRenderJobParams("{\"crop\":[1,2,3,4,5]}", &accepted_params) &&
        !ParseRenderJobParams("{\"crop\":[-1,2,3,4]}", &accepted_params) &&
        !ParseRenderJobParams("{\"crop\":[1,2,3,10000001]}",
                              &accepted_params) &&
        !ParseRenderJobParams(
            "{\"crop\":[1,2,3,4],\"crop\":[5,6,7,8]}", &accepted_params) &&
        !ParseRenderJobParams("{\"crop\":[1,2,3.]}", &accepted_params) &&
        !ParseRenderJobParams("{\"crop\":\"1,2,3,4\"}", &accepted_params);
    const bool render_params_ok =
        params_defaults_ok && params_full_ok && params_order_ok &&
        params_refused && params_annot_true_ok && params_annot_false_ok &&
        params_annot_refused && params_password_refused && params_crop_ok &&
        params_crop_plain_ok && params_crop_refused;
    // Lot 600: the strict read params parser answers its accepted and
    // refused shapes on every platform: one kind string alone, the
    // accepted kinds ( the text kind names its page since lot 601 ),
    // anything else is a refusal.
    ReadJobParams accepted_read_params;
    const bool read_params_outline_ok =
        ParseReadJobParams("{\"kind\":\"outline\"}", &accepted_read_params) &&
        accepted_read_params.kind == "outline";
    const bool read_params_links_ok =
        ParseReadJobParams("{\"kind\":\"links\"}", &accepted_read_params) &&
        accepted_read_params.kind == "links";
    // Lot 601: the text kind names its page, the strict integer of the
    // render parser.
    const bool read_params_text_ok =
        ParseReadJobParams("{\"kind\":\"text\",\"page\":5}",
                           &accepted_read_params) &&
        accepted_read_params.kind == "text" &&
        accepted_read_params.page == 5;
    // Lot 602: the search kind names its query, one strict string of
    // the password bound.
    const bool read_params_search_ok =
        ParseReadJobParams("{\"kind\":\"search\",\"query\":\"abc\"}",
                           &accepted_read_params) &&
        accepted_read_params.kind == "search" &&
        accepted_read_params.query == "abc";
    // Lot 603: the docinfo kind names the trust scan, no page and no
    // query rides it.
    const bool read_params_docinfo_ok =
        ParseReadJobParams("{\"kind\":\"docinfo\"}", &accepted_read_params) &&
        accepted_read_params.kind == "docinfo";
    // Lot 605: the signatures kind names the signature read, the
    // trusted fingerprints ride it alone: a strict array of at most 64
    // lowercase hex strings of 64 characters, the empty array names
    // the ask without a trust list.
    const bool read_params_signatures_ok =
        ParseReadJobParams("{\"kind\":\"signatures\"}",
                           &accepted_read_params) &&
        accepted_read_params.kind == "signatures" &&
        accepted_read_params.trusted.empty() &&
        ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":[\"198a4fa1ff5d80c36862291f4be0fbc527c1fa02a449e9d032213553eb93ebde\"]}",
            &accepted_read_params) &&
        accepted_read_params.trusted.size() == 1 &&
        accepted_read_params.trusted[0] == "198a4fa1ff5d80c36862291f4be0fbc527c1fa02a449e9d032213553eb93ebde";
    // Lot 611: the pages kind names the open ask alone, the page,
    // the query and the trusted list keep refusing it.
    const bool read_params_pages_ok =
        ParseReadJobParams("{\"kind\":\"pages\"}", &accepted_read_params) &&
        accepted_read_params.kind == "pages";
    std::string trusted_65_json = "[";
    for (int ti = 0; ti < 65; ++ti) {
      if (ti > 0) trusted_65_json += ",";
      trusted_65_json += "\"198a4fa1ff5d80c36862291f4be0fbc527c1fa02a449e9d032213553eb93ebde\"";
    }
    trusted_65_json += "]";
    const bool read_params_refused =
        !ParseReadJobParams("{}", &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"text\"}", &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"text\",\"page\":0}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"text\",\"page\":\"5\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"text\",\"page\":5.5}",
                            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"text\",\"page\":5,\"page\":6}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"text\",\"page\":5,\"dpi\":150}",
            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"docinfo\",\"page\":2}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"docinfo\",\"query\":\"a\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"outline\",\"kind\":\"links\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":1}", &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"outline\",\"page\":2}",
                            &accepted_read_params) &&
        // Lot 602: the search kind refuses every shape but its own
        // strict query string.
        !ParseReadJobParams("{\"kind\":\"search\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"search\",\"query\":\"\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"search\",\"query\":\"" +
                std::string(1025, 'a') + "\"}",
            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"search\",\"query\":5}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"search\",\"query\":\"a\\b\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"search\",\"query\":\"a\",\"query\":\"b\"}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"search\",\"query\":\"a\",\"page\":2}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"text\",\"page\":5,\"query\":\"a\"}",
            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"outline\",\"query\":\"a\"}",
                            &accepted_read_params) &&
        // Lot 605: the signatures kind refuses the keys of the other
        // reads, the trusted list stays the strict hex of the
        // signatures kind alone.
        !ParseReadJobParams("{\"kind\":\"signatures\",\"page\":2}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"signatures\",\"query\":\"a\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":\"" +
                std::string(64, 'a') + "\"}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":[\"abc\"]}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":[\"" +
                std::string(63, 'a') + "\"]}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":[\"" +
                std::string(65, 'a') + "\"]}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":[\"" +
                std::string(64, 'A') + "\"]}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":" + trusted_65_json +
                "}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":[],\"trusted\":[]}",
            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"docinfo\",\"trusted\":[]}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"outline\",\"trusted\":[]}",
                            &accepted_read_params) &&
        // Lot 611: the pages kind refuses the keys of the other
        // reads, the open ask names its kind alone.
        !ParseReadJobParams("{\"kind\":\"pages\",\"page\":2}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"pages\",\"query\":\"a\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"pages\",\"trusted\":[]}",
                            &accepted_read_params) &&
        !ParseReadJobParams("not json", &accepted_read_params);
    // The render parser never accepts a kind key and the read parser
    // accepts a page for the text kind and a query for the search kind
    // alone: the roles stay isolated.
    const bool read_params_isolated =
        !ParseRenderJobParams("{\"kind\":\"outline\"}", &accepted_params) &&
        !ParseReadJobParams("{\"page\":2}", &accepted_read_params) &&
        !ParseReadJobParams("{\"query\":\"a\"}", &accepted_read_params);
    // Lot 602: the search fold twins the Dart fold of the reader domain
    // ( text_search.dart ) on every platform: the accents fold to their
    // base letters, the case folds, the whitespace runs collapse, a
    // hit walks back to the exact code units, the merged rects keep
    // the bands of the characters.
    const FoldedText folded_heritage =
        FoldForSearch(Utf8ToUnits("H\xC3\xA9" "ritage"));
    bool search_fold_heritage_ok = folded_heritage.text.size() == 8;
    const unsigned int heritage_units[8] = {'h', 'e', 'r', 'i',
                                            't', 'a', 'g', 'e'};
    for (size_t hu = 0; hu < folded_heritage.text.size() && hu < 8; ++hu) {
      if (folded_heritage.text[hu] != heritage_units[hu]) {
        search_fold_heritage_ok = false;
      }
    }
    bool search_fold_map_ok = true;
    for (size_t hm = 0; hm < folded_heritage.map.size(); ++hm) {
      if (folded_heritage.map[hm] != static_cast<int>(hm)) {
        search_fold_map_ok = false;
      }
    }
    const FoldedText folded_probe_page =
        FoldForSearch(Utf8ToUnits("Lestang probe text.  A second "
                                  "Lestang line."));
    const FoldedText folded_probe_query =
        FoldForSearch(Utf8ToUnits(" Lestang "));
    const std::vector<SearchHitRange> probe_hits =
        FindHits(folded_probe_page, folded_probe_query);
    const bool search_find_ok = probe_hits.size() == 2 &&
                                probe_hits[0].start == 0 &&
                                probe_hits[0].length == 7 &&
                                probe_hits[1].start == 30 &&
                                probe_hits[1].length == 7;
    std::vector<SearchRect> probe_rects;
    probe_rects.push_back(SearchRect{0.0, 700.0, 10.0, 710.0});
    probe_rects.push_back(SearchRect{11.0, 700.0, 20.0, 710.0});
    probe_rects.push_back(SearchRect{30.0, 650.0, 40.0, 660.0});
    const std::vector<SearchRect> probe_merged = MergeRects(probe_rects);
    const bool search_merge_ok = probe_merged.size() == 2 &&
                                 probe_merged[0].left == 30.0 &&
                                 probe_merged[0].right == 40.0 &&
                                 probe_merged[1].left == 0.0 &&
                                 probe_merged[1].right == 20.0 &&
                                 probe_merged[1].top == 700.0 &&
                                 probe_merged[1].bottom == 710.0;
    const bool search_helpers_ok = search_fold_heritage_ok &&
                                  search_fold_map_ok && search_find_ok &&
                                  search_merge_ok;
    const bool read_params_ok = read_params_outline_ok &&
                                read_params_links_ok &&
                                read_params_text_ok &&
                                read_params_search_ok &&
                                read_params_docinfo_ok &&
                                read_params_signatures_ok &&
                                read_params_pages_ok &&
                                read_params_refused && read_params_isolated &&
                                search_helpers_ok;
    // Lot 606: the strict image params parser answers its accepted and
    // refused shapes on every platform: the defaults keep the jpeg of
    // the import ask, the quality and the maxSide ride their pinned
    // ranges, and the service validates the same shapes before the job
    // is scheduled.
    ImageJobParams accepted_image_params;
    const bool image_params_defaults_ok =
        ParseImageJobParams("{}", &accepted_image_params) &&
        accepted_image_params.target_format == 1 &&
        accepted_image_params.quality == 90 &&
        accepted_image_params.max_side == 0;
    const bool image_params_full_ok =
        ParseImageJobParams(
            "{\"format\":\"png\",\"quality\":75,\"maxSide\":1024}",
            &accepted_image_params) &&
        accepted_image_params.target_format == 2 &&
        accepted_image_params.quality == 75 &&
        accepted_image_params.max_side == 1024;
    const bool image_params_order_ok =
        ParseImageJobParams("{\"maxSide\":512,\"format\":\"jpeg\"}",
                            &accepted_image_params) &&
        accepted_image_params.target_format == 1 &&
        accepted_image_params.max_side == 512;
    const bool image_params_refused =
        !ParseImageJobParams("{\"format\":\"webp\"}",
                             &accepted_image_params) &&
        !ParseImageJobParams("{\"quality\":0}", &accepted_image_params) &&
        !ParseImageJobParams("{\"quality\":101}",
                             &accepted_image_params) &&
        !ParseImageJobParams("{\"maxSide\":10001}",
                             &accepted_image_params) &&
        !ParseImageJobParams("{\"format\":\"jpeg\",\"extra\":1}",
                             &accepted_image_params) &&
        !ParseImageJobParams("not json", &accepted_image_params) &&
        !ParseImageJobParams("{\"format\":\"jpeg\",\"format\":\"png\"}",
                             &accepted_image_params) &&
        !ParseImageJobParams("{\"quality\":1.5}",
                             &accepted_image_params);
    const bool image_params_ok =
        image_params_defaults_ok && image_params_full_ok &&
        image_params_order_ok && image_params_refused;
    // Lot 603: the trust scan pins its parity on every platform: the
    // Info fields ( the last dictionary wins, the octal and the hex
    // escapes, the strict UTF-8 pass of the naive producers ), the
    // shared decoder ( the byte order marks, the unmarked UTF-16, the
    // latin1 floor and the WinAnsi glyphs of the C1 slot ), the
    // navigation verdict of the open actions, the skeleton ( the
    // content of a stream dies at its declared boundary, the markers
    // inside never answer ), the inflate export ( a real zlib stream
    // decodes, garbage refuses ), the /Encrypt parse and its report
    // ( the short entries refuse the empty password, the declared /P
    // answers the permissions, the exact key order rides ) and the
    // exact body the channel answers.
    const std::string docinfo_field_raw =
        "1 0 obj << /Title (Old) >> endobj "
        "10 0 obj << /Title (Lestang \\160\\162obe) "
        "/Producer <4C657374616E6720776f726b6572> /Author (\xC3\xA9) >> "
        "endobj";
    const bool docinfo_field_ok =
        InfoFieldText(docinfo_field_raw, "Title") == "Lestang probe" &&
        InfoFieldText(docinfo_field_raw, "Producer") == "Lestang worker" &&
        InfoFieldText(docinfo_field_raw, "Author") == "\xC3\xA9" &&
        InfoFieldText(docinfo_field_raw, "Subject").empty();
    const unsigned char docinfo_bom_be[4] = {0xFE, 0xFF, 0x00, 'L'};
    const unsigned char docinfo_unmarked_le[4] = {'a', 0x00, 'b', 0x00};
    const unsigned char docinfo_latin1_floor[1] = {0xE9};
    const unsigned char docinfo_c1_glyph[1] = {0x80};
    const unsigned char docinfo_utf8_pair[2] = {0xC3, 0xA9};
    const std::vector<unsigned char> docinfo_bom_be_bytes(
        docinfo_bom_be, docinfo_bom_be + 4);
    const std::vector<unsigned char> docinfo_unmarked_le_bytes(
        docinfo_unmarked_le, docinfo_unmarked_le + 4);
    const std::vector<unsigned char> docinfo_latin1_floor_bytes(
        docinfo_latin1_floor, docinfo_latin1_floor + 1);
    const std::vector<unsigned char> docinfo_c1_glyph_bytes(
        docinfo_c1_glyph, docinfo_c1_glyph + 1);
    const std::vector<unsigned char> docinfo_utf8_pair_bytes(
        docinfo_utf8_pair, docinfo_utf8_pair + 2);
    const bool docinfo_decode_ok =
        DecodePdfTextBytes(docinfo_bom_be_bytes) == "L" &&
        DecodePdfTextBytes(docinfo_unmarked_le_bytes) == "ab" &&
        DecodePdfTextBytes(docinfo_latin1_floor_bytes) == "\xC3\xA9" &&
        DecodePdfTextBytes(docinfo_c1_glyph_bytes) == "\xE2\x82\xAC" &&
        DecodePdfTextBytes(docinfo_utf8_pair_bytes) == "\xC3\xA9";
    const std::string docinfo_nav_raw =
        "3 0 obj << /OpenAction [5 0 R /Fit] >> endobj "
        "5 0 obj [/Fit] endobj";
    const std::string docinfo_nav_ref_raw =
        "3 0 obj << /OpenAction 7 0 R >> endobj 7 0 obj [/Fit] endobj";
    const std::string docinfo_nav_launch_raw =
        "<< /OpenAction << /S /Launch >> >>";
    const bool docinfo_nav_ok =
        OpenActionsAreDestinations(docinfo_nav_raw) &&
        OpenActionsAreDestinations(docinfo_nav_ref_raw) &&
        !OpenActionsAreDestinations(docinfo_nav_launch_raw);
    const std::string docinfo_skeleton_raw =
        "1 0 obj << /Length 20 >> stream\n/JS /OpenAction\nendstream tail";
    const bool docinfo_skeleton_ok =
        PdfSkeletonOf(docinfo_skeleton_raw) ==
        "1 0 obj << /Length 20 >> streamtream tail";
    const unsigned char docinfo_zlib_vector[71] = {
        120, 156, 51, 52, 80, 48, 80, 200, 79, 202, 82, 176, 177, 81, 208,
        15, 201, 44, 201, 73, 85, 208, 240, 73, 45, 46, 73, 204, 75, 87,
        40, 40, 202, 79, 74, 213, 84, 208, 15, 40, 202, 79, 41, 77, 78,
        45, 66, 200, 148, 231, 23, 101, 167, 22, 105, 42, 216, 217, 41,
        164, 230, 165, 228, 39, 101, 1, 0, 22, 42, 23, 39};
    uint8_t* docinfo_inflated = nullptr;
    size_t docinfo_inflated_len = 0;
    const bool docinfo_inflate_ok =
        pdfc_inflate(docinfo_zlib_vector, sizeof docinfo_zlib_vector,
                     &docinfo_inflated, &docinfo_inflated_len, 1024) == 0 &&
        docinfo_inflated != nullptr &&
        docinfo_inflated_len == 71 &&
        std::string(reinterpret_cast<const char*>(docinfo_inflated),
                    docinfo_inflated_len) ==
            "10 0 obj << /Title (Lestang probe) /Producer "
            "(Lestang worker) >> endobj";
    pdfc_free(docinfo_inflated);
    uint8_t* docinfo_garbage = nullptr;
    size_t docinfo_garbage_len = 0;
    const unsigned char docinfo_refuse_vector[4] = {1, 2, 3, 4};
    const bool docinfo_inflate_refused =
        pdfc_inflate(docinfo_refuse_vector, sizeof docinfo_refuse_vector,
                     &docinfo_garbage, &docinfo_garbage_len, 1024) == 1;
    pdfc_free(docinfo_garbage);
    const std::string docinfo_encrypt_raw =
        "trailer << /Size 11 /Encrypt << /Filter /Standard /V 2 /R 3 "
        "/Length 128 /P -44 /O <0102> /U <0304> >> /ID [<AABBCCDD>] >>";
    EncryptScanInfo docinfo_encrypt;
    const unsigned char docinfo_id0_want[4] = {0xAA, 0xBB, 0xCC, 0xDD};
    const bool docinfo_encrypt_ok =
        ParseEncryptOf(docinfo_encrypt_raw, std::vector<unsigned char>(),
                       &docinfo_encrypt) &&
        docinfo_encrypt.filter == "Standard" &&
        docinfo_encrypt.v == 2 && docinfo_encrypt.r == 3 &&
        docinfo_encrypt.p == -44 &&
        docinfo_encrypt.length_bytes == 16 &&
        docinfo_encrypt.scheme == 2 &&
        docinfo_encrypt.u.size() == 2 && docinfo_encrypt.o.size() == 2 &&
        docinfo_encrypt.id0.size() == 4 &&
        std::equal(docinfo_encrypt.id0.begin(), docinfo_encrypt.id0.end(),
                   docinfo_id0_want);
    std::string docinfo_crypt_json;
    CryptReportOfJson(docinfo_encrypt_raw, docinfo_encrypt,
                     &docinfo_crypt_json);
    const bool docinfo_report_ok =
        docinfo_encrypt_ok &&
        docinfo_crypt_json ==
            "{\"scheme\":\"rc4_128\",\"labelKey\":\"pdf-crypt-rc4-128\","
            "\"v\":2,\"r\":3,\"p\":-44,\"lengthBits\":128,"
            "\"encryptMetadata\":true,\"cfm\":\"\","
            "\"filter\":\"Standard\",\"certificateLocked\":false,"
            "\"userEmpty\":false,\"userValid\":false,"
            "\"ownerValid\":false,\"permsGranted\":["
            "\"pdf-crypt-p-print\",\"pdf-crypt-p-copy\","
            "\"pdf-crypt-p-fill\",\"pdf-crypt-p-extract\","
            "\"pdf-crypt-p-assemble\",\"pdf-crypt-p-hqprint\"],"
            "\"permsDenied\":[\"pdf-crypt-p-modify\","
            "\"pdf-crypt-p-annot\"],\"signed\":false}";
    // Lot 611: the report of an open walks the SUPPLIED password: the
    // toy dictionary of the scan keeps its refusal verdicts ( a wrong
    // password validates nothing ), the exact key order stays pinned
    // and the empty check keeps its own answer for the free mode.
    std::string docinfo_crypt_password_json;
    const std::string docinfo_report_password("secret");
    CryptReportOfJson(docinfo_encrypt_raw, docinfo_encrypt,
                       &docinfo_crypt_password_json,
                       &docinfo_report_password);
    const bool docinfo_password_report_ok =
        docinfo_crypt_password_json ==
            "{\"scheme\":\"rc4_128\",\"labelKey\":\"pdf-crypt-rc4-128\","
            "\"v\":2,\"r\":3,\"p\":-44,\"lengthBits\":128,"
            "\"encryptMetadata\":true,\"cfm\":\"\","
            "\"filter\":\"Standard\",\"certificateLocked\":false,"
            "\"userEmpty\":false,\"userValid\":false,"
            "\"ownerValid\":false,\"permsGranted\":"
            "[\"pdf-crypt-p-print\",\"pdf-crypt-p-copy\","
            "\"pdf-crypt-p-fill\",\"pdf-crypt-p-extract\","
            "\"pdf-crypt-p-assemble\",\"pdf-crypt-p-hqprint\"],"
            "\"permsDenied\":[\"pdf-crypt-p-modify\","
            "\"pdf-crypt-p-annot\"],\"signed\":false}";
    const std::string docinfo_body_raw =
        "1 0 obj << /Title (Lestang probe) /Producer (Lestang worker) >> "
        "endobj trailer << /Size 11 /Root 1 0 R /Info 10 0 R >>";
    const bool docinfo_body_ok =
        DocInfoJsonBody(docinfo_body_raw, 1) ==
            "{\"title\":\"Lestang probe\",\"author\":\"\","
            "\"subject\":\"\",\"keywords\":\"\",\"creator\":\"\","
            "\"producer\":\"Lestang worker\",\"creationDate\":\"\","
            "\"modDate\":\"\",\"encrypted\":false,"
            "\"javascript\":false,\"openAction\":false,"
            "\"openActionNavigation\":false,\"signature\":false,"
            "\"pageCount\":1,\"crypt\":null}" &&
        DocInfoJsonBody(docinfo_nav_launch_raw, 0) ==
            "{\"title\":\"\",\"author\":\"\",\"subject\":\"\","
            "\"keywords\":\"\",\"creator\":\"\",\"producer\":\"\","
            "\"creationDate\":\"\",\"modDate\":\"\","
            "\"encrypted\":false,\"javascript\":false,"
            "\"openAction\":true,\"openActionNavigation\":false,"
            "\"signature\":false,\"pageCount\":0,\"crypt\":null}";
    // Lot 604: the signature core walks the fixed parity vectors of
    // tools/ci/sig_vector_gen.py, the same bytes the Dart twin test
    // pins: the positive verdict ( the signer, the issuer, the dates,
    // the fingerprint the trust list carries ), and the refusals of a
    // tampered document, a corrupted signature, a broken chain, an
    // expired window, a bundle without certificates, a dictionary that
    // lies about its range, a CMS that lies about its bytes.
    const std::vector<uint8_t> sig_doc = BytesOfHex(
        "4c657374616e67207369676e61747572652070617269747920766563746f7220"
        "3630343a200000000000746865206e61746976652077616c6b20747275737473"
        "206e6f206f6e652e747261696c696e67206279746573206f7574736964652074"
        "68652072616e6765");
    const std::vector<uint8_t> sig_cms = BytesOfHex(
        "3082036d06092a864886f70d010702a082035e3082035a3021020101310f300d"
        "06096086480165030402010500300b06092a864886f70d010701a082023f3082"
        "011c3081c7a003020102020102300d06092a864886f70d01010b050030173115"
        "301306035504030c0c4c657374616e6720526f6f74301e170d32363031303130"
        "30303030305a170d3237303130313030303030305a3017311530130603550403"
        "0c0c4c657374616e67204c656166305c300d06092a864886f70d010101050003"
        "4b0030480241009286155f940e07528f19144800238f81eed0a1bffc2d3695d6"
        "753b1a320cdc5ce880093a7d7547c7d644fb73db25d117e7cc6fa9f4b795c0bd"
        "00e4c3cdc764290203010001300d06092a864886f70d01010b050003410010e3"
        "90f5859487efc090909bff4cd872c4d9cb867a3854d7fd031e33c0eea3f58245"
        "0257de02a0ba78512536ad7da8966677a527736830453beed6e1be40bcda3082"
        "011b3081c6a003020102020101300d06092a864886f70d01010b050030173115"
        "301306035504030c0c4c657374616e6720526f6f74301e170d32363031303130"
        "30303030305a170d3237303130313030303030305a3017311530130603550403"
        "0c0c4c657374616e6720526f6f74305b300d06092a864886f70d010101050003"
        "4a003047024075e2c9ef633279b5daa3039f66488e97aa66ffe23a90187305b8"
        "283f59a0633c9c7a813dab3ab431ca6b9e277cabb2e0c2831e973671fe9bea3b"
        "d87e075bd8db0203010001300d06092a864886f70d01010b05000341001b7b7c"
        "61a6e6c2f9df9b303ab58c327f4ddb749a5c7c4b6216b61c37436d04cffe093d"
        "05d79c1793507645d12c384749351b57e3890540ec717f7457adf0c6a73181f1"
        "3081ee020101301c30173115301306035504030c0c4c657374616e6720526f6f"
        "74020102300d06096086480165030402010500a06b301a06092a864886f70d01"
        "0903310d300b06092a864886f70d010701301c06092a864886f70d010905310f"
        "170d3236303631353132303030305a302f06092a864886f70d01090431220420"
        "843a4123a3bfd2c00d9a79839adbdc7a2c425d817f83086540deac75db5a3f71"
        "300d06092a864886f70d01010b050004401758d678f80168d39e7aea54ef4f9d"
        "29c3d41d7fd611d3238c7f86ebd3260fcba927400f40ce7e88077c76068ebd21"
        "e07abef8b10d1120798dacdc1f6f80fa7a");
    const std::vector<uint8_t> sig_cms_nocerts = BytesOfHex(
        "3082012a06092a864886f70d010702a082011b308201173021020101310f300d"
        "06096086480165030402010500300b06092a864886f70d0107013181f13081ee"
        "020101301c30173115301306035504030c0c4c657374616e6720526f6f740201"
        "02300d06096086480165030402010500a06b301a06092a864886f70d01090331"
        "0d300b06092a864886f70d010701301c06092a864886f70d010905310f170d32"
        "36303631353132303030305a302f06092a864886f70d01090431220420843a41"
        "23a3bfd2c00d9a79839adbdc7a2c425d817f83086540deac75db5a3f71300d06"
        "092a864886f70d01010b050004401758d678f80168d39e7aea54ef4f9d29c3d4"
        "1d7fd611d3238c7f86ebd3260fcba927400f40ce7e88077c76068ebd21e07abe"
        "f8b10d1120798dacdc1f6f80fa7a");
    const std::vector<uint8_t> sig_cms_garbage = BytesOfHex("3082000100");
    const std::vector<int64_t> sig_br = {0, 37, 42, 30};
    const std::vector<int64_t> sig_br_short = {0, 37, 42};
    const std::vector<int64_t> sig_br_lying = {0, 37, 42, 900};
    const std::vector<std::string> sig_trusted = {"198a4fa1ff5d80c36862291f4be0fbc527c1fa02a449e9d032213553eb93ebde"};
    const std::vector<std::string> sig_untrusted;
    const SignatureVerdict sig_positive = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br,
        sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size(), sig_trusted,
        1782864000);
    const bool sig_positive_ok =
        sig_positive.valid && sig_positive.reason == "ok" &&
        sig_positive.trusted &&
        sig_positive.signer == "CN=Lestang Leaf" &&
        sig_positive.issuer == "CN=Lestang Root" &&
        sig_positive.not_before_iso == "2026-01-01T00:00:00.000Z" &&
        sig_positive.not_after_iso == "2027-01-01T00:00:00.000Z" &&
        sig_positive.signed_at_iso == "2026-06-15T12:00:00.000Z" &&
        sig_positive.fingerprint == "198a4fa1ff5d80c36862291f4be0fbc527c1fa02a449e9d032213553eb93ebde";
    const SignatureVerdict sig_untrusted_verdict = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br,
        sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size(), sig_untrusted,
        1782864000);
    const bool sig_untrusted_ok = sig_untrusted_verdict.valid &&
                                  !sig_untrusted_verdict.trusted;
    std::vector<uint8_t> sig_doc_tampered = sig_doc;
    sig_doc_tampered[0] ^= 1;
    const SignatureVerdict sig_digest = SignatureVerifyOf(
        sig_doc_tampered.empty() ? NULL : &sig_doc_tampered[0],
        sig_doc_tampered.size(), sig_br,
        sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size(), sig_untrusted,
        1782864000);
    const bool sig_tampered_ok = !sig_digest.valid &&
                                 sig_digest.reason == "digest";
    std::vector<uint8_t> sig_cms_broken = sig_cms;
    sig_cms_broken[sig_cms_broken.size() - 1] ^= 0xff;
    const SignatureVerdict sig_broken = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br,
        sig_cms_broken.empty() ? NULL : &sig_cms_broken[0],
        sig_cms_broken.size(), sig_untrusted, 1782864000);
    const bool sig_broken_ok = !sig_broken.valid &&
                               sig_broken.reason == "signature";
    /* the chain: the root certificate rides second in the bundle, the
       last byte of its DER walks the signature it left */
    CmsBundle sig_bundle;
    const bool sig_bundle_ok =
        CmsParse(sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size(),
                 &sig_bundle) &&
        sig_bundle.certs.size() == 2;
    std::vector<uint8_t> sig_cms_chain = sig_cms;
    if (sig_bundle_ok) {
      const size_t root_at = (size_t)(sig_bundle.certs[1].der -
                                      (sig_cms.empty() ? NULL : &sig_cms[0]));
      sig_cms_chain[root_at + sig_bundle.certs[1].der_len - 1] ^= 0xff;
    }
    const SignatureVerdict sig_chain = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br,
        sig_cms_chain.empty() ? NULL : &sig_cms_chain[0],
        sig_cms_chain.size(), sig_untrusted, 1782864000);
    const bool sig_chain_ok = sig_bundle_ok && !sig_chain.valid &&
                              sig_chain.reason == "chain";
    const SignatureVerdict sig_expired = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br,
        sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size(), sig_untrusted,
        1798761601);
    const bool sig_expired_ok = !sig_expired.valid &&
                               sig_expired.reason == "expired";
    const SignatureVerdict sig_nocert = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br,
        sig_cms_nocerts.empty() ? NULL : &sig_cms_nocerts[0],
        sig_cms_nocerts.size(), sig_untrusted, 1782864000);
    const bool sig_nocert_ok = !sig_nocert.valid &&
                               sig_nocert.reason == "no-cert";
    const SignatureVerdict sig_badsig = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br_short,
        sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size(), sig_untrusted,
        1782864000);
    const bool sig_badsig_ok = !sig_badsig.valid &&
                               sig_badsig.reason == "bad-sig-dict";
    const SignatureVerdict sig_badcms = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br,
        sig_cms_garbage.empty() ? NULL : &sig_cms_garbage[0],
        sig_cms_garbage.size(), sig_untrusted, 1782864000);
    const bool sig_badcms_ok = !sig_badcms.valid &&
                               sig_badcms.reason == "bad-cms";
    const SignatureVerdict sig_lying = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br_lying,
        sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size(), sig_untrusted,
        1782864000);
    const bool sig_lying_ok = !sig_lying.valid && sig_lying.reason == "error";
    /* Lot 605: the raw walk pins its route on every platform: the mini
       PDF answers its /Sig dictionary, a /ByteRange inside a stream
       stays invisible, a short ByteRange walks on and a walk over its
       dictionary budget answers the honest over-budget refusal. */
    const std::string sig_route_pdf =
        "%PDF-1.4\n1 0 obj\n<< /Type /Sig /ByteRange [0 37 42 30] "
        "/Contents <" +
        HexOf(sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size()) +
        "> /Reason (probe) >>\nendobj\ntrailer << /Size 2 /Root 1 0 R >>";
    std::vector<RawSigDict> sig_route_dicts;
    const bool sig_route_walk_ok =
        ReadRawSignatures(sig_route_pdf, &sig_route_dicts) ==
            RawSigWalk::kOk &&
        sig_route_dicts.size() == 1 &&
        sig_route_dicts[0].byte_range == sig_br &&
        sig_route_dicts[0].cms == sig_cms;
    const std::string sig_route_stream =
        "%PDF-1.4\n1 0 obj\n<< >>\nstream\n/ByteRange [0 37 42 30] "
        "/Contents <303030303030>\nendstream\nendobj\n";
    std::vector<RawSigDict> sig_stream_dicts;
    const bool sig_route_stream_ok =
        ReadRawSignatures(sig_route_stream, &sig_stream_dicts) ==
            RawSigWalk::kOk &&
        sig_stream_dicts.empty();
    const std::string sig_route_short =
        "%PDF-1.4\n1 0 obj\n<< /Type /Sig /ByteRange [0 37 42] /Contents "
        "<3030> >>\nendobj\n";
    std::vector<RawSigDict> sig_short_dicts;
    const bool sig_route_short_ok =
        ReadRawSignatures(sig_route_short, &sig_short_dicts) ==
            RawSigWalk::kOk &&
        sig_short_dicts.empty();
    std::string sig_route_17 = "%PDF-1.4\n";
    for (int si = 0; si < 17; ++si) {
      sig_route_17 += "1 0 obj\n<< /Type /Sig /ByteRange [0 37 42 30] "
                      "/Contents <303030303030> >>\nendobj\n";
    }
    std::vector<RawSigDict> sig_over_dicts;
    const bool sig_route_over_ok =
        ReadRawSignatures(sig_route_17, &sig_over_dicts) ==
        RawSigWalk::kOverBudget;
    const bool signature_scan_ok =
        sig_positive_ok && sig_untrusted_ok && sig_tampered_ok &&
        sig_broken_ok && sig_chain_ok && sig_expired_ok && sig_nocert_ok &&
        sig_badsig_ok && sig_badcms_ok && sig_lying_ok &&
        sig_route_walk_ok && sig_route_stream_ok && sig_route_short_ok &&
        sig_route_over_ok;
    const bool docinfo_scan_ok =
        docinfo_field_ok && docinfo_decode_ok && docinfo_nav_ok &&
        docinfo_skeleton_ok && docinfo_inflate_ok &&
        docinfo_inflate_refused && docinfo_encrypt_ok && docinfo_report_ok &&
        docinfo_password_report_ok && docinfo_body_ok;
    const bool ok =
        md5_ok && cli_ok && limits_ok && callbacks_ok && network_ok &&
        render_params_ok && read_params_ok && image_params_ok &&
        docinfo_scan_ok && signature_scan_ok && image_scan_ok;
    std::fprintf(stderr,
                 R"json({"event":"worker_self_test","core":"pdf_crypt_md5","cli_limits":%s,"resource_limits":%s,"role_handlers":%s,"role_params":%s,"read_params":%s,"image_params":%s,"docinfo_scan":%s,"signature_scan":%s,"image_scan":%s,"network_handler":%s,"ok":%s}
)json",
                 cli_ok ? "true" : "false",
                 limits_ok ? "true" : "false",
                 callbacks_ok ? "true" : "false",
                 render_params_ok ? "true" : "false",
                 read_params_ok ? "true" : "false",
                 image_params_ok ? "true" : "false",
                 docinfo_scan_ok ? "true" : "false",
                 signature_scan_ok ? "true" : "false",
                 image_scan_ok ? "true" : "false",
                 network_ok ? "true" : "false",
                 ok ? "true" : "false");
    return ok ? 0 : 1;
  }

  JobRequest request;
  std::string result_json_path;
  bool have_role = false;

  // Lot 605: a refusal of the argument walk answers through the
  // structured result file as soon as --result-json is known, so the
  // service reports the honest refusal instead of a bare result_missing.
  // A refusal that fires before the option is parsed keeps the empty
  // default and writes nothing.
  for (int i = 1; i < argc; ++i) {
    const std::string argument = argv[i];
    if (argument == "--help" || argument == "-h") {
      PrintUsage();
      return 0;
    }

    const auto next_value = [&]() -> const char* {
      if (i + 1 >= argc) return nullptr;
      return argv[++i];
    };
    const char* value = next_value();
    if (value == nullptr) {
      const JobResult result{
          lestang::worker::kExitInvalidRequest,
          "invalid_request",
          "missing value for command-line option"};
      return EmitRefusal(request, result, result_json_path);
    }

    if (argument == "--job-id") {
      request.job_id = value;
    } else if (argument == "--role") {
      if (!lestang::worker::ParseJobRole(value, &request.role)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "role must be render, read, ocr, image or network"};
        return EmitRefusal(request, result, result_json_path);
      }
      have_role = true;
    } else if (argument == "--build-mode") {
      if (!lestang::worker::ParseBuildMode(
              value, &request.build_mode)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "build_mode must be debug, profile or release"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--total-ram-mib") {
      if (!ParseNonNegative(value, &request.total_ram_mib)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "total_ram_mib must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--result-json") {
      result_json_path = value;
    } else if (argument == "--input") {
      request.input_path = value;
    } else if (argument == "--output") {
      request.output_path = value;
    } else if (argument == "--memory-mib") {
      if (!ParseNonNegative(value, &request.limits.memory_mib)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "memory_mib must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--cpu-seconds") {
      if (!ParseNonNegative(value, &request.limits.cpu_seconds)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "cpu_seconds must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--max-input-bytes") {
      if (!ParseNonNegative(value, &request.limits.max_input_bytes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_input_bytes must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--max-output-bytes") {
      if (!ParseNonNegative(value, &request.limits.max_output_bytes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_output_bytes must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--max-processes") {
      if (!ParseNonNegative(value, &request.limits.max_processes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_processes must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--wall-clock-seconds") {
      if (!ParseNonNegative(value, &request.limits.wall_clock_seconds)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "wall_clock_seconds must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--password-file") {
      // Lot 599: the opening secret of the document never rides the
      // command line, the service writes it into the per-job password
      // file and the worker reads it here. A missing file, a failed
      // read or an oversized secret is a refusal; the file leaves with
      // the job directory of the service.


}  // namespace worker
}  // namespace lestang
