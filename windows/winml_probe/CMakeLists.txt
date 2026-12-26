cmake_minimum_required(VERSION 3.21)
project(pdf_ocr_winml_probe LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

find_package(microsoft.windows.ai.machinelearning CONFIG REQUIRED)

add_executable(pdf_ocr_winml_probe
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/pdf_ocr/pdf_ocr_winml_probe.cpp")
target_link_libraries(pdf_ocr_winml_probe PRIVATE
  WindowsML::Api
  WindowsML::OnnxRuntime
  dxgi.lib)

if(MSVC)
  target_compile_options(pdf_ocr_winml_probe PRIVATE /W4 /EHsc)
endif()

add_custom_command(TARGET pdf_ocr_winml_probe POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E copy_if_different
    $<TARGET_RUNTIME_DLLS:pdf_ocr_winml_probe>
    $<TARGET_FILE_DIR:pdf_ocr_winml_probe>
  COMMAND_EXPAND_LISTS
  VERBATIM)


add_executable(pdf_ocr_winml_backend_probe
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/pdf_ocr/pdf_ocr_winml_backend_probe.cpp"
  "${CMAKE_CURRENT_SOURCE_DIR}/../../native/pdf_ocr/pdf_ocr_winml.cpp")
target_link_libraries(pdf_ocr_winml_backend_probe PRIVATE
  WindowsML::Api
  WindowsML::OnnxRuntime
  dxgi.lib)

if(MSVC)
  target_compile_options(pdf_ocr_winml_backend_probe PRIVATE /W4 /WX /EHsc)
endif()

add_custom_command(TARGET pdf_ocr_winml_backend_probe POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E copy_if_different
    $<TARGET_RUNTIME_DLLS:pdf_ocr_winml_backend_probe>
    $<TARGET_FILE_DIR:pdf_ocr_winml_backend_probe>
  COMMAND_EXPAND_LISTS
  VERBATIM)

add_executable(pdf_ocr_winml_dml_api_probe
  "${CMAKE_CURRENT_SOURCE_DIR}/dml_api_probe.cpp")
target_link_libraries(pdf_ocr_winml_dml_api_probe PRIVATE
  WindowsML::Api
  WindowsML::OnnxRuntime)

if(MSVC)
  target_compile_options(pdf_ocr_winml_dml_api_probe PRIVATE /W4 /WX /EHsc)
endif()

add_custom_command(TARGET pdf_ocr_winml_dml_api_probe POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E copy_if_different
    $<TARGET_RUNTIME_DLLS:pdf_ocr_winml_dml_api_probe>
    $<TARGET_FILE_DIR:pdf_ocr_winml_dml_api_probe>
  COMMAND_EXPAND_LISTS
  VERBATIM)

if(WINML_RUNTIME_FILES)
  foreach(probe_target IN ITEMS pdf_ocr_winml_probe pdf_ocr_winml_backend_probe pdf_ocr_winml_dml_api_probe)
    add_custom_command(TARGET ${probe_target} POST_BUILD
      COMMAND ${CMAKE_COMMAND} -E copy_if_different
        ${WINML_RUNTIME_FILES}
        $<TARGET_FILE_DIR:${probe_target}>
      COMMAND_EXPAND_LISTS
      VERBATIM)
  endforeach()
endif()

add_executable(pdf_ocr_winml_appcontainer_probe
  "${CMAKE_CURRENT_SOURCE_DIR}/appcontainer_probe.cpp")
target_link_libraries(pdf_ocr_winml_appcontainer_probe PRIVATE
  userenv.lib
  onecoreuap.lib
  advapi32.lib)
target_compile_definitions(pdf_ocr_winml_appcontainer_probe PRIVATE
  _WIN32_WINNT=0x0A00 WINVER=0x0A00 NOMINMAX)

if(MSVC)
  target_compile_options(pdf_ocr_winml_appcontainer_probe PRIVATE /W4 /WX /EHsc)
endif()
