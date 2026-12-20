# lib/image_convert ( the facade of the conversion tool, the lots 515 to 521 )

The Dart facade of the image conversion tool: the plan, the
formats and the resize modes live here, the pixels never do. The
sandboxed worker ( `lib/core/os_sandbox/image_worker_main.dart` )
decodes and encodes through the native core of
`native/image_convert` ( see its README ), the source bytes never
reach the UI process.

## Layout

    lib/image_convert/
      image_convert_client.dart   the formats, the modes, the honest refusals
      image_convert_plan.dart     the pure plan the options build

The five encode targets answer the menu ( JPEG, PNG, WebP, AVIF,
JPEG XL ), the honest refusal of the core answers on the row of
its file ( a codec that still waits for its lot, a bomb, an HEIC
), the quality keeps the semantics of the lot 289 ( 10..100 )
and the resize keeps the ratio in every mode ( the percent, one
side, the fit box, the paper, the long side, lot 521 ).

SPDX-License-Identifier: MIT
