# Native worker

The native worker is the headless C++ process that owns hostile PDF, OCR,
deskew and image jobs. It does not load a nib, does not start Flutter and does
not fall back to an in-process Dart twin.

## Current contract

`RunJob` fails closed with exit code 3 and `sandbox_backend_unavailable` when
no production adapter is registered for the current platform. Invalid requests
use exit code 2. No input file is opened and no output file is created while
the backend is absent.

The Linux adapter in `linux/runner/sandbox/sandbox_job_backend.cpp` registers
`kLinuxLandlockSeccomp` when it is linked. It authorizes mandatory filesystem,
network, CPU, memory and per-job process capabilities, then runs a registered
role handler beneath the Linux boundary. A role without a native handler is
refused with `role_handler_unavailable`; there is no implicit copy handler in
production.

`AuthorizeJobBackend` keeps backend selection explicit. A successful
authorization only permits an adapter to be called; it does not execute a job.
Missing memory or process capabilities produce distinct refusal codes and
never cause a fallback.

## Entry-point fragments

`main.cpp` remains the only worker entry translation unit. It textually
includes the documented `.inc` fragments in `main/` at their original
positions, so the anonymous namespace, the Apple platform conditional and the
`main()` wrapper keep their original scope. The fragments are not standalone
translation units and must not be added as separate sources to CMake or Xcode.

The `core`, `docinfo`, `crypt_parser`, `signature` and `image_params` fragments
cover the portable helpers. The `image_apple`, `render_apple`,
`structure_apple` and `process_apple` fragments cover the Apple routes. Inside
`main()`, `entry_platform`, `self_test` and `dispatch` preserve the platform
dispatch, the built-in self-test statements and the request dispatch in that
order. Each fragment header states its role and inclusion context.

Since lot 645, the macOS raw-crop route calls `PdfiumCore` from
`native/common/pdf_render_core.h`. The core owns the exact scale, crop,
rotation matrix, direct packed BGRA rendering and refusal codes. The Apple
fragment keeps only the XPC job adaptation, probe events, sidecar writing and
the established whole-page BMP route for JPEG, vignette and OCR callers.

## Linux production worker target (lot 577)

The real `linux/runner/CMakeLists.txt` builds `LestangPdfEditorWorker` with
`sandbox.cpp`, `sandbox_job_backend.cpp` and the portable worker sources, then
installs the executable as `bundle/lib/LestangPdfEditorWorker` beside the runner
through the CMake install rule.
The `native-linux` CI job also compiles the same translation units as a
standalone production CLI and executes the network role through `RunJob` beneath
Landlock and seccomp. That CLI verifies the SHA-256 of synthetic `abc` input and
refuses a render job with exit code 3 and `role_handler_unavailable`, without
creating output. Render, OCR and image handlers remain unregistered.

## Linux worker launcher (lot 578)

The `linux_worker` Flutter channel uses `linux/runner/worker_launcher.cpp` to
start only the packaged `bundle/lib/LestangPdfEditorWorker`. Dart never supplies
an executable path. The launcher validates the request, creates a private
temporary directory below an absolute `TMPDIR` with `/tmp` as the fallback, forks
the worker in a new process group, drains stdout and
stderr without retaining hostile text, enforces an outer wall-clock watchdog
and kills the process group on timeout.

With `--result-json PATH`, the worker writes a bounded structured result with
the job id, role, pid, exit code, error code and message. It never writes input
or output paths into that record. The launcher accepts at most 16 KiB and
reports `worker_unavailable`, `worker_result_missing`, `worker_result_invalid`
or `job_timeout` explicitly. There is no Dart or in-process fallback. Render,
OCR and image handlers remain unregistered.

## Command line

```text
LestangPdfEditorHelper --job-id ID --role render|read|ocr|image|network \
  --input PATH --output PATH [--memory-mib N] [--cpu-seconds N] \
  [--max-input-bytes N] [--max-output-bytes N] [--max-processes N] \
  [--wall-clock-seconds N] [--build-mode debug|profile|release] \
  [--total-ram-mib N] [--role-params JSON] [--password-file PATH] \
  [--result-json PATH]
```

`role_params` is the compact JSON object of the validated role parameters
(lot 597): `{"page":2,"dpi":200}` selects the rendered page and DPI. An empty
value keeps the handler defaults of lot 596 (page one at 150 DPI under the
1600 pixel cap). Lot 598 adds the `annotations` boolean: `true` draws the
baked annotations of the page through the render flags of pdfium, `false`
keeps the bare page of the earlier lots. The parser is strict: only `page`
(1...10000), `dpi` (10...1200) and `annotations` (the true and false
literals alone) are accepted, and anything else answers `invalid_params` in
the handler or `invalid_request` on the command line. The opening secret of
a password-open document never rides this JSON: lot 599 gives it the
`--password-file` option, the service writes the secret into a per-job
file and the worker reads it back before the run (at most 1024 bytes, a
missing or oversized file answers `invalid_request`). The worker hands the
secret to the pdfium load call alone and a document that refuses it answers
the honest `password_refused` refusal.

Lot 600 adds the `read` role: `--role read --role-params
{"kind":"outline"}` answers the bookmarks of the document and
`{"kind":"links"}` answers the link annotations of every page, both as a
JSON structure in the plain output file. The read parser is strict like
the render parser: one `kind` string alone, `outline` or `links`, a
duplicate, a number, a `page` or any other key is a refusal, and the
render parser keeps refusing a `kind` key so the two roles stay
isolated. A read opens the document through the same pdfium load call
(with the same password file), a hostile circular outline answers the
honest `read_failed` refusal of the walk budget instead of a truncated
guess, and the rects of the links keep the PDF page coordinates (y up)
of the reader contract.

Lot 601 widens the `read` role with the page text: `--role read
--role-params {\"kind\":\"text\",\"page\":1}` answers the text of one
page and the rect of every character as JSON in the plain output file.
The `text` kind requires the strict `page` key (an integer between 1
and 10000) and the structure kinds refuse it, so one ask still names
exactly one read. The walk budget is 65536 characters: a hostile page
answers the honest `read_failed` refusal instead of a truncated guess.
The answer carries the UTF-16 code units of the text and one rect per
code unit, so the rects align with the code units of the domain
parser, and the rects keep the PDF page coordinates (y up) of the
reader contract.

Lot 602 widens the `read` role with the search: `--role read
--role-params {\"kind\":\"search\",\"query\":\"word\"}` answers the hits
of the query as JSON in the plain output file. The `search` kind
requires the strict `query` key (an escape-free string between 1 and
1024 bytes) and the other kinds refuse it, so one ask still names
exactly one read. The fold of the search is the honest C++ twin of the
Dart domain: lower case, base letters for the accented Latin letters,
one space for every run of whitespace, and a hit of the folded text
walks back to the exact code units of the page text. The walk budgets
are 65536 characters per page and 4096 hits per document: a hostile
document answers the honest `read_failed` refusal instead of a
truncated guess. Every hit carries its page (1 based), its code unit
range in the page text and its merged character rects, and the rects
keep the PDF page coordinates (y up) of the reader contract.

Lot 603 widens the `read` role with the trust scan: `--role read
--role-params {\"kind\":\"docinfo\"}` answers the metadata, the
dangerous markers and the crypt report of the file as JSON in the
plain output file. The `docinfo` kind refuses the `page` and the
`query` keys, so one ask still names exactly one read. The scan is
the honest C++ twin of the Dart domain: the window scan of the file,
the Info fields with their octal, hex and escaped bytes, the shared
decoder of the text strings, the object streams through the inflate
export of the crypt core (a stream over the 64 MiB cap answers a
refusal, the scan walks on without it), and the crypt report through
the existing password check and permission decrypt of the core. A
document the pinned pdfium cannot even load still answers its scan
with a zero page count, the honest verdict of an unreadable file, and
the scan of the original bytes reads `encrypted: true` where the pool
answered on its possibly decrypted copy, the more honest verdict.

Lot 604 lands the native signature core: the worker owns the
DER/X.509/CMS walk of a /Sig dictionary in its portable region
(`SignatureVerifyOf`), and the public operation of the key rides the
`pdfc_rsa_verify` export of the crypt core. The self-test walks the
fixed parity vectors of `tools/ci/sig_vector_gen.py` on every platform
and reports a `signature_scan` flag: the positive verdict ( the
signer, the issuer, the dates, the trusted fingerprint ), the refusals
of a tampered document, a corrupted signature, a broken chain, an
expired window, a bundle without certificates, and the honest answers
of a dictionary that lies about its range or its CMS. The route ( the
`signatures` kind, the trusted params, the channel probe, the pool
retirement ) walks its own lot 605; this lot changes no role and no
protocol, it only proves the core.

Lot 605 lands the signature route: the `signatures` kind rides the
read protocol with its `trusted` params ( a strict list of at most 64
lowercase sha256 hex strings of 64 characters, the empty ask names no
trust list ), the service, the channel and the AppDelegate probe
answer it, and the Dart facade routes the signatures of macOS through
the native door, so the confined pool answers no read on macOS
anymore. The worker walks the raw /Sig dictionaries of the structural
skeleton: the stream content dies, the object streams ride inflated
and no xref resolution happens, so the walk finds MORE than the Dart
xref walk of `readSignaturesRaw`, never fewer, and every dictionary
it finds gets a real verified verdict. An encrypted document answers
the honest refusal ( its /Contents strings are ciphertext, a verdict
walked over them would lie ), and the budgets stay fail-closed: 64
MiB of file, 16 dictionaries, 64 KiB of decoded Contents, and a walk
over any of them answers the refusal of the whole read, never a
truncated guess. A document the pinned pdfium cannot even load still
answers its signature scan: the raw walk needs no page.

Lot 606 lands the image role handler: the macOS helper owns the stb
subset of the vendored image core behind the capability macros of
`imgc_codec.cpp` ( JPEG, PNG, BMP, GIF, ICO and TGA decode, JPEG and
PNG encode ), a WebP, AVIF or JPEG XL input answers the honest
`image_no_codec` refusal until its codec lot and the HEIC family keeps
its royalty refusal. The portable parser accepts the `jpeg` or `png`
format, the `quality` of 1 to 100 and the `maxSide` ceiling of 0 to
10000, the macOS service validates the same shapes, and the
supervised job answers the converted bytes with the measured header
evidence. The channel route and the Dart facade of the image asks
walk their own later lot.

Lot 611 lands the open ask: the `pages` kind joins the `read` role
(`--role read --role-params '{"kind":"pages"}'`), one strict kind
string with no page, no query and no trusted list, and the worker
answers the page count, the size of every page and the crypt report of
the `/Encrypt` with the supplied password ( the password itself never
rides the answer ). A locked document keeps the honest
`password_refused` of the load, a document over the `kMaxOpenPages`
budget of 10000 pages answers the honest `read_failed` refusal, and
the standalone self-test accepts the kind and refuses its page, query
and trusted keys. The Dart pool of the PDF facade retires on macOS:
the open walks the native door, no shard, no sandbox copy and no
`sandbox-exec` profile spawns for a PDF ask on the platform any more.

`total_ram_mib = 0` means that the RAM probe is unavailable. The Linux memory
policy then uses the Windows fallback reference.

`max_output_bytes = 0` selects the 1 MiB platform default. Linux enforces a
`RLIMIT_FSIZE`; `SIGXFSZ` returns `output_too_large`.
`wall_clock_seconds = 0` means that no worker-internal wall-clock deadline is
requested. The lot 578 launcher still applies its own 300-second outer watchdog
when the caller leaves this value at zero.

`cpu_seconds = 0` means that no CPU limit is requested. Linux sets the soft
`RLIMIT_CPU` deadline to `cpu_seconds` and the hard deadline one second later.
A soft `SIGXCPU` result returns `cpu_timeout`; a hard `SIGKILL` remains a refused job.

## Logs

Refusals are structured JSON on stderr with an ISO 8601 UTC timestamp, job id,
pid, role, stage and error code. Hostile paths, file contents and secrets are
never logged. An unsafe job id is replaced by `invalid`.

## Tests

`native/worker/job_smoke.cpp` pins validation, explicit backend authorization,
mandatory capabilities, the fail-closed exit code and refusal-log privacy.
`native/common/resource_limits_smoke.cpp` pins the Windows-compatible Linux
address-space policy. The Linux job smoke covers the production adapter and
the network SHA-256 handler end to end. The lot 578 launcher smoke covers the
structured result protocol, missing worker, missing result, hostile render
refusal and process-group watchdog, and the Flutter Linux build packages and
executes the worker self-test.

The Windows native-msvc job also compiles and runs this smoke with MSVC, so
the shared memory policy and measurement JSON are validated on that toolchain.

The Linux native CI job also compiles and runs the standalone
`native/worker/main.cpp --self-test` binary. It links no production backend
and no render, OCR or image handler. The standalone self-test links the native
network SHA-256 handler and checks its bounded input/output contract with a
synthetic input.
The native-mingw CI job cross-compiles the portable worker translation units
with the Windows ABI. This is a compile-only alignment check: it does not
register a Windows production backend or enable a role handler.

## Windows self-test target

The standalone `windows/worker/CMakeLists.txt` project defines
`LestangPdfEditorWorker`. The `windows-build` CI job configures it in
`worker-build`, compiles it explicitly with MSVC and runs `--self-test`.
The target links the portable worker sources, bounded job I/O, the native
network SHA-256 handler and the native crypt core. It registers no production
backend and no render, OCR or image handler.
If CMake is unavailable, the CI selects the MSVC developer environment and
compiles the same sources directly with the same warning policy.

No Windows production backend or role handler is registered.

## macOS self-test and packaging

The macOS CI validates the embedded helper signature, entitlements, and dynamic
dependencies. It also compiles and runs `native/worker/main.cpp --self-test`
as a standalone unsandboxed binary, because a helper with App Sandbox
inheritance is intended to be launched by the sandboxed app rather than from a
terminal. The embedded helper itself is not executed by CI.

The Helper target links the portable callback registry, bounded job I/O and
the native network SHA-256 handler. Since lot 595 the macOS App Sandbox
production backend is registered during static initialization and refuses any
job outside the supervised XPC context with `sandbox_supervision_unverified`.
Since lot 596 the render role handler is activated behind that backend and
renders through the pinned pdfium of the documents service bundle, the
read handlers of lots 600 to 605 answer the structure and trust reads, and
the image handler of lot 606 converts images through the stb subset of the
vendored core; the OCR handler remains refused with
`role_handler_unavailable`.

Since lot 597 the application owns a native `macos_worker` method channel:
`macos/Runner/XPCWorkerChannel.mm` creates the transient PowerBox bookmark
of the document, calls the production `runJob` protocol of the documents
service with the validated `page` and `dpi` params, and returns the rendered
bitmap bytes to the thin fail-closed Dart client. Dart never supplies an
executable path and there is no in-process render fallback on the route.
Since lot 598 the render asks of the editor ride this channel on macOS: the
tile route of `PdfRenderClient` walks the door with the page, the dpi and
the `annotations` flag. Since lot 599 the opening secret of a password-open
document rides the same ask: the service walks it into the per-job
`--password-file` of the worker, and the confined Dart pool renders no
tile on macOS anymore; it keeps only the reading calls until their native
ports exist. Since lot 600 the `read` method of the channel answers the
outline and the links of a document with the same supervised route and the
stored secret of the ask, so the confined pool keeps only the reads the
channel does not serve yet (text, search, docinfo, signatures). Since
lot 601 the `read` method also answers the page text: the ask carries
the page of the text kind, and the confined pool keeps only the reads
the channel does not serve yet (search, docinfo, signatures). Since
lot 602 the `read` method also answers the search: the ask carries the
query of the search kind. Since lot 603 the `read` method also answers
the trust scan: the ask carries the `docinfo` kind. Since lot 605
the `read` method also answers the signatures: the ask carries the
`signatures` kind and its `trusted` fingerprints. Since lot 611 the
`read` method also answers the open ask: the `pages` kind carries the
page count, the page sizes and the crypt report of the document, and
the confined pool leaves macOS entirely ( the facade spawns no shard,
no sandbox copy and no `sandbox-exec` profile for a PDF ask on the
platform any more ).

The standalone self-test also exercises the native network SHA-256 handler
with synthetic bounded input and output files. It also covers CLI overflow and
the remaining resource limit validation pins for
input size, process count, memory range and total RAM.

The standalone self-test also pins that render, OCR and image handlers stay
refused outside the supervised macOS context: an unregistered
role answers `role_handler_unavailable` on every platform, the activated
macOS render and read handlers answer their honest `pdfium_unavailable`
refusal in the standalone binary, which carries no embedded pdfium, and the
image handler of lot 606 answers its honest `image_failed` refusal there
(the self-test job names no readable input image). The macOS self-test also
pins the core parity of the stb subset: the synthetic pixels walk the
encode, the probe and the convert of the real image core, and a WebP
header answers the `no_codec` refusal of the capability macros. The
read params self-test of lot 611 accepts the `pages` kind and refuses
its page, query and trusted keys, and the crypt report self-test walks
a supplied password while keeping the exact key order of the domain
report.

