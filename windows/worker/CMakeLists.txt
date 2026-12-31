cmake_minimum_required(VERSION 3.14)
project(lestang_native_worker LANGUAGES CXX)

# lot 567: standalone Windows compile and self-test of the portable worker.
# This project deliberately has no Flutter dependency and registers no backend
# or role handler. The production AppContainer adapter remains fail-closed.
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

add_executable(LestangPdfEditorWorker
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/worker/main.cpp"
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/worker/job.cpp"
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/worker/job_callback.cpp"
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/worker/job_io.cpp"
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/worker/job_network_callback.cpp"
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/pdf_crypt/pdf_crypt_native.cpp"
)
target_include_directories(LestangPdfEditorWorker PRIVATE
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/pdf_crypt")
target_compile_definitions(LestangPdfEditorWorker PRIVATE
  "NOMINMAX" "_WIN32_WINNT=0x0A00" "WINVER=0x0A00")
target_compile_options(LestangPdfEditorWorker PRIVATE /W4 /WX /wd4100 /EHsc)
set_target_properties(LestangPdfEditorWorker PROPERTIES
  RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/worker"
  RUNTIME_OUTPUT_DIRECTORY_DEBUG "${CMAKE_BINARY_DIR}/worker"
  RUNTIME_OUTPUT_DIRECTORY_PROFILE "${CMAKE_BINARY_DIR}/worker"
  RUNTIME_OUTPUT_DIRECTORY_RELEASE "${CMAKE_BINARY_DIR}/worker")

# Lot 645: the persistent PDF protocol worker is a separate headless process.
# It links no Flutter engine, no Dart VM and no ICU. PDFium is resolved only
# from the explicit path or the pinned bundle beside this executable.
add_executable(LestangPdfWorker
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/pdf_worker/worker_main.cpp"
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/pdf_worker/persistent_pdf_worker.cpp"
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/pdf_worker/file_protocol_json.cpp"
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/pdf_worker/document_open.cpp"
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/pdf_worker/document_reads.cpp"
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/pdf_worker/pdf_jpeg_encoder.cpp"
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/pdf_crypt/pdf_crypt_native.cpp"
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/common/pdf_render_c_api.cpp"
)
target_include_directories(LestangPdfWorker PRIVATE
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/common"
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/pdf_worker")
target_compile_definitions(LestangPdfWorker PRIVATE
  "NOMINMAX" "_WIN32_WINNT=0x0A00" "WINVER=0x0A00")
target_compile_options(LestangPdfWorker PRIVATE /W4 /WX /wd4100 /EHsc)
set_target_properties(LestangPdfWorker PROPERTIES
  RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/worker"
  RUNTIME_OUTPUT_DIRECTORY_DEBUG "${CMAKE_BINARY_DIR}/worker"
  RUNTIME_OUTPUT_DIRECTORY_PROFILE "${CMAKE_BINARY_DIR}/worker"
  RUNTIME_OUTPUT_DIRECTORY_RELEASE "${CMAKE_BINARY_DIR}/worker")
include("${CMAKE_SOURCE_DIR}/../cmake/pdf_worker_runtime.cmake")
lestang_pdf_worker_find_crt(
  LESTANG_PDF_WORKER_CRT_DEBUG LESTANG_PDF_WORKER_CRT_RELEASE)
add_custom_command(TARGET LestangPdfWorker POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E copy_if_different
    "$<$<CONFIG:Debug>:${LESTANG_PDF_WORKER_CRT_DEBUG}>"
    "$<$<NOT:$<CONFIG:Debug>>:${LESTANG_PDF_WORKER_CRT_RELEASE}>"
    $<TARGET_FILE_DIR:LestangPdfWorker>
  COMMAND_EXPAND_LISTS VERBATIM)
