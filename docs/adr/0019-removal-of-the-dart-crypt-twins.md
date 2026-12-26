# ADR 0019: The Dart cryptography twins leave the repository

## Status

Accepted (the retirement of the Dart twins is recorded in the Lot 612
revision)

## Context

The lots 367-380 walked every crypt primitive twice: a pure Dart twin
( AES, RC4, the SHA family, the password validations of 2.A and 2.B, the
object key of algorithm 3.1 ) and the C++ core. The twin was the reference
of the desktop, the crash pad of a native veto ( decryptPdfBytesWith ran
it on every refusal and the debug confrontation named the first divergent
byte ), and the only path of a runner that carries no core.

The doctrine moved under the lots 580-611: the C++ core owns the work,
Dart is a thin bridge, and a refusal is honest when the core is absent.
A second full cryptography stack in Dart is a surface the audits keep
re-walking: the twin answers with the same bytes today and diverges
silently tomorrow, and no CI runner ever proved the desktop fallback the
twin claimed to be.

## Decision

- The Dart twins leave: crypt_primitives_dart.dart, the AES, RC4 and GCM
  sources of the domain, the per-object key and the stream walkers of
  stream_crypt.dart ( objectKeyOf, decryptStreamWithKey, decryptStreamAuto,
  decryptPdfBytesWith, cryptDebugCompare, NativePdfPass ) are removed.
- One interface, one implementation: CryptPrimitives resolves the C++
  core alone, and a process that carries no core refuses with a StateError
  on every entry point: the password check, the permissions proof, the
  decrypted copy and the primitives themselves. Never a silent fallback,
  never a second path.
- The signature /Contents strings decrypt through the open session of the
  core only ( verify_encrypted.dart ): the caller hands the session, the
  object key of algorithm 3.1 never crosses the boundary.
- The retired vectors stay pinned in native/pdf_crypt/pdf_crypt_smoke.cpp
  ( testObjectKey, testObjectDecoy, testSession, testWholeFile ) and in the
  per-platform self-test: the test suites of the lots walk the C++ core on
  every runner through PDFC_LIB.

## Consequences

- The CI exports PDFC_LIB for the analyze-and-test jobs, so the
  whole-file vectors, the per-object derivations and the R2-R7 password
  validations run through the core on every runner.
- A runner without the core ( the web target ) refuses the crypt panel
  outright: the refusals are tested by the group 'the crypt refuses
  without the core'.
- The honest limit: the Dart tests of the crypt panel are domain-pure
  harnesses now, they pin the routes and the refusals; the primitive
  vectors live in C++.
