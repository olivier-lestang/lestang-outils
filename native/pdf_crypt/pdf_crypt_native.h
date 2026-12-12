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
   the caller hands the input and the output buffers.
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
   it. Returns 0 on success, -1 on a bad argument. */
PDFC_EXPORT int pdfc_decrypt_pdf(int scheme, int lengthBytes, int encryptMetadata,
                                 const uint8_t *fileKey, size_t fileKeyLen,
                                 const uint8_t *in, size_t inLen,
                                 uint8_t **outBuf, size_t *outLen, int *allClear);

/* Releases a buffer pdfc_decrypt_pdf malloc'd. */
PDFC_EXPORT void pdfc_free(void *p);

#endif /* LESTANG_OUTILS_PDF_CRYPT_NATIVE_H */
