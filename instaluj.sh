#!/usr/bin/env bash
# Orbita – motyw GNOME. © 2026 Webdroonix
#   curl -fsSL https://webdroonix.github.io/orbita-motyw/instaluj.sh | bash
# Pobiera paczkę z motywem i uruchamia instalator (zapyta o hasło do sudo).
set -euo pipefail
URL=${ORBITA_MOTYW_URL:-https://webdroonix.github.io/orbita-motyw}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
echo "Pobieram motyw Orbita…"
curl -fL --progress-bar "$URL/orbita-motyw.tar.gz" -o "$TMP/m.tar.gz"
tar -xzf "$TMP/m.tar.gz" -C "$TMP"
bash "$TMP/orbita-motyw/motyw/zainstaluj.sh"
