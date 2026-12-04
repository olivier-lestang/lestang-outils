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
    return [for (final e in v) if (e is String) e as String];
  } catch (_) {
    return const [];
  }
}
