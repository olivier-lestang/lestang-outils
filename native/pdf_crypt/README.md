# native/pdf_crypt ( the cryptography core, the lots 367 to 496 )

The native cryptography of the crypt panel: one self-contained
C++ translation unit, no external library, every primitive of the standard
security handler of a PDF in the open, so an audit reads it line
by line. MD5 ( RFC 1321 ), SHA-256/384/512 ( FIPS 180-4 ), RC4
and AES 128/192/256 ( FIPS-197, the S-box built through the
multiplicative inverse of GF(2^8) ) in raw block and CBC.

## Layout

    native/pdf_crypt/
      pdf_crypt_native.h / .cpp   the core and its C ABI ( PDFC_EXPORT )
      pdf_crypt_native/           documented textual fragments of the .cpp
      pdf_crypt_smoke.cpp         the deterministic smoke, the test vectors
      pdfc_inflate_fuzz.cpp       the inflate against zlib itself ( lot 432 )
      pdfc_profile.cpp            the profile of the whole-file pass ( lot 447 )

`pdf_crypt_native.cpp` remains the only core translation unit. It textually
includes the eleven `.inc` fragments at their original positions, preserving
the anonymous namespaces, conditional compilation, exports and `__func__`
uses. The fragments are not standalone sources and must not be added separately
to CMake or Xcode. Each fragment header documents its role and inclusion scope.

## The contract

The Dart side ( `lib/features/pdf_crypt/` ) resolves the
exports on `DynamicLibrary.process()` and falls back on the pure
Dart twins when the symbols are absent: same algorithms, same
test vectors. The CI builds the core as a shared library and
hands it in `PDFC_LIB`, runs the smoke under ASAN and UBSAN, and
the MSVC job proves the export table with dumpbin.

```mermaid
flowchart TD
    A["the encrypted document"] --> B["pdfc_check_password: the padded bytes of the revision"]
    B --> C{"the password holds ?"}
    C -- "no" --> Z["the honest refusal"]
    C -- "yes" --> D["the file key: MD5 / SHA-2 of the lot, the object key salted ( lot 381 )"]
    D --> E["pdfc_decrypt_pdf_file: file to file ( lot 405 ), UTF-16 paths on Windows"]
    E --> F["the clear copy, the streams and the strings, the /Metadata pair rule ( lot 404 )"]
```

The secrets never stay free for the process to read: every
buffer is zeroed before it goes back to the allocator and the
clear document leaves through `pdfc_free_secure` ( lot 390 ).
The indirect /Length of a stream is resolved in place ( lot 407
), no offset of the header moves.

Lot 603 exports `pdfc_inflate` on the same C ABI ( 0 = decoded,
the caller frees through `pdfc_free`; 1 = refuse, a stream over
the 64 MiB cap or a broken zlib container; -1 = bad args ): the
trust scan of the native read role decodes the object streams of
the file through the inflate the core already owns, and the
export keeps the memory of the scan bounded where the Dart twin
answers the whole unbounded decode.

Lot 604 exports `pdfc_rsa_verify` on the same C ABI ( 1 = the EMSA
block of the signature matches the digest, 0 = it does not, a
signature of the wrong length included; -1 = bad args, a null
pointer, a modulus past 1024 bytes, an even modulus, an exponent
under 3, a digest that does not name its algorithm ): the
signature core of the native read role runs sig^e mod n on a
Montgomery multiplication of 32-bit limbs and compares every byte
of the PKCS#1 v1.5 block. The door reads no secret: the key walks
in from the certificate, the hashes stay the doors of the lot 407,
and the smoke proves the walk on a 512-bit and a 2048-bit fixed
vector on every platform.


