/* The native cryptography of the PDF crypt panel ( lot 367 ): the
   primitives the standard security handler of a PDF asks for, coded
   in C++ in this one file so an audit reads a single page, exposed to
   Dart through plain C exports resolved on DynamicLibrary.process()
   ( the runner links this file, see windows/runner/CMakeLists.txt and
   linux/runner/CMakeLists.txt ). MD5 ( RFC 1321 ), SHA-256/384/512
   ( FIPS 180-4 ), RC4 and AES 128/192/256 ( FIPS-197 ) in ECB block
   and CBC without padding: that is all the algorithms 2.A, 2.B, the
   R5 simple SHA-256, the file key derivation and the /Perms proof walk.
   Every entry returns 0 on success, -1 on a bad argument ( null
   pointer, a length that is not a multiple of 16 for the AES modes,
   a key of an unsupported size ). No allocation crosses the boundary:
   the caller hands the input and the output buffers. Lot 374: every
   export body is wrapped in try/catch(...) answering -1, an exception
   never crosses the C boundary ( it would call std::terminate ).
   Lot 379: the secret comparisons are constant-time, every derived key
   is wiped before it leaves the stack, and the number parsing is 64-bit
   ( strtoll, not the 32-bit long of Windows ). RC4 and CBC carry no
   authentication: that weakness is the PDF format's, not the code's,
   the /Perms 'adb' mark is what detects a wrong key.
   Lot 380: the password bytes are the CALLER's encoding of the
   revision ( 32 padded PDFDocEncoding bytes for R2-R5, the UTF-8 of
   the SASLprep form for R6, at most 127 ), the fresh xref of the
   whole-file pass writes 64-bit offsets with the generation clamped to
   0..65535 and vetoes itself rather than write a row past ten digits,
   the AES-CBC data blocks are wiped like the key schedules, the pad of
   algorithm 3.2 step (a) is appended FROM THE FIRST BYTE of the
   padding string ( the old kPdfPad[i] gave every password shorter than
   32 bytes a key no producer writes ), /O /P and /ID ride in the
   algorithm 3.2 hash of EVERY revision ( R2 included ), and the
   file key of an AES-256 file is derived with the salts of the
   standard: the /UE key of R6 hashes the U KEY salt alone ( the 48
   byte /U is the udata of the /OE derivation only ) and the /OE key of
   R5 hashes the O KEY salt o[40..48], not the validation salt o[32..40]
   ( algorithms 3.8 and 3.9, the qpdf formula; the lot 369 lines pinned
   the two wrong salts on vectors regenerated from the same code, so
   every real file answered a wrong file key ).
   Lot 381: the object key of algorithm 3.1 is the one the standard
   writes: an AESV3 ( R5/R6 ) file uses its FILE KEY untouched, AESV2
   appends the four byte salt 'sAlT' ( 73 41 6C 54 ) before the MD5, the
   RC4 filters hash without it, and the answer keeps min( n + 5, 16 )
   bytes. The SHA-256( fk || obj || gen ) and the salt-less MD5 of the
   lots 367-380 matched no producer: the reader's fallback on the raw
   file key was the very key an AESV3 stream needed, that is why the
   'PXC v2 R5' trap existed and why the AES-128 streams refused.
   SPDX-License-Identifier: MIT. */
#ifndef LESTANG_OUTILS_PDF_CRYPT_NATIVE_H
#define LESTANG_OUTILS_PDF_CRYPT_NATIVE_H

#include <stddef.h>
#include <stdint.h>

#if defined(_WIN32)
#define PDFC_EXPORT extern "C" __declspec(dllexport)
#else
#define PDFC_EXPORT extern "C" __attribute__((visibility("default")))
#endif

/* MD5 of [n] bytes, 16 bytes out. */
PDFC_EXPORT int pdfc_md5(const uint8_t *in, size_t n, uint8_t out[16]);

/* SHA-256/384/512 of [n] bytes, 32/48/64 bytes out. */
PDFC_EXPORT int pdfc_sha256(const uint8_t *in, size_t n, uint8_t out[32]);
PDFC_EXPORT int pdfc_sha384(const uint8_t *in, size_t n, uint8_t out[48]);
PDFC_EXPORT int pdfc_sha512(const uint8_t *in, size_t n, uint8_t out[64]);

/* RC4 ( symmetric ): [keylen] 1 to 256, the keystream xors [n] bytes
   from [in] into [out]. */
PDFC_EXPORT int pdfc_rc4(const uint8_t *key, size_t keylen,
                          const uint8_t *in, size_t n, uint8_t *out);

/* AES-CBC without padding, [keybits] 128, 192 or 256, [n] a multiple
   of 16, [iv] 16 bytes ( the PDF algorithms always answer it, a zero
   IV for /UE /OE /Perms, the stream head for the object streams ). */
PDFC_EXPORT int pdfc_aes_cbc_encrypt(const uint8_t *key, int keybits,
                                     const uint8_t iv[16], const uint8_t *in,
                                     size_t n, uint8_t *out);
PDFC_EXPORT int pdfc_aes_cbc_decrypt(const uint8_t *key, int keybits,
                                     const uint8_t iv[16], const uint8_t *in,
                                     size_t n, uint8_t *out);

/* AES on one raw 16-byte block ( ECB ), encrypt and decrypt. */
PDFC_EXPORT int pdfc_aes_ecb_encrypt_block(const uint8_t *key, int keybits,
                                         const uint8_t in[16],
                                         uint8_t out[16]);
PDFC_EXPORT int pdfc_aes_ecb_decrypt_block(const uint8_t *key, int keybits,
                                         const uint8_t in[16],
                                         uint8_t out[16]);

/* The whole-file decryption pass ( lot 367 ): walks [inLen] bytes of an
   encrypted PDF and writes a decrypted copy into a malloc'd buffer the
   caller releases with pdfc_free. [scheme] is the CryptScheme index of
   the Dart enum ( 1 rc4_40, 2 rc4_128, 3 aes128, 4 aes256R5, 5 aes256R6 ),
   pinned by test/pdf_crypt_ffi_contrat_test.dart ( lot 374 ),
   [lengthBytes] is the /Length of the crypt filter in bytes ( the RC4
   object-key derivation ), [encryptMetadata] is 0 when /EncryptMetadata
   is false ( the /Metadata stream then stays verbatim ). *allClear
   answers 1 when every stream was cleared ( the copy is written and
   /Encrypt blanked outside the streams ); when one stream resists the
   ORIGINAL bytes come back with *allClear = 0 and /Encrypt left alone
   ( all or nothing ). Lot 368: a file with an object stream (
   /ObjStm ) answers allClear = 0 with the ORIGINAL bytes ( the
   internal offsets of an ObjStm refer to the ciphertext layout, a
   whole-file copy would be inconsistent ), streams routed through
   a /CFM /None or /Identity filter are copied verbatim, and a
   /Length that counts the EOL before endstream is retried without
   it. [fileKeyLen] is 1..32 ( lot 379 ). Returns 0 on success, -1 on a
   bad argument. */
PDFC_EXPORT int pdfc_decrypt_pdf(int scheme, int lengthBytes, int encryptMetadata,
                                 const uint8_t *fileKey, size_t fileKeyLen,
                                 const uint8_t *in, size_t inLen,
                                 uint8_t **outBuf, size_t *outLen, int *allClear);

/* Releases a buffer pdfc_decrypt_pdf malloc'd. */
PDFC_EXPORT void pdfc_free(void *p);

/* Lot 369: the standard security handler as C exports, so the
   Dart side runs the whole password check inside the C++ core of the
   runner ( native ?? Dart ). Same scheme index as pdfc_decrypt_pdf.
   The buffers are caller-owned; only the stream buffers are malloc'd
   by the callee, released with pdfc_free. All return 0 on success,
   -1 on a bad argument ( pdfc_decrypt_stream/_auto also answer 1
   when the bytes refuse, pdfc_decrypt_perms -2 when no 'adb' mark
   rides in the decoded block ). */

/* Algorithm 2.B ( the R6 hash ): 32 bytes out. [pwLen] is truncated to
   127 bytes ( lot 379 ), like the Dart twin and the spec. */
PDFC_EXPORT int pdfc_hash_2b(const uint8_t *pw, size_t pwLen,
                             const uint8_t salt[8], const uint8_t *udata,
                             size_t udataLen, uint8_t out[32]);

/* Algorithm 3.2 ( R2-R4 ): [n] bytes of the file key into [out]. */
PDFC_EXPORT int pdfc_key_2a(const uint8_t pw32[32], const uint8_t *o,
                            size_t oLen, int32_t p, const uint8_t *id0,
                            size_t id0Len, int r, int n, int encryptMetadata,
                            uint8_t *out, size_t outCap);

/* Algorithm 2.A: the /U proof ( 32 bytes R2, 16 bytes R3/R4 ). [keyLen]
   is 1..16: 0 would SIGFPE the RC4 KSA ( lot 375 ) and above 16 would
   overflow the internal ki[16] ( lot 378 ); the export answers -1 on
   both, the process keeps running. */
PDFC_EXPORT int pdfc_u_2a(const uint8_t pw32[32], const uint8_t *id0,
                          size_t id0Len, const uint8_t *key, size_t keyLen,
                          int r, uint8_t out[32], size_t *outLen);

/* Algorithm 3.3: the owner key, [n] bytes into [out]. */
PDFC_EXPORT int pdfc_owner_key_2a(const uint8_t pw32[32], int r, int n,
                                  uint8_t *out, size_t outCap);

/* Algorithms 3.4/3.5: the decrypted /O, oLen bytes into [out], which
   must offer [outCap] >= oLen. [okLen] is 1..16 ( same ki[16] bound as
   pdfc_u_2a, lot 378 ). */
PDFC_EXPORT int pdfc_decrypt_o(const uint8_t *ok, size_t okLen,
                              const uint8_t *o, size_t oLen, int r,
                              uint8_t *out, size_t outCap);

/* The whole password check: *userOk / *ownerOk answer which side
   [pw] opens, *fileKey / *fileKeyLen answer the file key ( 0 length
   when nothing opens ). The password never leaves the call. [pw]
   carries the bytes of the revision, already encoded by the caller
   ( lot 380 ): 32 padded PDFDocEncoding bytes for R2-R5, the UTF-8 of
   the SASLprep form for R6. This core only pads and truncates, it
   never re-encodes, so a caller that hands the wrong form validates
   nothing. */
PDFC_EXPORT int pdfc_check_password(
    int scheme, int r, int lengthBytes, int32_t p, int encryptMetadata,
    const uint8_t *u, size_t uLen, const uint8_t *o, size_t oLen,
    const uint8_t *ue, size_t ueLen, const uint8_t *oe, size_t oeLen,
    const uint8_t *id0, size_t id0Len, const uint8_t *pw, size_t pwLen,
    int *userOk, int *ownerOk, uint8_t *fileKey, size_t *fileKeyLen);

/* Algorithm 3.1: the object key of [obj]/[gen] into [out], whose
   capacity is 32 bytes or more. An AESV3 ( R5/R6 ) file answers its
   file key untouched ( [fkLen] bytes ), AESV2 hashes
   MD5( fk || obj || gen || 'sAlT' ) and the RC4 filters
   MD5( fk || obj || gen ), both keeping min( n + 5, 16 ) bytes.
   [fkLen] is 1..32, anything else answers -1 ( lot 381 ). */
PDFC_EXPORT int pdfc_object_key(int scheme, int lengthBytes,
                                const uint8_t *fk, size_t fkLen, int32_t obj,
                                int32_t gen, uint8_t *out, size_t outCap);

/* One stream: 0 = decrypted into a malloc'd *outBuf ( pdfc_free ),
   1 = the bytes refuse, -1 = bad argument. [keyLen] is 1..32 ( 5..16
   RC4, 16/32 AES ); beyond it the export answers -1 ( lot 379 ). */
PDFC_EXPORT int pdfc_decrypt_stream(int scheme, const uint8_t *key,
                                    size_t keyLen, const uint8_t *raw,
                                    size_t n, uint8_t **outBuf,
                                    size_t *outLen);

/* One stream with the object key derived inside: 0 = decrypted,
   1 = nothing answered, -1 = bad argument. [fkLen] is 1..32 ( lot 379 ).
   *fallbackUsed is written but always 0: the raw file key fallback of
   the lots 367-380 decrypted an AESV3 stream with its own object key
   ( lot 381, the parameter stays for the ABI ). */
PDFC_EXPORT int pdfc_decrypt_stream_auto(int scheme, int lengthBytes,
                                         const uint8_t *fk, size_t fkLen,
                                         int32_t obj, int32_t gen,
                                         const uint8_t *raw, size_t n,
                                         uint8_t **outBuf, size_t *outLen,
                                         int *fallbackUsed);

/* The /Perms proof: 0 = decoded into *p and *encryptMetadata,
   -1 = bad argument, -2 = no 'adb' mark. */
PDFC_EXPORT int pdfc_decrypt_perms(const uint8_t *fileKey, size_t fileKeyLen,
                                   const uint8_t *perms, size_t permsLen,
                                   int32_t *p, int *encryptMetadata);

#endif /* LESTANG_OUTILS_PDF_CRYPT_NATIVE_H */
