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
