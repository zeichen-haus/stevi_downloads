#!/usr/bin/env bash
# Baut den Ordner "public" für die Website:
#  - alle PDFs werden 1:1 übernommen
#  - für jeden Eintrag in pakete.json entsteht pro Sprache (de/it) ein ZIP
#    mit dem Antrag und den beiden Pflichtdokumenten derselben Sprache.
# Fehlt eine Datei, bricht der Build ab und die bisherige Version bleibt online.
set -euo pipefail

rm -rf public
mkdir -p public
cp ./*.pdf public/

fehler=0
pflicht=$(jq -r '.pflichtdokumente[]' pakete.json)
pakete=$(jq -r '.pakete[]' pakete.json)

for sprache in de it; do
  for paket in $pakete; do
    dateien=("${paket}-${sprache}.pdf")
    for p in $pflicht; do
      dateien+=("${p}-${sprache}.pdf")
    done

    fehlt=0
    for f in "${dateien[@]}"; do
      if [ ! -f "$f" ]; then
        echo "::error::Datei fehlt: $f (Name in pakete.json oder Dateiname prüfen)"
        fehlt=1
      fi
    done

    if [ "$fehlt" -eq 0 ]; then
      zip -j -q -X "public/${paket}-${sprache}.zip" "${dateien[@]}"
      echo "Paket erstellt: ${paket}-${sprache}.zip"
    else
      fehler=1
    fi
  done
done

# Einfache Übersichtsseite zum Kontrollieren aller Downloads
{
  echo '<!DOCTYPE html><html lang="de"><head><meta charset="utf-8"><meta name="robots" content="noindex"><title>STEVI Downloads</title></head><body><h1>STEVI Downloads</h1><ul>'
  for f in public/*.pdf public/*.zip; do
    n=$(basename "$f")
    echo "<li><a href=\"$n\">$n</a></li>"
  done
  echo '</ul></body></html>'
} > public/index.html

exit "$fehler"
