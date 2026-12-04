/* The network policy of the app ( lot 195 ): the pure rules that
   decide which url the app may fetch and which answer it accepts.
   Only http and https leave the app, no url with credentials, and
   the hosts that stay inside the machine ( loopback, private and
   link-local ranges, the cloud metadata endpoint, the local name
   suffixes ) are refused, so a fetched page or a redirect cannot
   walk the app into the local network ( SSRF ). The answers are
   capped in size and must answer 2xx. Pure code, the test suite
   walks it.
   Known limit, documented on purpose: the host is checked before the
   DNS resolution, a DNS name that rebinds to a private address after
   the check stays a risk; the confined net worker ( the default on
   the desktop ) lowers it, it resolves inside the sandbox.
   SPDX-License-Identifier: MIT. */

/// The verdict of the check of one url.
enum NetVerdict {
  /// The url may be fetched.
  allowed,

  /// The text is not an url at all.
  badUrl,

  /// Only http and https leave the app.
  badScheme,

  /// No host to walk to.
  noHost,

  /// Credentials in the url ( user:pass@host ) are refused.
  userinfo,

  /// The host stays inside the machine ( loopback, private range,
  /// metadata, local suffix ).
  blockedHost,
}

/// The limits of the gate: the size of one answer, the time of one
/// call, the number of redirects followed ( each one re-checked ).
class NetPolicy {
  const NetPolicy({
    this.maxBytes = 4 * 1024 * 1024,
    this.timeout = const Duration(seconds: 15),
    this.maxRedirects = 5,
  });

  /// The cap of one answer, in bytes.
  final int maxBytes;

  /// The time of one call, redirects included.
  final Duration timeout;

  /// The redirects followed at most, each one re-checked.
  final int maxRedirects;

  /// The verdict for [url].
  NetVerdict checkUrl(String url) {
    final u = Uri.tryParse(url);
    if (u == null) return NetVerdict.badUrl;
    if (u.scheme != 'http' && u.scheme != 'https') {
      return NetVerdict.badScheme;
    }
    final host = u.host.toLowerCase();
    if (host.isEmpty) return NetVerdict.noHost;
    if (u.userInfo.isNotEmpty) return NetVerdict.userinfo;
    if (isBlockedHost(host)) return NetVerdict.blockedHost;
    return NetVerdict.allowed;
  }

  /// The answer is accepted when it answers 2xx and stays under the
  /// cap ( the cap is enforced again while the body streams in ).
  bool responseAllowed(int status, int bodyBytes) =>
      status >= 200 && status < 300 && bodyBytes <= maxBytes;
}

/// True when [host] stays inside the machine and is never fetched:
/// the loopback, the private and link-local IPv4 ranges, the carrier
/// grade NAT range, the cloud metadata address, the IPv6 loopback
/// and link-local and unique-local forms, every literal IPv6, the
/// decimal/hex/octal disguises of an IPv4 address, and the local
/// name suffixes ( .local, .lan, .home, .corp, .internal,
/// .localhost ).
bool isBlockedHost(String host) {
  var h = host.toLowerCase();
  if (h.endsWith('.')) h = h.substring(0, h.length - 1);
  if (h == 'localhost' || h.endsWith('.localhost')) return true;
  for (final suffix in [
    '.local',
    '.lan',
    '.home',
    '.corp',
    '.internal',
    '.localdomain',
  ]) {
    if (h.endsWith(suffix)) return true;
  }
  /* a literal IPv6 ( [::1] arrives as ::1 ) never leaves: the app
     walks DNS names, not raw v6 addresses */
  if (h.contains(':')) return true;
  /* the disguises of one IPv4 number: decimal, hex, octal */
  if (RegExp(r'^0x[0-9a-f]+$').hasMatch(h)) return true;
  if (RegExp(r'^[0-9]+$').hasMatch(h)) return true;
  if (RegExp(r'^0[0-7]+$').hasMatch(h)) return true;
  final parts = h.split('.');
  if (parts.length == 4 &&
      parts.every((p) => RegExp(r'^[0-9]{1,3}$').hasMatch(p))) {
    final o = parts.map(int.parse).toList();
    if (o.any((x) => x > 255)) return true;
    if (o[0] == 0 || o[0] == 10 || o[0] == 127) return true;
    if (o[0] == 172 && o[1] >= 16 && o[1] <= 31) return true;
    if (o[0] == 192 && o[1] == 168) return true;
    if (o[0] == 169 && o[1] == 254) return true; /* metadata + link-local */
    if (o[0] == 100 && o[1] >= 64 && o[1] <= 127) return true; /* CGNAT */
    if (o[0] == 192 && o[1] == 0) return true; /* 192.0.0/24, 192.0.2 test */
    if (o[0] == 198 && (o[1] == 18 || o[1] == 19)) return true;
    if (o[0] >= 224) return true; /* multicast and reserved */
    return false;
  }
  return false;
}
