# usage: awk -v col=2 -v mode=arb -f gen-l10n.awk keys.tsv   (one language)
BEGIN { FS = "|" }
{
  key = $1; val = $col;
  if (mode == "arb") printf "  \"%s\": \"%s\",\r\n", key, val;
  else {
    v = val; gsub(/'/, "\\\\'", v);
    printf "    '%s': '%s',\r\n", key, v;
  }
}
