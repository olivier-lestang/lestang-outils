# Native Worker - Refactored Structure

## Overview

The native worker has been refactored from a monolithic main.cpp (6742 lines)
into smaller, focused modules following the Single Responsibility Principle.

## File Structure

### Core Types
- **job_types.h** - Data structures for job parameters (RenderJobParams, ReadJobParams, ImageJobParams)

### CLI Parsing
- **cli_parser.h** - Declarations for command-line and JSON parsing functions
- **cli_parser.cpp** - Implementation of argument parsing and role params parsing

### Role Handlers
- **render_handler.h/cpp** - PDF page rendering using pdfium (Lots 594-599, 609)
- **read_handler.h/cpp** - PDF structure reading: outline, links, text, search, docinfo, signatures, pages (Lots 600-605, 611)
- **image_handler.h/cpp** - Image conversion using stb library (Lot 606)

### XPC Probes (macOS)
- **xpc_probes.h/cpp** - XPC resource probes and diagnostics (Lots 589-595)

### Entry Point
- **main.cpp** - Simplified entry point that delegates to ParseCommandLine and RunJob

## Benefits

1. **Maintainability**: Each file has a single, clear responsibility
2. **Readability**: Files are 100-400 lines instead of 6742 lines
3. **Testability**: Modules can be tested independently
4. **Documentation**: Each module has clear docstrings in English
5. **Modularity**: Easier to add new features or fix bugs

## Migration Notes

The original main.cpp has been split as follows:
- Lines 1-160: Includes and utility functions → cli_parser.cpp
- Lines 162-473: ParseRenderJobParams, ParseReadJobParams → cli_parser.cpp
- Lines 3163-3256: ParseImageJobParams → cli_parser.cpp
- Lines 3294-3690: XPC probes → xpc_probes.cpp
- Lines 3691-4552: Render functions → render_handler.cpp
- Lines 4553-5129: Read functions → read_handler.cpp
- Lines 5130-5391: Network probe → xpc_probes.cpp
- Lines 5392-6742: Image conversion and main() → image_handler.cpp, main.cpp

## Build Integration

Update CMakeLists.txt or Xcode project to include the new source files:
```cmake
add_executable(LestangPdfEditorHelper
  main.cpp
  cli_parser.cpp
  render_handler.cpp
  read_handler.cpp
  image_handler.cpp
  xpc_probes.cpp
)
```
