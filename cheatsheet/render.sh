#!/bin/sh
# Render DietView_cheatsheet.html to PDF (A4 landscape, 2 pages) and PNG previews.
set -e
cd "$(dirname "$0")"
CHROME=${CHROME:-/opt/pw-browsers/chromium-1194/chrome-linux/chrome}
"$CHROME" --headless --no-sandbox --disable-gpu --no-pdf-header-footer \
  --print-to-pdf=DietView_cheatsheet.pdf "file://$PWD/DietView_cheatsheet.html"
pdfinfo DietView_cheatsheet.pdf | grep -E "Pages|Page size"
# previews (optional): pdftoppm -r 110 -png DietView_cheatsheet.pdf preview
