# ADR 0010: The image codecs walk their own Windows job

## Status

Accepted

## Context

The `native-msvc` check answered 410 s on the run of the lot 584, the
longest check of the wave ahead of `analyze-and-test-0` ( 313 s ). The
job walked two unrelated loads in one queue: the light cores ( crypt +
profile, resource, win cmdline, OCR + deskew + export table, save
policy, XMP ) and the vendored codecs of the image core ( libwebp,
libaom, libavif, libyuv, libjxl, the lot 528 ), and the codecs owned
the clock. The codec builds also answered the serial walk: NMake
walked libjxl and libaom one translation unit at a time, the batch of
webp, avif and yuv called `cl` once per source file, and nothing was
cached, so every run answered the five compiles from zero while the
four vCPU of the GitHub runner sat idle for most of the job.

## Decision

Split the job, then make every codec answer the cores it has. The new
`native-msvc-image` job walks the vendored codecs, the image core
smoke and the export table, with its own log branch
( `ci-log-msvc-image` ) and its own forty-minute timeout;
`native-msvc` keeps the light cores and answers in its own lane.

The codecs read three speeds:

- `where ninja` picks the generator: libjxl and libaom configure with
  `-G "%VND_GEN%"` and build with `--parallel 2` when Ninja answers
  the PATH, and fall back on the serial NMake walk when it does not (
  the parallel cap of two answers the memory of the runner like the
  Linux halves of the ADR 0008 ).
- webp, avif and yuv read one `cl /MP` batch instead of the file per
  file loop: the loop writes a compile response file ( one source per
  line ), a single `cl /MP` with `/Fo:` on the object directory walks
  the sources on every core ( the basenames of the vendored tree never
  collide ), and the link response file lands under its final name (
  `webp.rsp`, `avif.rsp`, `yuv.rsp` ) only after the compile answers
  zero, so the guards never trust a half-built tree.
- `actions/cache@v5` restores the vendored build tree on the exact key
  `msvc-image-${{ runner.environment }}-${{
  hashFiles('native/image_convert/vendor/**') }}`, and the cache
  carries no restore-keys: a partial restore must never lie to the
  `if not exist` guards, the guards only trust a full tree of a
  finished build.

## Consequences

The GitHub runners answer the two halves on two machines in parallel,
so the wall of the band answers the slower half instead of the sum;
the self-hosted PC queues the two jobs on its single Windows agent, the
split plays on the fallback first. A hit of the cache answers the smoke
alone, and the codec sources change rarely, so most runs skip the five
compiles entirely. The light cores of `native-msvc` answer in three
minutes instead of eight, the contract of the lot 585 pins the guards,
the parallel walks and the cache key, and the ceiling of the living
comment moves to `311-585`.
