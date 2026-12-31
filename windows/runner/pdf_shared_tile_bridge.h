/* C ABI owned by the Windows runner for one unnamed shared tile section.
   Dart receives a lease, never an unowned pixel pointer. */
#ifndef RUNNER_PDF_SHARED_TILE_BRIDGE_H_
#define RUNNER_PDF_SHARED_TILE_BRIDGE_H_

#include "../../native/common/pdf_render_c_api.h"

#if defined(_WIN32)

typedef struct LestangPdfSharedTile LestangPdfSharedTile;

LESTANG_PDF_RENDER_C_EXPORT LestangPdfSharedTile*
LestangPdfSharedTileCreate(unsigned long long pixel_capacity, char* error,
                           int error_capacity);
LESTANG_PDF_RENDER_C_EXPORT void LestangPdfSharedTileDispose(
    LestangPdfSharedTile* tile);
LESTANG_PDF_RENDER_C_EXPORT unsigned long long LestangPdfSharedTileHandle(
    LestangPdfSharedTile* tile);
LESTANG_PDF_RENDER_C_EXPORT void* LestangPdfSharedTileView(
    LestangPdfSharedTile* tile);
LESTANG_PDF_RENDER_C_EXPORT unsigned long long LestangPdfSharedTileViewBytes(
    LestangPdfSharedTile* tile);

// Reserve increments the generation and publishes a reserved header. The
// section is new for each production request, so no stale slot is reused.
LESTANG_PDF_RENDER_C_EXPORT int LestangPdfSharedTileReserve(
    LestangPdfSharedTile* tile, unsigned int request,
    unsigned long long capacity, unsigned int* out_generation, char* error,
    int error_capacity);

// Validate the ready header with an acquire of its interlocked state. The
// returned descriptor names bytes inside the still-owned mapped view.
LESTANG_PDF_RENDER_C_EXPORT int LestangPdfSharedTileReadReady(
    LestangPdfSharedTile* tile, unsigned int request,
    unsigned int generation, LestangPdfTileInfo* out_info, char* error,
    int error_capacity);
LESTANG_PDF_RENDER_C_EXPORT void LestangPdfSharedTileRelease(
    LestangPdfSharedTile* tile);

#endif  // _WIN32
#endif  // RUNNER_PDF_SHARED_TILE_BRIDGE_H_
