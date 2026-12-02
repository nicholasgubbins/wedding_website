#!/usr/bin/env bash
# Freeze the live wedding site into ./site as plain static files.
# Run once, while the DigitalOcean copy is still serving. The snapshot is then committed and never rebuilt.
set -uo pipefail

ORIGIN="${ORIGIN:-https://wedding.pashagubbins.com}"
OUT="${OUT:-site}"
HOST="${ORIGIN#https://}"
ROUTES=(/ /schedule/ /Sicily/ /travel/ /registry/ /faq/ /rsvp/ /404.html)

rm -rf "$OUT" && mkdir -p "$OUT" && cd "$OUT"

get() { # get /path: download one file from the origin, keeping its path
  local p="$1"
  [ -s ".$p" ] && return 0
  mkdir -p "$(dirname ".$p")"
  curl -fsSL --retry 3 "$ORIGIN$p" -o ".$p" || { rm -f ".$p"; echo "  missing: $p"; }
}

echo "== Pages and everything they load"
for r in "${ROUTES[@]}"; do
  wget --quiet --page-requisites --no-host-directories --restrict-file-names=nocontrol \
       -e robots=off --domains "$HOST" --tries 3 --timeout 30 "$ORIGIN$r" || true
done

# wget keeps query strings in filenames (icon.png?v=abc). Static hosting ignores the query, so strip it.
find . -type f -name '*\?*' | while read -r f; do mv -f "$f" "${f%%\?*}"; done

echo "== Gatsby page data, used for client-side navigation"
get /page-data/app-data.json
for r in index schedule Sicily travel registry faq rsvp 404 404.html; do get "/page-data/$r/page-data.json"; done
for h in $(grep -ho '"staticQueryHashes":\[[^]]*\]' page-data/*/page-data.json 2>/dev/null | grep -o '[0-9]\+' | sort -u); do
  get "/page-data/sq/d/$h.json"
done

echo "== Every JS chunk and the manifest"
get /chunk-map.json
get /webpack.stats.json
for f in $(grep -o '"/[^"]*\.js"' chunk-map.json 2>/dev/null | tr -d '"' | sort -u); do get "$f"; done
# webpack.stats.json lists every emitted JS and CSS asset, including lazy-loaded shared chunks.
for f in $(grep -o '"name":"[^"/]*\.\(js\|css\)"' webpack.stats.json 2>/dev/null | cut -d'"' -f4 | sort -u); do get "/$f"; done

# The webpack runtime builds lazy chunk names as (name or id)-hash.js from two maps. Some chunks are only listed there.
for f in $(python3 - webpack-runtime-*.js <<'PY'
import re, sys
src = open(sys.argv[1]).read()
maps = [dict(re.findall(r'(\d+):"([^"]+)"', m)) for m in re.findall(r'\{\d+:"[^"]+"(?:,\d+:"[^"]+")*\}', src)]
names = next((m for m in maps if any(not re.fullmatch(r'[0-9a-f]{20}', v) for v in m.values())), {})
hashes = next((m for m in maps if m and all(re.fullmatch(r'[0-9a-f]{20}', v) for v in m.values())), {})
for i, h in hashes.items():
    print(f"/{names.get(i, i)}-{h}.js")
PY
); do get "$f"; done

echo "== Anything else the HTML references on this origin (stylesheets, preloads, icons)"
for f in $(cat $(find . -name '*.html' -type f) | grep -oE '(src|href|content)="/[^"/][^"]*"' | cut -d'"' -f2 | sed 's/[?#].*//' | sort -u); do
  case "$f" in */) ;; *) get "$f" ;; esac
done
get /manifest.webmanifest
for f in $(grep -o '"src":"[^"]*"' manifest.webmanifest 2>/dev/null | cut -d'"' -f4); do get "/${f#/}"; done
get /favicon-32x32.png

echo "== Static assets referenced from JS, CSS and JSON (images, fonts, map icons)"
for pass in 1 2; do
  for f in $(grep -rhoE '/static/[A-Za-z0-9._/-]+\.(png|jpe?g|webp|avif|gif|svg|woff2?|ttf|ics|css|js)' --include='*.js' --include='*.css' --include='*.json' --include='*.html' . 2>/dev/null | sort -u); do
    get "$f"
  done
done
get /TerouzAndNickWedding.ics

echo "== Service worker kill switch"
# The live site used gatsby-plugin-offline. Replace its service worker with one that removes itself,
# so no visitor is stuck on a cached copy, and nothing new gets cached.
cat > sw.js <<'SW'
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", (event) => {
  event.waitUntil(
    (async () => {
      const keys = await caches.keys();
      await Promise.all(keys.map((k) => caches.delete(k)));
      await self.registration.unregister();
    })(),
  );
});
SW

echo "== Check"
fail=0
for r in "${ROUTES[@]}"; do
  f=".${r}"; [[ "$r" == */ ]] && f="${f}index.html"
  if [ -s "$f" ]; then echo "  ok      $r"; else echo "  MISSING $r"; fail=1; fi
done
for f in $(cat $(find . -name '*.html' -type f) | grep -oE '(src|href)="/[^"/][^"]*"' | cut -d'"' -f2 | sed 's/[?#].*//' | sort -u); do
  case "$f" in */) [ -s ".${f}index.html" ] || { echo "  BROKEN  $f"; fail=1; } ;; *) [ -e ".$f" ] || [ -s ".$f/index.html" ] || { echo "  BROKEN  $f"; fail=1; } ;; esac
done
echo "  $(find . -type f | wc -l) files, $(du -sh . | cut -f1)"
exit $fail
