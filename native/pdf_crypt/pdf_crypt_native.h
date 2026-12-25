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
   Lot 382: algorithm 2.B runs its rounds in AES-128-CBC ( key K[0..16),
   IV K[16..32), ISO 32000-2 7.6.4.4.4 step (b) ) and no longer in
   AES-256-CBC, which no producer writes and which refused the /U and
   /O of every real R5/R6 file; the AES-GCM crypt filter of
   ISO/TS 32003 ( /V 6 /R 7 /CFM /AESV4, the CryptScheme index 8 ) is
   open, a stream carrying a 12 byte IV at its head and a 16 byte tag at
   its end with the file key as the object key and no padding; the
   object key answer carries its real length ( 10 for RC4-40, 16 for
   AESV2/RC4-128, the file key for AESV3/GCM ) instead of a silent 32;
   the /Length of a stream is bounded by the room left in the FILE ( the
   window of pdfcLastDirectLength is the object header, an old clamp
   made the exact length path dead ); the offsets of the walk are size_t
   ( long is 32 bits on Windows ); the object header window is 8 KiB and
   the token bounds of 'N G obj' are checked; pdfc_check_password takes
   the capacity of the file key buffer; pdfc_decrypt_perms answers -1 on
   a bad argument and -2 only on a missing 'adb' mark; pdfc_md5 accepts
   a null input of length 0 as the empty message.
      lot 410: every export that answers through a pointer writes zero
   there before its first check ( *outBuf = nullptr, *outLen = 0,
   *allClear = 0, *userOk = 0, *fallbackUsed = 0 ), so a caller never
   reads its own stack through a refusal or a throw. pdfc_free_secure
   wipes [n] bytes: [n] is EXACTLY the length the answer carried ( the
   buffer of pdfc_decrypt_pdf, the *outLen of a stream ), never the
   capacity of the caller.
    */
#ifndef LESTANG_OUTILS_PDF_CRYPT_NATIVE_H
#define LESTANG_OUTILS_PDF_CRYPT_NATIVE_H

#include <stddef.h>
#include <stdint.h>

#if defined(_WIN32)
#define PDFC_EXPORT extern "C" __declspec(dllexport)
#else
#define PDFC_EXPORT extern "C" __attribute__((visibility("default")))
#endif

/* MD5 of [n] bytes, 16 bytes out. A null [in] with n 0 is the empty
   message ( lot 382 ). */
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

/* Lot 494: the scheme codes are the ABI with the Dart enum, written as
   constants rather than read from the position of a value. CryptScheme.code
   carries the same numbers on the Dart side, and the test of the lot 494
   compares the two tables. */
#define PDFC_SCHEME_NONE 0
#define PDFC_SCHEME_RC4_40 1
#define PDFC_SCHEME_RC4_128 2
#define PDFC_SCHEME_AES128 3
#define PDFC_SCHEME_AES256R5 4
#define PDFC_SCHEME_AES256R6 5
#define PDFC_SCHEME_PUBSEC 6
#define PDFC_SCHEME_UNKNOWN 7
#define PDFC_SCHEME_AESGCM 8

/* The whole-file decryption pass ( lot 367 ): walks [inLen] bytes of an
   encrypted PDF and writes a decrypted copy into a malloc'd buffer the
   caller releases with pdfc_free. [scheme] is the CryptScheme index of
   the Dart enum ( 1 rc4_40, 2 rc4_128, 3 aes128, 4 aes256R5, 5 aes256R6,
   8 aesGcm ),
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
   it. lot 389: /Length is matched as a whole name, so the /Length1,
   /Length2 and /Length3 of a Type1 font stream are left alone ( the old
   scan read '/Length 8 /Length1 50' as 1 and rewrote the font key into
   '/Length8' ), a stream without its endstream is never claimed clear,
   and a fresh xref is appended as soon as ONE object moved instead of
   when the deltas add up to a non-zero total ( two streams of +16 and
   -16 cancelled and the copy went out without a table ).
   [fileKeyLen] is 1..32 ( lot 379 ). Returns 0 on success, -1 on a
   bad argument. */
PDFC_EXPORT int pdfc_decrypt_pdf(int scheme, int lengthBytes, int encryptMetadata,
                                 const uint8_t *fileKey, size_t fileKeyLen,
                                 const uint8_t *in, size_t inLen,
                                 uint8_t **outBuf, size_t *outLen, int *allClear);

/* lot 496: same walk and answers as pdfc_decrypt_pdf, plus *outCap, the
   actual malloc capacity ( one byte for an empty answer ). Dart requires
   0 <= *outLen <= *outCap before reading and wipes *outCap bytes. The old
   export remains unchanged for older callers. */
PDFC_EXPORT int pdfc_decrypt_pdf_ex(int scheme, int lengthBytes, int encryptMetadata,
                                    const uint8_t *fileKey, size_t fileKeyLen,
                                    const uint8_t *in, size_t inLen,
                                    uint8_t **outBuf, size_t *outLen,
                                    int *allClear, size_t *outCap);

/* Lot 405: the same whole-file pass, FILE TO FILE. [inPath] and [outPath]
   are UTF-8 paths of [inPathLen] and [outPathLen] bytes ( 1..32767, no
   terminator needed ): the core reads the ciphertext itself, walks it and
   writes the clear copy to [outPath], truncated. Nothing crosses the
   boundary but the key and the two paths, so a 500 MB scan holds two
   buffers ( the file, the copy ) where pdfc_decrypt_pdf held four, and the
   Dart side holds none.
   Answers 0 when the copy is written with *allClear = 1, 1 when the pass
   refuses the file ( the original bytes would come back, so nothing is
   written and *allClear = 0: the caller keeps its own ciphertext ), -1 on
   a bad argument ( a null pointer, a path of 0 or more than 32767 bytes,
   an empty file, the two paths naming the SAME file ) or when the read or
   the write fails. [outPath] is opened only after the walk answered clear:
   a refusal never leaves a half written copy behind. Same scheme index and
   same 1..32 file key bounds as pdfc_decrypt_pdf.
   Windows: the path is converted from UTF-8 to UTF-16 and opened through
   CreateFileW with the extended-length prefix ( a UTF-8 fopen breaks on
   the first accented folder and refuses that prefix ); elsewhere the
   UTF-8 bytes go to fopen as they are. */
PDFC_EXPORT int pdfc_decrypt_pdf_file(
    int scheme, int lengthBytes, int encryptMetadata, const uint8_t *fileKey,
    size_t fileKeyLen, const uint8_t *inPath, size_t inPathLen,
    const uint8_t *outPath, size_t outPathLen, int *allClear);

/* Releases a buffer pdfc_decrypt_pdf malloc'd.
   Lot 494: every buffer the core hands to the caller is released by
   pdfc_free or pdfc_free_secure, never by the free() of the caller. Both
   sides must share the same C runtime: a core built as a separate DLL with
   /MD while the runner keeps /MT ( or the reverse ) would hand a pointer to
   the wrong heap and the release would corrupt it. The runner links the core
   into its own executable, which keeps the rule true today; keep it if the
   core ever becomes a DLL. */
PDFC_EXPORT void pdfc_free(void *p);

/* Lot 390: releases a buffer pdfc_decrypt_pdf malloc'd of [n] bytes and
   zeroes it first: the answer is a decrypted document, not free for the
   next allocation of the process to read. */
PDFC_EXPORT void pdfc_free_secure(void *p, size_t n);

/* Lot 369: the standard security handler as C exports, so the
   Dart side runs the whole password check inside the C++ core of the
   runner ( native ?? Dart ). Same scheme index as pdfc_decrypt_pdf.
   The buffers are caller-owned; only the stream buffers are malloc'd
   by the callee, released with pdfc_free. All return 0 on success,
   -1 on a bad argument ( pdfc_decrypt_stream/_auto also answer 1
   when the bytes refuse, pdfc_decrypt_perms -2 when no 'adb' mark
   rides in the decoded block ). */

/* Algorithm 2.B ( the R5/R6/R7 hash, AES-128-CBC since the lot 382 ):
   32 bytes out. [pwLen] is truncated to 127 bytes ( lot 379 ), like the
   Dart twin and the spec. */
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
   nothing. [fileKeyCap] is the capacity of [fileKey]: at least 16 bytes
   for R2-R4 ( the key is n bytes, 5..16 ), 32 for R5/R6/R7 ( lot 382;
   the export answers -1 below that instead of writing past the buffer ). */
PDFC_EXPORT int pdfc_check_password(
    int scheme, int r, int lengthBytes, int32_t p, int encryptMetadata,
    const uint8_t *u, size_t uLen, const uint8_t *o, size_t oLen,
    const uint8_t *ue, size_t ueLen, const uint8_t *oe, size_t oeLen,
    const uint8_t *id0, size_t id0Len, const uint8_t *pw, size_t pwLen,
    int *userOk, int *ownerOk, uint8_t *fileKey, size_t *fileKeyLen,
    size_t fileKeyCap);

/* Algorithm 3.1: the object key of [obj]/[gen] into [out], whose
   capacity is 32 bytes or more; *outLen answers how many of them are
   the key ( lot 382 ). An AESV3 ( R5/R6 ) or AES-GCM ( V6/R7 ) file
   answers its file key untouched ( [fkLen] bytes ), AESV2 hashes
   MD5( fk || obj || gen || 'sAlT' ) and the RC4 filters
   MD5( fk || obj || gen ), both keeping min( n + 5, 16 ) bytes ( 10 for
   RC4-40, 16 for AESV2 and RC4-128 ). [fkLen] is 1..32, anything else
   answers -1 ( lot 381 ). */
PDFC_EXPORT int pdfc_object_key(int scheme, int lengthBytes,
                                const uint8_t *fk, size_t fkLen, int32_t obj,
                                int32_t gen, uint8_t *out, size_t outCap,
                                size_t *outLen);

/* One stream: 0 = decrypted into a malloc'd *outBuf ( pdfc_free ),
   1 = the bytes refuse, -1 = bad argument. [keyLen] is 1..32 ( 5..16
   RC4, 16/32 AES ); beyond it the export answers -1 ( lot 379 ), and an
   RC4 key of 1..4 bytes answers 1 ( lot 390: a malformed call, algorithm
   3.1 never derives fewer than 5 bytes ). The
   AES-GCM scheme ( 8 ) reads IV 12 || ciphertext || tag 16 and answers
   1 when the tag does not authenticate ( lot 382 ).
   lot 389, the limits of that AES-GCM: the IV is EXACTLY 12 bytes
   ( J0 = IV || 0x00000001, the only length the PDF crypt filter writes;
   the 8 byte construction of SP 800-38D is not implemented and such a
   stream is refused, never decrypted under a wrong J0 ), the counter
   starts at 2 on 32 bits so a stream past 2^32 - 2 blocks ( about
   64 GiB ) would repeat the keystream, a size the 2 GiB /Length cap of
   a PDF rules out, and there is NO associated data: the tag
   authenticates the ciphertext alone, which is what a producer
   writes. */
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
   -1 = bad argument ( [fileKeyLen] not 32, [permsLen] below 16 ),
   -2 = no 'adb' mark ( lot 382 splits the two causes that shared -2 ). */
PDFC_EXPORT int pdfc_decrypt_perms(const uint8_t *fileKey, size_t fileKeyLen,
                                   const uint8_t *perms, size_t permsLen,
                                   int32_t *p, int *encryptMetadata);

/* Lot 603: the inflate of the core for the docinfo scan of the worker
   ( the object streams of the skeleton ride inflated, pdf_skeleton.dart
   in the pool ). Same walk and answers as the lot 432 fuzz hook
   ( pdfc_test_inflate, a CI build alone ): the two header bytes of the
   zlib wrapper are recognised and skipped when they ride, the Adler-32
   is NOT verified ( the pass vetoes on what it cannot decode, never on
   the honesty of a checksum ), a stream that inflates past [cap] is
   REFUSED, not truncated. 0 = decoded into a malloc'd *outBuf of
   *outLen bytes the caller releases with pdfc_free, 1 = the stream
   refuses ( a cap run over or a byte the walk cannot read ),
   -1 = a bad argument. */
PDFC_EXPORT int pdfc_inflate(const uint8_t *in, size_t n,
                            uint8_t **outBuf, size_t *outLen,
                            size_t cap);

/* Lot 604: the RSA PKCS#1 v1.5 verification of the signature core. The
   walk of the worker hands the public key, the signature and the digest
   it covered; the door runs sig^e mod n on the Montgomery mul and
   compares every byte of the EMSA block: 00 01, at least eight 0xff,
   00, the DigestInfo of the digest, the digest. The hashes stay the
   doors of the lot 407; only the public operation of the key lives
   here, no secret ever crosses. 1 = the block matches the digest,
   0 = it does not ( a signature of the wrong length answers 0 ),
   -1 = a bad argument ( a null pointer, a modulus past 1024 bytes, an
   even modulus, an exponent under 3, a digest that does not name its
   algorithm ). digest_alg: 0 = sha256, 1 = sha384, 2 = sha512. */
PDFC_EXPORT int pdfc_rsa_verify(const uint8_t *n, size_t n_len,
                                const uint8_t *e, size_t e_len,
                                const uint8_t *sig, size_t sig_len,
                                int digest_alg,
                                const uint8_t *digest, size_t digest_len);

/* Lot 411: the SESSION, the file key never in Dart. The standard
   security handler derives the file key from the password inside the
   core and keeps it there: the caller holds a handle and never a key.
   Every other export hands the key back ( pdfc_check_password,
   pdfc_decrypt_pdf, pdfc_decrypt_pdf_file ), so the Dart heap carries
   the secret of the document for the whole session; the two uses the
   render worker made of it ( the file to file pass of the lot 405, the
   /Contents of a signature of the lot 372 ) walk through the handle now.

   The handle is a COUNTER, never a pointer: a stale or twice closed
   handle answers -3 instead of reading freed memory, and two render
   workers of one process can hold two sessions at once ( the registry
   of the core is guarded by a mutex ). A session that is never closed
   leaks its 32 bytes of key until the process dies, and a process dies
   with its worker.

   pdfc_session_open answers 0 when the password opens nothing, when the
   arguments are refused or when the allocation fails, and a non-zero
   handle otherwise; *userOk / *ownerOk say which side opened the file,
   exactly like pdfc_check_password. The password buffer is never kept. */
PDFC_EXPORT uint64_t pdfc_session_open(
    int scheme, int r, int lengthBytes, int32_t p, int encryptMetadata,
    const uint8_t *u, size_t uLen, const uint8_t *o, size_t oLen,
    const uint8_t *ue, size_t ueLen, const uint8_t *oe, size_t oeLen,
    const uint8_t *id0, size_t id0Len, const uint8_t *pw, size_t pwLen,
    int *userOk, int *ownerOk);

/* Lot 432: the session of the lot 411 opened from a file key the caller
   ALREADY derived ( the whole check answered it, the worker keeps it for
   the pass of the lot 405 ). Same bounds, same lock, same registry and
   the same wipe as the password path: 2.B does not run twice for one
   opening. 0 when the key or the scheme is refused ( no handle, no row,
   nothing to close ), a non-zero handle otherwise. */
PDFC_EXPORT uint64_t pdfc_session_adopt(int scheme, int lengthBytes,
                                        int encryptMetadata,
                                        const uint8_t *fk, size_t fkLen);

/* Lot 433: the whole document in memory, the ciphertext read by PATH and
   the key of [h]. 0 = decrypted into a malloc'd *outBuf the caller
   releases with pdfc_free_secure ( which wipes it ), 1 = the pass refused
   the file, -1 = a bad argument, an unreadable file or no memory, -2 = an
   unknown or closed handle. The worker feeds pdfium from that buffer and
   writes no clear copy: this is the entry the clear at rest debt of the
   lots 411 and 412 was waiting for. */
PDFC_EXPORT int pdfc_session_decrypt_pdf(uint64_t h, const uint8_t *inPath,
                                         size_t inPathLen, uint8_t **outBuf,
                                         size_t *outLen, int *allClear);

/* lot 496: same session walk as pdfc_session_decrypt_pdf, with the real
   allocation capacity in *outCap so the caller can bound its copy and wipe. */
PDFC_EXPORT int pdfc_session_decrypt_pdf_ex(uint64_t h, const uint8_t *inPath,
                                            size_t inPathLen, uint8_t **outBuf,
                                            size_t *outLen, int *allClear,
                                            size_t *outCap);

/* The file to file pass of the lot 405 with the key of [h]: 0 = the
   clear copy is written with *allClear = 1, 1 = the pass refused the
   file and wrote nothing, -1 = a bad argument or the disk, -2 = an
   unknown or closed handle ( the same split the streams use ). */
PDFC_EXPORT int pdfc_session_decrypt_file(uint64_t h, const uint8_t *inPath,
                                          size_t inPathLen,
                                          const uint8_t *outPath,
                                          size_t outPathLen, int *allClear);

/* One stream with the object key of algorithm 3.1 derived from the key
   of [h]: 0 = decrypted into a malloc'd *outBuf ( pdfc_free ), 1 = the
   bytes refuse, -1 = a bad argument, -2 = an unknown or closed handle.
   *fallbackUsed is written but always 0 ( the parameter stays for the
   shape of pdfc_decrypt_stream_auto ). */
PDFC_EXPORT int pdfc_session_decrypt_stream(uint64_t h, int32_t obj,
                                            int32_t gen, const uint8_t *raw,
                                            size_t n, uint8_t **outBuf,
                                            size_t *outLen, int *fallbackUsed);

/* Releases [h]: the key leaves zeroed. 0 when it closed, -3 for an
   unknown or already closed handle ( closing twice is a bug of the
   caller that never walks freed memory ). */
PDFC_EXPORT int pdfc_session_close(uint64_t h);

/* Lot 494: the promise of the lot 431 made measurable. Answers 1 when
   the OS took the lock of the pages that hold the key of [h] ( VirtualLock
   or mlock ), 0 when it refused ( a working set quota, a hardened kernel:
   the key stays, the promise alone is lost ), -3 for an unknown handle.
   The report of the worker rides the answer as keyLocked. */
PDFC_EXPORT int pdfc_session_locked(uint64_t h);

/* Lot 431: the session keeps its key on pages the OS locks ( VirtualLock
   under Windows, mlock elsewhere, MADV_DONTDUMP on Linux when the kernel
   carries it ), and the destructor of the session is the one place that
   unlocks and wipes them. The granularity is the page: a 32 byte key
   locks the page that holds it, which is what a heap allocated session
   can promise without an arena of its own. A refusal of the OS answers
   nothing and breaks nothing, the wipe stays.

   pdfc_last_error answers the message of the last exception this THREAD
   trapped ( null when nothing threw since the clear ), naming the export
   and never an argument: a path or a password has no business in a log.
   A refused argument writes no message, so a caller reads it only after a
   refusal it cannot explain. pdfc_last_error_clear forgets it. */
PDFC_EXPORT const char *pdfc_last_error(void);
PDFC_EXPORT void pdfc_last_error_clear(void);

#endif /* LESTANG_OUTILS_PDF_CRYPT_NATIVE_H */
