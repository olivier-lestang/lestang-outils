#!/usr/bin/env python3
"""Build deterministic fixtures for the lot 646 native command probe.

The RSA/CMS vectors come from sig_vector_gen.py. The encrypted variants use
the independent R2 RC4-40 algorithms from the PDF specification. Base64
sidecars keep the binary fixtures reviewable and let CI restore their exact
bytes without requiring a PDF package on the runner.

SPDX-License-Identifier: MIT
"""

import base64
import contextlib
import hashlib
import io
import json
from pathlib import Path
import re
import struct
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(HERE))
with contextlib.redirect_stdout(io.StringIO()):
    import sig_vector_gen as sig

PASSWORD = b"user123"
OWNER_PASSWORD = b"owner456"
ID0 = bytes.fromhex("0123456789abcdeffedcba9876543210")
P_VALUE = -3392
PAD = bytes.fromhex(
    "28bf4e5e4e758a4164004e56fffa01082e2e00b6d0683e802f0ca9fe6453697a"
)


def rc4(key, data):
    if not 1 <= len(key) <= 256:
        raise ValueError("invalid RC4 key length")
    state = list(range(256))
    j = 0
    for i in range(256):
        j = (j + state[i] + key[i % len(key)]) & 0xFF
        state[i], state[j] = state[j], state[i]
    out = bytearray()
    i = 0
    j = 0
    for value in data:
        i = (i + 1) & 0xFF
        j = (j + state[i]) & 0xFF
        state[i], state[j] = state[j], state[i]
        out.append(value ^ state[(state[i] + state[j]) & 0xFF])
    return bytes(out)


def padded(password):
    return (password + PAD)[:32]


def derive_r2():
    # Algorithms 3.3, 3.2 and 3.4 for /V 1 /R 2. The owner key is the
    # first five bytes of MD5(padded owner), with no R3 revision loop.
    owner_key = hashlib.md5(padded(OWNER_PASSWORD)).digest()[:5]
    owner_entry = rc4(owner_key, padded(PASSWORD))
    permission = struct.pack("<i", P_VALUE)
    file_key = hashlib.md5(
        padded(PASSWORD) + owner_entry + permission + ID0
    ).digest()[:5]
    user_entry = rc4(file_key, PAD)
    return owner_entry, user_entry, file_key


O_ENTRY, U_ENTRY, FILE_KEY = derive_r2()

# Independent vector pinned by test/pdf_crypt_test.dart. This catches a
# generator regression before any fixture reaches the confined worker.
assert O_ENTRY.hex() == (
    "c63252ef6cec9d155b3fd98e1f183d699"
    "5709044e08ebe1c6ac676d673d65ae9"
)
assert U_ENTRY.hex() == (
    "2e8b5121f2266eb7fd826570dc64bef7"
    "05a3a4a6845a46eec10af6249b91b030"
)
assert FILE_KEY.hex() == "05502ea2c2"


def object_key(number, generation=0):
    material = (
        FILE_KEY
        + struct.pack("<I", number)[:3]
        + struct.pack("<I", generation)[:2]
    )
    return hashlib.md5(material).digest()[: min(len(FILE_KEY) + 5, 16)]


def crypt_string(clear, number):
    return b"<" + rc4(object_key(number), clear).hex().encode() + b">"


def encrypt_literal_strings(data, number):
    """Encrypt PDF literal strings outside streams and emit hex strings."""
    out = bytearray()
    cursor = 0
    while cursor < len(data):
        if data[cursor] != 0x28:  # (
            out.append(data[cursor])
            cursor += 1
            continue
        start = cursor
        cursor += 1
        depth = 1
        clear = bytearray()
        while cursor < len(data) and depth:
            value = data[cursor]
            if value == 0x5C:  # backslash
                cursor += 1
                if cursor >= len(data):
                    raise ValueError("unterminated literal string escape")
                escaped = data[cursor]
                escapes = {
                    ord("n"): 10,
                    ord("r"): 13,
                    ord("t"): 9,
                    ord("b"): 8,
                    ord("f"): 12,
                }
                if escaped in escapes:
                    clear.append(escapes[escaped])
                    cursor += 1
                elif 48 <= escaped <= 55:
                    digits = bytearray([escaped])
                    cursor += 1
                    while (
                        cursor < len(data)
                        and len(digits) < 3
                        and 48 <= data[cursor] <= 55
                    ):
                        digits.append(data[cursor])
                        cursor += 1
                    clear.append(int(digits.decode(), 8) & 0xFF)
                else:
                    clear.append(escaped)
                    cursor += 1
                continue
            if value == 0x28:
                depth += 1
                clear.append(value)
            elif value == 0x29:
                depth -= 1
                if depth:
                    clear.append(value)
            else:
                clear.append(value)
            cursor += 1
        if depth:
            raise ValueError("unterminated literal string")
        out.extend(crypt_string(bytes(clear), number))
        if cursor == start:
            raise AssertionError("literal parser made no progress")
    return bytes(out)


def encrypt_object(data, number):
    stream_at = data.find(b"stream\n")
    if stream_at < 0:
        return encrypt_literal_strings(data, number)
    end_at = data.find(b"\nendstream", stream_at + 7)
    if end_at < 0:
        raise ValueError("object stream has no endstream")
    header = encrypt_literal_strings(data[: stream_at + 7], number)
    clear_stream = data[stream_at + 7 : end_at]
    encrypted_stream = rc4(object_key(number), clear_stream)
    # RC4 preserves the stream length, so the existing direct /Length stays
    # exact. The content stream's own literal strings are covered whole.
    return header + encrypted_stream + data[end_at:]


def source_objects():
    body = sig.FIXTURE_BASE.split(b"\n", 1)[1]
    matches = list(re.finditer(rb"(?m)^(\d+) 0 obj\n", body))
    objects = {}
    for index, match in enumerate(matches):
        end = matches[index + 1].start() if index + 1 < len(matches) else len(body)
        number = int(match.group(1))
        objects[number] = body[match.start() : end]
    if sorted(objects) != list(range(1, 11)):
        raise AssertionError("unexpected signed fixture base objects")
    return {number: encrypt_object(data, number) for number, data in objects.items()}


ENCRYPTED_OBJECTS = source_objects()
ENCRYPT_DICTIONARY = (
    b"12 0 obj\n<< /Filter /Standard /V 1 /R 2 "
    b"/O <" + O_ENTRY.hex().encode() + b"> /U <" + U_ENTRY.hex().encode() +
    b"> /P -3392 >>\nendobj\n"
)


def build_pdf(objects, signed):
    if 12 not in objects:
        raise AssertionError("the trailer /Encrypt reference must resolve")
    header = b"%PDF-1.4\n%ASCII\n"
    body = bytearray(header)
    offsets = {}
    for number in sorted(objects):
        offsets[number] = len(body)
        body.extend(objects[number])
    xref_at = len(body)
    size = max(max(objects), 12) + 1
    rows = [b"0000000000 65535 f \n"]
    for number in range(1, size):
        if number in offsets:
            rows.append(b"%010d 00000 n \n" % offsets[number])
        else:
            rows.append(b"0000000000 00000 f \n")
    body.extend(b"xref\n0 %d\n" % size)
    body.extend(b"".join(rows))
    body.extend(
        b"trailer\n<< /Size %d /Root 1 0 R /Info 10 0 R /Encrypt 12 0 R "
        b"/ID [<%s> <%s>] >>\nstartxref\n%d\n%%%%EOF\n"
        % (size, ID0.hex().encode(), ID0.hex().encode(), xref_at)
    )
    whole = bytes(body)
    if not signed:
        return whole
    contents = whole.find(b"/Contents <")
    if contents < 0:
        raise AssertionError("signature Contents is missing")
    start = contents + len(b"/Contents ")
    close = whole.find(b">", start)
    if close < 0:
        raise AssertionError("signature Contents is unterminated")
    end = close + 1
    return whole, [0, start, end, len(whole) - end]


def signature_object(byte_range, encrypted_cms_hex):
    return (
        b"11 0 obj\n<< /Type /Sig /Filter /Adobe.PPKLite "
        b"/SubFilter /adbe.pkcs7.detached /ByteRange [0 %d %d %d] "
        b"/Contents <%s> >>\nendobj\n"
        % (
            byte_range[1],
            byte_range[2],
            byte_range[3],
            encrypted_cms_hex.encode(),
        )
    )


def build_signed_encrypted():
    byte_range = [0, 0, 0, 0]
    dummy_cms = sig.fixture_cms(bytes(32))
    encrypted_hex = rc4(object_key(11), dummy_cms).hex()
    for _ in range(32):
        objects = dict(ENCRYPTED_OBJECTS)
        objects[11] = signature_object(byte_range, encrypted_hex)
        objects[12] = ENCRYPT_DICTIONARY
        whole, measured_range = build_pdf(objects, signed=True)
        digest = hashlib.sha256(
            whole[: measured_range[1]]
            + whole[measured_range[2] : measured_range[2] + measured_range[3]]
        ).digest()
        clear_cms = sig.fixture_cms(digest)
        if len(clear_cms) != len(dummy_cms):
            raise AssertionError("CMS length moved during the fixpoint")
        measured_hex = rc4(object_key(11), clear_cms).hex()
        if measured_range == byte_range and measured_hex == encrypted_hex:
            # Verify the exact digest over the final ciphertext segments.
            verified = hashlib.sha256(
                whole[: byte_range[1]]
                + whole[byte_range[2] : byte_range[2] + byte_range[3]]
            ).digest()
            if verified != digest:
                raise AssertionError("signed ciphertext digest is unstable")
            return whole, byte_range
        byte_range = measured_range
        encrypted_hex = measured_hex
    raise AssertionError("signed encrypted fixture did not converge")


def repaired_quadrants():
    path = ROOT / "test" / "corpus" / "pdf-render-quadrants.pdf"
    clear = path.read_bytes()
    needle = b"/Type /Page "
    if clear.count(needle) != 1:
        raise AssertionError("unexpected quadrant page dictionary")
    broken = clear.replace(needle, b"/Type (Page)")
    if len(broken) != len(clear):
        raise AssertionError("the loose page repair must preserve length")
    return broken


def main():
    signed_encrypted, byte_range = build_signed_encrypted()
    encrypted_objects = dict(ENCRYPTED_OBJECTS)
    encrypted_objects[12] = ENCRYPT_DICTIONARY
    fixtures = {
        "pdf-render-probe.pdf": sig.fixture,
        "pdf-render-encrypted.pdf": build_pdf(encrypted_objects, signed=False),
        "pdf-render-signed-encrypted.pdf": signed_encrypted,
        "pdf-render-repaired.pdf": repaired_quadrants(),
    }
    corpus = ROOT / "test" / "corpus"
    corpus.mkdir(parents=True, exist_ok=True)
    manifest = {
        "version": 1,
        "password": PASSWORD.decode(),
        "trustedRoot": sig.out["fixtureRootFingerprint"],
        "trustedLeaf": sig.out["fixtureLeafFingerprint"],
        "fixtures": {},
    }
    for name, data in fixtures.items():
        (corpus / name).write_bytes(data)
        encoded = base64.b64encode(data).decode() + "\n"
        sidecar = name + ".base64"
        (corpus / sidecar).write_text(encoded, encoding="ascii")
        manifest["fixtures"][name] = {
            "base64": sidecar,
            "sha256": hashlib.sha256(data).hexdigest(),
            "bytes": len(data),
        }
    manifest["signedEncryptedByteRange"] = byte_range
    (corpus / "native-commands-manifest.json").write_text(
        json.dumps(manifest, indent=2) + "\n", encoding="utf-8"
    )
    print(json.dumps(manifest, indent=2))


if __name__ == "__main__":
    main()
