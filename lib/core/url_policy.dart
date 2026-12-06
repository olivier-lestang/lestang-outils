/* The url policy shared by the PDF links ( lot 189 ) and the internet
   category ( lot 195 ): the pure rules that decide when an external
   url may open without asking. The domain of a url is extracted,
   only http and https are allowed at all, and the domains the user
   allowed once for all persist in the preferences ( capped ).
   Pure code, the test suite walks it.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';

/// The preferences key of the allowed domains.
const String kUrlAllowPrefKey = 'pdf-url-allow';

/// The cap of the allowed domains list.
const int kUrlAllowCap = 50;

/// The domain of a url: the host in lower case without its leading
/// "www.", null when the url has no host.
String? domainOf(String url) {
  final u = Uri.tryParse(url);
  if (u == null) return null;
  final h = u.host.toLowerCase();
  if (h.isEmpty) return null;
  return h.startsWith('www.') ? h.substring(4) : h;
}

/// Only the web schemes open: http and https, everything else
/// ( file, ftp, javascript, a custom scheme ) is refused.
bool schemeAllowed(String url) {
  final u = Uri.tryParse(url);
  return u != null && (u.scheme == 'http' || u.scheme == 'https');
}

/// The scheme of a raw address when it carries one the web refuses
/// ( lot 261 ): "ftp" for ftp://..., "file" for file://..., "mailto"
/// for mailto:..., null when the address walks in bare or with http
/// or https. The entry door of the shortcuts asks it before its
/// silent repair ( a https glued in front of ftp:// would bend the
/// record into a dead link ). A port is not a scheme: the host
/// with its port keeps its repair.
String? nonWebSchemeOf(String raw) {
  final t = raw.trim();
  if (t.isEmpty) return null;
  final m = RegExp(r'^([a-zA-Z][a-zA-Z0-9+.\-]*):').firstMatch(t);
  if (m == null) return null;
  final scheme = m.group(1)!.toLowerCase();
  if (scheme == 'http' || scheme == 'https') return null;
  final rest = t.substring(m.end);
  /* the // of ftp:// file:// reads the scheme out loud */
  if (rest.startsWith('//')) return scheme;
  /* a host with its port is not a scheme: the repair stays */
  if (RegExp(r'^[0-9]{2,5}(/|$)').hasMatch(rest)) return null;
  /* mailto: tel: javascript: data: refuse the record too */
  return scheme;
}

/// Adds a domain to the allowed list, deduplicated, capped.
List<String> urlAllowAdd(List<String> cur, String domain,
    {int cap = kUrlAllowCap}) {
  final d = domain.toLowerCase();
  if (d.isEmpty || cur.contains(d)) return cur;
  final next = [...cur, d];
  if (next.length > cap) return next.sublist(next.length - cap);
  return next;
}

/// Removes a domain from the allowed list.
List<String> urlAllowRemove(List<String> cur, String domain) {
  final d = domain.toLowerCase();
  return [for (final e in cur) if (e != d) e];
}

/// The domain is in the allowed list.
bool urlAllows(List<String> list, String domain) =>
    list.contains(domain.toLowerCase());

/// The allowed list as one JSON string for the preferences.
String urlAllowEncode(List<String> list) => jsonEncode(list);

/// The allowed list back from its JSON string, broken text reads as
/// the empty list.
List<String> urlAllowDecode(String raw) {
  try {
    final v = jsonDecode(raw);
    if (v is! List) return const [];
    return [for (final e in v) if (e is String) e];
  } catch (_) {
    return const [];
  }
}
