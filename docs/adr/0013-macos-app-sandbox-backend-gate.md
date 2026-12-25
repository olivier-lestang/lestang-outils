# ADR 0013: The macOS App Sandbox backend stays gated behind XPC services

## Status

Accepted (the validation gates are physically closed; the backend registration is recorded in the Lot 595 revision, the render role handler activation in the Lot 596 revision, the native channel route in the Lot 597 revision, the tile route of the editor in the Lot 598 revision, the password route of the channel in the Lot 599 revision, the structure reads of the channel in the Lot 600 revision, the page text of the channel in the Lot 601 revision, the search of the channel in the Lot 602 revision and the trust scan of the channel in the Lot 603 revision)

## Context

The embedded helper already carries App Sandbox and inheritance entitlements.
The production adapter is still absent, so RunJob refuses every valid job with
sandbox_backend_unavailable. Two capabilities must be proven before registration:

- a per-job process limit, without RLIMIT_NPROC because it is per-user rather
  than per-job;
- the network rights inherited from the Runner, because the debug profile still
  contains com.apple.security.network.server.

CPU, memory, filesystem and timeout capabilities must also be validated on the
physical Mac. No hostile role handler is enabled by this ADR.

The lot 589 probe, launched by the real application on a physical Mac, measured
the inherited App Sandbox profile: filesystem writes inside the container
succeed, writes outside are refused, CPU, memory and wall-clock limits are
enforced, process creation is allowed without any per-job ceiling, and the
network is refused because the helper has no network entitlement. App Sandbox
inheritance alone therefore does not provide a per-job process limit, and the
Runner network rights cannot be inherited safely by a document worker.

## Decision

Keep the macOS production backend fail-closed. Do not register the production
adapter and do not activate render, OCR or image handlers until the macOS lots
provide evidence for every mandatory capability on a physical Mac.

The target architecture is two embedded XPC services with their own App Sandbox
entitlements:

- DocumentsXPC: no network entitlement, for render, OCR and image jobs. It
  carries the document-scope bookmark entitlement used for PowerBox.
- NetworkXPC: com.apple.security.network.client only, for the network role. It
  carries no network.server and no document bookmark entitlement.

The embedded helper keeps exactly app-sandbox and inherit. It is launched by an
XPC service and inherits the sandbox of that service, never the sandbox of the
Runner. The old sandbox-exec route is not used.

The validation must cover:

1. launch of the embedded headless helper by an XPC service of the real
   application, without sandbox-exec;
2. a per-job process limit without RLIMIT_NPROC, supervised from the XPC
   service with kqueue process sources, child process enumeration and process
   identity checks, with the exact refusal behavior of an excess process pinned
   by a test;
3. a network-rights audit for debug and release: the documents service has no
   network entitlement, the network service has network.client only, and
   network.server stays on the debug Runner only for the Flutter VM service;
4. CPU, memory, filesystem and wall-clock limit tests beneath App Sandbox;
5. a PowerBox bookmark round trip with document scope, with explicit
   startAccessingSecurityScopedResource and stopAccessingSecurityScopedResource
   calls. Transient cross-process bookmarks and persistent security-scoped
   bookmarks are distinct: the persistent case must be proven after an actual
   application relaunch, not only in one XCTest process;
6. structured logs and a refusal test when any mandatory capability is absent;
7. an opt-in real external HTTP request through NetworkXPC, using a fixed
   destination and response check rather than a generic network relay.

Until this evidence exists, a valid job returns sandbox_backend_unavailable or
a more specific capability refusal. It never falls back to Dart or to an
in-process implementation.

## Lot 591

Lot 591, merged by PR #327, adds the DocumentsXPC and NetworkXPC Xcode targets,
the shared XPC protocol and models, the process tree supervisor, the PowerBox
bookmark helper, native probe modes for self-test, process-limit and network
behavior, and a native --xpc-integration-probe mode in the real application.
Production runJob calls still refuse with sandbox_backend_unavailable. CI uses a
normal xcodebuild build, validates the exact app and embedded services, then
launches the probe on a self-hosted macOS runner. This avoids the Swift Build
testing-action exceptions that otherwise contaminate every sandboxed product.
The probe covers service ping, fail-closed production jobs, invalid roles,
helper self-test, process limits, network isolation and a transient PowerBox
bookmark round trip. The self-hosted runner passes this probe with a
LaunchServices-supplied external document and explicit security-scope start/stop
calls in DocumentsXPC. Persistent PowerBox access after a real application
relaunch, processing of a real PDF through a production handler, and a real
external network request remain explicit validation gates; no production handler
is enabled. PR #324 and PR #321 are closed as superseded.

## Lot 592 diagnostics

Lot 592 adds opt-in diagnostics without changing the production gate:
--xpc-powerbox-persist stores a security-scoped bookmark in the app container,
--xpc-powerbox-persistent resolves it through DocumentsXPC after a fresh
application launch, and RUN_XPC_EXTERNAL_NETWORK=1 enables a fixed HTTP GET to
example.com:80 through NetworkXPC. The CI script can run the two-launch PowerBox
proof with RUN_XPC_POWERBOX_PERSISTENT=1. It also pins the network.server audit:
debug Runner only, no network.client on the Runner, and no network.server on the
Release Runner or either XPC service. Both probes are wired into the self-hosted
path of the macos-build CI job: every push now runs RUN_XPC_INTEGRATION=1,
RUN_XPC_POWERBOX_PERSISTENT=1 and RUN_XPC_EXTERNAL_NETWORK=1 together, so the
two-launch PowerBox proof and the external HTTP diagnostic land as recorded run
evidence on the physical Mac runner instead of waiting for a manual session.
They do not register a production adapter or activate a hostile role handler. The persistent inspection resolves the
security scope explicitly and releases it only after the bookmark body returns.

The first wired run measured the physical evidence: the self-hosted Mac runner
passed the full integration probe including network-external, so NetworkXPC
really performs the fixed outbound HTTP request under its network.client
entitlement. The persistent PowerBox relaunch still refuses: the first launch
stores the security-scoped bookmark and the script finds it in the app
container, but the relaunched application cannot resolve it through
DocumentsXPC yet. The run now archives the persist and relaunch probe logs on
the ci-log-macos branch, and the relaunch probe also resolves the bookmark
in-process first to separate a damaged bookmark from a service-side refusal.
No production handler depends on these diagnostics; the backend gate stays
closed.

The second wired run isolated the refusal with the archived probe logs: after
the relaunch the application resolves the stored security-scoped bookmark
in-process under its explicit scope bracket, but DocumentsXPC cannot decode
the same data and answers invalidBookmark. macOS binds the embedded
document-scope extension to the process that holds the durable claim. The
relaunch proof therefore resolves the persistent bookmark in the app, then
hands DocumentsXPC a fresh transient bookmark for the same document, the same
cross-process route the integration probe proved. The service keeps the
powerbox-persistent command so the direct refusal stays measurable on every
macOS version.

## Lot 593

Lot 593 closes validation item 4 under the target architecture: the XPC
supervisor, not an inherited profile, owns the per-job resource limits. The
helper gains a trampoline mode: --apply-limits lowers RLIMIT_CPU and
RLIMIT_FSIZE with matching soft and hard bounds before exec'ing the real
command line, so a job cannot raise them back, and no RLIMIT_NPROC anywhere
because the per-job process ceiling stays with the ProcessTreeSupervisor.
RLIMIT_AS is applied best-effort: a kernel that refuses or ignores it must
not fail the whole job silently, so the trampoline records the outcome in
the probe log. The wired runs measured both faces of that boundary. The
first run died in the trampoline before any probe event, because the null
stderr of the supervised run swallowed the setrlimit diagnostics. The
second run measured the refusal precisely: setrlimit(RLIMIT_AS) answers
EINVAL (errno 22) on the physical runner while the CPU and file-size bounds
apply, and the same run proved the file-size bound with EFBIG, the CPU
bound with SIGXCPU and the wall clock with the supervisor kill. The memory
boundary therefore has two measured lines: the address-space rlimit when a
kernel honors it, and a per-job resident-size ceiling in the
supervisor, read through proc_pidinfo PROC_PIDTASKINFO between two polls
with SIGKILL for the whole tree, after proc_pid_rusage measured unavailable
for the supervised children on the physical runner. The --xpc-resource-probe mode measures one
boundary per supervised run beneath App Sandbox: a write stops at the
file-size bound with EFBIG, the CPU burn receives SIGXCPU at the soft bound
and exits through its own async-signal-safe handler, the memory burn holds
resident pages until either line stops it, and a sleeping helper is killed
by the supervisor wall clock. The service exposes one resource-limits probe
command that runs the measurements with small diagnostic limits (1 CPU
second, 64 MiB, 1 MiB file, a 64 MiB footprint ceiling, a 6 second wall
clock) and reports which mechanism enforced the memory. The
--xpc-integration-probe asserts every domain through DocumentsXPC on the
self-hosted Mac runner. This is the enforcement machinery production runJob
will use; no production adapter is registered and no role handler is
enabled. With the lot 591 and 592 evidence, validation items 1 to 7 are
proven on the physical Mac once this lot's wired run is green. The only
remaining gate of this ADR is a real PDF through a production handler, which
requires the pdfium render strategy decision.

## Lot 594

Lot 594 closes the last explicit validation gate: a real PDF through the
production render path of the documents role. The pdfium strategy decision
(recorded in ADR 0014) retains the precompiled binary distribution, pinned to
the chromium/8230 release and content-pinned by sha256; the worker binary
carries no pdfium build and resolves the embedded libpdfium.dylib at run time
with dlopen from Contents/Frameworks of the documents service bundle. The CI
script embeds and ad-hoc re-signs the library, re-signs the DocumentsXPC
bundle and the app with preserved entitlements, and revalidates the whole
package contract before launching the probe. The probe opens a committed
one-page fixture through LaunchServices, the app hands a transient
PowerBox bookmark to DocumentsXPC, the service copies the document into a
per-job directory and runs the supervised helper with the lot 593 limits
(CPU 120 s, 128 MiB file bound, a 1024 MiB supervisor footprint ceiling
matching the Windows debug floor, a 90 s wall clock). The helper loads the
document, renders page one at 150 DPI into a plain 24-bit bitmap and reports
the measured page count, pixel size and non-white pixel count in its probe
JSON; the service refuses the run unless the bitmap header matches the file
and the fixture's rectangle produced real pixels. The measured lesson of the
wired iterations: App Sandbox implies library validation, so the ad-hoc
debug build needed the audited
com.apple.security.cs.disable-library-validation entitlement on the helper
before dyld accepted the embedded library (ADR 0014); a distribution build
signs the library with the same Team ID and drops the entitlement. On the
other platforms the
render command line refuses with pdfium_backend_unavailable, and the
production runJob adapter stays unregistered: with this evidence the
registration becomes a separate explicit decision, not an automatic
consequence of the green probe.

## Lot 595

Lot 595 records that separate explicit decision: the macOS production backend
is registered. The project owner gave the go after the Lot 594 evidence, so
the worker binary now registers the macos_app_sandbox adapter during static
initialization, exactly like the Linux backend registers its own. The adapter
refuses a job unless the supervised XPC context is physically present: the
XPC_SERVICE_NAME environment marker of the service and finite CPU and file
bounds applied by the lot 593 trampoline. A helper started outside that
context answers sandbox_supervision_unverified and never executes the job.
The capability audit cites the measured gates of lots 589 to 594: the App
Sandbox container with the PowerBox document scope, the absent network
entitlement of the documents service, the trampoline CPU bound, the
supervisor resident footprint ceiling and the supervised process tree. The
documents service implements the production runJob protocol: the transient
PowerBox bookmark supplies the document, the copy into a per-job directory
happens before any supervised run, the trampoline lowers the bounds, the
supervisor owns the process ceiling, the footprint ceiling and the wall
clock, and the structured worker result rides the result JSON. The network
service keeps refusing sandbox_backend_unavailable: its production route is
a separate lot with its own evidence. No role handler is registered in this
lot, so every valid production job answers role_handler_unavailable: the
backend gate is closed, the handler gate stays closed. The render handler
activation cites the physical render evidence of the Lot 594 revision.

## Lot 596

Lot 596 activates the render role handler behind the registered backend, the
step the Lot 595 revision announced: the activation cites the physical render
evidence of Lot 594, where the pinned pdfium rendered a real PDF inside the
supervised helper of the documents service. The handler registers during
static initialization like the backend adapter itself and only runs beneath
RunMacOSJobBackend: an unsupervised binary still answers
sandbox_supervision_unverified before any handler is consulted, so a bare
launch of the worker can never render hostile input. The handler reuses the
lot 594 render core (the shared RenderPdfPageToBitmap path): dlopen of the
pinned pdfium inside Contents/Frameworks of the service bundle, page one
rendered at the capped resolution, a plain 24-bit bitmap written to the
per-job output of the service, and honest refusals for every failure
(pdfium_unavailable when the library cannot be opened, render_failed when the
document is not a loadable PDF or the bitmap cannot be produced). The
documents service answers a successful render job with the measured output
evidence: the output byte count and the parsed bitmap header with its
dimensions ride the response before the per-job directory is deleted. The CI
probe of the real PDF proves both the lot 594 render probe and the production
runJob protocol with the same fixture. The standalone self-test binary of the
macOS job carries no embedded pdfium, so the activated handler answers its
honest pdfium_unavailable refusal there instead of rendering: the activation
is real but the unsandboxed binary still cannot render. OCR and image keep
the role_handler_unavailable refusal of the empty registry slots, and the
network production route keeps its own gate with its own future evidence.

## Lot 597

Lot 597 opens the native channel route of the application: the step that
carries the app itself to the validated production path, with the maximum
of C++ and the thinnest possible Dart. The route is native end to end: the
`macos_worker` method channel lives in `macos/Runner/XPCWorkerChannel.mm`
(Objective-C++, Runner target), registered beside the pdf door on the same
binary messenger of the Flutter engine. A render call answers with the
transient PowerBox bookmark created in the app process, the production
`runJob` protocol of the documents service, the supervised helper with the
pinned pdfium, and the bitmap bytes of the rendered page riding the reply.
The XPC request carries the validated render params (page and dpi) through
a strict JSON object: the service validates the ranges, the worker parses
the string again with a portable strict parser, and anything outside the
accepted shapes answers `invalid_params` (handler) or `invalid_request`
(command line) instead of reaching pdfium. The response of a channel job
carries the rendered bitmap itself, capped by the output bound of the job
request. The Dart side keeps only a thin fail-closed client mirroring the
lot 578 Linux client: a missing channel, a refused job, a timeout or a
malformed answer never reads as success, and there is no Dart or in-process
render fallback anywhere on the route. The CI probe of the real PDF walks
the same channel entry the Flutter door registers and prints
`XPC_CHANNEL_RENDER_OK` with the measured response, so the physical
evidence covers the exact route of the application. The full PdfRenderClient
rewiring of the editor stays a separate lot: this revision opens the
native door without closing the old Dart pool yet.

## Lot 598

Lot 598 carries the render asks of the editor onto the native channel: the
tile route of `PdfRenderClient` walks the `macos_worker` door on macOS, so
the application no longer renders a page through the confined Dart pool
there. A tile ask names the document, the page, the dpi derived from its
scale and the annotations flag: the ObjC++ channel validates the shapes,
the documents service validates the ranges and the strict booleans, the
worker parser pins the same shapes again, and pdfium draws the bare page
or the page with its baked annotations through the render flags of the
pinned library. The answer is the plain 24-bit bitmap of the render core,
checked against the measured dimensions of the job before it reaches the
tile cache; the framework decodes it natively, the OCR worker reads it
through its auto-detect decoder and the image conversion core knows its
header, so no encode ever rides the route. The confined Dart pool keeps
the reading calls (text, search, outline, links, docinfo, signatures) and
the tiles of the password-open documents until the native route carries
their own ports: the channel holds no password today and a password-open
document keeps the tile of the shard that already holds its open copy.
The pool renders nothing else on macOS, and a refusal of the channel is
a refusal: no shard and no in-process render walk behind the native
route. The CI probe keeps proving the exact door of the application
(`XPC_CHANNEL_RENDER_OK`), the standalone worker self-test pins the
accepted and refused shapes of the annotations flag on every platform,
and the portable worker compiles of Linux, Windows and the sanitizers
prove the parser again.

## Lot 599

Lot 599 carries the opening secret of a password-open document through the
native channel, so the tiles of the locked documents leave the confined
Dart pool too: on macOS the pool renders no tile anymore, it keeps the
reading calls (text, search, outline, links, docinfo, signatures) until
their native ports exist. The password never rides the command line, the
role params JSON or any log: the Dart client names it beside the page in
the thin request, the ObjC++ channel accepts a strict string (an oversized
or non-string value is an invalid request), the documents service writes
it into a `password.bin` file inside the per-job directory with owner
permissions only, and the worker CLI reads it back with `--password-file`
before the supervised run; the file leaves with the job directory. The
worker hands the secret to the pdfium load call alone and the strict role
params parser keeps refusing a `password` key, so the validated JSON of
the route never carries a secret. A document that asks for a password or
refuses the supplied one answers the honest `password_refused` refusal
(pdfium password error), never a silent fallback to the pool: the refusal
is a refusal. The standalone self-test pins the refused `password` shape
of the parser on every platform, and the portable worker compiles prove
the CLI again. The retirement of the pool itself stays a separate lot:
the reading calls still need it on macOS, and the other platforms keep
their own routes until their native doors exist.

## Lot 600

Lot 600 opens the native read ports of the channel with the two
structure reads: the outline (bookmarks) and the links of the document
answer the same supervised route as the tiles, so the confined Dart pool
keeps only the reading calls the channel does not serve yet (text,
search, docinfo, signatures). The read walks its own worker role, so the
strict render parser never accepts a `kind` key and the strict read
parser never accepts a `page`: the role params of a read name exactly
one structure, `outline` or `links`, and anything else answers
`invalid_params`. The documents service joins the role to its params
protocol with the same honest refusal messages, the ObjC++ channel
gains a `read` method beside `render`, and the thin Dart client names
only the document and the kind it asks for. The opening secret of a
password-open document rides the ask exactly like the tile route of lot
599: the per-job password file, never the command line. The worker
resolves the bookmark, destination, action, link and quadpoint surfaces
of the same pinned pdfium and writes the structure JSON to the plain
output file of the job; the budgets of the walk (4096 nodes, 64 levels)
answer a hostile circular outline with the honest `read_failed` refusal
instead of a truncated guess. The CI probe of the channel reads a real
fixture with a real outline and a real link annotation, so the measured
evidence proves the structure extraction, not an empty answer. A refusal
of the channel is a refusal: the facade answers the empty structure
exactly like the confined pool answers its own refusals, and no read
walks an in-process path behind the door. The remaining reading calls
(text, search) and the pool retirement stay separate lots.

## Lot 601

Lot 601 walks the first reading call to the native door: the page text
with the rect of every character answers the same supervised read route
as the structure reads of lot 600, so the confined Dart pool keeps only
the reading calls the channel does not serve yet (search, docinfo,
signatures). The read parser gains the strict `page` key: the `text`
kind requires an integer page between 1 and 10000 and the structure
kinds refuse it, so the role params of a read name exactly one ask and
anything else answers `invalid_params`. The documents service joins the
page to its params protocol with the same honest refusal messages, and
the ObjC++ channel `read` method carries the page of the text ask. The
worker resolves the text page surfaces of the same pinned pdfium
(`FPDFText_LoadPage`, `FPDFText_CountChars`, `FPDFText_GetUnicode`,
`FPDFText_GetCharBox`) and writes the text JSON to the plain output
file of the job: the UTF-16 code units of the text and one rect per
code unit, so the rects align with the Dart code units of the domain
parser exactly like the pool answer. The budget of the walk (65536
characters) answers a hostile page with the honest `read_failed`
refusal instead of a truncated guess. The CI probe of the channel
reads a real fixture with real text, so the measured evidence proves
the text extraction, not an empty answer. A refusal of the channel is
a refusal: the facade answers null exactly like the confined pool
answers its own refusals, and no read walks an in-process path behind
the door. The remaining reading calls and the pool retirement stay
separate lots.

## Lot 602

Lot 602 walks the search to the native door: the hits of a folded query
answer the same supervised read route as the structure reads of lot 600
and the page text of lot 601, so the confined Dart pool keeps only the
reading calls the channel does not serve yet (docinfo, signatures). The
read parser gains the strict `query` key: the `search` kind requires an
escape-free string of 1 to 1024 bytes (the password bound) and the other
kinds refuse it, so the role params of a read still name exactly one
ask. The documents service joins the query to its params protocol with
the same honest refusal messages, and the ObjC++ channel `read` method
carries the query of the search ask. The fold of the reader domain
(`foldForSearch`, `findHits`, `mergeRects` of `text_search.dart`) gains
an honest C++ twin inside the worker: lower case, base letters for the
accented Latin letters, one space for every run of whitespace, a hit of
the folded text walking back to the exact code units of the page text.
The twins stay portable, outside the platform guard, so the standalone
self-test pins their parity on every platform, and no new pdfium symbol
joins the resolver: the search walks the same text surfaces as the page
text read. The budgets of the walk (65536 characters per page, 4096
hits per document) answer a hostile document with the honest
`read_failed` refusal instead of a truncated guess. The CI probe of the
channel searches a real fixture whose probe word sits on two text
lines, so the measured evidence proves the hit extraction with its code
unit ranges and merged rects, not an empty answer. A refusal of the
channel is a refusal: the facade answers the empty hit list exactly like
the confined pool answers its own refusals, and no search walks an
in-process path behind the door. The docinfo read needs its own scope
decision (the trust scan of the domain stays a Dart walk today), the
signatures read and the pool retirement stay separate lots.

## Lot 603

Lot 603 walks the trust scan to the native door with its own scope
decision: the `docinfo` kind answers the same supervised read route as
the structure reads of lot 600, the page text of lot 601 and the
search of lot 602, so the confined Dart pool keeps only the reading
calls the channel does not serve yet (signatures). The read parser
gains the strict `docinfo` kind: it refuses the `page` and the `query`
of the other kinds, so the role params of a read still name exactly
one ask. The scan itself is a portable C++ twin of the Dart domain
(`pdfSkeleton`, `scanDocInfo` of `pdf_skeleton.dart` and
`doc_info.dart`): the window scan of the file (the whole file under
head plus tail, else its head plus its tail), the literal string
parser of the Info fields with the octal, the hex and the escaped
bytes, the shared decoder of the text strings (the byte order marks,
the unmarked UTF-16 guess, the latin1 floor and the WinAnsi glyphs of
the C1 slot), the dictionary parser of the object streams (the
inflate export `pdfc_inflate` of the crypt core decodes them, a
refusal of the decompressor answers a scan without the object
streams, and the export refuses a stream over the 64 MiB cap where
the Dart twin answers the whole unbounded decode, the honest
divergence of a bounded native memory), and the exact key order of
the pool answer rides the info map. The crypt report of the scan
walks the existing native crypt core (`pdfc_check_password` with the
empty password, `pdfc_decrypt_perms` for the effective permissions
when the check produced a 32-byte file key; a refused or hostile
entry answers the declared /P alone), so no new pdfium symbol joins
the resolver: the scan walks only the load and the page count the
read route already owns, and a document pdfium cannot even load
answers the scan with a zero page count instead of a refusal, the
honest verdict of an unreadable file. Two honest divergences of the
native scan are recorded here: the pool scans the possibly decrypted
sandbox copy of the document (its answers read `encrypted: false` on
a password-open file), while the native job scans its own per-job
copy of the original bytes, so the native answer reads
`encrypted: true` on the same file, the more honest verdict of the
original document; and the hex pairs of the /Encrypt dictionaries
refuse a minus sign where the Dart parser crashes on it, the
fail-closed answer of the native parse. The CI probe of the channel
scans a real fixture whose Info dictionary carries the probe title
and the probe producer, so the measured evidence proves the scan
with its metadata and its honest flags, not an empty answer. A
refusal of the channel is a refusal: the facade answers null exactly
like the confined pool answers its own refusals, and no scan walks
an in-process path behind the door. The signatures read and the pool
retirement stay separate lots.

## Lot 604

Lot 604 ports the signature verification to the native core with its
own scope decision, cut in two honest steps: this lot lands the core
only, the route (the `signatures` kind, the trusted params, the
service and channel doors, the pool retirement) walks its own lot
605. The Dart verifier of lot 241 already walks the full crypto
(DER, X.509, CMS, RSA), so the port moves the truth it reports, not
the route that asks for it: the worker gains a portable
`SignatureVerifyOf` walk in its anonymous namespace, the crypt core
gains the `pdfc_rsa_verify` export (the public operation `sig^e
mod n` on a Montgomery multiplication of 32-bit limbs, the EMSA
PKCS#1 v1.5 compare over every byte of the block, keys under 1024
bytes, an odd modulus, a fail-closed `-1` for the nonsense of a
caller), and the hashes stay the doors the core already owns
(`pdfc_sha256/384/512`). Every Dart quirk of the walk is kept on
purpose: the certificate selection answers the serial and the issuer
of the signer and falls back on the first certificate of the bundle,
the reason precedence stays `signature`, `digest`, `chain`, `expired`
under `ok`, the refusals stay `bad-sig-dict`, `bad-cms`, `no-cert`,
`no-rsa-key` and `error` (a ByteRange outside the file), and every
Dart exception answers a refusal, never a crash: the bounds-checked
DER reader refuses a length that lies before anything reads it. The
self-test of the worker walks the fixed parity vectors of
`tools/ci/sig_vector_gen.py` (constant primes, a leaf certificate
signed by its root, a CMS with signed attributes, a tampered
document, a corrupted signature, a broken chain, an expired window,
a bundle without certificates, a lying range, a garbage CMS) and
reports a `signature_scan` flag beside the `docinfo_scan` of lot
603; the Dart twin test of `pdf_signature_test.dart` pins the same
vectors and the same verdicts, so the lot 605 can swap the engine
without moving the truth. This lot changes no role, no protocol and
no pool: the confined Dart pool still answers the signatures read
until the route of the next lot retires it.

## Lot 605

Lot 605 lands the signature route the core of lot 604 waited for: the
`signatures` kind rides the read protocol, the `trusted` params ride
it alone ( a strict JSON array of at most 64 lowercase sha256 hex
strings of exactly 64 characters, the empty array names the ask
without a trust list, and every other kind keeps refusing the key ),
the service, the channel and the AppDelegate probe answer the kind,
and the Dart facade routes the signatures of macOS through the
native door, so the confined pool answers no read on macOS anymore:
the lot 372 encrypted pool route retires with it, an honest
documented regression, because a native verdict over the ciphertext
of an encrypted /Contents would lie and the native route answers the
refusal instead. The worker walks the raw /Sig dictionaries of the
structural skeleton ( the stream content dies, the object streams ride
inflated, no xref resolution ), an honest difference from the
xref-based walk of the Dart `readSignaturesRaw`: the native walk finds
MORE, never fewer, and every dictionary it finds gets a real verified
verdict from the proven core of lot 604 with the trusted fingerprints
of the ask. The budgets stay fail-closed: 64 MiB of file, 16
dictionaries, 64 KiB of decoded Contents, and a walk over any of them
answers the refusal of the whole read, never a truncated guess. The
CI fixture of the probe carries a real /Sig dictionary ( its CMS
signs the exact bytes of its ByteRange ), the probe requires a valid
and trusted verdict through the channel, and the Dart twin test walks
the same raw read on the same fixture. The next lots: the OCR and
image handler activation, the network route, then the pool
retirement of the `--pdf-worker` flag.

## Lot 606

Lot 606 activates the image role handler of the macOS backend, the
third native handler behind the supervised adapter ( after the render
of lot 596 and the reads of lots 600 to 605 ). The smoke-proven
vendored core of the image_convert module rides the helper: the build
gains the capability macros of imgc_codec.cpp, the macOS helper and
its standalone self-test pin the webp, avif and jxl tables to zero, so
the helper owns the built-in stb subset alone ( JPEG, PNG, BMP, GIF,
ICO and TGA decode, JPEG and PNG encode ) and a WebP, AVIF or JPEG XL
input answers the honest image_no_codec refusal until its own codec
lot, the same refusal shape the TIFF read already answers. The HEIC
family keeps its royalty refusal. The vendored codec sources ( 1105
files ) stay out of the helper build: the subset decision is recorded
here, the macros default to one so every other platform keeps its
codecs unchanged. The worker gains the portable strict image params
parser ( the jpeg or png format, the quality of 1 to 100, the maxSide
ceiling of 0 to 10000, the defaults keep the jpeg of the import ask ),
the CLI validates it after the role ( the lot 600 lesson ), the
service accepts the params of the image role with the same ranges, the
response carries the measured output evidence ( the JPEG SOI marker )
of the supervised run, and the AppDelegate probe walks the production
runJob protocol with a generated PNG fixture ( the pure stdlib
generator of the CI script, no binary fixture in the corpus ) and
requires the real JPEG answer beneath the job limits. The standalone
self-test also pins the core parity of the subset: the synthetic
pixels walk the encode, the probe and the convert of the real core,
and a WebP header answers the no_codec refusal of the macros. The
channel route for the image asks and the Dart facade walk their own
later lot, the pool keeps its image road until then. The next lots:
the OCR handler activation ( the onnxruntime and models decision ),
the network route, then the pool retirement of the `--pdf-worker`
flag.

## Lot 611

The open rides the channel and the Dart pool leaves macOS. The
`pages` kind joins the `read` role: one strict kind string, the page,
the query and the trusted list keep refusing it, and the worker
answers the page count, the size of every page ( one `load_page` walk
per page, closed per page, the `kMaxOpenPages` budget of 10000 pages
answers the honest `read_failed` refusal on a page bomb ) and the
crypt report of the `/Encrypt` window with the SUPPLIED password:
`CryptCheckPasswordOf` pads the password the way `passwordBytesFor`
does in the domain ( the 32 padded bytes of R2-R4, the raw bytes
truncated to 127 of R5/R6 ), `CryptReportJson` mirrors the exact key
order of `cryptReport` and the empty password keeps its own check so
the free mode of the panel stays honest, while the password itself
never rides the answer. A locked document keeps the honest
`password_refused` of the load and the facade maps it to the password
word of the screen dialog exactly as the confined pool did. The
service, the class selector and the method handler of the channel
accept the new kind with the same strict isolation, the answer keys
carry `pages`, `sizes` and `crypt`, the AppDelegate probe requires the
one page of the fixture ( 612 by 792 ) and its null crypt, and the CI
script gates on `XPC_CHANNEL_PAGES_OK`.

The Dart facade retires the pool on macOS: `PdfRenderClient.start`
spawns no shard, copies no document into a sandbox folder and starts
no `sandbox-exec` profile, `open` walks the `pages` kind of the native
read door ( the shape check `nativeOpenDocOf` refuses a hostile
answer ), the tile queue keeps its priority order with the lanes of a
small pool, the sweep of the folders of the dead runs keeps walking
beside the container folder, and the process getter refuses honestly
instead of crashing on an empty pool. Windows and Linux keep their
confined pool unchanged. The `--pdf-worker` retirement on macOS is
complete: no PDF ask of the editor spawns a Dart worker on the
platform anymore. The next lots: the OCR handler activation ( the
onnxruntime and models decision ) and the network route.

## Consequences

- No Dart twin is removed before the corresponding macOS native path is
  validated.
- App Sandbox inheritance is not presented as a per-job process limit by itself.
- The debug network.server entitlement is a review blocker, not an acceptable
  silent network capability.
- The next macOS lot must record the measured evidence and the final backend
  decision in a new revision of this ADR.
- ADR 0014 records the pdfium render strategy; the backend registration lot
  must cite the physical render evidence of this revision.
- This revision reconciles the lot 589 probe ADR with the lot 591 XPC
  architecture. PR #327 is merged; PR #324 and PR #321 are closed as superseded.
