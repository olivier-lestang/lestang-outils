/* C ABI owned by the Windows runner for reusable unnamed shared tile slots.
   Dart receives a lease, never an unowned pixel pointer. */
#ifndef RUNNER_PDF_SHARED_TILE_BRIDGE_H_
#define RUNNER_PDF_SHARED_TILE_BRIDGE_H_

#include "../../native/common/pdf_render_c_api.h"

#if defined(_WIN32)

typedef struct LestangPdfSharedTile LestangPdfSharedTile;
typedef struct LestangPdfSharedTilePool LestangPdfSharedTilePool;

LESTANG_PDF_RENDER_C_EXPORT LestangPdfSharedTilePool*
LestangPdfSharedTilePoolCreate(unsigned int max_slots,
                               unsigned long long byte_budget, char* error,
                               int error_capacity);
LESTANG_PDF_RENDER_C_EXPORT void LestangPdfSharedTilePoolDispose(
    LestangPdfSharedTilePool* pool);

// Acquire returns status 0 with a lease, status 1 when every slot is busy,
// and status 2 when the requested capacity is outside the pool budget.
LESTANG_PDF_RENDER_C_EXPORT LestangPdfSharedTile*
LestangPdfSharedTilePoolAcquire(LestangPdfSharedTilePool* pool,
                                unsigned long long pixel_capacity,
                                int* out_status, char* error,
                                int error_capacity);

// Standalone lease kept for the native contract tests and small clients.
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
LESTANG_PDF_RENDER_C_EXPORT unsigned int LestangPdfSharedTileSlotId(
    LestangPdfSharedTile* tile);

// Reserve increments the slot generation and publishes a reserved header.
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
