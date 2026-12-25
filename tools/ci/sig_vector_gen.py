#!/usr/bin/env python3
"""Lot 604: the fixed RSA/CMS/X.509 parity vectors of the native
signature core ( tools/ci/sig_vector_gen.py ). Every prime is a
constant, so the output is deterministic: the C++ self-test of the
worker and the Dart twin test verify the very same bytes.
SPDX-License-Identifier: MIT."""
import hashlib, json, sys

# --- DER writer ( mirror of the Dart test writer ) ---
def w_len(l):
    if l < 128: return bytes([l])
    b = []; v = l
    while v > 0: b.insert(0, v & 0xff); v >>= 8
    return bytes([0x80 | len(b)] + b)
def w_tlv(tag, content): return bytes([tag]) + w_len(len(content)) + content
def w_seq(kids): return w_tlv(0x30, b''.join(kids))
def w_set(kids): return w_tlv(0x31, b''.join(kids))
def w_int(v):
    b = [0]; x = v
    if x > 0:
        b = []
        while x > 0: b.insert(0, x & 0xff); x >>= 8
    if b and b[0] & 0x80: b.insert(0, 0)
    return w_tlv(0x02, bytes(b))
def w_oid(dotted):
    p = [int(x) for x in dotted.split('.')]
    out = [p[0]*40 + p[1]]
    for i in range(2, len(p)):
        v = p[i]; stack = [v & 0x7f]; v >>= 7
        while v > 0: stack.append(0x80 | (v & 0x7f)); v >>= 7
        out += stack[::-1]
    return w_tlv(0x06, bytes(out))
def w_null(): return w_tlv(0x05, b'')
def w_octet(b): return w_tlv(0x04, b)
def w_bit(der): return w_tlv(0x03, b'\x00' + der)
def w_utf8(s): return w_tlv(0x0c, s.encode())
def w_utc(y, mo, d, h, mi, s): return w_tlv(0x17, ('%02d%02d%02d%02d%02d%02dZ' % (y % 100, mo, d, h, mi, s)).encode())
def w_ctx0(content): return w_tlv(0xa0, content)
def w_name(cn): return w_seq([w_set([w_seq([w_oid('2.5.4.3'), w_utf8(cn)])])])

# --- the fixed test keys ---
P512 = 0xAED0761C027A6CCF5F6A586895D342E04E87C3B4EFBF813E44BBC7068F335CCF
Q512 = 0xD6922E7FE961FE64D1D8CAEC3257BFEC56D0F48108C5616A53618ED89C721D87
PROOT = 0x87AD411EF5508E3F846D37F0915C4D2BC080E818471E0233A4D9EE065A311355
QROOT = 0xDE6E76E783B801A981E20F0C923422BACAF14877A8F106D042DCB5751FE09B6F
P2048 = 0xB063262516B0AA92C170FD55C230B7D20FB262C41ED46CF7C68202F7613FAB662E5C9513C2D14F77778D2B7B3B0241E7B71921D6E552FE255095D5672E0D407CFFCEC7EF424FC91ECEBE9FDD79B0E403B8F7E77CD6D8ABFD8BCE74E22DCC46BEB83BA4C2F0508FB8576320E545883E2DEB20346CDC406886CDE30AF6D8DC7761
Q2048 = 0xF7ED9B2BC93F3E55A8A5356B94C6555325616681A53F153DFAD10E6DD9497123051B0C34F73D752F13E16FBE695043DB4DD51538A51C0ADF7C4678A78D72F08AC9F3199723F5CE92D3687012EE6F2975856A98E34EF66FC5DB935297683B4440C3DBECC1A0D3633F27A4583F5EEF19278539C5596248CB5DD6CE8734BB2C92D9
E = 65537
def keypair(p, q):
    n = p * q
    return n, pow(E, -1, (p - 1) * (q - 1))
N512, D512 = keypair(P512, Q512)
NROOT, DROOT = keypair(PROOT, QROOT)
N2048, D2048 = keypair(P2048, Q2048)

PREFIX_SHA256 = bytes.fromhex('3031300d060960864801650304020105000420')

def rsa_sign(digest, d, n):
    k = (n.bit_length() + 7) // 8
    ps = b'\xff' * (k - len(PREFIX_SHA256) - len(digest) - 3)
    em = b'\x00\x01' + ps + b'\x00' + PREFIX_SHA256 + digest
    return pow(int.from_bytes(em, 'big'), d, n).to_bytes(k, 'big')

OID_RSA = '1.2.840.113549.1.1.1'
OID_SHA256RSA = '1.2.840.113549.1.1.11'
OID_SHA256 = '2.16.840.1.101.3.4.2.1'

def spki(n):
    return w_seq([w_seq([w_oid(OID_RSA), w_null()]),
                  w_bit(w_seq([w_int(n), w_int(E)]))])

def make_cert(serial, issuer_cn, subject_cn, validity, pub_n, sign_d, sign_n):
    t = w_seq([
        w_ctx0(w_int(2)),
        w_int(serial),
        w_seq([w_oid(OID_SHA256RSA), w_null()]),
        w_name(issuer_cn),
        w_seq([w_utc(*validity[0]), w_utc(*validity[1])]),
        w_name(subject_cn),
        spki(pub_n),
    ])
    sig = rsa_sign(hashlib.sha256(t).digest(), sign_d, sign_n)
    return w_seq([t, w_seq([w_oid(OID_SHA256RSA), w_null()]), w_bit(sig)])

VAL = ((26, 1, 1, 0, 0, 0), (27, 1, 1, 0, 0, 0))
root_cert = make_cert(1, 'Lestang Root', 'Lestang Root', VAL, NROOT, DROOT, NROOT)
leaf_cert = make_cert(2, 'Lestang Root', 'Lestang Leaf', VAL, N512, DROOT, NROOT)

# --- the covered content: two ByteRange segments of a fake document ---
seg1 = b'Lestang signature parity vector 604: '
seg2 = b'the native walk trusts no one.'
content_digest = hashlib.sha256(seg1 + seg2).digest()

ATTRS_CONTENT = b''.join([
    w_seq([w_oid('1.2.840.113549.1.9.3'), w_set([w_seq([w_oid('1.2.840.113549.1.7.1')])])]),
    w_seq([w_oid('1.2.840.113549.1.9.5'), w_set([w_utc(26, 6, 15, 12, 0, 0)])]),
    w_seq([w_oid('1.2.840.113549.1.9.4'), w_set([w_octet(content_digest)])]),
])
ATTRS_DIGEST = hashlib.sha256(w_tlv(0x31, ATTRS_CONTENT)).digest()

def signer_info(md_digest):
    attrs_content = ATTRS_CONTENT
    attrs = w_tlv(0xa0, attrs_content)
    # the signature walks the signed attributes RE-TAGGED as a SET
    sig = rsa_sign(ATTRS_DIGEST, D512, N512)
    return w_seq([
        w_int(1),
        w_seq([w_name('Lestang Root'), w_int(2)]),
        w_seq([w_oid(OID_SHA256), w_null()]),
        attrs,
        w_seq([w_oid(OID_SHA256RSA), w_null()]),
        w_octet(sig),
    ])

def signed_data(certs, si):
    body = w_seq([
        w_int(1),
        w_set([w_seq([w_oid(OID_SHA256), w_null()])]),
        w_seq([w_oid('1.2.840.113549.1.7.1')]),
    ])
    if certs: body += w_ctx0(b''.join(certs))
    body += w_set(si)
    return w_seq([w_oid('1.2.840.113549.1.7.2'), w_ctx0(w_tlv(0x30, body))])

cms = signed_data([leaf_cert, root_cert], [signer_info(content_digest)])
cms_nocerts = signed_data([], [signer_info(content_digest)])

gap = b'\x00\x00\x00\x00\x00'
tail = b'trailing bytes outside the range'
doc = seg1 + gap + seg2 + tail
byte_range = [0, len(seg1), len(seg1) + len(gap), len(seg2)]

smoke_digest = hashlib.sha256(b'the 2048-bit vector of lot 604').digest()
smoke_sig = rsa_sign(smoke_digest, D2048, N2048)

out = {
    'smoke512': {'nHex': format(N512, 'x'), 'eHex': '10001',
                 'sigHex': rsa_sign(ATTRS_DIGEST, D512, N512).hex(),
                 'digestHex': ATTRS_DIGEST.hex()},
    'contentHex': (seg1 + seg2).hex(),
    'docHex': doc.hex(),
    'byteRange': byte_range,
    'cmsHex': cms.hex(),
    'cmsNoCertsHex': cms_nocerts.hex(),
    'leafFingerprint': hashlib.sha256(leaf_cert).hexdigest(),
    'rootFingerprint': hashlib.sha256(root_cert).hexdigest(),
    'smoke2048': {'nHex': format(N2048, 'x'), 'eHex': '10001',
                  'sigHex': smoke_sig.hex(), 'digestHex': smoke_digest.hex()},
}
print(json.dumps(out, indent=1))
print('cms bytes', len(cms), 'doc bytes', len(doc), 'content bytes', len(seg1)+len(seg2), file=sys.stderr)
