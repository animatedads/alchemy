# g.sh URL FILE : one page of abf.gov.au, kept
[ -s "$2" ] || { curl -sSL --max-time 90 --retry 3 -A "Mozilla/5.0" -o "$2" "$1"; sleep 1; }
